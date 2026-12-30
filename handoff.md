# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-29)
**ASPIS's log comes over the USB-C cable** in the test build ([how](docs/aspis.md#the-usb-console)): six commits on `rpi4-boot`
in `aspis/`, `7151f224` to `66ea4c93`. On the board two whole boots, 149 lines each from the kernel's first, were the
same as on the PiUART; reopening the port, `restart usb-console` and `reboot` work too. Its fuzz target `usb-requests`
had 1.08 CPU-hours with no finding. Typing isn't built. `7c649b9e` gives the boot manifest `log_read`, in test builds
alone, and edits ADRs 0042 and 0073.

**The production build boots with this loader** too, once so far, with the card in: the gate opened at 2.5 s, storage
mounted at 32.6 s, "boot complete" at 53.6 s. It has no log on the USB-C cable, and typed commands do nothing.

**Two things haven't run:** ASPIS's CI with the Pi's files (`tools/ci/reproducible.sh`), and its nightly with a
twelfth fuzz shard.

**The loader says that firmware without UEFI started it** (`b28d9b20`). The value is new in the boot information (1.5)
and in ADR 0041. The loader can do without that record.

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
4. **The [steps](ROADMAP.md#steps) in their order,** which the human agreed to on 2026-12-29, for the night too:
   - **Free to do:** erase the SD card, flash the EEPROM, commit locally on a branch of its own in `aspis/`, use agents
     and worktrees where the work is parallel. After the steps, any other hardware that wants a driver.
   - **Not:** write OTP, push, or reach another person.
   - **Every wait has a time limit.** If the board needs a replug, leave it for the human and go on with what doesn't
     need it. The EEPROM comes last: a failed flash needs a hand and an SD card.

The bench: the PiUART and the Pi 400 on the USB hub; the Mac's charger is in its other port. **The human reset the
Pi 400 after the production build ran, with the card in;** the Mac then saw neither it nor the PiUART, so look at the
hub and restart the console first. That build, `build/aspis`, is of `9775a57e`, which is `0ee2adab` but for the fuzz gate. **The board refuses anything unsigned:** before another use of it, flash the plain bootloader
([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
