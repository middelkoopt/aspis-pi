# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**ASPIS's test build runs on the Pi, and its `reboot` command works:** a full boot with the card needs no replug any
more ([how](docs/aspis.md#the-test-build)). Tried on the board twice, with storage mounting cleanly afterwards; the
production build boots as before. It is `ae267c5f` on `rpi4-boot` in `aspis/`, which is ready to push; the human's fork
has the branch up to `627e25a0`.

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
3. **ASPIS's whole suite,** on `ae267c5f`, some night when the human says so: [`tools/suite.sh`](tools/suite.sh), just
   under two hours, without the Pi, and with no edits in `aspis/` meanwhile.
4. **What is left of the review** ([step 1](ROADMAP.md#steps)), each to be designed with the human first:
   - **Repeatable builds** (ADR 0038): `loader.bin` has paths of this Mac in it, since `tools/aspis.sh` builds it
     without xtask's flags; `bl31.bin` is a debug build with its time in it, of whatever commit is checked out;
     `boot.img` has the files' dates.
   - **A fuzz target for the card's answers** (`crates/sdcard`), which ADR 0068, rule 1 asks for. The partition table
     and the store have theirs, and the device tree needs none.
   - **For the pull request of the loader:** the way it was started is 0 in the boot information, which ADR 0041
     doesn't know.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. **The Pi 400 runs the
production build with the card in, so it needs one replug;** after that, load `build/aspis-test`, and `tools/run.sh`
resets it. **It refuses anything unsigned:** before another use of it, flash the plain bootloader
([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
