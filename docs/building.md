# Building

> Last verified: 2026-12-28, on a Mac (M1).

Homebrew: `aarch64-elf-gcc`, `make` (as `gmake`), `rustup`, `rpiboot`, `mtools`, `tio`, `tmux`,
`dtc`. Everything built goes in `build/`, which git ignores.

| What | How | Gives |
| --- | --- | --- |
| Pi firmware, pinned | [`tools/firmware.sh`](../tools/firmware.sh) | `build/firmware/` |
| A program of our own | [`hello/build.sh`](../hello/build.sh) | `build/hello/`, a boot folder |
| Trusted Firmware-A | [`tools/tfa.sh`](../tools/tfa.sh) | `build/bl31.bin`, 62 kB |
| A boot folder of any program | [`tools/bootimg.sh`](../tools/bootimg.sh) | the program, TF-A and the Pi firmware in one `boot.img` |
| ASPIS and its loader | [`tools/aspis.sh`](../tools/aspis.sh) | `build/aspis/`, a boot folder |

**`hello` is linked for 0 and runs at `0x80000`, with nothing to relocate it.** Code
that finds things relative to itself works; an address the linker stored in a table (`.got`) is
`0x80000` too low, and a core started there dies without a word. `hello/build.sh` refuses a program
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
(73 MB, 8.3 MB without) and `aspis.efi`. No Docker is needed, as only its GRUB is built with it.

**The loader's own checks,** in `aspis/`, with the same `PATH` and `CARGO_TARGET_DIR=$PWD/target/rpi4`:

```bash
cargo test --locked -p aspis-rpi4
cargo fmt -p aspis-rpi4 -- --check
cargo clippy --locked -p aspis-rpi4 --tests -- -D warnings
cargo clippy --locked --release -p aspis-rpi4 --features loader --bins --target aarch64-unknown-none -- -D warnings
```

`cargo xtask build` fails if a `Cargo.toml` changes while it runs.

## Upstream sources

In `~/src`, as last built or read:

| Folder | Commit |
| --- | --- |
| `trusted-firmware-a` | `87cc230`, 2026-11-26, with its submodule `contrib/dtc` |
| `usbboot` | `7def881`, 2026-12-11 |
| `raspberrypi-documentation` (`documentation/asciidoc/computers` only) | `691dd27`, 2026-12-15 |
| `raspberrypi-tools` (`armstubs` only) | `439b619`, 2022-07-11 |
