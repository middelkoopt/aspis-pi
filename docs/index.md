# Docs index

- [`rig.md`](rig.md) — the Pi 400 on the bench: power, serial, loading a program over USB, signed boot, the Zero.
- [`building.md`](building.md) — the tools, building each part from source, and ASPIS's tests.
- [`aspis.md`](aspis.md) — what ASPIS is, what its kernel needs from whatever boots it, our loader,
  how far ASPIS gets, and what makes a driver.

**More on Raspberry Pis is in stage0's docs,** the project this one grew out of, beside it at
`../stage0` ([GitHub](https://github.com/middelkoopt/stage0)). Read them when the task touches:

- [`docs/pi.md`](../../stage0/docs/pi.md) — the bootloader: boot order, netboot, netconsole,
  EEPROM updates, booting a Zero over USB.
- [`docs/lab.md`](../../stage0/docs/lab.md) — the human's lab: a second Pi 400 (`k400`), with
  network boot, remote power and a serial console; and why serial between powered boards is risky.

**Raspberry Pi's own documentation is in `~/src/raspberrypi-documentation`,** to search all at once; the pages are in
`documentation/asciidoc/computers` ([online](https://www.raspberrypi.com/documentation/computers/)). Run `git pull` there first.
It is good for the bootloader, `config.txt`, starting a system once, and OTP, and has next to nothing for writing a driver.
