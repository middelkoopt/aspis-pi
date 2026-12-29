# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**ASPIS keeps an encrypted volume on the Pi 400's SD card:** our loader asks for the passphrase, and storage
formats the volume at the first start and mounts it at later ones ([the passphrase](docs/aspis.md#the-passphrase)).
Tried on the board, with a wrong passphrase, an empty slot and a card that is taken out too. The work is on
`rpi4-boot` in `aspis/`, not pushed.

**Owed, at the end of a day:** ASPIS's whole suite on that branch, about which the human decided that
it can wait ([how](docs/building.md#aspis)), and a replay of the fuzz target `entropy-core`
(`cargo xtask fuzz`). Run so far: the changed crates' tests, `cargo xtask lint`, and the QEMU boot `store` on
the latest commit; `devices-a72-v2`, `disk-first` and `disk-restart` before the loader's prompt.

## Open decisions
None.

## Next session
1. Read [`docs/index.md`](docs/index.md), then in full [`docs/aspis.md`](docs/aspis.md) and
   [`docs/rig.md`](docs/rig.md); of [`docs/building.md`](docs/building.md) the part on ASPIS; of
   [`ROADMAP.md`](ROADMAP.md) "Trust", "Upstream" and "Steps". In `aspis/`: `README.md`, "Key ideas", for what
   ASPIS is after; `CLAUDE.md` from "Check the host before heavy work" to "Changing `main`", and "Writing
   conventions".
2. For [step 1](ROADMAP.md#steps), signed boot, read:
   - `~/src/usbboot/secure-boot-recovery/README.md`, in full: it has the steps that can be undone and those
     that can't, side by side;
   - `~/src/usbboot/tools/rpi-eeprom-digest`, which signs, and `update-pieeprom.sh` beside it;
   - of `~/src/raspberrypi-documentation/documentation/asciidoc/computers/`, `boot_ramdisk` in
     `config_txt/boot.adoc`, and what `grep -rn SIGNED_BOOT` finds;
   - [`tools/bootimg.sh`](tools/bootimg.sh), which changes; and how stage0 wrote this board's EEPROM
     ([rig](docs/rig.md#loading)).
3. Report what you read, what you skipped and why, and what you take the task to be. Bring the human a short
   design, and wait for their go-ahead. It says of each step whether it can be undone; none of them writes
   OTP. They are learning ASPIS and the Pi's boot: say what each part is for.
4. Look at logs and tests through [`tools/boot.sh`](tools/boot.sh) and [`tools/check.sh`](tools/check.sh),
   which print a screen at the most. Read long files by section.

The bench: the PiUART and the Pi 400 on a powered hub, which charges the Mac. The Pi 400 runs `bench`, so `r`
resets it, and its slot is empty. The card, which is out, has ASPIS's store, for tests alone, with the passphrase
`bench otter violin candle`; `E` and then `P` at `bench` make it new. The Zero is off.
