# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**ASPIS's log comes over the USB-C cable** in the test build ([how](docs/aspis.md#the-usb-console)): six commits on `rpi4-boot`
in `aspis/`, `7151f224` to `66ea4c93`. On the board two whole boots, 149 lines each from the kernel's first, were the
same as on the PiUART; reopening the port, `restart usb-console` and `reboot` work too. Its fuzz target `usb-requests`
had 1.08 CPU-hours with no finding. Typing isn't built. `7c649b9e` gives the boot manifest `log_read`, in test builds
alone, and edits ADRs 0042 and 0073: Nicole Roy's to accept.

**The production build hasn't booted with this loader.** It builds. The loader now asks the Pi's firmware for the USB
controller's power, and stops the boot if no answer comes within a second.

**Two other things haven't run:** ASPIS's CI with the Pi's files (`tools/ci/reproducible.sh`), and its nightly with a
twelfth fuzz shard.

**The loader says that firmware without UEFI started it** (`b28d9b20`). The value is new in the boot information (1.5)
and in ADR 0041, whose edit is Nicole Roy's to accept, with the loader's pull request. If it is refused, the loader
leaves that record out.

**`rpi4-boot` is ready to push** up to `66ea4c93`; the human's fork has it up to `627e25a0`. Of its commits only
`40686139` and `2a3cede9` have a `Signed-off-by:` line; ASPIS's CI wants one on each.

**ASPIS's whole suite last ran on `60c7182d`:** all passed but three tests, which `02a7974f` mends. Since then only the
changed crates' tests ran, and on `66ea4c93`'s sources the fuzz gate's and `cargo xtask lint`.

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
   under two hours, without the Pi, and with no edits in `aspis/` meanwhile. It stops below 8 GB free;
   39 GB were on 2026-12-29, with `aspis/target` only partly built (it was 51 GB with the fuzz gate's), so look first.
4. **The production build on the board** (`tools/run.sh build/aspis 'gate is open'`): it needs a replug afterwards.
5. **Typing on the USB console,** which wants a design first: the test build's monitor reads the PL011 alone, by a call
   of the kernel's. Or another [step](ROADMAP.md#steps), which the human chooses.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. **The Pi 400 runs the
test build with the card in,** so `tools/run.sh` resets it, without a replug. `build/aspis`, the production build, is
of `9775a57e`, which is `0ee2adab` but for the fuzz gate. **It refuses anything unsigned:** before another use of it, flash the plain bootloader
([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
