#ifndef ECU_GATE_MEMORY_LOAD_H
#define ECU_GATE_MEMORY_LOAD_H
#include <stdint.h>
int gate_memory_init(void);
int gate_memory_step(uint32_t lines);
void gate_memory_free(void);
#endif
