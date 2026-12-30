// What bench's files give each other: the serial port, registers, USB, the SD card, and a partition table.
#include <stdint.h>

#define REG(a) (*(volatile uint32_t *)(uintptr_t)(a))

void put(char c);
void puts_(const char *s);
void hex(uint64_t v);

// Makes the USB-C port a serial port too, which says and hears what the other does. It says why if it can't,
// and then the rest do nothing.
void usb_start(void);
// Does what there is to do. Has to be called every few milliseconds.
void usb_poll(void);
// Queues an octet to send. It never waits.
void usb_put(char c);
// The next octet typed there, or -1.
int usb_key(void);
// Sends what is queued, for 100 ms at most, and leaves the bus.
void usb_stop(void);

// Looks at the SD card. It only reads.
void sd_probe(void);
// Makes it a blank card: writes zeros over its first 64 MiB and its last one.
void sd_erase(void);
// Gives a blank card a partition for ASPIS's store. Refuses one that isn't blank at both ends.
void sd_partition(void);
// Writes the system that came with bench into the bootloader's partition, and reads it back. Refuses a card
// without one.
void sd_install(void);

// Whether sector `n` is part of the partition table of a card of `sectors`. Never, if it is too small.
int gpt_has(uint32_t sectors, uint32_t n);
// Writes that sector's 512 octets to `out`.
void gpt_sector(uint32_t sectors, uint32_t n, uint8_t *out);
