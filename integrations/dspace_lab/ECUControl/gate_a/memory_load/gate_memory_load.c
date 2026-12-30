/* S4/A14 SCALEXIO task body. Compile into the dedicated load model, not a host thread.
 * Call init once, step(K) from the 1-ms task, and free once at termination.
 * 0%: K=0. Calibrate K externally from actual task turnaround; 100% targets 0.9 ms.
 */
#include "gate_memory_load.h"
#include <stdlib.h>
#include <stdint.h>
static volatile uint64_t *buffer = NULL;
static void *allocation = NULL;
static size_t line_count = 0;
static size_t position = 0;
static uint64_t value = 0;
int gate_memory_init(void)
{
    const size_t bytes = 64u * 1024u * 1024u;
    if (buffer != NULL) return -1;
    allocation = malloc(bytes + 63u);
    if (allocation == NULL) return -2;
    buffer = (volatile uint64_t *)(((uintptr_t)allocation + 63u) & ~(uintptr_t)63u);
    value = 1;
    line_count = bytes / 64u;
    position = 0;
    for (size_t index = 0; index < line_count; ++index) buffer[index * 8u] = 0;
    return 0;
}
int gate_memory_step(uint32_t lines)
{
    if (buffer == NULL) return -1;
    for (uint32_t index = 0; index < lines; ++index) {
        buffer[position * 8u] = value++;
        if (++position == line_count) position = 0;
    }
    return 0;
}
void gate_memory_free(void)
{
    free(allocation);
    allocation = NULL;
    buffer = NULL;
    line_count = 0;
    position = 0;
}
