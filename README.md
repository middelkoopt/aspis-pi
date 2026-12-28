# aspis-pi

Boots [ASPIS](https://github.com/nckroy/ASPIS) on a Raspberry Pi 400 without UEFI, with a boot
chain to be trusted at least as far as ASPIS's UEFI one.

ASPIS's kernel starts on the board, and stops for want of its first program, which isn't handed to it
yet. See [the docs](docs/index.md) for the bench and the builds, and [`ROADMAP.md`](ROADMAP.md) for
the plan.

The loader is ASPIS code, on a branch of ASPIS. This repo is what builds, loads and tests it on the
board.

License: MPL-2.0, as ASPIS's code.
