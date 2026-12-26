// g++ -std=c++11 tests/test_winding.cpp -o /tmp/t && /tmp/t
#include <cassert>
#include <cmath>
#include <cstdio>
#include "../firmware/katushka_mini/winding.h"  // основная прошивка (в katushka/ копия та же)

int main() {
  Traverse t;
  const int32_t left = 4000, right = 30000;  // 65 мм при 400 шаг/мм
  const uint32_t perRev = 735;               // 1.75 мм * 1.05 * 400
  t.begin(left, right, perRev, 3200);

  // Синхронность: за 10 оборотов ровно 10 шагов укладки
  for (int i = 0; i < 3200 * 10; i++) t.onSpoolStep();
  assert(t.pos == left + 735 * 10);
  assert(t.layer == 0);

  // Каретка не выходит за щёки и честно считает слои
  for (long i = 0; i < 3200L * 1000; i++) {
    t.onSpoolStep();
    assert(t.pos >= left && t.pos <= right);
  }
  long travelled = 1010L * 735;
  assert(t.layer == (travelled - 1) / (right - left));

  assert(std::fabs(layerDiameter(100, 1.75f, 0) - 101.75f) < 1e-3);
  assert(layerDiameter(100, 1.75f, 5) > layerDiameter(100, 1.75f, 4));
  // 330 м PLA 1.75 — это около килограмма
  float g = gramsFor(330, 1.75f, 1.24f);
  assert(g > 970 && g < 1010);

  puts("OK");
}
