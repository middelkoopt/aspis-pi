# Building

> Last verified: 2026-12-28, on a Mac (M1).

Homebrew: `aarch64-elf-gcc`, `make` (as `gmake`), `rustup`, `rpiboot`, `mtools`, `tio`, `tmux`,
`dtc`; for ASPIS's boots in QEMU also `qemu`, `docker` and `colima`. Everything built goes in `build/`,
which git ignores.

| What | How | Gives |
| --- | --- | --- |
| Pi firmware, pinned | [`tools/firmware.sh`](../tools/firmware.sh) | `build/firmware/` |
| The bench program | [`bench/build.sh`](../bench/build.sh) | `build/bench/`, a boot folder |
| Trusted Firmware-A | [`tools/tfa.sh`](../tools/tfa.sh) | `build/bl31.bin`, 62 kB |
| A boot folder of any program | [`tools/bootimg.sh`](../tools/bootimg.sh) | the program, TF-A and the Pi firmware in one `boot.img` |
| The Pi 400's bootloader, with our settings | [`tools/eeprom.sh`](../tools/eeprom.sh) | `build/eeprom/`, a boot folder that flashes it ([how](rig.md#signed-boot)) |
| ASPIS and its loader | [`tools/aspis.sh`](../tools/aspis.sh) | `build/aspis/`, a boot folder |
| The same as a [test build](aspis.md#the-test-build), with commands on the console | `tools/aspis.sh test` | `build/aspis-test/`, a boot folder |

**Every `boot.img` is signed** with `.secrets/dev.pem`, which git ignores and `tools/eeprom.sh` makes if there is
none. A new key has to be flashed before the board takes what it signs. It is for development: its hash never
goes in OTP. The signing scripts are `usbboot`'s, in `~/src`; the one for the EEPROM needs `pycryptodomex`, which
`tools/eeprom.sh` installs in `build/venv/`.

**`bench` is linked for 0 and runs at `0x80000`, with nothing to relocate it.** Code
that finds things relative to itself works; an address the linker stored in a table (`.got`) is
`0x80000` too low, and a core started there dies without a word. `bench/build.sh` refuses a program
with a `.got`: declare the symbols in it hidden.

## ASPIS

Our clone is `aspis/`, in this folder and ignored by its git, on the branch `rpi4-boot`:

```bash
git clone https://github.com/middelkoopt/ASPIS aspis    # the human's fork; nckroy/ASPIS is upstream
cd aspis
PATH=/opt/homebrew/opt/rustup/bin:$PATH cargo xtask build    # brew's rustup isn't on the PATH
```

It installs the Rust its `rust-toolchain.toml` pins, and takes a few minutes the first time.
In `aspis/build/production/`: `kernel.elf` (11 MB, 1.6 MB without debug information), `initfs.img`
(73 MB, 8.3 MB without) and `aspis.efi`.

With `--rpi4` it makes the Pi's `initfs.img` too, in `rpi4/` there. With `--test-build` all of it goes in
`aspis/build/test/`.

**What a change touched:** [`tools/check.sh`](../tools/check.sh)` aspis-storage aspis-driver` tests and
lints those packages, and prints what failed and a total. `LINT="aspis-emmc2"` before it lints programs for
the board. It leaves out the loader itself, in `aspis/`, with the same `PATH`:

```bash
cargo clippy --locked --release -p aspis-rpi4 --features loader --bins --target aarch64-unknown-none -- -D warnings
```

- **Run cargo inside `aspis/`,** or `rustup` doesn't see the pinned version and installs the newest.
- **Never build a copy of the tree into `aspis/target/`.** The generator of the interfaces keeps the path of
  the tree that it was built in. Once that is gone, `aspis_interfaces` lacks modules: `cargo clean -p
  aspis-interfaces`, with the same `CARGO_TARGET_DIR`, helps.

`cargo xtask build` fails if a `Cargo.toml` changes while it runs.

**ASPIS's whole suite,** once before a pull request: [`tools/suite.sh`](../tools/suite.sh) runs all of it in turn,
unattended, and `build/suite/results.txt` says how each part went. It took 1 h 46 min on 2026-12-28. A host
shard stops at the first test file that fails, and leaves out the rest: run it again after the fix. By hand:

- **What runs on the Mac:** `cargo xtask test --host --shard 1/4`, to `4/4`, then `cargo xtask lint`.
  Shards 1 and 2 take about 20 minutes each. One at a time: two together put a load of 80 on 8 cores,
  and some tests have time limits. `caffeinate -is` before the command keeps the Mac awake.
- **What boots in QEMU:** [`tools/qemu.sh`](../tools/qemu.sh)` test --qemu --shard 1/3`, to `3/3`, 17 to 25
  minutes each; or [single rows](#one-boot-in-qemu). ASPIS's CI runs them on every pull request.

### One boot in QEMU

```bash
tools/qemu.sh boot-test devices-a72-v2 entropy-bus-a72-v2    # a wrong name lists them all
```

A row takes about a minute, and a few minutes more when something has to be built.

- **Through `tools/qemu.sh`, or the time limits pass.** ASPIS's programs run on small shares of time, so
  QEMU is mostly idle, and macOS runs an idle program slowly: `entropy-service` then doesn't start
  within its 10 s. The script keeps two cores busy meanwhile.
- **GRUB has to be there once,** in `aspis/build/grub/`, and is built in Docker: `colima start`, then in
  `aspis/`, with the same `PATH`, `cargo xtask grub`, then `colima stop`.
- **Homebrew's QEMU does,** though ASPIS pins another version.
- **What they are good for here:** the drivers of QEMU's devices, and whatever a change moves in code
  that the Pi's drivers share with them. Nothing in QEMU has the Pi's devices.

## Upstream sources

In `~/src`, as last built or read:

| Folder | Commit |
| --- | --- |
| `trusted-firmware-a` | `87cc230`, 2026-11-26, with its submodule `contrib/dtc` |
| `usbboot` | `7def881`, 2026-12-11 |
| `raspberrypi-documentation` (`documentation/asciidoc/computers` only) | `691dd27`, 2026-12-15 |
| `raspberrypi-tools` (`armstubs` only) | `439b619`, 2022-07-11 |
