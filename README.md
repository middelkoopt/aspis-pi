# aspis-pi

Boots [ASPIS](https://github.com/nckroy/ASPIS) on a Raspberry Pi 400 without UEFI, with a boot
chain to be trusted at least as far as ASPIS's UEFI one.

ASPIS boots on the board: four cores, its root server, a driver of the Pi's random number generator, and
what needs no other device. Storage and networking wait for their drivers
([how far it gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). See [the docs](docs/index.md) for
the bench and the builds, and [`ROADMAP.md`](ROADMAP.md) for the plan.

The loader and the driver are ASPIS code, on a branch of ASPIS. This repo is what builds, loads and
tests them on the board.

License: MPL-2.0, as ASPIS's code.
