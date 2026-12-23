#pragma once
struct EEPROMClass {
  template <class T> void get(int, T &v) { memset(&v, 0xFF, sizeof(v)); }
  template <class T> void put(int, const T &) {}
} EEPROM;
