# Roadmap

Planned, not built. Facts marked *untested* come from documentation or source only.

## Boot chain

    boot ROM -> EEPROM bootloader -> boot.img { start4.elf -> bl31.bin (EL3)
      -> loader (EL2) -> ASPIS kernel (EL1) + initfs.img }

- **`bl31.bin`** is Trusted Firmware-A, unmodified. ASPIS starts cores and resets only through
  PSCI (its ADR 0052), which the Pi's default armstub doesn't offer.
- **The loader** is ours, `boot/rpi4` in ASPIS's tree ([as built](docs/aspis.md#our-loader)). Of what
  the UEFI stub does it leaves out the kernel's symbols and a seed, each of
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
8. **The USB-C port as a console:** the log and the monitor's commands in test builds, with `log_read` and `monitor_input`,
   and in every build the console for programs (ADR 0106). The driver needs a USB number of ASPIS's own: `1209:0001` is
   for private tests. pid.codes gives numbers to open-source projects. *Its terms are to be looked up.*
9. **The unlock service** (ADR 0106), which would do under UEFI too, once ASPIS reads a keyboard there.
10. **The watchdog and the panic region** on the Pi, which ADR 0082 plans.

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

1. **[ASPIS updates itself](#aspis-updates-itself),** in the order given there. Then a
   [minimum version and a recovery system](#two-systems-on-a-card) for real.
2. **A faster start still.** Of the 20 s the largest part is `unlock`'s, 7 s: how much of that is Argon2id, and how much
   the 288 MiB that it is lent, is to be measured first. Then the kernel's clearing of all RAM, 1.3 s.
3. **A start on a charger,** with no computer at the cable, and the production build from the card.
4. **A card that is taken out during a write,** on the board: what storage finds at the next start. It wants
   something that keeps ASPIS writing first, which nothing in the Pi's image does.
5. **Later:** keyboard (behind PCIe and USB), network, USB storage from the Zero, a TPM. And a service that asks the firmware for
   speed when there is work ([why](docs/aspis.md#its-clocks-drop-after-a-minute)); ASPIS has power
   management open as D164. Until then the Pi runs slowly, which spares the Mac's battery.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

## Two systems on a card

[As built](docs/rig.md#the-sd-card), the Pi's bootloader chooses, and each system is a whole `boot.img`: firmware, Trusted
Firmware-A, loader, kernel and programs, under one signature. What isn't built:

- **[ASPIS updates itself](#aspis-updates-itself),** and keeps the system that it runs once that works.
- **A minimum version, against a rollback:** an attack by an older system that we signed and that has a known hole.
  Each system has a number, and our loader refuses to go on if its own is below the least that the board takes. That
  number goes up only after an upgrade is kept, or the old system couldn't come back.
  - *In the EEPROM's settings,* where the loader reads the passphrase already. It can be undone: whoever has the board can
    flash older settings, which on a locked board are signed too, but by us, and still good.
  - *In OTP,* which only goes up: the chip has eight words of 32 bits for the customer, and each bit is one step. The
    loader reads them through the firmware's mailbox. Raspberry Pi has the same for its own bootloader (`program_arb`,
    eight steps). **Not on this board.** The loader would take the higher of the two numbers.
  - It has to be in the first system that is released: an older one without the check would still start.
- **A recovery system for real.** The bootloader starts partition 1 already when neither system can start. To come:
  ASPIS asks for it after its third start in a row that went wrong, where it now only stops restarting, and a person can
  ask for it. It should take a new system over the USB-C cable from the card's own `bench`, at some 1 MB/s, so that the
  production build needs neither `rpiboot` nor a hand at the card. A released one must not erase or show anything of
  the store.

## ASPIS updates itself

Agreed with the human on 2026-12-30. An update program writes a new system into the idle place while the node runs, has it
started once, and makes it the normal one when it works. It goes into ASPIS as a proposed ADR (the next is 0107) that
answers part of its open decision D146, for the Pi's table alone.

**1. The card's driver splits the card** (done, on the branch `self-update`), so that storage and the update program both use it, each its own part.

- **As it is:** `Disk` in `crates/driver/src/blk.rs` has one owner, one buffer, and two flags for writes that a failed disk
  may have lost (`dirty`, `doubt`). `open` resets the disk and puts the last owner out. So a second client would end
  storage's session, with its writes in doubt. And storage, which only wants its partition, may write the whole card.
- **To be:** as many clients as the driver is made for, two on the Pi, each with its owner, buffer, flags and area. The
  role of a grant says which one, as the console's does. `virtio-blk` stays with one client and the whole disk.
- **The areas:** the driver finds the store's partition with `aspis-gpt`, the strict reader that storage and `unlock` use.
  Storage writes that partition alone, and reads the partition table too. The update program reads and writes what is
  between the table and the store. Nobody writes the table.
- **`aspis.block` needs no change:** a write elsewhere is `out_of_range`.
- **To take care of:** only the first `open` may reset the disk, or the second client's costs storage its writes. A reset
  after a failure puts every client's writes since its last flush in doubt, not only those of the one who asked. A flush
  is the whole card's, but clears only its caller's flag, which is the safe side. The tests are `crates/driver/tests/blk.rs`,
  and QEMU's rows for storage have to pass unchanged.

**2. The update program keeps a system that works.**

- **"Works" is a rule of its own,** and not ADR 0082's "settled", which takes 500 s on the Pi (five times the longest
  `liveness_ms`, `bootfb`'s 100 s) and answers another question. The start is complete, nothing has ended since, each
  critical entry that is asked whether it answers has done so, and 30 s have passed: each is asked every 25 s at the least.
- **Then it writes the choice,** one sector (`autoboot.txt`; `tools/card.py` and `bench/sd.c` have its place and its text), if
  that is exactly as expected. It says in the log "on trial", and then "kept".
- **Only a system on trial is kept,** and only a or b: after a failed trial the bootloader starts recovery with the trial's
  flag still set (partition 1, `tryboot` 1).
- **To decide: how it learns which system it is.** Our loader can read it in the firmware's device tree
  (`/chosen/bootloader`: `partition`, `tryboot`). A new optional record of the boot information (ADR 0041), which the root
  server hands on to this one entry, seems right.
- **A system on trial must not change the store's format,** or the old one can't read it if the trial fails. There is one
  format so far. The rule belongs in the ADR.

**3. It takes a new system over the USB-C cable,** so that `tools/install.sh` needs neither `bench` nor `rpiboot`.

- **It needs no trust in what it gets:** the bootloader checks the signature before it starts anything, and the normal
  system is never written. It writes a partition's sectors as `tools/card.py` makes them, so it has no FAT code.
- **The one-time start** can be the partition's number in the reset status, by `aspis.watchdog`'s `start_from`, as our loader
  sets that back at each start. A wrong signature is walked past. *Untested:* a hang before our loader runs, which only a
  power cut would end; the firmware's `tryboot` flag has no such hole, but nothing in ASPIS talks to the mailbox.
- **To measure first:** the cable's speed through `usb-console`, which now has 2% of a core and sends 10 kB/s. Full speed
  gives about 1 MB/s at the best, 17 s for a system.

**4. Later over the network,** where only the way in changes. That needs a driver for the Pi's Ethernet, and first a decision
on DMA.

**Not taken:** a flag in the reset status by which the next start's loader writes the choice. It is less work, but a power
cut before that start brings the old system back, and all of it would go once there is an update program.

## Decided against

- **A choice between two systems in our own loader:** it would have to read files and check signatures, in the part that
  all else trusts, and gains nothing: the Pi's RSA-2048 signature is over the loader itself, and ASPIS's UEFI boot leaves
  the choice to GRUB.
- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
