# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**The builds repeat:** the same sources give the same `boot.img`, byte for byte, from two folders on this Mac
([what that rests on](docs/building.md)). ASPIS's own build makes the loader now, and TF-A is a pinned release build.
Both the production and the test build boot so on the board, to "boot complete", with storage mounting cleanly after
`reboot`. ASPIS's part is `ab2ab613` on `rpi4-boot` in `aspis/`, which is ready to push; the human's fork has the branch up to
`627e25a0`. Its check in ASPIS's CI (`tools/ci/reproducible.sh`) hasn't run with the Pi's files yet.

**ASPIS's whole suite last ran on `60c7182d`:** all passed but three tests, which `02a7974f` mends. Since then only the
changed crates' tests ran.

Signed boot is on, and no OTP is written ([signed boot](docs/rig.md#signed-boot)).

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Trust", "Upstream" and "Steps". In `aspis/`: `git status`, `CLAUDE.md` from "Check the
   host before heavy work" to "Changing `main`", and "Writing conventions"; and what the item chosen below names.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the human's go-ahead.
   They are learning ASPIS and the Pi's boot: say what each part is for.
3. **ASPIS's whole suite,** on the last commit of `rpi4-boot`, some night when the human says so: [`tools/suite.sh`](tools/suite.sh), just
   under two hours, without the Pi, and with no edits in `aspis/` meanwhile.
4. **At the Pi's next boot,** of `build/aspis-test`: the kernel's line `boot: stub 0.2` says "started by firmware
   without UEFI". That value is new in the boot information (1.5) and in ADR 0041, whose edit is Nicole Roy's to
   accept, with the loader's pull request. If it is refused, the loader leaves that record out.
5. **What is left of the review** ([step 1](ROADMAP.md#steps)), to be designed with the human first: a fuzz target for
   the card's answers (`crates/sdcard`), which ADR 0068, rule 1 asks for. The partition table and the store have
   theirs, and the device tree needs none. Read ADR 0068, `fuzz/README.md`, `boot/rpi4/src/disk.rs` and the
   partition table's target for it.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. **The Pi 400 runs the
production build with the card in, so it needs one replug;** after that, load `build/aspis-test`, and `tools/run.sh`
resets it. **It refuses anything unsigned:** before another use of it, flash the plain bootloader
([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
