#pragma once
#include <cstring>
// Настоящее хранилище, чтобы симуляция могла подложить битую EEPROM.
struct EEPROMClass {
  uint8_t mem[1024];
  EEPROMClass() { memset(mem, 0xFF, sizeof(mem)); }
  template <class T> void get(int addr, T &v) { memcpy(&v, mem + addr, sizeof(T)); }
  template <class T> void put(int addr, const T &v) { memcpy(mem + addr, &v, sizeof(T)); }
} EEPROM;
