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
board tests and our working notes. To offer, by the human, one change to a pull request:

1. **The tests in QEMU take a newer QEMU's file name:** a commit on `rpi4-boot`, which stands by itself
   (`37576620`). Before it is offered, the whole set of boots runs on Homebrew's QEMU.
2. **The kernel reads addresses through a bus's `ranges`,** so that it takes the Pi's own `/soc`. ASPIS's
   plan for the Pi 4 (its chunk C63) meets the same tree under UEFI, so this changes no decision.
3. **The decision to allow a boot without UEFI** (its ADRs 0006 and 0041), for Nicole Roy to take. The
   human raises it once there is solid progress to show, such as drivers.
4. **The loader,** with the code it shares with the UEFI stub moved to a crate of its own.
5. **The drivers.** `rng200` is of use under UEFI too, once ASPIS finds devices under `/soc`: its device
   manager looks only at children of `/`. With it go edits to ADR 0075 (the list of drivers) and ADR
   0076 (what is still open for the Pi 4). `emmc2` was written from version 3 of the SD Association's
   specifications, read from mirrors: check it against the
   [current ones](https://www.sdcard.org/downloads/pls/), whose terms the human has to accept.
6. **Storage refuses another disk than its own:** a commit that stands by itself.
7. **One image for every machine:** storage has to take the disk of whichever driver the machine has. An
   entry's grants and waits name one manager, in `crates/boot/src/plan.rs` and `check.rs`, which the root
   server runs. Design it with Nicole Roy; it ends the Pi's image of its own (ADR 0037, rule 6).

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

## The USB console

ASPIS's log on the USB-C cable. Output alone; typing comes after it, with a design of its own. *Untested.*

    kernel's log ring -> usb-console (a driver, a program without privileges) -> DWC2 -> the Mac's serial port

- **In test builds alone.** The log can show how memory is laid out, and the driver holds registers that can turn DMA
  on, which nothing on this board confines ([why](docs/aspis.md#the-usb-c-ports-controller)). Production has neither the
  driver nor the right to read the log.
- **The loader gets the controller its power,** through the firmware's mailbox, and names it in the device tree only if
  the firmware says that it is on. So no program of ASPIS's needs the mailbox. A production build then says that it has
  no driver for the device, and goes on.
- **A new resource in the boot manifest, `log_read`:** the log ring's capability, to read and wait and not to write.
  The kernel has that right already; what is new is that an entry may have it, and a check that no production table
  does. ADR 0073 (rules 5 and 12) says today that the root server keeps it. A commit that stands by itself, for Nicole
  Roy to accept.
- **The driver starts with the oldest record in the ring,** so a port that is opened late shows the boot from the
  kernel's first line. Closed and opened again, it goes on where it was. If the ring has overtaken it, it says that
  lines were lost.
- **It waits for the controller's interrupt, for 20 ms at most,** and then looks at the log too: one thread, one wait.
  The interrupt hasn't been tried.
- **It logs only what changes,** such as the port opened. A line for each packet would make another packet.
- **What the computer sends is hostile input.** The logic is in `crates/driver`, without `unsafe`, tested on the Mac
  against a model of the controller, and gets a fuzz target. It is written anew in Rust, with `bench/usb.c` as the guide.
- **Nothing depends on it:** if it ends, the node goes on, and the PL011 has everything as before.

**What it can't show:** a panic, a hang, and whatever comes after the drivers stop in a shutdown. Those stay on the PL011.

**In this order,** a commit each: the loader's part; the device manager's match; `log_read`; the logic with its tests;
the program and its entry. Then the board: the USB port's text against the PL011's for a whole boot, the port closed and
opened, `restart usb-console`, and `reboot`. The fuzz target comes last.

**Still open:** a USB number of ASPIS's own. `1209:0001` is for private tests, so this can't go upstream with it;
pid.codes gives numbers to open-source projects, which is for Nicole Roy to ask for.

## Steps

1. **ASPIS's console on the USB-C cable,** as [`bench` has it](docs/rig.md#bench): first a driver that sends the
   kernel's log, then typing at the test build's monitor. It speaks only once ASPIS's drivers run. The bootloader,
   TF-A, the loader with its passphrase, and the kernel have the PL011 alone, so the PiUART stays for early
   failures.
2. **A card that is taken out during a write,** on the board: what storage finds at the next start. It wants
   something that keeps ASPIS writing first, which nothing in the Pi's image does.
3. **Later:** screen, network, USB storage from the Zero, a TPM. And a service that asks the firmware for
   speed when there is work ([why](docs/aspis.md#its-clocks-drop-after-a-minute)); ASPIS has power
   management open as D164. Until then the Pi runs slowly, which spares the Mac's battery.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

**The initial image is loaded as ASPIS builds it,** 73 MB, 65 of them debug information, so that what
is tested is what ASPIS makes. It costs about 8 s a load, and as much again to check the signature. Stripped programs would need a new image,
with new digests.

## Decided against

- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
