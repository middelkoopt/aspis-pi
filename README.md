# aspis-pi

Boots [ASPIS](https://github.com/nckroy/ASPIS) on a Raspberry Pi 400 without UEFI, with a boot
chain to be trusted at least as far as ASPIS's UEFI one.

ASPIS starts from an SD card: four cores, its root server, its encrypted store on the card, and a console
over the USB-C cable. Networking waits for a driver ([how far it gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). See [the docs](docs/index.md) for
the bench and the builds, and [`ROADMAP.md`](ROADMAP.md) for the plan.

The loader and the drivers are ASPIS code, on a branch of ASPIS. This repo is what builds, loads and
tests them on the board.

License: MPL-2.0, as ASPIS's code.
