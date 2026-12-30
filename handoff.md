# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-30)
**The Pi 400 starts ASPIS from its SD card, with no computer's help** ([how](docs/rig.md#the-sd-card)): signed, its store
opened by the passphrase in the EEPROM, "boot complete" 77 s after a reset. That is the test build; the production build
hasn't started from a card.

**On the branch `usb-commands` in `aspis/`,** on top of `rpi4-boot`: the USB-C port as two serial ports, the console for
programs, the unlock service, the watchdog with the panic region, and the picture on the screen
([as built](docs/aspis.md)). The branch `sd-boot`, in the worktree `build/aspis-sd`, is at the same commit so far.

**ASPIS's whole suite has passed on that code, in parts:** `lint`, `host4` and all of QEMU on `832beeb0`, and `host1` to
`host3` since. The three commits after it change tests, lists of interfaces and the fuzz gate alone. `usb-requests` had
1.10 CPU-hours without a finding.

**Not run:** a start on a charger, with no computer at the cable; whether a pasted passphrase leaves a copy in the memory
of `unlock` or `usb-console`, which is only read and not searched for, as ADR 0097's test does in QEMU; ASPIS's CI with the
Pi's files (`tools/ci/reproducible.sh`), and its nightly with a twelfth fuzz shard.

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
3. **The [steps](ROADMAP.md#steps) in their order.** For the first, card 4 is free to be erased. For the second, begin at
   `raspberry_pi_4` in `tools/boot-manifest/src/entries/`, in the worktree.

The bench: the PiUART and the Pi 400 on the USB hub, the Mac on its charger, and a screen on the Pi 400. **Card 1 is
in its slot, and it runs ASPIS's test build from there,** so `tools/run.sh` can't load anything: for that, take card 1 out
or put one in that doesn't boot. `tools/usb.py` types at its two ports, and `reboot` at the log's starts it again. The EEPROM
keeps the store's passphrase ([how](docs/rig.md#a-passphrase-in-the-eeprom)). **The board refuses anything unsigned:**
before another use of it, flash the plain bootloader ([how](docs/rig.md#signed-boot)). Card 1's store is for
tests alone, with the passphrase `bench otter violin candle`. Card 4, with `bench`, is out. The Zero is off.
