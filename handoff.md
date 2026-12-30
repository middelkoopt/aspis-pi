# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-30)
**The Pi 400 starts ASPIS from its SD card in 20 s, and upgrades safely** ([how](docs/rig.md#the-sd-card)): signed, its store
opened by the passphrase in the EEPROM, two systems and a recovery system on the card. A new system is tried once, and
[keeps itself](docs/aspis.md#an-upgrade-that-works-is-kept) if it works. The production build does it too, in 17 s, and on a
charger with no computer.

**Four branches of ASPIS, each on top of the one before, on a `main` that hasn't moved;** only the first is on the human's fork:

| Branch | Has |
| --- | --- |
| `rpi4-boot` | the loader, `rng200`, `emmc2`, the log on the USB-C port |
| `usb-commands` | the console and the unlock service, the watchdog with the panic region, the picture on the screen |
| `sd-boot` | the faster start, and `reboot usb` with `aspis.watchdog` 1.1, not published |
| `self-update` | the split card and the update program, with the proposed ADR 0107 |

The worktree `build/aspis-sd` is on `self-update`, and the board runs it: `ASPIS=build/aspis-sd tools/aspis.sh test`.

**ASPIS's whole suite passed on `sd-boot`** (`634272ef`) on 2026-12-30, all eleven parts. On `self-update` the tests of the
packages it changes passed, and for its first half `host3`, `lint` and 34 rows of QEMU. **The whole suite on `self-update`
is due:** `git -C aspis checkout --detach self-update`, then `tools/suite.sh`, with 20 GB free.

**Not run:** whether a pasted passphrase leaves a copy in the memory of `unlock` or `usb-console`, which is only read and not
searched for, as ADR 0097's test does in QEMU; ASPIS's CI with the Pi's files (`tools/ci/reproducible.sh`), and its nightly with
a twelfth fuzz shard; an hour of `sdcard-answers` and of `usb-requests` on the last code, as `crates/driver` has changed since.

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
3. **First the whole suite on `self-update`,** which the human agreed to: `df -h .` shows 20 GB free or more,
   `git -C aspis checkout --detach self-update`, then `tools/suite.sh` in the background, for two hours. Nothing else that
   builds runs beside it. If all of it passes, say so above, and `git -C aspis checkout usb-commands`. A failure that is
   hard to understand goes back to the session of 2026-12-30, which wrote this code: tell the human.
4. **Then a pull request.** Nicole Roy has seen a picture of the screen and is interested. The human wants to plan it in this
   session: what goes in, in which pieces, and what they ask Nicole first. ASPIS wants one change for each pull request, and
   the starting without UEFI needs edits to its accepted ADRs 0006 and 0041 ([the pieces](ROADMAP.md#upstream)). Pushing,
   the sign-off of each commit, and every word to Nicole are the human's.

The bench: the PiUART and the Pi 400 on the USB hub, the Mac on its charger, and a screen on the Pi 400. **Card 1 is
in its slot, and it runs ASPIS's test build from there.** `tools/run.sh` and `tools/install.sh` work with it in.
`tools/usb.py` types at its two ports. The EEPROM
keeps the store's passphrase ([how](docs/rig.md#a-passphrase-in-the-eeprom)). **The board refuses anything unsigned:**
before another use of it, flash the plain bootloader ([how](docs/rig.md#signed-boot)). Card 1's store is for
tests alone, with the passphrase `bench otter violin candle`. Card 4, with `bench`, is out, and free to be erased. Card 1 has the test build as
system a, the normal one, and the production build as b. The Zero is off.
