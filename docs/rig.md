# The rig

A Pi 400 powered, loaded and listened to from one Mac.

> Last verified: 2026-12-28

- **A powered USB-C hub** on the Mac charges it, and has the Pi 400 and the serial adapter on it. Loads take
  as long as without it. The Mac's own two ports do too, but then nothing charges it.
- **Power and boot files:** the Pi 400's USB-C port to the hub.
- **Serial:** an Adafruit PiUART on header pins 1-10, pin 1 to pin 1, **its switch off** (on, it
  joins the Mac's 5 V to the Pi's). Fitted upside down it gives silence.
- **Watch:** [`tools/console.sh`](../tools/console.sh) (leave with Ctrl-b, d); logged to
  `build/pi400.log`. What is typed there reaches the Pi 400; from a script,
  `tmux send-keys -t pi400 r`.
- **Which port:** any. The PiUART's name changes with it (`/dev/cu.usbserial-1140` on the hub), and
  `console.sh` takes the first there is. One that runs keeps its name: after a move,
  `tmux kill-session -t pi400` and start it again.
- **Which first:** the PiUART, so that the Pi 400's first line is heard. Nothing is harmed the other
  way round.
- **If the Mac doesn't see the PiUART,** suspect its cable or how it sits before anything else. Its
  light proves nothing, as the Pi 400 may be what lights it.

## Loading

The Pi 400's EEPROM has `BOOT_ORDER=0x31` (SD card, then `rpiboot`) and `BOOT_UART=1`, set by a
card that stage0 wrote:
`stage0 build eeprom --model pi4 --boot-order 0x31 --set BOOT_UART=1 --to zero`. No OTP is
changed. With nothing bootable on a card, it waits on USB as "BCM2711 Boot".

```bash
bench/build.sh
tools/load.sh build/bench      # then type r on the console, or replug the Pi 400's USB-C cable
```

Or in one step, with a deadline: `tools/run.sh build/bench 'bench 2:'` resets, loads, waits for the
text and prints what was said. It needs the console running.

**Three things bring the board back to waiting on USB:**

- **`r` typed at `bench`,** which calls Trusted Firmware-A's `SYSTEM_RESET`: about 10 s from the key to
  the new program.
- **The watchdog.** With `kernel_watchdog_timeout=15` in `config.txt` the firmware starts it, and the
  board resets 15 s after the program starts, whatever it does by then. ASPIS's boot folder has it, as
  its kernel listens for no key, but ASPIS's loader
  [turns it off](aspis.md#how-far-aspis-gets-on-a-pi-400) when it asks for a passphrase. For `bench`:
  `bench/build.sh kernel_watchdog_timeout=15`.
- **A replug,** for all else.

**What the boot consists of:**

- **Everything goes in one `boot.img`,** a FAT16 image, with `boot_ramdisk=1` in a `config.txt`
  beside it. With loose files the transfer stops after `start4.elf` and `fixup4.dat`.
- **`rpiboot` insists on a first-stage file,** which this boot never sends: an empty
  `bootcode4.bin` does. The ones in `usbboot`'s `recovery` folders flash the EEPROM.
- **From plugging in to our program is about 14 s:** 9 s for the bootloader to look at the SD card
  and give up on it, then USB, where a 16 MB `boot.img` takes 2 s.
- **The bootloader and `start4.elf` log to serial** (`BOOT_UART=1`, `uart_2ndstage=1`): what each
  tried, found and loaded. `Customer key hash 0000…` there says that no signing key is in OTP.
- **Trusted Firmware-A enters the program** at EL2, at `0x80000`, with the device tree's address in
  `x0`. `armstub=bl31.bin` and `enable_gic=1` in `config.txt` put it there; `0`-`0x80000` is its own.
- **It sets the serial port to 115200,** which the firmware leaves at 103448 by its own log.
- **It adds the `psci` node** to the device tree: PSCI 1.1, by `smc`. A core started with `CPU_ON`
  arrives at EL2 too, with the MMU off.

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

### The SD card

**It may stay in if nothing on it boots,** as ours, with ASPIS's store: the bootloader tries it first, says "No
bootable partitions", and goes on to USB in the same time as without one. A card that may boot goes in after
the program runs, and comes out before a reset.

## The Zero 2 W

Not needed for any of this; kept for what the PiUART can't do: JTAG, a USB disk for the Pi 400, and
listening unattended. stage0 installed it, and [`zero/setup.sh`](../zero/setup.sh) made it a serial
listener with OpenOCD. Its UART passed a loopback test; nothing has been wired to it.

- **Log in:** `ssh -i ../stage0/var/ssh/id_ed25519 root@zero.local`, by Wi-Fi. If the name fails, it
  took itself for a duplicate and is `zero-2.local`: restart `avahi-daemon`.
- **Its PWR IN port** is its bare 5 V rail, with no fuse, diode or isolation
  ([schematic](https://datasheets.raspberrypi.com/rpizero2/raspberry-pi-zero-2-w-reduced-schematics.pdf)).
