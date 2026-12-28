# aspis-pi Handoff
Where work stands on booting ASPIS on a Raspberry Pi 400 without UEFI.

## Status (2026-12-28)
**ASPIS's kernel starts on the Pi 400,** placed by a loader of our own under Trusted Firmware-A: "first
light", 3.9 GB of RAM, interrupt controller, timer and scheduler, on one core. It then panics for want
of a root server, as it must, since the loader hands over no initial image yet
([the loader](docs/aspis.md#our-loader)). The loader is on the branch `rpi4-boot` in `aspis/`; the
human pushes it to their fork.

## Open decisions
None. When to raise the boot without UEFI with Nicole Roy, ASPIS's author, is settled in
[`ROADMAP.md`](ROADMAP.md#upstream).

## Next session
1. Read [`docs/index.md`](docs/index.md) and the three docs it lists, then
   [`ROADMAP.md`](ROADMAP.md), in full. For work in `aspis/`, its `CLAUDE.md` too, from "Test what
   changed" on, and `boot/rpi4/`.
2. Report what you read, what you skipped and why, and what you take the task to be; wait for the
   human's go-ahead.
3. ROADMAP step 1, the initial image: read `boot/stub/src/root.rs` and how the stub checks the digest,
   then bring the human a short design: how the image reaches memory, where it goes, and whether the
   loader turns the caches on to hash it.
4. Before any pull request: add `aspis-rpi4` to the package lists of `cargo xtask test` and `lint`
   (`xtask/src/main.rs`), and run ASPIS's whole test suite.

The bench: the PiUART in the Mac's port 1, the Pi 400 in port 2. The Zero is off.
