# Roadmap

Planned, not built. Facts marked *untested* come from documentation or source only.

## Boot chain

    boot ROM -> EEPROM bootloader -> boot.img { start4.elf -> bl31.bin (EL3)
      -> loader (EL2) -> ASPIS kernel (EL1) + initfs.img }

- **`bl31.bin`** is Trusted Firmware-A, unmodified. ASPIS starts cores and resets only through
  PSCI (its ADR 0052), which the Pi's default armstub doesn't offer.
- **The loader** is ours, `boot/rpi4` in ASPIS's tree ([as built](docs/aspis.md#our-loader)). Of what
  the UEFI stub does it leaves out the kernel's symbols, the panic region, a seed and a screen, each of
  which the kernel or the root server goes on without.
- **The device tree:** ASPIS refuses a UART or interrupt controller under `/soc`, where the Pi
  has both. The loader passes a small tree of its own until the kernel reads `ranges`.
- **One artifact:** everything ships in one signed `boot.img`, in development too
  ([as built](docs/rig.md#signed-boot)).

## Upstream

What is ASPIS's goes on branches of ASPIS, in `aspis/`, written to its rules from the start: host tests,
no panic on bad input, little `unsafe`, repeatable builds. This repo keeps the rig, the boot image, the
board tests and our working notes. We build what we think ASPIS should have; at the end the human offers it, for
Nicole Roy to pick from. So each part is a change that can be taken or left by itself:

1. **The tests in QEMU take a newer QEMU's file name:** a commit on `rpi4-boot`, which stands by itself
   (`37576620`). Before it is offered, the whole set of boots runs on Homebrew's QEMU.
2. **The kernel reads addresses through a bus's `ranges`,** so that it takes the Pi's own `/soc`. ASPIS's
   plan for the Pi 4 (its chunk C63) meets the same tree under UEFI, so this changes no decision.
3. **A boot without UEFI:** the edits of its ADRs 0006 and 0041, with the drivers to show for it.
4. **The loader,** with the code it shares with the UEFI stub moved to a crate of its own.
5. **The drivers.** `rng200` is of use under UEFI too, once ASPIS finds devices under `/soc`: its device
   manager looks only at children of `/`. With it go edits to ADR 0075 (the list of drivers) and ADR
   0076 (what is still open for the Pi 4). `emmc2` was written from version 3 of the SD Association's
   specifications, read from mirrors: check it against the
   [current ones](https://www.sdcard.org/downloads/pls/), whose terms the human has to accept.
6. **Storage refuses another disk than its own:** a commit that stands by itself.
7. **One image for every machine:** storage has to take the disk of whichever driver the machine has. An
   entry's grants and waits name one manager, in `crates/boot/src/plan.rs` and `check.rs`, which the root
   server runs. It ends the Pi's image of its own (ADR 0037, rule 6).
8. **The USB console,** in test builds. First `log_read` (`7c649b9e`), a commit that stands by itself, with its edits to
   ADRs 0042 and 0073. The driver needs a USB number of ASPIS's own: `1209:0001` is for private tests. pid.codes gives
   numbers to open-source projects, which is for Nicole Roy to ask for. *Its terms are to be looked up.*

The bring-up is worth doing whether or not the loader lands. If it doesn't, nobody has to maintain it.

## Trust

The aim is to match or beat signed UEFI boot of ASPIS.

- **Covered by one signature** over `boot.img`: Pi firmware, TF-A, loader, kernel, initial image,
  `config.txt` and the kernel arguments. The bootloader checks it against our key.
- **Kept from ASPIS:** the loader carries the initial image's SHA-512 and refuses any other
  (ADR 0040).
- **The check is on, and can be undone:** `SIGNED_BOOT=1` in the EEPROM. Whoever has the board can undo it too,
  with an SD card, so it proves the path and catches a wrong `boot.img`, no more.
- **What would make it hold is OTP,** which this board probably never gets, as it has other uses: the key's hash,
  for good, which also stops the ROM from flashing from a card. By Raspberry Pi's documentation a Pi 400 then
  needs a second permanent write, a GPIO that forces USB loading (`program_rpiboot_gpio`). That is for a board
  given up for it. *Untested.*
- **Limits:** the signature is RSA-2048; one key per board, for good; no rollback protection for
  `boot.img`; the Pi firmware is closed; TF-A's memory isn't protected from the kernel on this
  chip. A TPM on the SPI pins could add measured boot, which TF-A has code for.

## Rig

The rig as it is: [`docs/rig.md`](docs/rig.md). For the Zero, when it is needed:

- **Serial:** Pi 400 pin 8 to Zero pin 10, pin 10 to pin 8, ground pin 6 to pin 6. About 1 kOhm in
  series with each signal. No 5 V or 3.3 V wire.
- **One ground path:** the Zero runs on a battery and is reached by Wi-Fi.
- **USB to the Pi 400:** a data cable with its 5 V wire cut, as the Zero's ports share a rail.
- **JTAG, if needed** (`enable_jtag_gpio=1`, GPIO 22-27): the Zero as the probe (*untested*).

## Steps

1. **Commands on the USB console,** which [shows the log so far](docs/aspis.md#the-usb-console), in test builds. The driver
   collects a line, shows it as it is typed, takes backspace, and hands over whole lines at Enter: in a page that
   the root server makes and gives it by a new resource of the boot manifest, `monitor_input`. The monitor looks
   there each time it looks at the PL011. The manifest's checks refuse the resource in a production build, and to a
   second entry.
2. **A driver for the Pi's watchdog,** so that an ASPIS that hangs resets the board without a hand on the cable.
3. **A second serial port on the USB-C cable, as a console with a focus:** one program at a time gets what is typed,
   and a key that no program sees gives the focus back. The controller has seven endpoints besides the first; a
   port takes two.
4. **An unlock service,** which asks for the store's passphrase once ASPIS runs, in place of the loader (ADR 0097
   weighed it, and had no input for it). Storage waits until it has the key. What feeds it is a *source*, as
   ASPIS calls whatever hands something in to a service: the console first. The loader then starts neither the SD
   card nor the random number generator, which ASPIS starts again anyway, and needs no heap.
5. **A key in the EEPROM as another source,** so that the Pi starts without a person: a stand-in for a key in OTP
   behind an enforced signed boot, and no protection from whoever has the board. The disk's format has the place
   for a second lock. *Untested:* that the EEPROM's settings keep a line of ours, that the bootloader doesn't print
   it, and that the reserved memory the loader sees (`0x7d` bytes, the settings' size) is their copy (`blconfig`).
6. **A card that is taken out during a write,** on the board: what storage finds at the next start. It wants
   something that keeps ASPIS writing first, which nothing in the Pi's image does.
7. **Later:** screen, keyboard (behind PCIe and USB), network, USB storage from the Zero, a TPM. And a service that asks the firmware for
   speed when there is work ([why](docs/aspis.md#its-clocks-drop-after-a-minute)); ASPIS has power
   management open as D164. Until then the Pi runs slowly, which spares the Mac's battery.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

**The initial image is loaded as ASPIS builds it,** 73 MB, 65 of them debug information, so that what
is tested is what ASPIS makes. It costs about 8 s a load, and as much again to check the signature. Stripped programs would need a new image,
with new digests.

## Decided against

- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
