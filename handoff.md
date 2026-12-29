# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**The builds repeat:** the same sources give the same `boot.img`, byte for byte, from two folders on this Mac
([what that rests on](docs/building.md)). ASPIS's own build makes the loader now, and TF-A is a pinned release build.
Both the production and the test build boot so on the board, to "boot complete", with storage mounting cleanly after
`reboot`. ASPIS's part is `ab2ab613` on `rpi4-boot` in `aspis/`. Its check in ASPIS's CI (`tools/ci/reproducible.sh`) hasn't run
with the Pi's files yet.

**The review of the loader against ASPIS's bar is done.** Its last part is the fuzz target
[`sdcard-answers`](docs/building.md#fuzzing-one-target) (`2a3cede9`): an SD card that lies, 880,000 runs in 1.03 CPU-hours, no finding. It is ASPIS's 89th
target, so its nightly CI gets a twelfth shard, which hasn't run yet. Before it, `40686139` gives a card's start or
request one deadline for all its waits; the board boots with it, card and storage included.

**The loader says that firmware without UEFI started it** (`b28d9b20`), and the kernel prints so on the board. The value
is new in the boot information (1.5) and in ADR 0041, whose edit is Nicole Roy's to accept, with the loader's pull
request. If it is refused, the loader leaves that record out.

**`rpi4-boot` is ready to push** up to `2a3cede9`; the human's fork has it up to `627e25a0`. Only the last two commits
have a `Signed-off-by:` line; ASPIS's CI wants one on each.

**ASPIS's whole suite last ran on `60c7182d`:** all passed but three tests, which `02a7974f` mends. Since then only the
changed crates' tests ran, and on `2a3cede9` the fuzz gate's and `cargo xtask lint`.

**`bench` is a serial port on the USB-C cable** ([how](docs/rig.md#bench)), without DMA, tried on the board both ways and
through resets. ASPIS has no such driver yet.

Signed boot is on, and no OTP is written ([signed boot](docs/rig.md#signed-boot)).

## Open decisions
**The design of ASPIS's USB console, output first:** a design is to be written into the [roadmap](ROADMAP.md#steps) and
approved before any code. What turns on it: a program has to read the kernel's log, which the boot manifest can't
grant today, and that change is Nicole Roy's to accept.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Trust", "Upstream" and "Steps". In `aspis/`: `git status`, `CLAUDE.md` from "Check the
   host before heavy work" to "Changing `main`", and "Writing conventions"; and what the item chosen below names.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the human's go-ahead.
   They are learning ASPIS and the Pi's boot: say what each part is for.
3. **ASPIS's whole suite,** on the last commit of `rpi4-boot`, some night when the human says so: [`tools/suite.sh`](tools/suite.sh), just
   under two hours, without the Pi, and with no edits in `aspis/` meanwhile. It stops below 8 GB free. `aspis/target`
   and `aspis/build/fuzz/target-host` were deleted for it on 2026-12-29, which left 65 GB: it builds them again (51 GB
   as they were), so it takes longer.
4. **ASPIS's console on the USB-C cable,** step 1 of the [roadmap](ROADMAP.md#steps), once its design is approved. Read
   [`bench/usb.c`](bench/usb.c) for it.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. **The Pi 400 runs
`bench` with the card in,** so `tools/run.sh` resets it, without a replug. `build/aspis`, the production build, is
older than `b28d9b20`. **It refuses anything unsigned:** before another use of it, flash the plain bootloader
([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
