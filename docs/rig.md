# The rig

A Pi 400 powered, loaded and listened to from one Mac.

> Last verified: 2026-12-30

- **A powered USB-C hub** on the Mac charges it, and has the Pi 400 and the serial adapter on it. Loads take
  as long as without it. The Mac's own two ports do too, but then nothing charges it.
- **Power and boot files:** the Pi 400's USB-C port to the hub.
- **Serial:** an Adafruit PiUART on header pins 1-10, pin 1 to pin 1, **its switch off** (on, it
  joins the Mac's 5 V to the Pi's). Upside down, or one row of pins over, it gives silence both ways, though
  the Mac sees it and its light blinks at what is typed.
- **Watch:** [`tools/console.sh`](../tools/console.sh) (leave with Ctrl-b, d); logged to
  `build/pi400.log`. What is typed there reaches the Pi 400; from a script,
  `tmux send-keys -t pi400 r`.
- **Which port:** any. The PiUART's name changes with it (such as `/dev/cu.usbserial-1130`), and `console.sh`
  takes the first there is. One that runs keeps its name: after a move,
  `tmux kill-session -t pi400` and start it again.
- **Which first:** the PiUART, so that the Pi 400's first line is heard. Nothing is harmed the other
  way round.
- **If the Mac doesn't see the PiUART,** suspect its cable or how it sits before anything else. Its
  light proves nothing, as the Pi 400 may be what lights it.

### The USB console

The cable that powers the Pi 400 is one or two serial ports too, once a program there makes it one:

| It runs | Port on the Mac | What is typed there |
| --- | --- | --- |
| [`bench`](#bench) | `/dev/cu.usbmodemaspisbench1` | does what it does on the PiUART |
| ASPIS's test build: [the log](aspis.md#the-log-in-the-test-build-alone) | `/dev/cu.usbmodemaspis1` | is a command for ASPIS's monitor |
| ASPIS's test build: [the console](aspis.md#the-console) | `/dev/cu.usbmodemaspis3` | goes to the program there, such as the passphrase |
| ASPIS's production build: the console | `/dev/cu.usbmodemaspis1` | the same |

```bash
tio /dev/cu.usbmodemaspis1     # leave with Ctrl-t, q
tools/usb.py log '' help       # from a script: waits for a text, types a line, and so on
```

- **The PiUART stays for the rest:** the bootloader, Trusted Firmware-A, the loader, and a kernel that panics. `tools/run.sh` and `tools/boot.sh` read its log.
- **A program that empties the port's input as it opens it,** as Python's `tty.setraw` does unless told otherwise, loses
  some of what was said before.
- **Its USB number is one for private tests** (`1209:0001`, pid.codes), so nothing that ships may use it.

## Loading

The Pi 400's bootloader, in its EEPROM, looks at the SD card, then waits on USB as "BCM2711 Boot". It starts
only what [our key signed](#signed-boot), and logs to serial (`BOOT_UART=1`). No OTP is changed.

```bash
bench/build.sh
tools/load.sh build/bench      # then tools/to-usb.sh, or replug the Pi 400's USB-C cable without its SD card
```

Or in one step, with a deadline: `tools/run.sh build/bench 'bench 2:'` resets, loads, waits for the
text and prints what was said. It needs the console running.

**[`tools/to-usb.sh`](../tools/to-usb.sh) brings the board back to waiting on USB,** also with a card in that it starts
from, in 12 s. `tools/run.sh` and `tools/install.sh` begin with it. What it uses:

- **The number 62 in the reset status** (`PM_RSTS`, `0xfe100020`), where the bootloader looks for the partition to start
  from. There is none of that number, but our EEPROM's settings answer it with a start over USB (`[partition=62]`).
  A reset leaves the number alone.
- **`u` typed at `bench`** leaves it there and calls Trusted Firmware-A's `SYSTEM_RESET`. `r` is the same with 0, for a
  start as usual.
- **`u` typed at the loader of [ASPIS's test build](aspis.md#the-test-build)** does the same. It hears it for 0.25 s, at
  each start, so the script types it many times.
- **`reboot` and Enter at ASPIS's test build** shuts down in order, in 1.3 s, and gets it to the loader.

**Two more things reset it:**

- **The watchdog.** [ASPIS's own](aspis.md#when-aspis-hangs-or-panics) resets the board when ASPIS hangs or panics. The
  firmware has one too: with `kernel_watchdog_timeout=15` in `config.txt` the board resets 15 s after the program
  starts, whatever it does by then, unless the program turns it off. For `bench`:
  `bench/build.sh kernel_watchdog_timeout=15`.
- **A replug,** for all else, by hand: the hub can't cut the Pi 400's power. `uhubctl` says that its port is off,
  and the Pi 400 runs on.

**What the boot consists of:**

- **Everything goes in one `boot.img`,** a FAT16 image, with `boot_ramdisk=1` in a `config.txt`
  beside it. With loose files the transfer stops after `start4.elf` and `fixup4.dat`.
- **`rpiboot` insists on a first-stage file,** which this boot never sends: an empty
  `bootcode4.bin` does. The ones in `usbboot`'s `recovery` folders flash the EEPROM.
- **3 s after it has power the bootloader begins to load,** from the card or, if nothing on it boots, over USB, where
  a 16 MB `boot.img` takes 2 s.
- **The bootloader and `start4.elf` log to serial** (`BOOT_UART=1`, `uart_2ndstage=1`): what each
  tried, found and loaded. `Customer key hash 0000…` there says that no signing key is in OTP.
- **Trusted Firmware-A enters the program** at EL2, at `0x80000`, with the device tree's address in
  `x0`. `armstub=bl31.bin` and `enable_gic=1` in `config.txt` put it there; `0`-`0x80000` is its own.
- **It sets the serial port to 115200,** which the firmware leaves at 103448 by its own log.
- **It adds the `psci` node** to the device tree: PSCI 1.1, by `smc`. A core started with `CPU_ON`
  arrives at EL2 too, with the MMU off.

### Signed boot

With `SIGNED_BOOT=1` in the EEPROM's settings, the bootloader starts nothing but a `boot.img` whose signature,
`boot.sig` beside it, is by the key whose public half is in the EEPROM. **So the board refuses every other
system,** on an SD card too. `tools/bootimg.sh` signs all that it makes.

```bash
tools/eeprom.sh plain          # or signed
tools/load.sh build/eeprom     # then r at bench, or replug
```

The console says `BOOT-EEPROM: UPDATED`, and the board resets and waits on USB again.

- **What it refuses,** as tried on 2026-12-28 over USB: one changed byte, even where no file is; no signature;
  another key's signature, also with that key's public half in the folder. The console says `Bad signature
  boot.img` or `not found: boot.sig`, and [`tools/run.sh`](../tools/run.sh) repeats it.
- **After a refusal** the bootloader's USB port is stuck until a reset. `BOOT_ORDER=0xf31` with
  `MAX_RESTARTS=0` makes one, and the board waits on USB again about 9 s later.
- **The check takes** 0.08 s for each MiB. It covers the whole image, used or not, and is the bootloader's own code: a
  smaller image is all that makes it faster.
- **`config.txt` beside `boot.img` isn't signed.** With the check on, the bootloader doesn't ask for it over USB.
- **It protects against a wrong or damaged `boot.img`,** not against somebody who has the board: with a card
  they can flash another bootloader ([why](../ROADMAP.md#trust)).
- **If the key is lost or a flash fails,** an SD card flashes the board whatever its EEPROM holds, because the
  chip's ROM looks for `recovery.bin` there first. stage0 writes one with the plain settings, and wipes the card:
  `stage0 build eeprom --model pi4 --boot-order 0x31 --set BOOT_UART=1 --to zero`.


### A passphrase in the EEPROM

Our Pi 400 has one since 2026-12-30, so that [ASPIS opens its store by itself](aspis.md#the-passphrase):

```bash
PASSPHRASE='bench otter violin candle' tools/eeprom.sh signed    # without it, one that keeps none
tools/load.sh build/eeprom                                       # then reboot at ASPIS, or r at bench
```

- **The bootloader keeps the line and prints it nowhere,** also with `BOOT_UART=1`.
- **To see ASPIS ask a person,** flash the bootloader without it.

### Bench

[`bench/`](../bench) is a program that runs in place of ASPIS, to learn a device before its driver is
written and to get the board ready; nothing that ships uses it. It prints the `psci` node, starts a second
core, then prints a line a second and blinks the power light (GPIO 42). On the console:

| Key | What it does |
| --- | --- |
| `r` | resets the board |
| `s` | looks at the SD card, which it only reads |
| `E` | erases the card's two ends, which leaves it blank |
| `P` | gives a blank card a partition table with ASPIS's store, 16 GiB; refuses one that isn't blank |
| `u` | resets the board, which then waits on USB |
| `W` | writes the system that came with it into the [card's boot partition](#the-sd-card); refuses a card without one |

**It is a serial port on [the USB-C cable](#the-usb-console) too,** which says and hears what the PiUART does.

- **It is there once `bench` runs,** 11 to 13 s after a reset.
- **Opening it shows the last 4 KiB** that were said before.
- **It waits while `bench` works on the SD card.**

*Not tried: the cable pulled while the port is open, a Mac that sleeps, another computer.*

### The SD card

**The Pi 400 starts from a card by itself,** and ASPIS then opens its store without anybody, as tried on 2026-12-30.
`tools/card.py` lays such a card out as ASPIS does its own disks: a partition for the bootloader, with `config.txt`,
`boot.img` and `boot.sig`, and behind it the store. Everything on the card is lost.

```bash
diskutil list external physical             # the card, such as disk5
tools/card.py build/aspis-test disk5        # writes nothing to it, but prints the commands that do, with sudo
```

ASPIS asks for a new passphrase at the next start, twice, at [its console](#the-usb-console).

**From then on the card stays in the Pi 400:**

```bash
tools/install.sh build/aspis-test           # 30 s, and the board starts from it
```

It has the board wait on USB, and sends it `bench` with the new system in its `boot.img`. `bench` writes that into the
boot partition and reads it back, 17 MB in 2.6 s. The store stays.

| From the board's reset, with ASPIS's test build of 16 MiB | |
| --- | --- |
| The bootloader begins to load | 2.8 s |
| It has read `boot.img` | 3.7 s |
| It has checked the signature | 5.1 s |
| Our loader runs | 6.9 s |
| The kernel's first line | 8.5 s |
| `unlock` runs | 10.8 s |
| The disk is open | 18.2 s |
| "boot complete" | 19.8 s |

- **A changed `boot.img` is refused:** the bootloader tries it three times, in 8 s, says `Bad signature boot.img`, and
  waits on USB, where `tools/install.sh` puts it right.
- **The production build takes no commands,** so with that on the card only a replug without it gets the board back to USB.
- **A card without a boot partition may stay in:** the bootloader says "No bootable partitions" and goes on.
- **`boot.img` is enough on its partition.** Raspberry Pi's documentation asks for a `start4.elf` beside it, and none is
  needed.
- **`EEPROM=` with [`tools/bootimg.sh`](../tools/bootimg.sh) makes a system that brings new settings for the EEPROM:** the
  board flashes them at its first start from the card. The card then has the settings too, with the passphrase in them,
  until the next system is installed.
- **Our two cards** are labeled: card 1 has ASPIS's test build and its store, and card 4 has `bench`, alone in a small
  partition. The Pi reads both at 11.7 MB/s once [its clocks have dropped](aspis.md#its-clocks-drop-after-a-minute).

## The Zero 2 W

Not needed for any of this; kept for what the PiUART can't do: JTAG, a USB disk for the Pi 400, and
listening unattended. stage0 installed it, and [`zero/setup.sh`](../zero/setup.sh) made it a serial
listener with OpenOCD. Its UART passed a loopback test; nothing has been wired to it.

- **Log in:** `ssh -i ../stage0/var/ssh/id_ed25519 root@zero.local`, by Wi-Fi. If the name fails, it
  took itself for a duplicate and is `zero-2.local`: restart `avahi-daemon`.
- **Its PWR IN port** is its bare 5 V rail, with no fuse, diode or isolation
  ([schematic](https://datasheets.raspberrypi.com/rpizero2/raspberry-pi-zero-2-w-reduced-schematics.pdf)).
