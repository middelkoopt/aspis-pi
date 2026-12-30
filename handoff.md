# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-30)
**In one night, on the branch `usb-commands` in `aspis/`,** `d5e0d117` to `832beeb0`, on top of `rpi4-boot`, and all tried
on the board with the test build:

- **The USB-C cable is two serial ports** ([how](docs/aspis.md#the-usb-console)): the log with the boot monitor's commands, and
  a console for programs with a focus.
- **An ASPIS that hangs or panics resets the board,** and the next boot has the report
  ([how](docs/aspis.md#when-aspis-hangs-or-panics)).
- **The kernel's console is on the screen.** Whether its colors are right somebody has to look.
- **ASPIS asks for the store's passphrase itself** ([how](docs/aspis.md#the-passphrase)), and the loader doesn't any more.
- **The Pi starts without a person:** its EEPROM keeps the passphrase, and ASPIS tries that first.

An agent reviewed the unlock service and the console. Its nine findings are dealt with, but for one part: whether a pasted
passphrase leaves a copy in the memory of `unlock` or `usb-console` is only read, not searched for, as ADR 0097's test
does in QEMU.

**ASPIS's whole suite passed on `62252401`,** the commit with the screen, but for a point of style in `lint`.

**The production build boots with this loader** too, once so far, with the card in: the gate opened at 2.5 s, storage
mounted at 32.6 s, "boot complete" at 53.6 s. **That was before all of the above,** and it hasn't been built since.

**Two things haven't run:** ASPIS's CI with the Pi's files (`tools/ci/reproducible.sh`), and its nightly with a
twelfth fuzz shard.

**The loader says that firmware without UEFI started it** (`b28d9b20`). The value is new in the boot information (1.5)
and in ADR 0041. The loader can do without that record.

**`rpi4-boot` is ready to push** up to `66ea4c93`; the human's fork has it up to `627e25a0`. Of its commits only
`40686139` and `2a3cede9` have a `Signed-off-by:` line; ASPIS's CI wants one on each.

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
3. **What is owed on `usb-commands`:** `lint` and the QEMU rows that the unlock service touches (`build/lint.log`,
   `build/qemu.log`); the CPU-hour of `usb-requests`; the production build on the board; the whole suite once more. The
   suite needs 45 GB: clear `aspis/target/debug` and `aspis/build/fuzz/target-host` before it.
4. **The [steps](ROADMAP.md#steps) in their order,** which the human agreed to on 2026-12-29, for the night too:
   Commands over USB and the watchdog are done; the roadmap begins with what comes next.
   - **Free to do:** erase the SD card, flash the EEPROM, commit locally on a branch of its own in `aspis/`, use agents
     and worktrees where the work is parallel. After the steps, any other hardware that wants a driver.
   - **Not:** write OTP, push, or reach another person.
   - **Every wait has a time limit.** If the board needs a replug, leave it for the human and go on with what doesn't
     need it. The EEPROM comes last: a failed flash needs a hand and an SD card.

The bench: the PiUART and the Pi 400 on the USB hub, the Mac on its charger, and a screen on the Pi 400. It runs the
test build, `build/aspis-test`, with the card in, so `tools/run.sh` resets it without a replug, and `tools/usb.py` types the
passphrase. `build/aspis`, the production build, is of `9775a57e`. **The board refuses anything unsigned:**
before another use of it, flash the plain bootloader ([how](docs/rig.md#signed-boot)). The card has ASPIS's store, for
tests alone, with the passphrase `bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
