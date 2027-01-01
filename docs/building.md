# Building

> Last verified: 2026-12-31, on a Mac (M1)

Homebrew: `aarch64-elf-gcc`, `make` (as `gmake`), `rustup`, `rpiboot`, `mtools`, `tio`, `tmux`,
`dtc`; for ASPIS's boots in QEMU also `qemu`, `docker` and `colima`. Everything built or fetched goes in `build/`,
which git ignores. "Pinned" is one exact version, by its commit and checksum, which the script holds.

| What | How | Gives |
| --- | --- | --- |
| Pi firmware, pinned | [`tools/firmware.sh`](../tools/firmware.sh) | `build/firmware/` |
| The bench program, whose source is ASPIS's `tools/rpi4/bench` | [`tools/bench.sh`](../tools/bench.sh) | `build/bench/`, a boot folder |
| Trusted Firmware-A (TF-A), pinned | [`tools/tfa.sh`](../tools/tfa.sh) | `build/bl31.bin`, 41 kB, a release build |
| What signs, and the Pi 4's bootloader, pinned | [`tools/usbboot.sh`](../tools/usbboot.sh) | `build/usbboot/`, four files of Raspberry Pi's `usbboot` and `rpi-eeprom` |
| A boot folder of any program | [`tools/bootimg.sh`](../tools/bootimg.sh) | the program, TF-A and the Pi firmware in one `boot.img` |
| The Pi 400's bootloader, with our settings | [`tools/eeprom.sh`](../tools/eeprom.sh) | `build/eeprom/`, a boot folder that flashes it ([how](rig.md#signed-boot)) |
| An SD card that starts the Pi 400 by itself | [`tools/card.py`](../tools/card.py) | `build/card/`, and the commands that write it ([how](rig.md#the-sd-card)) |
| ASPIS and its loader | [`tools/aspis.sh`](../tools/aspis.sh) | `build/aspis/`, a boot folder |
| The same as a [test build](aspis.md#the-test-build), with commands on the console | `tools/aspis.sh test` | `build/aspis-test/`, a boot folder |

**Every `boot.img` is signed** with `.secrets/dev.pem`, which git ignores and `tools/eeprom.sh` makes if there is
none. A new key has to be flashed before the board takes what it signs. It is for development: its hash never
goes in OTP. The signing scripts are Raspberry Pi's, in `build/usbboot/`; the one for the EEPROM needs `pycryptodomex`,
which `tools/eeprom.sh` installs in `build/venv/`.

**The same sources give the same `boot.img`,** byte for byte, in whichever folder they are built (ADR 0038,
rule 1), so anyone can rebuild one and compare. Tried on 2026-12-29 with both of ASPIS's builds, from two folders
with a cargo home each.

- **ASPIS's commit is an input,** and its time: a copy without `.git` needs `SOURCE_DATE_EPOCH=$(git log -1
  --format=%ct)` from the clone.
- **So are Homebrew's `aarch64-elf-gcc` and `mtools`,** which nothing pins. When another compiler gives another
  `bl31.bin`, `tools/tfa.sh` stops, and its checksum is changed there by hand. `mtools` writes its version into
  `boot.img`.
- **`boot.sig` is the same only with the same key.** Compare `boot.img`.
- **A `boot.img` that flashes the bootloader differs each time:** the board flashes only what is newer.

*Not tried: whether Linux gives the same bytes as a Mac, and ASPIS's own check in its CI, which builds the Pi's
files twice too.*

**`bench` is linked for 0 and runs at `0x80000`, with nothing to relocate it.** Code
that finds things relative to itself works; an address the linker stored in a table (`.got`) is
`0x80000` too low, and a core started there dies without a word. `tools/bench.sh` refuses a program
with a `.got`: declare the symbols in it hidden.

## ASPIS

Our clone is `aspis/`, in this folder and ignored by its git, on the branch `rpi4`, which is what pull request #96 has:

```bash
git clone https://github.com/middelkoopt/ASPIS aspis    # the human's fork; nckroy/ASPIS is upstream
cd aspis
PATH=/opt/homebrew/opt/rustup/bin:$PATH cargo xtask build    # brew's rustup isn't on the PATH
```

It installs the Rust its `rust-toolchain.toml` pins, and takes a few minutes the first time.
In `aspis/build/production/`: `kernel.elf` (11 MB, 1.6 MB without debug information), `initfs.img`
(73 MB, 8.3 MB without) and `aspis.efi`.

With `--rpi4` it makes the Pi's `initfs.img` and `loader.bin` too, in `rpi4/` there. **The Pi's have no debug
information,** which is nine tenths of the octets: the bootloader reads and checks all of an image, 7 MB a second. The
programs with it are in `programs/` beside `rpi4/`, and any commit's can be built again. With `--test-build` all of it goes in
`aspis/build/test/`.

**What a change touched:** [`tools/check.sh`](../tools/check.sh)` aspis-storage aspis-driver` tests and
lints those packages, and prints what failed and a total. `LINT="aspis-emmc2"` before it lints programs for
the board. It leaves out the loader itself, in `aspis/`, with the same `PATH`:

```bash
cargo clippy --locked --release -p aspis-rpi4 --features loader --bins --target aarch64-unknown-none -- -D warnings
```

- **Run cargo inside `aspis/`,** or `rustup` doesn't see the pinned version and installs the newest.
- **Another branch beside it is a git worktree in `worktrees/`,** named after the branch: in `aspis/`,
  `git worktree add ../worktrees/pi4-boot pi4-boot`, and `git worktree remove` once it is merged. Before a `git worktree move`
  delete its `build/` and `target/`, which keep the old path.
- **Give each checkout a build folder of its own.** With one `CARGO_TARGET_DIR` for two worktrees, cargo tests one branch's code with
  the other's tests, and both passes and failures mean nothing.
- **In `fuzz/`, `CARGO_TARGET_DIR=$PWD/build/fuzz/target-host`** for a plain `cargo test`: it would write 5 GB into `fuzz/target` otherwise.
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
- **Disk:** begin with 45 GB free. A run writes some 35 GB, and `tools/suite.sh` stops a part at less than 8.
  [`tools/clean.sh`](../tools/clean.sh)` all` before it makes room: cargo never deletes what it compiled for other versions
  and options, and `aspis/` grows past 80 GB. `tools/suite.sh` itself deletes QEMU's disk images at the end, if all passed.

### Fuzzing one target

A fuzzer runs one piece of code on inputs that it keeps changing towards what they haven't reached yet; any broken
check is a finding. ASPIS's `fuzz/README.md` is the runbook. Ours are `sdcard-answers`, an SD card
that lies, and `usb-requests`, a computer that sends the USB console what it likes. In `aspis/`, with the same `PATH`:

```bash
cargo xtask fuzz build sdcard-answers
cargo xtask fuzz run sdcard-answers --time 2000 --seed 1    # and another with --seed 2, a minute later
cargo xtask fuzz report sdcard-answers                      # ASPIS asks for one CPU-hour, as measured
```

- **The hour counts for one binary.** A change to the target or to the crate starts it anew, so fuzz last.
- **Two runs mustn't end at the same moment:** they write their records into one line, and the report counts neither.
- **`cargo xtask fuzz coverage` needs far more than 22 GB,** even for one target, as it builds all of them. A small
  program over the target's entry function, built with `RUSTFLAGS=-Cinstrument-coverage` and read with the
  toolchain's `llvm-cov`, gives the same for one crate in seconds. Build it with `LLVM_PROFILE_FILE=/dev/null`, or the
  build scripts leave `default_*.profraw` files all over `aspis/`, and with `LIBCRUX_DISABLE_SIMD128=1` and
  `LIBCRUX_DISABLE_SIMD256=1`, or the fuzz gate refuses to build.
- **`tmin` may give an empty input that doesn't crash.** Then cut the input by hand, by the target's own description of it.
- **A new interface has its place in lists that only the host tests hold:** `INTERFACES` in `fuzz/gate/src/idl_repo.rs`,
  the tables in `call_core_targets.rs` beside it, `FRAGMENTS` in `crates/ceremony/src/genesis.rs`, and the counts in
  that crate's `tests/genesis.rs` and in `fuzz/cedar/tests/schemas.rs`.
- **The gate knows ASPIS's code by name:** a new reason to refuse a boot manifest, for one, has to have its row in
  `fuzz/gate/src/boot_targets.rs`, or the gate doesn't build. `tools/check.sh` doesn't see that; `cargo xtask lint` does.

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
- **Homebrew's QEMU does,** 11.2, though ASPIS pins 11.1.3: only from `552364f5` on, which knows the firmware's file by its new name. An
  older branch stops at its first boot.
- **What they are good for here:** the drivers of QEMU's devices, and whatever a change moves in code
  that the Pi's drivers share with them. Nothing in QEMU has the Pi's devices.
