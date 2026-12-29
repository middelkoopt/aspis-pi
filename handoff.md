# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**The Pi 400 starts only what our development key signed:** `bench` and ASPIS boot, and a changed byte, a missing
signature and another key's are refused ([signed boot](docs/rig.md#signed-boot)). The way back to a board that
starts anything is tried too. No OTP is written, and this board probably never gets any.

ASPIS itself is as it was: it keeps an encrypted volume on the SD card ([the passphrase](docs/aspis.md#the-passphrase)).
That work is on `rpi4-boot` in `aspis/`, not pushed.

**Owed, and started only when the human says so:** ASPIS's whole suite on that branch, with a replay of the fuzz
target `entropy-core`: [`tools/suite.sh`](tools/suite.sh), which runs unattended for hours. `cargo-fuzz` isn't
installed yet, so first `cargo xtask fuzz install` in `aspis/`. None of it needs the Pi. Run so far: the changed crates' tests, `cargo xtask lint`, and the QEMU boot `store` on
the latest commit; `devices-a72-v2`, `disk-first` and `disk-restart` before the loader's prompt.

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Trust", "Upstream" and "Steps". In `aspis/`: `README.md`, "Key ideas", for what
   ASPIS is after; `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`", and "Writing
   conventions".
2. For [step 1](ROADMAP.md#steps), the review against ASPIS's bar, read in `aspis/`:
   - `boot/rpi4/`, in full: the loader, which is what is reviewed;
   - `fuzz/README.md`, and one target there that parses what a loader does;
   - ADR 0040 (the initial image's digest), ADR 0038 (repeatable builds) and ADR 0006, Consequences, which
     say what the UEFI boot promises. ASPIS's own Secure Boot isn't built yet (its chunk C64, decision D144).
3. Report what you read, what you skipped and why, and what you take the task to be. Bring the human the review's
   parts in order of what they are worth, and wait for their go-ahead. They are learning ASPIS and the Pi's boot:
   say what each part is for.
4. Look at logs and tests through [`tools/boot.sh`](tools/boot.sh) and [`tools/check.sh`](tools/check.sh),
   which print a screen at the most. Read long files by section.

The bench: the PiUART and the Pi 400 on a powered hub, which charges the Mac. The Pi 400 runs `bench`, so `r`
resets it, and its slot is empty. **It refuses anything unsigned:** before another use of it, flash the plain
bootloader ([how](docs/rig.md#signed-boot)). The card, which is out, has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
