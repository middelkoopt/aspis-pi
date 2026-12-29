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

1. **The tests in QEMU take a newer QEMU's file name:** a commit on `rpi4-boot`, which stands by itself
   (`37576620`). Before it is offered, the whole set of boots runs on Homebrew's QEMU.
2. **The kernel reads addresses through a bus's `ranges`,** so that it takes the Pi's own `/soc`. ASPIS's
   plan for the Pi 4 (its chunk C63) meets the same tree under UEFI, so this changes no decision.
3. **The decision to allow a boot without UEFI** (its ADRs 0006 and 0041), for Nicole Roy to take. The
   human raises it once there is solid progress to show, such as drivers.
4. **The loader,** with the code it shares with the UEFI stub moved to a crate of its own.
5. **The drivers.** `rng200` is of use under UEFI too, once ASPIS finds devices under `/soc`: its device
   manager looks only at children of `/`. With it go edits to ADR 0075 (the list of drivers) and ADR
   0076 (what is still open for the Pi 4).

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

1. **A disk, the SD card:** storage waits for a block driver ([how far ASPIS
   gets](docs/aspis.md#how-far-aspis-gets-on-a-pi-400)). The human has a card of 128 GB for it, which may
   be erased. From source only, *untested*:
   - **It is one controller,** `mmc@7e340000` (`brcm,bcm2711-emmc2`). A disk on USB would need PCIe, the
     USB controller behind it, USB itself and its disks: four drivers.
   - **The storage server waits for the entry `virtio-blk` by name,** and speaks `aspis.block` to it.
   - **It gets the disk's key from the boot stub,** which makes it from a passphrase that a person types
     (ADR 0097). Our loader asks for none and hands over no key.
   - **Its store is a partition of its own** on the disk, by a GUID of ASPIS's.
2. **Signed path:** the same `boot.img`, signed with a development key; a changed byte is refused.
3. **Review against ASPIS's bar:** fuzz targets for what the loader parses, its `unsafe` code, the
   digest check, signing, repeatable builds, and what is trusted without being checked (the Pi's
   firmware, TF-A).
4. **Later:** screen, network, USB storage from the Zero, a TPM.

**JTAG comes in at the first silent failure,** not before: serial may be enough.

**The initial image is loaded as ASPIS builds it,** 73 MB, 65 of them debug information, so that what
is tested is what ASPIS makes. It costs about 8 s a load. Stripped programs would need a new image,
with new digests.

## Decided against

- **QEMU's `raspi4b` machine:** its accuracy is doubtful, and the real board is the target.
  Logic that needs no hardware gets ordinary host tests.
