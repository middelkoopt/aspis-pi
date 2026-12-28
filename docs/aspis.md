# ASPIS, as something to boot

What a loader must know, read from ASPIS's source at `5779efe`; none of it is tested on a Pi. Paths
are in `~/src/ASPIS`; ADRs are its decision records, `docs/decisions/`.

> Last verified: 2026-12-28

## What it is

A capability microkernel in Rust for ARM64, after seL4. The kernel does memory, threads, messages
and permissions; drivers, storage, networking and naming are separate programs. Two files make it
up:

- **`kernel.elf`,** the kernel.
- **`initfs.img`,** the first programs, in ASPIS's own format (ADR 0037). `root-server` runs first
  and starts the rest. Its drivers are for QEMU's `virt` machine: none is for a Pi.

On UEFI, a stub inside `aspis.efi` puts these in memory and enters the kernel. Our loader takes the
stub's place; the kernel uses no UEFI once it runs (ADR 0039).

## The hand-off (ADR 0041)

The kernel is entered at its physical entry point:

- at EL1 on SP_EL1, interrupts masked, MMU and data cache off;
- with the boot information's physical address in `x0`, and `x1`-`x3` zero;
- loaded on a 2 MiB boundary, relocated for `0xffff800000000000`, its `.bss` zeroed;
- with everything handed over cleaned from the caches to memory.

**The boot information** is a header (`ASPISBI\0`) and tagged records. Only the memory map and the
kernel's placement are required by the format, but the kernel stops without a device tree. With no
root server record it starts no root server, so the kernel can be tried alone.

**What to read and reuse:** the stub, `boot/stub/src/main.rs` (`run` is the whole sequence),
`handoff.rs` (leaving EL2, cleaning caches), `elf.rs` and `root.rs`; and the crates `bootinfo` (has
the `Writer`), `aspis-elf` and `aspis-ksyms`, which don't depend on UEFI.

**The initial image's digest:** the stub carries its SHA-512 and refuses any other image (ADR
0040). Only a test build may waive that.

## What it needs of the board

- **PSCI,** by the device tree's `psci` node, to start the other cores and to reset (ADR 0052).
  Without it the kernel runs on one core and can't reset. The Pi's default armstub has none;
  Trusted Firmware-A does.
- **A device tree whose UART and interrupt controller are children of `/`.** The kernel doesn't
  translate addresses through a bus's `ranges`, and stops the boot (`kernel/src/mm/devices.rs`).
  In the Pi's own tree both are under `/soc`.
- **A PL011 already set up:** the kernel only writes to it. It takes the one
  `/chosen/stdout-path` names, else the first enabled one.
- **A GICv2 or GICv3,** a timer (`arm,armv8-timer`) and, for each core, `enable-method = "psci"`.
- **A true memory map:** RAM starts at 0 on a Pi, and `0`-`0x80000` is Trusted Firmware-A's.

**Silence is a failure too.** The kernel finds its UART only after it has read the boot information
and the device tree; before that, it halts without a word.

## A Pi 400's values

From its device tree, translated to physical addresses, and Trusted Firmware-A's
`plat/rpi/rpi4/include/rpi_hw.h`:

| Device | Where | Notes |
| --- | --- | --- |
| UART (PL011) | `0xfe201000` | SPI 121, level high; free for GPIO 14/15 with `dtoverlay=disable-bt` |
| GIC-400 distributor | `0xff841000`, `0x1000` | |
| GIC-400 CPU interface | `0xff842000`, `0x2000` | then `0xff844000` and `0xff846000`, `0x2000` each |
| Timer | | PPIs 13, 14, 11, 10, level low; 54 MHz |
| RAM | from the firmware's tree | the file's `memory` node is empty; the firmware fills it in |

The board's name, `raspberrypi,400`, isn't in the kernel's table of timings, which has only the Pi
4 B; an unlisted board gets the same unmeasured values.
