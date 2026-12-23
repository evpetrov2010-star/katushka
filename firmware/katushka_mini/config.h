// Мини-версия: Arduino Mega 2560, 28BYJ-48 + ULN2003, SG90, LCD 2004A, энкодер KY-040, клавиатура 4x4.
#pragma once

// LCD 2004A без I2C: RS, E, D4..D7 (RW -> GND, V0 -> средний вывод потенциометра)
#define LCD_PINS 22, 23, 24, 25, 26, 27

// Клавиатура 4x4: 8 проводов по порядку в пины 30..37
const uint8_t ROW_PINS[4] = {30, 31, 32, 33};
const uint8_t COL_PINS[4] = {34, 35, 36, 37};

const uint8_t MOTOR_PINS[4] = {8, 9, 10, 11};  // IN1..IN4 платы ULN2003
#define SERVO_PIN    12
#define BUZZER_PIN    7
#define LED_R_PIN     4   // RGB-модуль HW-479
#define LED_G_PIN     5
#define LED_B_PIN     6

// Энкодер KY-040
#define ENC_CLK_PIN  41
#define ENC_DT_PIN   42
#define ENC_SW_PIN   43
#define ENC_COUNTS_PER_DETENT 4   // щелчок срабатывает через раз -> 2

// Датчик прутка: оптический прерыватель KY-010, пруток перекрывает луч.
// Если при заправленном прутке пишет "net prutka", замените HIGH на LOW.
#define USE_FILAMENT_SENSOR 1
#define FILAMENT_PIN 40
#define FILAMENT_PRESENT HIGH

#define MOTOR_DIR_INVERT 0        // катушка крутится не туда -> 1
#define STEPS_PER_REV    4076UL   // полушагов на оборот 28BYJ-48
#define RPM_MIN   2
#define RPM_MAX  13               // выше мотор начинает пропускать шаги

#define PITCH_FACTOR 1.05f
#define ARM_MM       50.0f        // от оси сервы до глазка
#define EDGE_MAX_MM  38           // дальше от центра рычаг не водим
#define SERVO_CENTER_US 1500
#define SERVO_US_PER_DEG 10.3f    // если ход не совпадает с расчётным — подправить
#define SERVO_INVERT 0            // укладчик идёт зеркально -> 1
