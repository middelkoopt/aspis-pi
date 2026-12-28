# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**ASPIS boots on the Pi 400,** from a loader of our own under Trusted Firmware-A: four cores, the root
server, and the four programs that need no driver. A tampered initial image is refused. It stops at
storage, for want of a disk's driver, and at the entropy gate, for want of a source of randomness
([how far it gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). The loader is on the branch
`rpi4-boot` in `aspis/`, and on the human's fork. ASPIS's tests on the Mac and its lint pass with it;
those in QEMU haven't been run ([why](docs/building.md#aspis)).

## Open decisions
None. When to raise the boot without UEFI with Nicole Roy, ASPIS's author, is settled in
[`ROADMAP.md`](ROADMAP.md#upstream).

## Next session
1. Read [`docs/index.md`](docs/index.md) and the three docs it lists, then
   [`ROADMAP.md`](ROADMAP.md), in full. In `aspis/`: its `CLAUDE.md` from "Check the host before heavy
   work" on, and `boot/rpi4/`.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the
   human's go-ahead.
3. ROADMAP step 1, a driver for the Pi's random number generator. For it read, in `aspis/`:
   `programs/virtio-rng/`, the driver to learn from; `crates/devices/src/tree.rs`, how the device
   manager finds devices; `crates/entropy/`; `tools/boot-manifest/src/entries/entropy.rs`; and ADRs
   0075 and 0076. Then bring the human a short design before any code. They are learning ASPIS: say
   what each part is for.

The bench: the PiUART in the Mac's port 1, the Pi 400 in port 2, unless the Mac is charging there. The
Zero is off.
