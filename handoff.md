# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**ASPIS reads the SD card on the Pi 400:** `emmc2`, our driver, runs 1.8 s into the boot, and the storage
server finds no place for a store on the blank card and goes on without
([storage](docs/aspis.md#storage)). There is no volume yet: the loader has to ask for the passphrase first.
The work is on `rpi4-boot` in `aspis/`, not pushed.

**Owed, at the end of a day:** ASPIS's whole suite on that branch, about which the human decided that it can
wait ([how](docs/building.md#aspis)), and a replay of the fuzz target `entropy-core` (`cargo xtask fuzz`).
Run so far: the changed crates' tests and lints, and the QEMU boots `devices-a72-v2`, `store`, `disk-first`
and `disk-restart`.

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Upstream" and "Steps". In `aspis/`: `README.md`, "Key ideas", for what ASPIS is
   after; `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`", and "Writing conventions".
2. For [step 1](ROADMAP.md#steps), a volume on the card, read in `aspis/`:
   - `docs/decisions/0097-*.md`, the Decision's rules 1 to 7;
   - `crates/unlock/src/lib.rs` up to `find`: what it asks of a machine;
   - `boot/stub/src/disk.rs` from `struct Random` on, and `boot_keys` in `boot/stub/src/main.rs`: how UEFI's
     stub gives it that, and hands the pages on;
   - `boot/rpi4/src/main.rs` and `memmap.rs`, which change.
   - `crates/sdcard/src/lib.rs`, `Host` and `Card`'s public methods.
3. Report what you read, what you skipped and why, and what you take the task to be. Bring the human a short
   design, and wait for their go-ahead. They are learning ASPIS: say what each part is for.
4. Look at logs and tests through [`tools/boot.sh`](tools/boot.sh) and [`tools/check.sh`](tools/check.sh),
   which print a screen at the most. Read long files by section.

The bench: the PiUART in the Mac's port 1, the Pi 400 in port 2, unless the Mac is charging there. The blank
card stays in the Pi 400, which runs ASPIS without its watchdog: replug it before the next load. The Zero is
off.
