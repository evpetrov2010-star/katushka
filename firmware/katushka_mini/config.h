// Arduino Mega 2560, NEMA17 + TMC2209, серва MG90S/SG90, LCD 2004A, джойстик, клавиатура 4x4.
// Катушки лежат плашмя: укладчик ходит вверх-вниз.
#pragma once

// LCD 2004A без I2C: RS, E, D4..D7 (RW -> GND, V0 -> средний вывод потенциометра)
#define LCD_PINS 22, 23, 24, 25, 26, 27

// Клавиатура 4x4: 8 проводов по порядку в пины 30..37
const uint8_t ROW_PINS[4] = {30, 31, 32, 33};
const uint8_t COL_PINS[4] = {34, 35, 36, 37};

// Драйвер TMC2209 (MS1 и MS2 -> 5V: микрошаг 1/16)
#define STEP_PIN      8
#define DIR_PIN       9
#define EN_PIN       10   // активный LOW
#define SERVO_PIN    12
#define BUZZER_PIN    7
#define LED_R_PIN     4   // RGB-модуль HW-479
#define LED_G_PIN     5
#define LED_B_PIN     6

// Модуль джойстика: VRx, VRy, SW (+5V и GND)
#define JOY_X_PIN    A0
#define JOY_Y_PIN    A1
#define JOY_SW_PIN   43
#define JOY_INVERT_X 0            // влево/вправо наоборот -> 1
#define JOY_INVERT_Y 0            // вверх/вниз наоборот -> 1

// Датчик прутка: оптический прерыватель KY-010, пруток перекрывает луч.
// Если при заправленном прутке пишет "net prutka", замените HIGH на LOW.
#define USE_FILAMENT_SENSOR 1
#define FILAMENT_PIN 40
#define FILAMENT_PRESENT HIGH

#define MOTOR_DIR_INVERT 0        // катушка крутится не туда -> 1
#define STEPS_PER_REV    3200UL   // 200 шагов * 1/16
#define RPM_MIN   10
#define RPM_MAX  120              // если мотор срывается - уменьшите

#define PITCH_FACTOR 1.05f
#define ARM_MM       50.0f        // от оси сервы до глазка
#define EDGE_MAX_MM  38           // дальше от середины рычаг не водим
#define SERVO_CENTER_US 1500
#define SERVO_US_PER_DEG 10.3f    // если ход не совпадает с расчётным — подправить
#define SERVO_INVERT 0            // укладчик идёт вверх вместо вниз -> 1
