#pragma once
struct Servo {
  int us = 0, lo = 9999, hi = 0;
  void attach(int) {}
  void writeMicroseconds(int v) { us = v; if (v < lo) lo = v; if (v > hi) hi = v; }
};
