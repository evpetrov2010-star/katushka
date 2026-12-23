// Перемотчик катушек 3D-филамента с укладчиком витков.
// Arduino Uno / Nano / Mega 2560, два шаговика NEMA17, OLED SSD1306, энкодер.
// Библиотека: U8g2 (из менеджера библиотек).
#include <Arduino.h>
#include <EEPROM.h>
#include <U8x8lib.h>
#include <util/atomic.h>
#include "config.h"
#include "winding.h"

// Uno: SDA=A4, SCL=A5. Mega: SDA=20, SCL=21.
U8X8_SSD1306_128X64_NONAME_HW_I2C oled(U8X8_PIN_NONE);

// ---------------- Настройки в EEPROM ----------------
struct Settings {
  uint16_t magic;
  uint8_t material;
  uint16_t filUm;     // диаметр прутка, мкм
  uint16_t coreMm;    // диаметр бочки приёмной катушки
  uint16_t targetM;   // 0 = до конца филамента
  uint8_t rpm;
  uint16_t calib;     // поправка длины, %
  int32_t left, right;
};
const uint16_t MAGIC = 0x4B31;
Settings cfg;

const char *const MATERIALS[] = {"PLA", "PETG", "ABS", "TPU", "NYLON"};
const float DENSITY[] = {1.24f, 1.27f, 1.04f, 1.21f, 1.14f};
const uint8_t MATERIAL_COUNT = 5;

void loadSettings() {
  EEPROM.get(0, cfg);
  if (cfg.magic != MAGIC) {
    cfg = {MAGIC, 0, 1750, 100, 0, 60, 100, 10 * TRV_STEPS_PER_MM, 75 * TRV_STEPS_PER_MM};
  }
}
void saveSettings() { EEPROM.put(0, cfg); }  // put пишет только изменённые байты

// ---------------- Прерывание: шаги, разгон, энкодер ----------------
const uint16_t TICK_HZ = 20000;

volatile Traverse trv;
volatile uint16_t targetInc = 0;   // приращение фазы за тик
volatile uint16_t curInc = 0;
volatile uint16_t rampInc = 1;     // изменение за 1 мс
volatile uint32_t spoolStepCount = 0;
volatile int8_t encDelta = 0;
volatile uint8_t btnEvent = 0;     // 1 = клик, 2 = долгое нажатие

struct FastPin {
  volatile uint8_t *port;
  uint8_t mask;
  void begin(uint8_t pin) {
    pinMode(pin, OUTPUT);
    port = portOutputRegister(digitalPinToPort(pin));
    mask = digitalPinToBitMask(pin);
  }
  inline void high() { *port |= mask; }
  inline void low() { *port &= ~mask; }
  inline void write(bool v) { v ? high() : low(); }
};
FastPin spoolStep, spoolDir, trvStep, trvDir;

void pollInputs() {  // 1 кГц
  static const int8_t QUAD[16] = {0, -1, 1, 0, 1, 0, 0, -1, -1, 0, 0, 1, 0, 1, -1, 0};
  static uint8_t prev = 3;
  static int8_t sub = 0;
  prev = ((prev << 2) | (digitalRead(ENC_CLK_PIN) << 1) | digitalRead(ENC_DT_PIN)) & 0x0F;
  sub += QUAD[prev];
  if (sub >= ENC_COUNTS_PER_DETENT) { if (encDelta < 100) encDelta++; sub = 0; }
  if (sub <= -ENC_COUNTS_PER_DETENT) { if (encDelta > -100) encDelta--; sub = 0; }

  static uint16_t held = 0;
  static bool longSent = false;
  if (digitalRead(ENC_SW_PIN) == LOW) {
    if (held < 2000) held++;
    if (held >= 800 && !longSent) { btnEvent = 2; longSent = true; }
  } else {
    if (held >= 30 && !longSent) btnEvent = 1;
    held = 0;
    longSent = false;
  }
}

ISR(TIMER1_COMPA_vect) {
  static uint16_t phase = 0;
  static uint8_t ms = 0;

  if (++ms >= TICK_HZ / 1000) {
    ms = 0;
    if (curInc < targetInc) curInc = min((uint16_t)(curInc + rampInc), (uint16_t)targetInc);
    else if (curInc > targetInc) curInc = (curInc - targetInc > rampInc) ? curInc - rampInc : targetInc;
    pollInputs();
  }

  if (curInc == 0) return;
  uint16_t before = phase;
  phase += curInc;
  if (phase >= before) return;  // нет переполнения — шага нет

  Traverse &t = const_cast<Traverse &>(trv);
  int8_t s = t.onSpoolStep();
  if (s != 0) {
    trvDir.write((s > 0) != (TRV_DIR_INVERT != 0));
  }
  delayMicroseconds(1);
  spoolStep.high();
  if (s != 0) trvStep.high();
  spoolStepCount++;
  delayMicroseconds(2);
  spoolStep.low();
  trvStep.low();
}

uint16_t rpmToInc(uint16_t rpm) {
  return (uint32_t)rpm * SPOOL_STEPS_PER_REV / 60UL * 65536UL / TICK_HZ;
}

void setSpeed(uint16_t rpm) {
  uint16_t inc = rpmToInc(rpm);
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { targetInc = inc; }
}

bool motorStopped() {
  bool r;
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { r = (curInc == 0 && targetInc == 0); }
  return r;
}

// ---------------- Каретка вручную (только когда намотка стоит) ----------------
int32_t carriagePos = 0;
bool homed = false;

void carriageStep(int8_t d) {
  trvDir.write((d > 0) != (TRV_DIR_INVERT != 0));
  delayMicroseconds(2);
  trvStep.high();
  delayMicroseconds(2);
  trvStep.low();
  delayMicroseconds(200);  // ~12 мм/с
  carriagePos += d;
}

void motorsEnable(bool on) {
  digitalWrite(ENABLE_PIN, on ? LOW : HIGH);
  if (!on) homed = false;  // без удержания позиция не гарантирована
}

bool homeCarriage() {
  motorsEnable(true);
  for (int32_t i = 0; digitalRead(ENDSTOP_PIN) == HIGH; i++) {
    if (i > (TRV_MAX_MM + 10) * TRV_STEPS_PER_MM) return false;
    carriageStep(-1);
  }
  for (int32_t i = 0; i < TRV_STEPS_PER_MM; i++) carriageStep(1);  // отъезд 1 мм
  carriagePos = 0;
  homed = true;
  return true;
}

void moveCarriage(int32_t to) {
  to = constrain(to, 0L, (int32_t)TRV_MAX_MM * TRV_STEPS_PER_MM);
  while (carriagePos < to) carriageStep(1);
  while (carriagePos > to) carriageStep(-1);
}

// ---------------- Интерфейс ----------------
enum State : uint8_t { MENU, EDIT, JOG, WINDING, PAUSING, PAUSED, STOPPING, DONE };
State state = MENU;

enum Item : uint8_t { I_START, I_MATERIAL, I_DIAM, I_CORE, I_TARGET, I_SPEED, I_LEFT, I_RIGHT, I_CALIB, I_OFF, ITEM_COUNT };
uint8_t item = 0;

float meters = 0;
uint32_t countedSteps = 0;
const char *doneReason = "";
bool dirty = true;

void beep(uint8_t times) {
  while (times--) {
    digitalWrite(BUZZER_PIN, HIGH);
    delay(80);
    digitalWrite(BUZZER_PIN, LOW);
    delay(80);
  }
}

void line(uint8_t row, const char *text) {
  char buf[17];
  snprintf(buf, sizeof(buf), "%-16s", text);
  oled.drawString(0, row, buf);
}

void itemText(uint8_t i, char *out, size_t n) {
  char num[8];
  switch (i) {
    case I_START:    snprintf(out, n, "START"); break;
    case I_MATERIAL: snprintf(out, n, "Plastik %s", MATERIALS[cfg.material]); break;
    case I_DIAM:     dtostrf(cfg.filUm / 1000.0f, 4, 2, num); snprintf(out, n, "Prutok %s", num); break;
    case I_CORE:     snprintf(out, n, "Bochka %umm", cfg.coreMm); break;
    case I_TARGET:
      if (cfg.targetM) snprintf(out, n, "Dlina %um", cfg.targetM);
      else snprintf(out, n, "Dlina VSYA");
      break;
    case I_SPEED:    snprintf(out, n, "Skorost %u", cfg.rpm); break;
    case I_LEFT:     dtostrf((float)cfg.left / TRV_STEPS_PER_MM, 5, 1, num); snprintf(out, n, "Levyi %s", num); break;
    case I_RIGHT:    dtostrf((float)cfg.right / TRV_STEPS_PER_MM, 5, 1, num); snprintf(out, n, "Pravyi %s", num); break;
    case I_CALIB:    snprintf(out, n, "Kalibr %u%%", cfg.calib); break;
    case I_OFF:      snprintf(out, n, "Motory OTKL"); break;
  }
}

void drawMenu() {
  line(0, state == EDIT ? "== IZMENIT ==" : "== PEREMOTKA ==");
  uint8_t first = item < 3 ? 0 : min(item - 2, ITEM_COUNT - 6);
  for (uint8_t r = 0; r < 6; r++) {
    char txt[20], row[20];
    uint8_t i = first + r;
    itemText(i, txt, sizeof(txt));
    snprintf(row, sizeof(row), "%c%s", i == item ? (state == EDIT ? '*' : '>') : ' ', txt);
    line(r + 2, row);
  }
}

void drawRun() {
  char buf[20], num[10];
  const char *title = state == PAUSED ? "PAUZA" : state == DONE ? doneReason : "NAMOTKA";
  line(0, title);
  dtostrf(meters, 6, 1, num);
  snprintf(buf, sizeof(buf), "Dlina %s m", num);
  line(2, buf);
  dtostrf(gramsFor(meters, cfg.filUm / 1000.0f, DENSITY[cfg.material]), 6, 0, num);
  snprintf(buf, sizeof(buf), "Ves   %s g", num);
  line(3, buf);
  uint16_t layer;
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { layer = trv.layer; }
  snprintf(buf, sizeof(buf), "Sloi  %6u", layer + 1);
  line(4, buf);
  snprintf(buf, sizeof(buf), "Ob/min %5u", cfg.rpm);
  line(5, buf);
  line(7, state == PAUSED ? "klik-dalshe" : state == DONE ? "klik-menu" : "klik-pauza");
}

bool filamentPresent() {
  if (!USE_FILAMENT_SENSOR) return true;
  static uint32_t lastOk = 0;
  if (digitalRead(FILAMENT_PIN) == FILAMENT_PRESENT) lastOk = millis();
  return millis() - lastOk < 100;  // фильтр дребезга
}

void updateLength() {
  uint32_t steps;
  uint16_t layer;
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) {
    steps = spoolStepCount;
    layer = trv.layer;
  }
  uint32_t d = steps - countedSteps;
  countedSteps = steps;
  meters += (float)d / SPOOL_STEPS_PER_REV * mmPerRev(cfg.coreMm, cfg.filUm / 1000.0f, layer)
            / 1000.0f * cfg.calib / 100.0f;
}

void showMessage(const char *a, const char *b) {
  oled.clearDisplay();
  line(2, a);
  line(4, b);
}

void startWinding() {
  if (cfg.right - cfg.left < 5 * TRV_STEPS_PER_MM) {
    showMessage("Oshibka:", "proverit shcheki");
    beep(3); delay(1500);
    return;
  }
  if (USE_FILAMENT_SENSOR && digitalRead(FILAMENT_PIN) != FILAMENT_PRESENT) {
    showMessage("Oshibka:", "net filamenta");
    beep(3); delay(1500);
    return;
  }
  showMessage("Parkovka...", "");
  if (!homed && !homeCarriage()) {
    showMessage("Oshibka:", "koncevik");
    beep(3); delay(2000);
    return;
  }
  motorsEnable(true);
  homed = true;
  moveCarriage(cfg.left);
  digitalWrite(SPOOL_DIR_PIN, SPOOL_DIR_INVERT ? LOW : HIGH);
  uint32_t perRev = (uint32_t)(cfg.filUm / 1000.0f * PITCH_FACTOR * TRV_STEPS_PER_MM + 0.5f);
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) {
    const_cast<Traverse &>(trv).begin(cfg.left, cfg.right, perRev, SPOOL_STEPS_PER_REV);
    spoolStepCount = 0;
  }
  countedSteps = 0;
  meters = 0;
  oled.clearDisplay();
  state = WINDING;
  setSpeed(cfg.rpm);
}

void finish(const char *reason) {
  doneReason = reason;
  state = STOPPING;
  setSpeed(0);
}

void editValue(int8_t d) {
  switch (item) {
    case I_MATERIAL: cfg.material = (cfg.material + MATERIAL_COUNT + (d > 0 ? 1 : -1)) % MATERIAL_COUNT; break;
    case I_DIAM:     cfg.filUm = constrain((int)cfg.filUm + d * 10, 1500, 3000); break;
    case I_CORE:     cfg.coreMm = constrain((int)cfg.coreMm + d, 30, 200); break;
    case I_TARGET:   cfg.targetM = constrain((int)cfg.targetM + d * 5, 0, 2000); break;
    case I_SPEED:    cfg.rpm = constrain((int)cfg.rpm + d * 5, RPM_MIN, RPM_MAX); break;
    case I_CALIB:    cfg.calib = constrain((int)cfg.calib + d, 70, 130); break;
  }
}

void startJog() {
  showMessage("Parkovka...", "");
  if (!homed && !homeCarriage()) {
    showMessage("Oshibka:", "koncevik");
    beep(3); delay(2000);
    return;
  }
  moveCarriage(item == I_LEFT ? cfg.left : cfg.right);
  showMessage(item == I_LEFT ? "Levaya shcheka" : "Pravaya shcheka", "krutite, klik-ok");
  state = JOG;
}

void handleUi(int8_t turn, uint8_t btn) {
  switch (state) {
    case MENU:
      if (turn) item = constrain(item + turn, 0, ITEM_COUNT - 1);
      if (btn == 1) {
        if (item == I_START) startWinding();
        else if (item == I_LEFT || item == I_RIGHT) startJog();
        else if (item == I_OFF) motorsEnable(false);
        else state = EDIT;
        if (state == MENU) oled.clearDisplay();
      }
      break;
    case EDIT:
      if (turn) editValue(turn);
      if (btn) { saveSettings(); state = MENU; }
      break;
    case JOG:
      if (turn) moveCarriage(carriagePos + (int32_t)turn * TRV_JOG_MM_X10 * TRV_STEPS_PER_MM / 10);
      if (btn) {
        if (item == I_LEFT) cfg.left = carriagePos;
        else cfg.right = carriagePos;
        saveSettings();
        oled.clearDisplay();
        state = MENU;
      }
      break;
    case WINDING:
      if (turn) {
        cfg.rpm = constrain((int)cfg.rpm + turn * 5, RPM_MIN, RPM_MAX);
        setSpeed(cfg.rpm);
      }
      if (btn == 1) { state = PAUSING; setSpeed(0); }
      if (btn == 2) finish("STOP");
      break;
    case PAUSING:
      if (btn == 2) finish("STOP");
      else if (motorStopped()) state = PAUSED;
      break;
    case PAUSED:
      if (btn == 1 && filamentPresent()) { state = WINDING; setSpeed(cfg.rpm); }
      if (btn == 2) finish("STOP");
      break;
    case STOPPING:
      if (motorStopped()) {
        state = DONE;
        ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { carriagePos = trv.pos; }
        saveSettings();
        oled.clearDisplay();
        updateLength();
        drawRun();
        beep(3);
      }
      break;
    case DONE:
      if (btn) { oled.clearDisplay(); state = MENU; }
      break;
  }
}

void setup() {
  pinMode(ENABLE_PIN, OUTPUT);
  motorsEnable(false);
  spoolStep.begin(SPOOL_STEP_PIN);
  spoolDir.begin(SPOOL_DIR_PIN);
  trvStep.begin(TRV_STEP_PIN);
  trvDir.begin(TRV_DIR_PIN);
  pinMode(ENDSTOP_PIN, INPUT_PULLUP);
  pinMode(FILAMENT_PIN, INPUT_PULLUP);
  pinMode(ENC_CLK_PIN, INPUT_PULLUP);
  pinMode(ENC_DT_PIN, INPUT_PULLUP);
  pinMode(ENC_SW_PIN, INPUT_PULLUP);
  pinMode(BUZZER_PIN, OUTPUT);

  loadSettings();
  oled.begin();
  oled.setFont(u8x8_font_chroma48medium8_r);
  rampInc = max(1, (int)(rpmToInc(RAMP_RPM_PER_SEC) / 1000));

  noInterrupts();  // Timer1: CTC, 20 кГц
  TCCR1A = 0;
  TCCR1B = _BV(WGM12) | _BV(CS11);  // делитель 8
  OCR1A = F_CPU / 8 / TICK_HZ - 1;
  TIMSK1 = _BV(OCIE1A);
  interrupts();
}

void loop() {
  int8_t turn;
  uint8_t btn;
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) {
    turn = encDelta;
    btn = btnEvent;
    encDelta = 0;
    btnEvent = 0;
  }
  if (turn || btn) dirty = true;

  State before = state;
  handleUi(turn, btn);
  if (state != before) dirty = true;

  if (state == WINDING || state == PAUSING || state == STOPPING) {
    updateLength();
    if (state != STOPPING) {
      if (!filamentPresent()) {
        finish("KONEC PRUTKA");
        // стоп без разгона, чтобы хвост не выскочил из подающей трубки
        ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { curInc = 0; }
      }
      else if (cfg.targetM && meters >= cfg.targetM) finish("GOTOVO");
    }
  }

  // Во время намотки обновляем по одной перерисовке раз в 500 мс
  static uint32_t drawn = 0;
  if (state == MENU || state == EDIT) {
    if (dirty) { drawMenu(); dirty = false; }
  } else if (state != JOG && (dirty || (state == WINDING && millis() - drawn > 500))) {
    drawRun();
    drawn = millis();
    dirty = false;
  }
}
