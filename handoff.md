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
| [#99](https://github.com/nckroy/ASPIS/pull/99) | `pi4-boot` | part 1: the loader, `rng200`, the SD card. She merges it once the firmware's watchdog is turned off on every way into the kernel |

**She pushes to our branches too** (two commits on `rpi4`): fetch first, and build on top of hers. #99 needs a rebase onto `main`, and so one
force-push that the human allows.

**Tested:** the whole suite passed on #96 at `c6be86ec`, and on #99 at `f3f10912`, whose boots in QEMU ran together with #98: Homebrew's
QEMU 11.2 needs the file name from there. #99 also had its hour of `sdcard-answers`, without a finding, and starts on the
Pi 400. On #98 alone the tests of `aspis-storage` and `xtask` passed.

**Not run:** model checking, all fuzz targets, the ABNF differential and `tools/ci/reproducible.sh`; an hour of `usb-requests` on
the last code; whether a pasted passphrase leaves a copy in the memory of `unlock` or `usb-console`.

**Checkouts:** `aspis/` is on `rpi4-usb`, and the worktree `build/aspis-sd` is on `pi4-boot`. `rpi4-usb`
is what #96 has. Each checkout needs a `CARGO_TARGET_DIR` of its own: with one for two of them, cargo tests one
branch's code with the other's tests.

Signed boot is on for the Pi 400, and no OTP is written ([signed boot](docs/rig.md#signed-boot)).

## Open decisions
- **Docs:** `docs/aspis.md`, `docs/building.md` and `ROADMAP.md` name branches that are gone and ADRs 0106 and 0107, which are
  0110 and 0111 now — bring them up to date, with what the Pi 4 showed and `tools/rpi4` in place of our copies.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and [`docs/rig.md`](docs/rig.md); the
   comments on #96, #98 and #99; and in `aspis/` `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`".
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the human's go-ahead.
   They are learning ASPIS and the Pi's boot: say what each part is for.
3. **Answer what Nicole and her CI say** on #98 and #99.
4. **The later parts, once she says that `main` is ready:** the USB log and watchdog, the console and unlock service, updates, and
   the card tools and bench. Her list for them is in her two comments on #96. Of our own: a trial is kept once the start is
   complete and has settled, for which `install.py` has to wait some 8 minutes instead of one.
5. **Protection against an older system** isn't wanted now, and is due before the first production release on a Pi. ADR 0111 is to
   say that it is missing.

The bench: the PiUART and the Pi 400 on the USB hub, the Mac on its charger. **Card 1 is in the Pi 400 and has the test build of
`a9407b25` in both places.** Its store is for tests alone, with the passphrase `bench otter violin candle`, which the Pi 400's
EEPROM keeps ([how](docs/rig.md#a-passphrase-in-the-eeprom)). **The Pi 400 refuses anything unsigned:** `SIGN_KEY` and `USBBOOT` for
the scripts in `tools/rpi4`. **Card 4 has ASPIS too,** unsigned, with a store and the same passphrase, and is in the Pi 4, which is
shut down and goes back into service. Its EEPROM is as it was. The Zero is off.
