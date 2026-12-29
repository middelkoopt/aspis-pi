// What bench's files give each other: the serial port, registers, the SD card, and a partition table.
#include <stdint.h>

#define REG(a) (*(volatile uint32_t *)(uintptr_t)(a))

void put(char c);
void puts_(const char *s);
void hex(uint64_t v);

// Looks at the SD card. It only reads.
void sd_probe(void);
// Makes it a blank card: writes zeros over its first 64 MiB and its last one.
void sd_erase(void);
// Gives a blank card a partition for ASPIS's store. Refuses one that isn't blank at both ends.
void sd_partition(void);

// Whether sector `n` is part of the partition table of a card of `sectors`. Never, if it is too small.
int gpt_has(uint32_t sectors, uint32_t n);
// Writes that sector's 512 octets to `out`.
void gpt_sector(uint32_t sectors, uint32_t n, uint8_t *out);
