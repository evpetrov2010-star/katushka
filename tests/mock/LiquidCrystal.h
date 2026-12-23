#pragma once
struct LiquidCrystal {
  std::string rows[2];
  int row = 0;
  LiquidCrystal(int, int, int, int, int, int) {}
  void begin(int, int) {}
  void setCursor(int, int r) { row = r; }
  void print(const char *s) { rows[row] = s; }
};
