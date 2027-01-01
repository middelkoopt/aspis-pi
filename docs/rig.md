# The rig

A Pi 400 powered, loaded and listened to from one Mac. A Pi 4 Model B does in its place.

> Last verified: 2026-12-31

- **A powered USB-C hub** on the Mac charges it, and has the Pi 400 and the serial adapter on it. Loads take
  as long as without it. The Mac's own two ports do too, but then nothing charges it.
- **Power and boot files:** the Pi 400's USB-C port to the hub.
- **Serial:** an Adafruit PiUART on header pins 1-10, pin 1 to pin 1, **its switch off** (on, it
  joins the Mac's 5 V to the Pi's). Upside down, or one row of pins over, it gives silence both ways, though
  the Mac sees it and its light blinks at what is typed.
- **Watch:** [`tools/console.sh`](../tools/console.sh) (leave with Ctrl-b, d); logged to
  `build/pi400.log`. What is typed there reaches the Pi 400; from a script,
  `tmux send-keys -t pi400 r`.
- **After a restart of the Mac** the console is gone, and nothing is logged until `tools/console.sh` runs again.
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
tools/bench.sh
tools/load.sh build/bench      # then tools/to-usb.sh, or replug the Pi 400's USB-C cable without its SD card
```

Or in one step, with a deadline: `tools/run.sh build/bench 'bench 2:'` resets, loads, waits for the
text and prints what was said. It needs the console running.

**[`tools/to-usb.sh`](../tools/to-usb.sh) brings the board back to waiting on USB,** also with a card in that it starts
from. `tools/run.sh` and `tools/install.sh` begin with it. It types one of two things:

- **`reboot usb` at [ASPIS's test build](aspis.md#the-test-build),** which shuts down in order: 5 s until the board waits.
- **`u` at `bench`.** `r` there is a start as usual.

**Both leave the number 62 in the reset status** (`PM_RSTS`, `0xfe100020`), where the bootloader looks for the partition
to start from, and which a reset leaves alone. There is no such partition, but our EEPROM's settings answer it with a
start over USB (`[partition=62]`). In ASPIS the watchdog's driver has that register. Our loader and `bench` set it back
when they start, so it counts once.

**Two more things reset it:**

- **The watchdog.** [ASPIS's own](aspis.md#when-aspis-hangs-or-panics) resets the board when ASPIS hangs or panics. The
  firmware has one too: with `kernel_watchdog_timeout=15` in `config.txt` the board resets 15 s after the program
  starts, whatever it does by then, unless the program turns it off. For `bench`:
  `tools/bench.sh kernel_watchdog_timeout=15`.
- **A replug,** for all else, by hand: the hub can't cut the Pi 400's power. `uhubctl` says that its port is off,
  and the Pi 400 runs on.

**What the boot consists of:**

- **Everything goes in one `boot.img`,** a FAT16 image, with `boot_ramdisk=1` in a `config.txt`
  beside it. With loose files the transfer stops after `start4.elf` and `fixup4.dat`.
- **`rpiboot` insists on a first-stage file,** which this boot never sends: an empty
  `bootcode4.bin` does. The ones in the `recovery` folders of a clone of `usbboot` flash the EEPROM.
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

`bench`, in `aspis/tools/rpi4/bench`, is a program that runs in place of ASPIS, to learn a device before its driver is
written and to get the board ready; nothing that ships uses it. It prints the `psci` node, starts a second
core, then prints a line a second and blinks the power light (GPIO 42). On the console:

| Key | What it does |
| --- | --- |
| `r` | resets the board |
| `s` | looks at the SD card, which it only reads |
| `E` | erases the card's two ends, which leaves it blank |
| `P` | gives a blank card a partition table with ASPIS's store, 16 GiB; refuses one that isn't blank |
| `u` | resets the board, which then waits on USB |
| `W` | writes what came with it into the [card's boot area](#the-sd-card); refuses a card without one |
| `N` | makes the other system on the card the normal one |
| `t` | resets the board, which then starts the other system once |
| `1` to `9` | resets the board, which then starts from that partition, as the bootloader counts them |

**It is a serial port on [the USB-C cable](#the-usb-console) too,** which says and hears what the PiUART does.

- **It is there once `bench` runs,** 11 to 13 s after a reset.
- **Opening it shows the last 4 KiB** that were said before.
- **It waits while `bench` works on the SD card.**

*Not tried: the cable pulled while the port is open, a Mac that sleeps, another computer.*

### The SD card

**The Pi 400 starts from a card by itself,** and ASPIS then opens its store without anybody, as tried on 2026-12-30.
[`tools/card.py`](../tools/card.py) lays such a card out, with two systems, so that an upgrade can't leave the Pi without
one that starts:

| Partition | To the bootloader | Has |
| --- | --- | --- |
| 1, FAT32, 64 MiB | 1 | the recovery system, `bench` for now, and `autoboot.txt`, which says which system is the normal one |
| 2, 16 GiB | not counted | ASPIS's store, one for both systems |
| 3 and 4, FAT32, 224 MiB each | 2 and 3 | the systems a and b: `config.txt`, `boot.img` and `boot.sig` |

A new card is written on the Mac, and everything on it is lost:

```bash
diskutil list external physical             # the card, such as disk5
tools/card.py disk5 recovery=build/bench a=build/aspis-test normal=a    # prints the commands that write it, with sudo
```

ASPIS asks for a new passphrase at the next start, twice, at [its console](#the-usb-console). **From then on the card
stays in the Pi 400:**

```bash
tools/install.sh build/aspis-test           # into the idle place, and starts it once: 40 s to "boot complete"
tools/install.sh keep                       # makes the other one the normal one, by hand
```

**Without the PiUART,** ASPIS's own `tools/rpi4/install.py` does the same over the USB-C cable alone, in 68 s:

```bash
cd aspis
export PATH=/opt/homebrew/opt/rustup/bin:$PATH                   # brew's rustup isn't on the PATH
export SIGN_KEY=../.secrets/dev.pem USBBOOT=../build/usbboot     # for a board that asks for signatures
tools/rpi4/build.sh test
tools/rpi4/install.py build/rpi4/aspis-test
```

- **ASPIS keeps itself:** 30 s after "boot complete" [its update program](aspis.md#an-upgrade-that-works-is-kept) makes a
  system on trial the normal one, if it works.

- **Until it is kept, any other start is the old system again.** The one-time start is a flag of the Pi's firmware
  (`tryboot`), which is in no file, and which the bootloader clears before it starts anything.
- **`bench` does the writing,** and comes over USB with the new system in its `boot.img`. It writes into the boot area
  alone, reads everything back, and refuses a partition table that would move the store. Keeping is one write of one
  sector.

What starts when something is wrong, as tried on 2026-12-30:

| What | Then |
| --- | --- |
| The new system hangs in its one start | the firmware's watchdog resets the board after 15 s, and the old one starts |
| Our loader refuses the new system | it says why and resets the board, and the old one starts, 7 s later |
| The new system is restarted before it is kept | the old one starts |
| The new system's signature is wrong | recovery starts, and at the next reset the old one |
| The normal system's signature is wrong | the other one starts |
| Both are wrong | recovery starts, 10 s after the reset |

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

- **The production build starts from the card in 17 s,** and on a charger with no computer at the cable, as tried on
  2026-12-30. It takes no commands, so with that on the card only a replug without it gets the board back to USB: take the
  card out, plug the board into the hub, and put the card back after 10 s.
- **A card without a boot partition may stay in:** the bootloader says "No bootable partitions" and goes on.
- **`boot.img` is enough on its partition.** Raspberry Pi's documentation asks for a `start4.elf` beside it, and none is
  needed. `autoboot.txt` isn't signed: whoever has the card can choose an older system that we signed.
- **`EEPROM=` with [`tools/bootimg.sh`](../tools/bootimg.sh) makes a system that brings new settings for the EEPROM:** the
  board flashes them at its first start from the card. The card then has the settings too, with the passphrase in them,
  until the next system is installed.
- **Our two cards** are labeled, and both have the layout above. **One card starts a Pi 400 and a Pi 4 Model B:** the store goes with it, and a
  board without the passphrase in its EEPROM asks for it.
  The Pi reads both at 11.7 MB/s once [its clocks have dropped](aspis.md#its-clocks-drop-after-a-minute).

## The Zero 2 W

Not needed for any of this; kept for what the PiUART can't do: JTAG, a USB disk for the Pi 400, and
listening unattended. stage0 installed it, and [`tools/zero-setup.sh`](../tools/zero-setup.sh) made it a serial
listener with OpenOCD. Its UART passed a loopback test; nothing has been wired to it.

- **Log in:** `ssh -i ../stage0/var/ssh/id_ed25519 root@zero.local`, by Wi-Fi. If the name fails, it
  took itself for a duplicate and is `zero-2.local`: restart `avahi-daemon`.
- **Its PWR IN port** is its bare 5 V rail, with no fuse, diode or isolation
  ([schematic](https://datasheets.raspberrypi.com/rpizero2/raspberry-pi-zero-2-w-reduced-schematics.pdf)).
