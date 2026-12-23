// Настройки железа. Меняйте под свою сборку.
// Пины соответствуют CNC Shield v3 (Arduino Uno / Mega 2560).
#pragma once

// --- Мотор катушки (слот X) ---
#define SPOOL_STEP_PIN   2
#define SPOOL_DIR_PIN    5
// --- Мотор укладчика (слот Y) ---
#define TRV_STEP_PIN     3
#define TRV_DIR_PIN      6
// --- Общий EN драйверов (активный LOW) ---
#define ENABLE_PIN       8

#define ENDSTOP_PIN     10   // "Y-" на шилде: концевик укладчика, замыкает на GND
#define FILAMENT_PIN    11   // "Z-" на шилде: датчик филамента, замыкает на GND
#define ENC_CLK_PIN     A0   // энкодер KY-040 ("Abort")
#define ENC_DT_PIN      A1   // ("Hold")
#define ENC_SW_PIN      A2   // ("Resume")
#define BUZZER_PIN      A3   // активный зуммер ("CoolEn")

// Если мотор крутится не в ту сторону — поменяйте 0 на 1
#define SPOOL_DIR_INVERT 0
#define TRV_DIR_INVERT   0

// 200 шагов * 1/16 микрошага, прямой привод
#define SPOOL_STEPS_PER_REV  3200UL
// Винт T8 с ходом 8 мм: 3200 / 8 = 400 шагов на мм
#define TRV_STEPS_PER_MM     400L
#define TRV_MAX_MM           135     // максимальный ход каретки от концевика
#define TRV_JOG_MM_X10       5       // шаг ручной подачи: 0.5 мм на щелчок

// Датчик филамента: 1 — установлен, 0 — без датчика
#define USE_FILAMENT_SENSOR  1
#define FILAMENT_PRESENT     LOW     // уровень на пине, когда пруток есть

#define RPM_MIN     10
#define RPM_MAX    120
#define RAMP_RPM_PER_SEC  40         // разгон и торможение
#define PITCH_FACTOR      1.05f      // шаг укладки = диаметр * коэффициент

#define ENC_COUNTS_PER_DETENT 4      // если щелчок срабатывает через раз, поставьте 2
