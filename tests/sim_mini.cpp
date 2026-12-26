// Симуляция: нажимаем клавиши, крутим таймер, смотрим экран, мотор и серву.
// g++ -std=c++11 -Itests/mock tests/sim_mini.cpp -o /tmp/s && /tmp/s
#include <cassert>
#include <Arduino.h>

static uint32_t ticks = 0;  // 1 тик = 50 мкс
static char pressed = 0;
static int pins[64];
static bool inIsr = false;
static bool filament = true, swDown = false;
static int joyX = 512, joyY = 512;
void TIMER1_COMPA_vect();
static void tick() { ticks++; inIsr = true; TIMER1_COMPA_vect(); inIsr = false; }
void mockTick() { tick(); }
uint32_t millis() {
  if (!inIsr) tick();  // время идёт, пока основной код ждёт
  return ticks / 20;
}
void delay(uint32_t ms) { for (uint32_t i = 0; i < ms * 20; i++) tick(); }
void pinMode(int p, int m) { if (p >= 30 && p <= 33) pins[p] = (m == OUTPUT) ? 100 : 0; }
void digitalWrite(int p, int v) { if (!(p >= 30 && p <= 33)) pins[p] = v; }
int analogRead(int p) { return p == A0 ? joyX : joyY; }
int digitalRead(int p) {
  if (p == 40) return filament ? HIGH : LOW;
  if (p == 43) return swDown ? LOW : HIGH;
  static const char *K = "123A456B789C*0#D";
  if (p >= 34 && p <= 37 && pressed) {
    int i = strchr(K, pressed) - K;
    if (i % 4 == p - 34 && pins[30 + i / 4] == 100) return LOW;
  }
  return HIGH;
}

#include "../firmware/katushka_mini/katushka_mini.ino"

static void run(uint32_t ms) { uint32_t end = ticks + ms * 20; while (ticks < end) { loop(); tick(); } }
static void press(const char *keys) {
  for (; *keys; keys++) { pressed = *keys; run(60); pressed = 0; run(60); }
}
static void screen() {
  for (int i = 0; i < 4; i++) printf("|%s|\n", lcd.rows[i].c_str());
  puts("");
}
static void stick(int &axis, int v) { axis = v; run(100); axis = 512; run(100); }
static void down() { stick(joyY, 1023); }
static void up() { stick(joyY, 0); }
static void click(int ms) { swDown = true; run(ms); swDown = false; run(50); }
int main() {
  // Битая EEPROM: magic совпал, значения вне диапазонов, щёки перепутаны.
  // setup() обязан всё починить, а не уехать индексами за массивы.
  Settings bad = {MAGIC, {99, -5, 0, 9999, -3, 0, 30, -30, 0}};
  EEPROM.put(0, bad);
  setup();
  assert(cfg.value[I_SPOOL] == 2 && cfg.value[I_MATERIAL] == 0);
  assert(cfg.value[I_DIAM] == 150 && cfg.value[I_CORE] == 200);
  assert(cfg.value[I_TARGET] == 0 && cfg.value[I_SPEED] == RPM_MIN && cfg.value[I_CALIB] == 70);
  assert(cfg.value[I_LEFT] == -27 && cfg.value[I_RIGHT] == 27);  // щёки сброшены
  // Чистые настройки для основного сценария
  Settings good = {MAGIC, {0, 0, 175, 90, 0, 60, -27, 27, 100}};
  EEPROM.put(0, good);
  setup();
  screen();
  press("BBBBB#20#");            // Dlina = 20 м
  assert(cfg.value[I_TARGET] == 20);
  press("BB#D32#");             // левая щека -32 мм
  assert(cfg.value[I_LEFT] == -32);
  press("B#32#");               // правая щека +32 мм
  assert(cfg.value[I_RIGHT] == 32);
  press("AAAAAAAA");             // назад к START
  assert(menu == -1);
  press("#");
  assert(state == WINDING);
  run(3000);  // разгон
  uint32_t s0 = stepCount;
  run(1000);
  assert(stepCount - s0 > 3190 && stepCount - s0 < 3210);  // 60 об/мин
  run(6000);
  screen();
  press("#");
  assert(state == PAUSED && pins[EN_PIN] == LOW);  // держит натяжение
  float m = meters;
  run(5000);
  assert(meters == m);
  press("#");
  assert(state == WINDING);
  uint32_t start = ticks;
  while (state == WINDING && ticks - start < 60UL * 60 * 20000) run(1000);
  screen();
  assert(state == DONE && pins[EN_PIN] == HIGH && meters >= 20 && meters < 20.5f);
  assert(trv.layer >= 1 && servo.lo >= 1000 && servo.hi <= 2000);
  // джойстик: меню, изменение значения, пауза и стоп долгим нажатием
  press("#");
  assert(state == MENU && menu == -1);
  down();
  assert(menu == I_SPOOL);
  click(100); up(); click(100);  // PLAST/SVOYA -> следующий пресет
  down(); down();
  assert(menu == I_DIAM);
  up();
  assert(menu == I_MATERIAL);
  down(); click(100);
  assert(state == EDIT);
  up(); up(); click(100);
  assert(state == MENU && cfg.value[I_DIAM] == 177);
  click(100);
  stick(joyX, 1023);
  assert(cfg.value[I_DIAM] == 187);
  stick(joyX, 0);
  assert(cfg.value[I_DIAM] == 177);
  click(100);
  joyY = 1023; run(1200); joyY = 512; run(100);  // удержание повторяет
  assert(menu > I_CORE);
  while (menu != -1) up();
  press("B#");  // пресет картонной катушки
  cfg.value[I_SPOOL] = 0;
  press("A#");
  assert(cfg.value[I_SPOOL] == 1 && cfg.value[I_LEFT] == -31 && cfg.value[I_RIGHT] == 31);
  press("A");
  assert(menu == -1);
  screen();
  click(100);
  assert(state == WINDING);
  run(2000);
  click(100);
  assert(state == PAUSED);
  filament = false;
  click(100);                        // продолжить без прутка нельзя
  assert(state == PAUSED);
  filament = true;
  click(100);
  assert(state == WINDING);
  click(100);
  assert(state == PAUSED);
  click(1200);
  assert(state == DONE);
  // конец прутка: луч KY-010 открылся
  press("##");
  assert(state == WINDING);
  run(2000);
  filament = false;
  run(500);
  assert(state == DONE && strcmp(doneText, "KONEC") == 0);
  screen();
  printf("20 m: %.1f min, layers %u, servo %d..%d us\nOK\n", ticks / 1200000.0, trv.layer + 1, servo.lo, servo.hi);
}
