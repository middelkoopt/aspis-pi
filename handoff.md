# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**ASPIS makes its own randomness on the Pi 400:** `rng200`, our driver of the chip's generator, opens the
entropy gate 2.5 s into the boot, and names and time run
([how far it gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). Storage waits for a disk's driver,
networking for a network's. The work is three commits on `rpi4-boot` in `aspis/`, not pushed.

**Owed, at the end of a day:** ASPIS's whole suite on those commits, about which the human decided that
it can wait ([how](docs/building.md#aspis)), and a replay of the fuzz target `entropy-core`
(`cargo xtask fuzz`), which has one more source to feed. Run so far: the changed crates' tests, the boot
manifest's, the lint, and four boots in QEMU.

## Open decisions
- **Which disk, the SD card or one on USB?** The SD card: one controller to drive, where USB needs four
  drivers. It turns on whether the human has a card that may be erased.
- **How does the storage server get its key on a Pi?** On UEFI the boot stub asks a person for a
  passphrase at each start; our loader asks nothing. No recommendation yet: read ADR 0097 and
  `boot/stub/src/disk.rs` first. It decides what the loader has to learn, and so how large the step is.

## Next session
1. Read [`docs/index.md`](docs/index.md) and the three docs it lists, then
   [`ROADMAP.md`](ROADMAP.md), in full. In `aspis/`: its `CLAUDE.md` from "Check the host before heavy
   work" on, and `boot/rpi4/`.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the
   human's go-ahead.
3. [ROADMAP step 1](ROADMAP.md#steps), a disk. For it read, in `aspis/`: `programs/rng200/` and
   `crates/driver/src/rng200.rs`, a driver of the Pi's; `programs/virtio-blk/`,
   `crates/driver/src/blk.rs` and `interfaces/aspis/block/v1.idl`, a disk's driver and what it answers;
   `crates/storage/src/start.rs`, what the storage server wants of the disk;
   `tools/boot-manifest/src/entries/storage.rs` and `devices.rs`; `boot/stub/src/disk.rs`; and ADRs 0077
   and 0097.
4. Bring the human a short design before any code, with the two decisions above. They are learning
   ASPIS: say what each part is for. Then probe the controller with a small program like `hello` before
   writing the driver: it settled in one run how the generator had to be started.

The bench: the PiUART in the Mac's port 1, the Pi 400 in port 2, unless the Mac is charging there. The
Pi 400 runs ASPIS without its watchdog: replug it before the next load. The Zero is off.
