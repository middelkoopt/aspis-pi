// What hello.c gives sd.c: the serial port, and registers.
#include <stdint.h>

#define REG(a) (*(volatile uint32_t *)(uintptr_t)(a))

void put(char c);
void puts_(const char *s);
void hex(uint64_t v);

// Looks at the SD card. It only reads.
void sd_probe(void);
// Makes it a blank card: writes zeros over its first 64 MiB and its last one.
void sd_erase(void);
