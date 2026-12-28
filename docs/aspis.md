# ASPIS, as something to boot

What a loader must know, read from ASPIS's source at `5779efe`, and the loader we have. Paths are in
`aspis/`, our clone; ADRs are its decision records, `docs/decisions/`.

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

**Nothing in it is proven,** and it says so (ADR 0047, Consequences): seL4's proofs are of seL4's C
code. What it rests on is tests, fuzzing, model checking of its concurrent protocols in TLA+, and
Rust's memory safety.

## Our loader

`boot/rpi4` in the clone, on the branch `rpi4-boot`; `src/main.rs` says how it works. It carries the
kernel, and the SHA-512 of the initial image, which the Pi's firmware loads beside it. It refuses an
image that doesn't match, and no build of it waives that: one changed byte is enough, as tried on the
board.

| Address | Holds |
| --- | --- |
| `0`-`0x80000` | Trusted Firmware-A |
| `0x80000` up | the loader, with the kernel's ELF inside; free once the kernel runs |
| `0x2000000` | the kernel, 2.5 MB |
| `0x4000000` | the boot information, 64 KiB, then the device tree |
| `0x5000000` | the root server, 0.8 MB |
| `0x8000000` | the initial image, 73 MB; `config.txt` says so (`initramfs`), and the loader takes the place from the device tree |

- **It uses the UEFI stub's `elf.rs`, `root.rs` and `handoff.rs`** where they are, unchanged. So the
  line about the root server begins with "aspis stub".
- **Its device tree, memory map and page tables are tested on the Mac,** the first two with the crates
  the kernel reads them with (`tests/handover.rs`).
- **The memory map leaves no gap below the device registers:** the kernel gives any address the map
  leaves out to user space as a device's, and the Pi's tree shows the VideoCore's RAM only by leaving
  it out.
- **The kernel's first line comes 1.3 s after the loader's last.** It zeroes all free RAM before it says
  anything, at about 3 GB/s; with 1 GB (`total_mem=1024` in `config.txt`) it takes 0.3 s.
- **It turns the MMU and the caches on before it reads the image,** with tables of its own that map RAM
  and the serial port alone; it hashes 73 MB in 0.35 s. Until then unaligned accesses and atomics
  fault. `handoff.rs` turns them off again. An exception at EL2 is printed.

## How far ASPIS gets on a Pi 400

Four cores, and the root server, which goes on past what the board lacks. Seconds after the kernel's
first line:

| At | What |
| --- | --- |
| 0.1 | "4 of 4 cores online" |
| 0.2 | the root server starts |
| 0.7-1.4 | `entropy-service`, `memory-server` and `device-manager` run; "0 devices, and no PCIe host bridge" |
| 32 | `bootfb` runs, without a screen, after waiting for QEMU's PCIe and random number drivers |
| 52 | **storage isn't started: it needs `virtio-blk`,** a disk's driver |
| 82 on | **"waiting to start names for the condition gate: not met",** and nothing more starts |

**The gate** opens once `entropy-service` has 384 bits of randomness from a source it trusts (ADR
0076). A Cortex-A72 has no instruction for it, so the one source is a driver's: QEMU's `virtio-rng`,
as there is none for the Pi's own generator (`rng@7e104000`) yet. Names, time and networking all wait
for the gate.

**The watchdog hides this:** it resets the board at 15 s. To see the rest, make a boot folder without
it, and replug the Pi 400 afterwards:

```bash
INITFS=aspis/build/production/initfs.img tools/bootimg.sh build/loader.bin build/aspis-long
tools/run.sh build/aspis-long 'condition gate' 120
```

## The hand-off (ADR 0041)

The kernel is entered at its physical entry point:

- at EL1 on SP_EL1, interrupts masked, MMU and data cache off;
- with the boot information's physical address in `x0`, and `x1`-`x3` zero;
- loaded on a 2 MiB boundary, relocated for `0xffff800000000000`, its `.bss` zeroed;
- with everything handed over cleaned from the caches to memory.

**The boot information** is a header (`ASPISBI\0`) and tagged records. Only the memory map and the
kernel's placement are required by the format, but the kernel stops without a device tree. With no
root server record it panics before it starts the other cores (`root::start_thread`), so four cores
need the initial image.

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
| RAM | `0`-`0x3b300000`, `0x40000000`-`0xfc000000` | as the firmware fills in the tree's `memory` node, which is empty in the file; the VideoCore has the 77 MiB between |

The board's name, `raspberrypi,400`, isn't in the kernel's table of timings, which has only the Pi
4 B; an unlisted board gets the same unmeasured values.
