# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**Our own program runs on the Pi 400 under Trusted Firmware-A,** starts a second core, and resets the
board when `r` is typed, so new builds load without touching a cable ([rig](docs/rig.md)). Nothing of
ASPIS has run on it yet; it builds on the Mac ([building](docs/building.md)).

## Open decisions
None. Nicole Roy, ASPIS's author, is a colleague of the human's, not involved in this so far. Two
things will be worth raising, by the human: the kernel accepting devices under `/soc`, and a boot route
without UEFI, which her ADR 0006 rules out today.

## Next session
1. Read [`docs/index.md`](docs/index.md) and the three docs it lists, then
   [`ROADMAP.md`](ROADMAP.md), in full.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the
   human's go-ahead.
3. ROADMAP step 1, the loader, first with ASPIS's kernel alone. Read the rest of its boot-information
   format (`crates/bootinfo` in `~/src/ASPIS`), then bring the human a short design before any code:
   the small device tree, the memory map, and where each piece goes in memory.

The bench: the PiUART in the Mac's port 1, the Pi 400 in port 2, running `hello`. The Zero is off.
