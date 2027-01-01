# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 4 and 400 without UEFI.

## Status (2026-12-31)
**ASPIS starts from an SD card on the Pi 400 and on a Pi 4 Model B** ([how](docs/rig.md#the-sd-card)), and takes an upgrade
over the USB-C cable alone, by `tools/rpi4/install.py` in ASPIS's tree. A new system is tried once, and
[keeps itself](docs/aspis.md#an-upgrade-that-works-is-kept) if it works.

**Nicole Roy has reviewed the work and takes it in parts.** Starting without UEFI is accepted. Three pull requests:

| Pull request | Branch | Is |
| --- | --- | --- |
| [#96](https://github.com/nckroy/ASPIS/pull/96), a draft | `rpi4` | all of it, open as the whole picture. Her review and decisions are in its comments |
| [#98](https://github.com/nckroy/ASPIS/pull/98), merged | `pi4-small` | two small fixes that stand by themselves |
| [#99](https://github.com/nckroy/ASPIS/pull/99) | `pi4-boot` | part 1: the loader, `rng200`, the SD card. All that she asked for is in it since 2026-12-31 (`65058b1c`), also the fix that she waited for: the firmware's watchdog is off on every way into the kernel |

**She pushes to our branches too** (two commits on `rpi4`): fetch first, and build on top of hers. A force-push, as after a rebase
that she asks for, needs the human's yes each time.

**Tested:** her CI passed all of #96 at `a9407b25`, #98 and #99 as it was at `f3f10912`. On `65058b1c` it waits for her approval. There
the whole lint, the tests of the packages around the change, an hour of `sdcard-answers` and a boot on the Pi 400 passed,
with and without a card.

**Not run:** an hour of `usb-requests` on the last code; whether a pasted passphrase leaves a copy in the memory of `unlock` or
`usb-console`.

**Checkouts:** `aspis/` is on `rpi4-usb`, and the worktree `worktrees/pi4-boot` is on `pi4-boot`, with nothing built in it. `rpi4-usb`
is what #96 has (`58a56743`), with the small points of her review. [What to mind with two](docs/building.md#aspis).

Signed boot is on for the Pi 400, and no OTP is written ([signed boot](docs/rig.md#signed-boot)).

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and [`docs/rig.md`](docs/rig.md); the
   comments on #96, #98 and #99; and in `aspis/` `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`".
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the human's go-ahead.
   They are learning ASPIS and the Pi's boot: say what each part is for.
3. **Answer what Nicole and her CI say** on #99.
4. **The later parts:** [what they need](ROADMAP.md#upstream), by her review. Its 1 and 2 change rules in the root server, in files that
   her own large change is about to touch too: read `works.rs`, `settled.rs`, `reboots.rs` and `plan.rs` in `crates/boot/src`, and agree on
   the design with the human first. They go in only once she says that `main` is ready.

The bench: the PiUART and the Pi 400 on the USB hub, the Mac on its charger. **Card 1 is in the Pi 400 and has the test build of
`a9407b25` in both places.** Its store is for tests alone, with the passphrase `bench otter violin candle`, which the Pi 400's
EEPROM keeps ([how](docs/rig.md#a-passphrase-in-the-eeprom)). **The Pi 400 refuses anything unsigned:** `SIGN_KEY` and `USBBOOT` for
the scripts in `tools/rpi4`. **Card 4 has ASPIS too,** unsigned, with a store and the same passphrase, and is in the Pi 4, which is
shut down and goes back into service. Its EEPROM is as it was. The Zero is off.
