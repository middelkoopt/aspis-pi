# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**Our own code runs on the bare Pi 400,** loaded over USB from the Mac in seconds, at EL2, printing
on the serial port ([rig](docs/rig.md)). Nothing of ASPIS or Trusted Firmware-A has run on it yet;
both build on the Mac ([building](docs/building.md)).

`hello` ran with the boot files of Raspberry Pi OS 2026-12-24. `tools/firmware.sh` now pins
Raspberry Pi's own release, whose two board files (`.dtb`) differ: not yet booted.

## Open decisions
None. Nicole Roy, ASPIS's author, is a colleague of the human's, not involved in this so far. Two
things will be worth raising, by the human: the kernel accepting devices under `/soc`, and a boot route
without UEFI, which her ADR 0006 rules out today.

## Next session
1. Read [`docs/index.md`](docs/index.md) and the three docs it lists, then
   [`ROADMAP.md`](ROADMAP.md), in full.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the
   human's go-ahead.
3. ROADMAP step 1: `hello` under `bl31.bin` (`armstub=bl31.bin`, `enable_gic=1`). Print the
   device tree's `psci` node, start a second core with `CPU_ON`, and restart with `SYSTEM_RESET`
   when a key is typed, so that new builds load without replugging. It also shows the bootloader's
   own log, which hasn't been seen yet.
4. ROADMAP step 2, the loader, first with the kernel alone.

The bench: the PiUART on the Pi 400, both on the Mac; the 128 GB card, only a bootloader card, can
stay in or come out. The Zero is off, with its own 32 GB card out or back in it.
