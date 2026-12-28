# Roadmap

Planned, not built. Facts marked *untested* come from documentation or source only.

## Boot chain

    boot ROM -> EEPROM bootloader -> boot.img { start4.elf -> bl31.bin (EL3)
      -> loader (EL2) -> ASPIS kernel (EL1) + initfs.img }

- **`bl31.bin`** is Trusted Firmware-A, unmodified. ASPIS starts cores and resets only through
  PSCI (its ADR 0052), which the Pi's default armstub doesn't offer.
- **The loader** is ours. It does what the UEFI stub in `aspis.efi` does: checks the initial
  image's digest, places the kernel and the root server, writes the boot information (ADR 0041).
- **The device tree:** ASPIS refuses a UART or interrupt controller under `/soc`, where the Pi
  has both. The loader passes a small tree of its own until the kernel reads `ranges`.
- **One artifact:** everything ships in one `boot.img`, in development too, so that signing it
  later changes nothing else.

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

1. **Loader:** ASPIS's "first light" on serial, four cores up: the kernel alone, then with the
   initial image, which the boot information makes optional.
2. **Signed path:** the same `boot.img`, signed with a development key; a changed byte is refused.
3. **Later:** screen, USB storage from the Zero, a TPM.

**Before relying on TF-A:** it warns at boot that its workaround for Cortex-A72 erratum 1319367 is
missing from the build. Find out whether ASPIS needs it.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

**Strip ASPIS's files for loading:** without debug information the kernel goes from 11 MB to
1.3 MB and the initial image from 73 MB to 8.3 MB (production build of `5779efe`). Stripping
changes the image's digests, so the build makes a new image rather than editing one.

## Decided against

- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
