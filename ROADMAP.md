# Roadmap

Planned, not built. Facts marked *untested* come from documentation or source only.

## Boot chain

    boot ROM -> EEPROM bootloader -> boot.img { start4.elf -> bl31.bin (EL3)
      -> loader (EL2) -> ASPIS kernel (EL1) + initfs.img }

- **`bl31.bin`** is Trusted Firmware-A, unmodified. ASPIS starts cores and resets only through
  PSCI (its ADR 0052), which the Pi's default armstub doesn't offer.
- **The loader** is ours, `boot/rpi4` in ASPIS's tree ([as built](docs/aspis.md#our-loader)). Of what
  the UEFI stub does it leaves out the kernel's symbols, the panic region, a seed, a screen and the
  disk's passphrase, each of which the kernel or the root server goes on without.
- **The device tree:** ASPIS refuses a UART or interrupt controller under `/soc`, where the Pi
  has both. The loader passes a small tree of its own until the kernel reads `ranges`.
- **One artifact:** everything ships in one `boot.img`, in development too, so that signing it
  later changes nothing else.

## Upstream

What is ASPIS's goes on branches of ASPIS, in `aspis/`, written to its rules from the start: host tests,
no panic on bad input, little `unsafe`, repeatable builds. This repo keeps the rig, the boot image, the
board tests and our working notes. To offer, by the human, one change to a pull request:

1. **The tests in QEMU take a newer QEMU's file name:** Homebrew's 11.2.0 has `edk2-aarch64-vars.fd`,
   not `edk2-arm-vars.fd` ([what fails](docs/building.md#aspis)). A line or two, once the tests are
   seen to pass on 11.2.0.
2. **The kernel reads addresses through a bus's `ranges`,** so that it takes the Pi's own `/soc`. ASPIS's
   plan for the Pi 4 (its chunk C63) meets the same tree under UEFI, so this changes no decision.
3. **The decision to allow a boot without UEFI** (its ADRs 0006 and 0041), for Nicole Roy to take. The
   human raises it once there is solid progress to show, such as drivers.
4. **The loader,** with the code it shares with the UEFI stub moved to a crate of its own.

The bring-up is worth doing whether or not the loader lands. If it doesn't, nobody has to maintain it.

## Trust

The aim is to match or beat signed UEFI boot of ASPIS.

- **Covered by one signature** over `boot.img`: Pi firmware, TF-A, loader, kernel, initial image,
  `config.txt` and the kernel arguments. The bootloader checks it against our key.
- **Kept from ASPIS:** the loader carries the initial image's SHA-512 and refuses any other
  (ADR 0040).
- **Two stages:** `SIGNED_BOOT=1` in the EEPROM turns the check on and can be undone
  (*untested*). Burning the key's hash into the chip makes it permanent: a separate decision, on
  a board given up for it.
- **Limits:** the signature is RSA-2048; one key per board, for good; no rollback protection for
  `boot.img`; the Pi firmware is closed; TF-A's memory isn't protected from the kernel on this
  chip. A TPM on the SPI pins could add measured boot, which TF-A has code for.

## Rig

The rig as it is: [`docs/rig.md`](docs/rig.md). For the Zero, when it is needed:

- **Serial:** Pi 400 pin 8 to Zero pin 10, pin 10 to pin 8, ground pin 6 to pin 6. About 1 kOhm in
  series with each signal. No 5 V or 3.3 V wire.
- **One ground path:** the Zero runs on a battery and is reached by Wi-Fi.
- **USB to the Pi 400:** a data cable with its 5 V wire cut, as the Zero's ports share a rail.
- **JTAG, if needed** (`enable_jtag_gpio=1`, GPIO 22-27): the Zero as the probe (*untested*).

## Steps

1. **A driver for the Pi's random number generator,** to open the gate that names, time and networking
   wait for ([how far ASPIS gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). ASPIS plans one in
   its chunk C63, credited at 1 bit per octet (ADR 0076, rule 2). The device manager finds devices by
   the device tree, so ours has to name it.
2. **A disk:** storage waits for a block driver. Which disk, the SD card or one on USB, is open.
3. **Signed path:** the same `boot.img`, signed with a development key; a changed byte is refused.
4. **Review against ASPIS's bar:** fuzz targets for what the loader parses, its `unsafe` code, the
   digest check, signing, repeatable builds, and what is trusted without being checked (the Pi's
   firmware, TF-A).
5. **Later:** screen, USB storage from the Zero, a TPM.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

**The initial image is loaded as ASPIS builds it,** 73 MB, 65 of them debug information, so that what
is tested is what ASPIS makes. It costs about 8 s a load. Stripped programs would need a new image,
with new digests.

## Decided against

- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
