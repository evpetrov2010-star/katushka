// Симуляция: нажимаем клавиши, крутим таймер, смотрим экран, мотор и серву.
// g++ -std=c++11 -Itests/mock tests/sim_mini.cpp -o /tmp/s && /tmp/s
#include <cassert>
#include <Arduino.h>

static uint32_t ticks = 0;  // 1 тик = 100 мкс
static char pressed = 0;
static int pins[64];
static bool inIsr = false;
void TIMER1_COMPA_vect();
static void tick() { ticks++; inIsr = true; TIMER1_COMPA_vect(); inIsr = false; }
void mockTick() { tick(); }
uint32_t millis() {
  if (!inIsr) tick();  // время идёт, пока основной код ждёт
  return ticks / 10;
}
void delay(uint32_t ms) { for (uint32_t i = 0; i < ms * 10; i++) tick(); }
void pinMode(int p, int m) { if (p >= 30 && p <= 33) pins[p] = (m == OUTPUT) ? 100 : 0; }
void digitalWrite(int p, int v) { if (!(p >= 30 && p <= 33)) pins[p] = v; }
int digitalRead(int p) {
  static const char *K = "123A456B789C*0#D";
  if (p >= 34 && p <= 37 && pressed) {
    int i = strchr(K, pressed) - K;
    if (i % 4 == p - 34 && pins[30 + i / 4] == 100) return LOW;
  }
  return HIGH;
}

#include "../firmware/katushka_mini/katushka_mini.ino"

static void run(uint32_t ms) { uint32_t end = ticks + ms * 10; while (ticks < end) { loop(); tick(); } }
static void press(const char *keys) {
  for (; *keys; keys++) { pressed = *keys; run(60); pressed = 0; run(60); }
}
static void screen() { printf("|%s|\n|%s|\n\n", lcd.rows[0].c_str(), lcd.rows[1].c_str()); }

int main() {
  setup();
  screen();
  press("BBBB#20#");            // Dlina = 20 м
  assert(cfg.value[I_TARGET] == 20);
  press("BB#D32#");             // левая щека -32 мм
  assert(cfg.value[I_LEFT] == -32);
  press("B#32#");               // правая щека +32 мм
  assert(cfg.value[I_RIGHT] == 32);
  press("AAAAAAA");             // назад к START
  assert(menu == -1);
  press("#");
  assert(state == WINDING);
  run(60000);
  screen();
  press("#");
  assert(state == PAUSED && !pins[8] && !pins[9] && !pins[10] && !pins[11]);
  float m = meters;
  run(5000);
  assert(meters == m);
  press("#");
  assert(state == WINDING);
  uint32_t start = ticks;
  while (state == WINDING && ticks - start < 60UL * 60 * 10000) run(1000);
  screen();
  assert(state == DONE && meters >= 20 && meters < 20.1f);
  assert(trv.layer >= 1 && servo.lo >= 1000 && servo.hi <= 2000);
  printf("20 m: %.1f min, layers %u, servo %d..%d us\nOK\n", ticks / 600000.0, trv.layer + 1, servo.lo, servo.hi);
}
