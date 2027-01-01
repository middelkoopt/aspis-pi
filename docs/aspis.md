# ASPIS, as something to boot

What a loader must know, read from ASPIS's source at `5779efe`, and the loader we have. Paths are in
`aspis/`, our clone; ADRs are its decision records, `docs/decisions/`.

> Last verified: 2026-12-28; the loader, the test build and the consoles on two boards 2026-12-31

## What it is

A capability microkernel in Rust for ARM64, after seL4. The kernel does memory, threads, messages
and permissions; drivers, storage, networking and naming are separate programs. Two files make it
up:

- **`kernel.elf`,** the kernel.
- **`initfs.img`,** the first programs, in ASPIS's own format (ADR 0037). `root-server` runs first
  and starts the rest. Its drivers are for QEMU's `virt` machine, but for
  [ours](#a-driver-for-the-pi).

On UEFI, a stub inside `aspis.efi` puts these in memory and enters the kernel. Our loader takes the
stub's place; the kernel uses no UEFI once it runs (ADR 0039).

**Nothing in it is proven,** and it says so (ADR 0047, Consequences): seL4's proofs are of seL4's C
code. What it rests on is tests, fuzzing, model checking of its concurrent protocols in TLA+, and
Rust's memory safety.

## Our loader

`boot/rpi4` in the clone, on the branch `rpi4`; `src/main.rs` says how it works. It carries the
kernel, and the SHA-512 of the initial image, which the Pi's firmware loads beside it. It refuses an
image that doesn't match, and no build of it waives that: one changed byte is enough, as tried on the
board.

| Address | Holds |
| --- | --- |
| `0`-`0x80000` | Trusted Firmware-A |
| `0x80000` up | the loader, with the kernel's ELF inside; free once the kernel runs |
| `0x2000000` | the kernel, 2.5 MB |
| `0x4000000` | the boot information, 64 KiB, then the device tree, then a page for the disk's key, which the loader leaves empty |
| `0x5000000` | the root server, 0.8 MB |
| `0x8000000` | the initial image, 7 MB, whose programs have [no debug information](building.md#aspis); `config.txt` says so (`initramfs`), and the loader takes the place from the device tree |
| `0x30000000` | [the panic region](#when-aspis-hangs-or-panics), 8 MiB and 16 KiB, which nothing clears |

- **It shares the UEFI stub's `elf.rs`, `root.rs` and `handoff.rs`,** where they are. So the line about the
  root server begins with "aspis stub".
- **It asks for no passphrase:** [the unlock service](#the-passphrase) does, once ASPIS runs. If the EEPROM has one, the
  loader hands that on, and clears its own copy.
- **When it can't go on,** it says why, turns the watchdog off, and waits for Enter. Then it resets the board.
- **Its device tree, memory map and page tables are tested on the Mac,** the first two with the crates
  the kernel reads them with (`tests/handover.rs`).
- **The memory map leaves no gap below the device registers:** the kernel gives any address the map
  leaves out to user space as a device's, and the Pi's tree shows the VideoCore's RAM only by leaving
  it out.
- **The kernel's first line comes 1.3 s after the loader's last.** It zeroes all free RAM before it says
  anything, at about 3 GB/s; with 1 GB (`total_mem=1024` in `config.txt`) it takes 0.3 s.
- **It turns the MMU and the caches on before it reads the image,** with tables of its own that map RAM
  and the devices it uses; it hashes 200 MB a second. Until then unaligned accesses and atomics
  fault. `handoff.rs` turns them off again. An exception at EL2 is printed.
- **It has the Pi's firmware turn the USB-C port's controller on,** and names the controller in the device tree only
  if the answer says that it has power ([why](#the-usb-c-ports-controller)). If no answer comes within a second it
  doesn't enter the kernel, in a production build too: a late answer would be written over memory that the kernel
  has given to somebody else.
- **It has the firmware make a picture as large as the screen's,** and tells the kernel where its memory is
  (`mailbox.rs`). The kernel's console draws its own messages there, never a server's, so the screen stands still once
  the root server runs. `bootfb` then has it for whoever wants to draw. On 2026-12-29: 1920 x 1080 at `0x3e3cf000`, in
  the VideoCore's memory. Its colors are
  right, by eye. *Not tried: no screen, a screen plugged in later.*
- **The kernel's arguments are fixed when it is built,** from `ASPIS_COMMAND_LINE`, and none without it. So the
  signature of `boot.img` covers them. It prints them if there are any.

### When ASPIS hangs or panics

**The board resets itself, and the next boot says what happened** (ADR 0082, rules 7 and 8). Tried on 2026-12-29:

| What | Reset after |
| --- | --- |
| The kernel panics, or a core or the watchdog's driver hangs | 15 s |
| The root server's boot thread hangs, or a critical server can't be ended | 120 s |

- **The watchdog's hardware counts 16 s at the most,** so its driver feeds it every 4 s until the root server has been
  silent for two minutes (`crates/driver/src/pm_wdt.rs`). The loader starts it as it enters the kernel.
- **The panic region is RAM that a reset leaves alone.** It has the kernel's last report and a count of the boots that
  went wrong. All RAM from 480 MiB to 2 GiB kept its content over a reset and another load by USB; what is below 480 MiB
  the firmware uses in part.
- **After three boots in a row that went wrong the watchdog stays off,** so that a person can look. `reboot` sets the
  count to 0, and so does five minutes of a boot that is complete.
- **A loader that hangs is reset too,** by the firmware's watchdog, 15 s after its start. Only one that says why it can't
  go on, or that crashed, waits for Enter at the PiUART.

### The passphrase

ASPIS's store is always encrypted, and a person types its passphrase at each start (ADR 0097). **On the Pi a program of
ASPIS's asks, once it runs:** the unlock service, `programs/unlock` (ADR 0110, ours). Under UEFI the boot stub asks, before
the kernel. Both do it with the same library, `aspis-unlock`.

    the person <-> the Mac's serial port <-> usb-console (the driver, with the focus) <-> unlock -> a page -> storage

1. **It asks at [the console](#the-console),** about 5 s after the kernel's first line. All but storage goes on meanwhile.
2. **It works out the key** with Argon2id over 256 MiB, which makes a guess expensive: 7 s for a try in the first
   minute, and more once [the clocks have dropped](#its-clocks-drop-after-a-minute).
3. **It puts the key into a page** that the loader left empty and only storage gets too, gives its memory back, and
   reports. Storage waits for that report, and is the last program of the boot.

- **The passphrase is stored nowhere.** The key stays in the page while ASPIS runs, for storage's next run, and an orderly
  `reboot` or `poweroff` clears it.
- **The board may keep the passphrase itself,** and then starts alone: a line `ASPIS_PASSPHRASE=` in the EEPROM's settings
  ([how](rig.md#a-passphrase-in-the-eeprom)). The firmware leaves a copy of the settings in memory (`nvram@0` in its device
  tree), the loader hands the line on behind the key's place in the page, and `unlock` tries it before it asks anybody. The
  disk is open 10 s after the kernel's first line. A new disk is set up by a person alone.
- **That protects a card that is taken alone,** as whoever has the board can read its EEPROM. It stands in for a key in OTP
  behind an enforced signed boot, which would come the same way.
- **Whoever comes to the port gets a fresh question:** what somebody else began to type is gone.
- **`unlock` has no privileges:** it may read the disk, talk at the console and draw random numbers.
- **Without a card** it isn't started, and neither is storage. *Tried in a model alone.*

## How far ASPIS gets on a Pi 400

**A Pi 4 Model B does the same,** as tried on 2026-12-30 on a Rev 1.5 with 2 GB: from the same card, with the same images, up to an open
store, a picture, and a reset by the watchdog after a panic.

Four cores, and the root server, which goes on past what the board lacks. Seconds after the kernel's
first line:

| At | What |
| --- | --- |
| 0.1 | "4 of 4 cores online" |
| 0.2 | the root server starts |
| 0.4-0.9 | `entropy-service`, `memory-server` and `device-manager` run; "3 devices, and no PCIe host bridge" |
| 1.2 | `watchdog` runs, and is armed, and `rng200`, the driver of the Pi's random number generator |
| 1.7 | `emmc2`, the SD card's, and `usb-console` run |
| 2.1 | **the entropy gate opens** |
| 2.3 | **`unlock` runs,** and asks for the passphrase if the EEPROM has none |
| 2.9-3.5 | `bootfb`, `names` and `time` run |
| 9.8 | the disk is open, by the EEPROM's passphrase |
| 11.4 | **storage has mounted its volume,** which it formats first if it is new; "boot complete: 9 entries" |

[`tools/boot.sh`](../tools/boot.sh) shows the last boot so, on one screen.

**The Pi's table of programs leaves out what a Pi can't start** (`NOT_ON_A_RASPBERRY_PI_4` in
`tools/boot-manifest/src/entries/mod.rs`): the drivers of PCIe and of QEMU's devices, and all that needs a network. The
root server doesn't know that a device will never come, so whoever waits for its driver waits as long as that one may
take, 20 or 30 s.

**The gate** opens once `entropy-service` has 384 bits of randomness from a source it trusts (ADR
0076). A Cortex-A72 has no instruction for it, so on a Pi the one source is `rng200`. Storage, names,
time and networking all wait for the gate.

**Afterwards the production build needs a replug:** it takes no commands, and its watchdog finds nothing wrong. [The test build](#the-test-build) takes `reboot`.

### The test build

ASPIS's test builds have a boot monitor in the root server (ADR 0073, rule 11), which takes commands from the serial
line and from [the USB console](#the-usb-console). A production build has none, so that nobody with a cable can stop its programs. This one is for all work on the
board that doesn't have to be on the production build:

```bash
tools/aspis.sh test
tools/run.sh build/aspis-test 'ready unlock' 80
tools/usb.py console 'Passphrase: ' 'bench otter violin candle' 'storage starts'
```

| Typed, with Enter | What it does |
| --- | --- |
| `help` | lists all commands (`crates/boot/src/command.rs`) |
| `entries` | shows each program's state |
| `restart <entry>` | ends a program and starts it again |
| `reboot` | shuts down in order, and resets the board |
| `reboot usb` | the same, and the board [waits on USB](rig.md#loading) then, whatever card it has |

- **`reboot` closes the store:** storage finishes its volume, the memory with keys is cleared, and the next boot
  mounts the same generation, with nothing to replay. From the command to the next "boot complete" is 21 s from the card.
- **`poweroff` leaves the board to a replug,** and so does a kernel that panics or hangs.
- **It has the Pi's own table of programs,** with `emmc2`, `usb-console` and `unlock`. Its storage also gives the store a
  test's authority; the production build mounts that store as before.
- **It needs two kernel arguments,** which ASPIS's build gives the loader: without `test.boot` the kernel runs its
  own tests and no root server; without `test.on-panic=halt` a panic ends in a call for QEMU, which isn't there.
- **`panic` and `hang boot`** try [what comes after](#when-aspis-hangs-or-panics).
- **The monitor looks for keys every 50 ms,** and drops a line that came faster than the serial port holds. *Not
  tried:* a line of more than 16 characters sent at once from a script.

### The USB console

The cable that powers the board is two serial ports of the Mac in the test build, and one in a production build
([how to use them](rig.md#the-usb-console)). One driver, `usb-console`, has both.

#### The log, in the test build alone

    kernel's log ring -> usb-console (a driver, a program without privileges) -> DWC2 -> the Mac's serial port
    the monitor, in the root server <- a page with whole lines <- usb-console <- what is typed

- **It shows the boot from the kernel's first line,** however late the port is opened, since the kernel keeps its log in
  memory (256 KiB) and the driver begins with the oldest line. Closed and opened again, the port goes on where it was;
  if lines were overwritten meanwhile, it says so. Its text is the PL011's, line for line.
- **It can't show a panic, a hang, or the end of a shutdown,** from the stop of the storage server on, nor what comes
  before the kernel: the PL011 has those.
- **A line is shown as it is typed, and goes on whole at Enter.** Backspace and Control-U change it, and the log makes
  room for it (`crates/driver/src/typing.rs`). On the PL011 nothing is shown.
- **The way to the monitor is a page of memory,** which the root server makes and `usb-console` writes: a count, and the
  last 32 lines (`crates/boot/src/typed.rs`). Neither waits for the other.
- **Only a test build has it.** The log can show how memory is laid out, and the monitor can stop any program. The boot manifest's resources `log_read` and `monitor_input` give a
  program the first two, and rules 41 and 42 of its checks (`crates/boot/src/check.rs`) refuse them in a production
  build.
- **Nothing waits for it.** If it ends, the node goes on. `restart usb-console` has it back on the bus in 0.9 s.
- **It waits for the controller's interrupt, for 20 ms at most,** and then looks at the log too. At its share, 2% of
  core 1, it sends some 10 kB/s.
- **It logs only that the port was opened or closed:** a line for each packet would make another packet.
- **What the computer sends isn't trusted.** The logic, `crates/driver/src/usb_serial.rs`, is tested against a model of the
  controller, and has a [fuzz target](building.md#fuzzing-one-target).

#### The console

Programs talk to a person there, one at a time (`aspis.console`, ADR 0110; `crates/driver/src/console.rs`). `unlock` is the
only one so far.

- **One program has the focus:** it alone gets what is typed. Control-] takes the focus back from any of them, and then a
  digit chooses one. No program sees that key, so a program that only looks like another can always be left.
- **The console says who a program is,** by what the boot manifest says of it.
- **What is typed is shown by the program or not at all,** and cleared at each place that it goes through.

*Not tried: the cable pulled while the port is open, a Mac that sleeps, another computer.*

## An upgrade that works is kept

The card has [two systems](rig.md#the-sd-card), and a new one is started once. The program `update` (ADR 0111, ours, proposed)
makes it the normal one if it works:

    firmware -> our loader -> boot information: partition 3, for one time -> update
    the root server: "the node works" -> update -> one sector of the card, autoboot.txt

- **"The node works"** is the root server's judgment (`crates/boot/src/works.rs`): the start is complete, no server has ended
  since, each critical one has answered, and 30 s have passed. One end in that time, `restart` too, means another trial.
- **`update` writes that sector alone,** and only if all of it is as expected. It opens the card only then, and nothing waits
  for it. Its log says "on trial", then "kept", or why not.
- **The card's driver has two clients, each with its own part of the card** (`crates/driver/src/blk.rs`): storage writes the
  store's partition alone, and `update` only what is between the partition table and the store. An `open` or a failure of
  one never costs the other a write without a word.
- **Our loader waits for nobody during a trial:** if it can't go on, it resets the board, and the old system starts.

## Storage

- **All that runs is in RAM.** The initial image has every program, and comes with the boot files. The disk
  is for what a node keeps: objects, which programs map into memory, and whose pages the storage server
  reads when they are touched. A change is durable once its program commits it (ADR 0077).
- **A volume is always encrypted,** under a passphrase that a person types at each start
  ([how](#the-passphrase)). It is a partition of 16 GiB at the most (`crates/storage/src/volume.rs`).
  Storage formats an empty one, in 3 s. A card gets one from [`tools/card.py`](rig.md#the-sd-card), or from
  [`bench`](rig.md#bench) if the Pi isn't to start from it.
- **The Pi has an initial image of its own,** `cargo xtask build --rpi4`: ASPIS's, but that storage uses
  `emmc2`. A manifest's entry names the one driver whose disk it uses, and ASPIS's own names `virtio-blk`.
- **The loader asks the slot for a card,** and puts the controller into the device tree only if one answers.
  The disk's driver is critical: one that found no card would have the node start again and again.
- **Another card in the slot isn't written.** The driver ends if the card's identity changes, and storage
  uses no disk with another serial number than it had at first.
- **A card that is gone when storage wants it ends the boot:** the driver starts four times, says each time
  that there is no card, and is critical. The node then restarts, until its count of boots that went wrong
  says stop. *Not tried since the loader gives it that count.*
- **A card that is out while nobody uses it isn't noticed.**

*Not tried on the board: a card that is taken out during a write.*

## A driver for the Pi

There are four: `rng200`, `emmc2`, [`usb-console`](#the-usb-console), and [`watchdog`](#when-aspis-hangs-or-panics), which is ASPIS's with the Pi's hardware
added. What makes a driver, by the
first one's example; all of it is in the initial image but the first:

| Part | Where | What it says |
| --- | --- | --- |
| The device | `boot/rpi4/src/tree.rs`, our loader's device tree | its name, registers and interrupt, as a child of `/` |
| The match | `crates/devices/src/tree.rs` | which driver a `compatible` string gets, and with which registers: whole pages |
| The logic | `crates/driver/src/rng200.rs` | the registers, tested on the Mac against a model of the device |
| The program | `programs/rng200/` | what ties the logic to the process and to the server it works for |
| The entry | `tools/boot-manifest/src/entries/` | its share of the processor, and all that it may reach |
| The image | `xtask/src/programs.rs` | that it is built and put in |

- **A driver is a program without privileges.** The device manager asks for it, and the root server
  starts it with its registers and the servers that its entry names, and nothing else.
- **A device that uses DMA could reach all memory:** a Pi 4 probably has no IOMMU to stop it (ADR 0007,
  Consequences). None of ours uses any: the processor copies. But whoever has such a device's registers could turn it
  on, so each driver is trusted with that.
- **The card's logic is a crate of its own,** `crates/sdcard`, which the loader uses too.
  `crates/driver/src/sd.rs` makes the card a disk, and `blk.rs` and `block.rs` there are what every disk's
  driver shares: who has the disk, which writes are in doubt, and the server.
- **The generator has no public description.** Raspberry Pi's manual has its interrupt alone.
  `crates/driver/src/rng200.rs` says what is known and from whom; the nearest to the maker's word is the
  part for this chip in
  [Raspberry Pi's Linux](https://github.com/raspberrypi/linux/blob/rpi-6.18.y/drivers/char/hw_random/iproc-rng200.c).
  It is GPL: read it for facts, and copy nothing into ASPIS.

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
| Random number generator (RNG200) | `0xfe104000`, `0x28` | alone in its page; VideoCore interrupt 61, unused; 90 kB/s |
| Watchdog (power management) | `0xfe100000`, `0x114` | its page also has the resets and power domains; 16 s at the most |
| SD card controller (EMMC2) | `0xfe340000`, `0x100` | alone in its page; SPI 126, level high, shared with the Wi-Fi's controller; [more](#the-sd-cards-controller) |
| USB-C port's controller (DWC2) | `0xfe980000`, `0x10000` | SPI 73, level high; [more](#the-usb-c-ports-controller) |
| Timer | | PPIs 13, 14, 11, 10, level low; 54 MHz |
| RAM | `0`-`0x3b300000`, `0x40000000`-`0xfc000000` | as the firmware fills in the tree's `memory` node, which is empty in the file; the VideoCore has the 77 MiB between |

The board's name, `raspberrypi,400`, isn't in the kernel's table of timings, which has only the Pi
4 B; an unlisted board gets the same unmeasured values.

### The SD card's controller

An SD Host Controller 3.0, as the SD Association specifies it (Part A2). Read with
[`bench`](rig.md#bench)'s `sd.c` on 2026-12-28, with a card of 128 GB.

- **"Card inserted" is always set,** with an empty slot too: the controller says that its slot is for a
  soldered chip (Capabilities, bits 31-30), and Raspberry Pi's device tree has `broken-cd`. A card is
  there if it answers. With none, `ACMD41` gets no answer, at once.
- **Its clock is 100 MHz,** as it says itself. The bootloader's log says 200, and the time that long reads
  take rules that out.
- **It takes 32-bit accesses alone, and may lose one of two quick writes to a register,** by Raspberry
  Pi's Linux (`sdhci-iproc.c`). `sd.c` waits four card clocks after each write. Linux also keeps the card's
  clock at 200 kHz or more: a slower one can hang the controller when there is no card. *Not tried.*
- **Its interrupt arrives** as 158 (SPI 126). Trusted Firmware-A leaves the distributor off for all but its
  own interrupts, and nothing is even pending until the kernel turns it on.
- **The card stays at 3.3 V,** so 50 MHz is the most. The switches of its power and of 1.8 V are on the
  VideoCore's GPIO expander, which only its firmware reaches.
- **The answer to the command that ends a transfer of several sectors** (Auto CMD12) is in the last response word, `0x1c`: `0xc00` after a
  write and `0xb00` after a read, the card's place at that moment. It is there at the first look after "transfer complete", 300
  times of 300 on 2026-12-31. A card may say an error there and nowhere else.
- **The kernel offers no DMA here:** it knows a device by its place on PCIe (ADR 0075, rule 3). So the
  processor copies, 32 bits at a time:

| At a card clock of 50 MHz | 256 KiB at once | 4 KiB at once | Of it copying |
| --- | --- | --- | --- |
| Reads, in the first minute | 23.9 MB/s | 12 MB/s | 134 us for 4 KiB |
| Reads, [after it](#its-clocks-drop-after-a-minute) | 11.7 MB/s | 7.9 MB/s | 322 us |
| Writes, after it | 17 MB/s | 1.5 MB/s | not measured |

- **A small write is slow:** 2.8 ms for 4 KiB, 6.4 ms at worst, until the card says that it has finished
  (`CMD13`). That is this card's doing, not the copying's.

### The USB-C port's controller

Synopsys's DWC2, version 2.80a, which has no public manual. What is known of its registers is from
[TinyUSB](https://github.com/hathach/tinyusb/tree/master/src/portable/synopsys/dwc2) (MIT). Run as a USB device with
[`bench`](rig.md#bench)'s `usb.c` on 2026-12-29.

- **It has no power when our program starts,** though the board was just loaded through it. The Pi's firmware turns it
  on when asked through its mailbox (property `0x00028001`, device 3), in 25 ms.
- **It works without DMA:** the processor copies each word to and from its FIFOs. DMA is off after its reset, and is
  bit 5 of `GAHBCFG` (`0x008`).
- **Whoever has its registers can turn DMA on,** and the board has nothing that would confine it. The first page
  (`0x0000`-`0x0fff`) has that bit and the addresses; the FIFOs are in the pages after it, one for each endpoint.
- **Its interrupt arrives** as 105 (SPI 73).
- **Full speed, 12 Mbit/s, is enough for a serial port,** by polling too: a key's echo takes 1 ms. *Not tried:* high
  speed.

### Its clocks drop after a minute

The firmware runs the chip at full speed for 60 s from the start (`initial_turbo`), then at its least until
somebody asks it for more, which Linux does and ASPIS doesn't. On a Pi 400 that is 1800 to 600 MHz for the
cores and 500 to 200 for the rest of the chip, by
[Raspberry Pi's documentation](https://www.raspberrypi.com/documentation/computers/config_txt.html#overclocking-options).
Seen on 2026-12-28: one program in one boot reads the card's registers 2.4 times slower at 64 s than at
29 s. So measure after the first minute, or say when.
