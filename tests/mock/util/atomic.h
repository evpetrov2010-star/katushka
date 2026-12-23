#pragma once
// В симуляции каждое атомарное чтение двигает время, чтобы циклы ожидания завершались.
void mockTick();
#define ATOMIC_BLOCK(x) if (mockTick(), true)
