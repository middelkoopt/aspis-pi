# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**The loader is reviewed against ASPIS's bar, and three fixes are committed** on `rpi4-boot` in `aspis/`, which the
human's fork has up to `3d5e7ce0`; the rest is ready to push:

- a card that answered once and then falls silent stops the boot, where it counted as an empty slot;
- the loader's own memory is among the places that may not overlap;
- a crash of the loader's clears the heap, the key pages, the stack and the registers, and Enter starts the board
  again. Tried on the board with builds that crash on purpose.

With them, the changed crates' tests and `cargo xtask lint` pass, and the board boots with an empty slot, and with the
card and its passphrase until storage has mounted its volume.

**ASPIS's whole suite ran on `60c7182d`,** before the fixes: all passed but three tests, which `02a7974f` mends. It
hasn't run as a whole since.

Signed boot is on, and no OTP is written ([signed boot](docs/rig.md#signed-boot)).

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Trust", "Upstream" and "Steps". In `aspis/`: `git status`, `boot/rpi4/` in full, and
   `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`", and "Writing conventions".
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the human's go-ahead.
   They are learning ASPIS and the Pi's boot: say what each part is for.
3. What is left of the review ([step 1](ROADMAP.md#steps)), each to be designed with the human first:
   - **Repeatable builds** (ADR 0038): `loader.bin` has paths of this Mac in it, since `tools/aspis.sh` builds it
     without xtask's flags; `bl31.bin` is a debug build with its time in it, of whatever commit is checked out;
     `boot.img` has the files' dates.
   - **A fuzz target for the card's answers** (`crates/sdcard`), which ADR 0068, rule 1 asks for. The partition
     table and the store have theirs, and the device tree needs none.
   - **For the pull request of the loader:** the way it was started is 0 in the boot information, which ADR 0041
     doesn't know.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. The Pi 400 runs ASPIS
with the card in, so only a replug resets it. **It refuses anything unsigned:** before another use of it, flash the
plain bootloader ([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
