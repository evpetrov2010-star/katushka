// Математика намотки без зависимостей от Arduino (тестируется на ПК).
#pragma once
#include <stdint.h>

// Укладчик жёстко синхронизирован с катушкой: на каждый микрошаг катушки
// решаем, нужен ли шаг каретки (алгоритм Брезенхема). Поэтому шаг укладки
// не зависит от скорости и разгона.
struct Traverse {
  int32_t pos;       // положение каретки, шаги от концевика
  int32_t left;      // левая щека катушки
  int32_t right;     // правая щека катушки
  int8_t dir;        // +1 к правой, -1 к левой
  uint16_t layer;    // номер слоя с нуля
  uint32_t acc;
  uint32_t perRev;   // шагов каретки на оборот катушки (< spoolSteps)
  uint32_t spoolSteps;

  void begin(int32_t l, int32_t r, uint32_t stepsPerRevTrv, uint32_t stepsPerRevSpool) {
    left = l;
    right = r;
    pos = l;
    dir = 1;
    layer = 0;
    acc = 0;
    perRev = stepsPerRevTrv;
    spoolSteps = stepsPerRevSpool;
  }

  // Вызывать на каждый шаг катушки. Возвращает -1, 0 или +1.
  inline int8_t onSpoolStep() {
    acc += perRev;
    if (acc < spoolSteps) return 0;
    acc -= spoolSteps;
    if (dir > 0 && pos >= right) {
      dir = -1;
      layer++;
    } else if (dir < 0 && pos <= left) {
      dir = 1;
      layer++;
    }
    pos += dir;
    return dir;
  }
};

// Диаметр по оси прутка на слое layer. 0.9 — слои чуть проседают в канавки.
inline float layerDiameter(float coreMm, float filMm, uint16_t layer) {
  return coreMm + filMm + layer * 2.0f * filMm * 0.9f;
}

inline float mmPerRev(float coreMm, float filMm, uint16_t layer) {
  return 3.14159265f * layerDiameter(coreMm, filMm, layer);
}

// density в г/см3
inline float gramsFor(float meters, float filMm, float density) {
  float r = filMm / 2.0f;
  return meters * 3.14159265f * r * r * density; // м * мм2 * г/см3 = г
}
