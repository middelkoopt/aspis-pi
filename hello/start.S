	.section .text.start, "ax"
	.global _start
_start:	mrs	x1, mpidr_el1
	and	x1, x1, #3
	cbnz	x1, 1f
	adr	x1, _start		// the stack grows down from here
	mov	sp, x1
	bl	hello
1:	wfe
	b	1b
