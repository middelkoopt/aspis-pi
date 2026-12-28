// The smallest sign of life on a Pi 4 or 400: prints a line a second on the serial port
// (GPIO 14/15, PL011, 115200) and blinks GPIO 42 (a Pi 400's power light, a Pi 4's green one).
// Runs where the firmware puts it, with the MMU off; writes nothing but those registers.
#include <stdint.h>

#define REG(a) (*(volatile uint32_t *)(uintptr_t)(a))
#define GPIO 0xfe200000u
#define UART 0xfe201000u

static void put(char c) {
	while (REG(UART + 0x18) & (1 << 5)) // FR.TXFF
		;
	REG(UART) = (uint32_t)c;
}

static void puts_(const char *s) {
	for (; *s; s++) {
		if (*s == '\n')
			put('\r');
		put(*s);
	}
}

static void hex(uint64_t v) {
	for (int i = 60; i >= 0; i -= 4)
		if (v >> i || i == 0)
			put("0123456789abcdef"[(v >> i) & 15]);
}

static void function(int pin, uint32_t alt) {
	uint32_t r = GPIO + 4 * (uint32_t)(pin / 10), s = 3 * (uint32_t)(pin % 10);
	REG(r) = (REG(r) & ~(7u << s)) | alt << s;
}

static void wait_ms(uint64_t ms) {
	uint64_t f, t, now;
	__asm__ volatile("mrs %0, cntfrq_el0; isb; mrs %1, cntpct_el0" : "=r"(f), "=r"(t));
	do
		__asm__ volatile("isb; mrs %0, cntpct_el0" : "=r"(now));
	while (now - t < f / 1000 * ms);
}

void hello(uint64_t dtb) {
	uint64_t el, here;
	__asm__ volatile("mrs %0, CurrentEL; adr %1, _start" : "=r"(el), "=r"(here));
	REG(UART + 0x30) = 0;                       // CR: off
	function(14, 4);                            // ALT0: PL011
	function(15, 4);
	function(42, 1);                            // output
	REG(UART + 0x24) = 26;                      // 48 MHz / (16 * 115200)
	REG(UART + 0x28) = 3;
	REG(UART + 0x2c) = 3 << 5 | 1 << 4;         // LCRH: 8n1, FIFOs
	REG(UART + 0x30) = 1 << 9 | 1 << 8 | 1;     // CR: receive, transmit, on
	for (uint64_t n = 0;; n++) {
		puts_("aspis-pi hello ");
		hex(n);
		puts_(": EL");
		put((char)('0' + (el >> 2 & 3)));
		puts_(", loaded at 0x");
		hex(here);
		puts_(", device tree at 0x");
		hex(dtb);
		puts_("\n");
		REG(GPIO + (n & 1 ? 0x20 : 0x2c)) = 1 << 10; // GPSET1, GPCLR1
		wait_ms(1000);
	}
}
