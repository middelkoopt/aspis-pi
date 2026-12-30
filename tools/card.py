#!/usr/bin/env python3
"""Makes what goes on an SD card that the Pi 400 starts from by itself, and says how to write it.

  tools/card.py build/aspis-test disk5     from a boot folder, for the card that the Mac has as disk5
  tools/card.py build/aspis-test bench     for a card in the Pi that was made so before: tools/install.sh

The card gets a GUID Partition Table with a partition for the bootloader (FAT32, 512 MiB, with room for two
systems), which has the folder's config.txt, boot.img and boot.sig, and ASPIS's store (16 GiB), which is empty:
ASPIS formats it, once a person has typed a new passphrase twice. It is laid out as ASPIS's own disk image
(cargo xtask image). Everything on the card is lost.

This writes build/card/front.img and back.img, the table's copy for the card's end, and nothing to the card:
that takes sudo. The commands it prints check that the disk is an external one of the same size.

With bench it makes build/card-bench, a boot folder with bench and the new system, which bench writes into the
bootloader's partition alone. The store stays as it is.
"""
import os
import plistlib
import struct
import subprocess
import sys
import uuid
import zlib

SECTOR = 512
MIB = 2048  # sectors
BOOT = (MIB, 512 * MIB)  # first sector, sectors
STORE = (513 * MIB, 16384 * MIB)
CLEAR = 4 * MIB  # of the store, by whose first blocks ASPIS sees that it is empty
ENTRIES = 32  # sectors

# The kinds are the UEFI specification's and ASPIS's (aspis/crates/gpt); the others are ours, from uuidgen.
EFI_SYSTEM = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
ASPIS_STORE = "a591b5ed-951b-4b8d-b631-926a1281e4ea"
DISK = "7d0f7c1e-52a5-4b0e-9a55-0c3f3c0c8a11"
PARTITIONS = [
    (EFI_SYSTEM, "e1b2c0d4-6d0b-4a5e-8f43-2b7d5a9c1e60", BOOT, "ESP"),
    (ASPIS_STORE, "2f9a6c58-0b1d-4c7e-a3f2-91d4e85b7c03", STORE, "ASPIS store"),
]


def guid(text):
    return uuid.UUID(text).bytes_le


def table(sectors):
    """The first 34 sectors of the card, and the last 33."""
    entries = b"".join(
        guid(kind) + guid(own) + struct.pack("<QQQ", first, first + count - 1, 0) + name.encode("utf-16le").ljust(72, b"\0")
        for kind, own, (first, count), name in PARTITIONS
    ).ljust(ENTRIES * SECTOR, b"\0")

    def header(here, other, at):
        head = struct.pack("<8sIIIIQQQQ16sQIII", b"EFI PART", 0x10000, 92, 0, 0, here, other, ENTRIES + 2,
                           sectors - ENTRIES - 2, guid(DISK), at, 128, 128, zlib.crc32(entries))
        return (head[:16] + struct.pack("<I", zlib.crc32(head)) + head[20:]).ljust(SECTOR, b"\0")

    # One old-style partition over the whole disk, so that no tool takes it for free.
    mbr = b"\0" * 446 + struct.pack("<4sB3sII", b"\0\0\2\0", 0xEE, b"\xff\xff\xff", 1, min(sectors - 1, 2**32 - 1))
    mbr = mbr.ljust(510, b"\0") + b"\x55\xaa"
    last = sectors - 1
    return mbr + header(1, last, 2) + entries, entries + header(last, 1, last - ENTRIES)


def bootloader(folder, image, first):
    """Makes the bootloader's partition at a sector of an image, with a boot folder's files."""
    boot = f"{image}@@{first * SECTOR}"
    env = dict(os.environ, SOURCE_DATE_EPOCH="1767225600", TZ="UTC0")  # as tools/bootimg.sh
    files = [os.path.join(folder, name) for name in ("config.txt", "boot.sig", "boot.img")]
    subprocess.run(["mformat", "-i", boot, "-F", "-T", str(BOOT[1]), "-h", "64", "-s", "32", "-c", "8", "-H", str(BOOT[0]),
                    "-N", "41535049", "-v", "ASPISBOOT", "::"], check=True, env=env)
    subprocess.run(["mcopy", "-i", boot, *files, "::"], check=True, env=env)


def in_use(image):
    """How many sectors of a FAT32 partition count, from its first on: up to the end of the last file."""
    with open(image, "rb") as f:
        head = f.read(SECTOR)
        cluster, reserved, fats = struct.unpack_from("<BHB", head, 13)
        size, = struct.unpack_from("<I", head, 36)
        f.seek(reserved * SECTOR)
        table = struct.unpack(f"<{size * SECTOR // 4}I", f.read(size * SECTOR))
    last = max(n for n, entry in enumerate(table) if entry & 0x0FFFFFFF)
    return reserved + fats * size + (last - 1) * cluster


def for_bench(folder, out):
    image, system = os.path.join(out, "boot.img"), os.path.join(out, "system.bin")
    with open(image, "wb") as f:
        f.truncate(BOOT[1] * SECTOR)
    bootloader(folder, image, 0)
    count = in_use(image)
    with open(image, "rb") as f, open(system, "wb") as to:
        to.write(struct.pack("<8sI", b"ASPISCRD", count).ljust(SECTOR, b"\0"))
        to.write(f.read(count * SECTOR))
    here = os.path.dirname(out)
    subprocess.run([os.path.join(here, "..", "tools", "bootimg.sh"), os.path.join(here, "bench.bin"),
                    os.path.join(here, "card-bench")], check=True, env=dict(os.environ, INITFS=system))


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    folder, disk = sys.argv[1], os.path.basename(sys.argv[2])
    out = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "build", "card")
    os.makedirs(out, exist_ok=True)
    if disk == "bench":
        return for_bench(folder, out)
    info = plistlib.loads(subprocess.run(["diskutil", "info", "-plist", disk], check=True, capture_output=True).stdout)
    if info.get("Internal", True) or not info.get("WholeDisk") or info.get("VirtualOrPhysical") == "Virtual":
        sys.exit(f"{disk} is no external disk")
    octets = info["TotalSize"]
    sectors = octets // SECTOR
    if sectors < STORE[0] + STORE[1] + MIB:
        sys.exit(f"{disk} is too small: {octets} octets")
    front, back = os.path.join(out, "front.img"), os.path.join(out, "back.img")
    first, last = table(sectors)
    with open(back, "wb") as f:
        f.write(last)
    with open(front, "wb") as f:
        f.write(first)
        f.truncate((STORE[0] + CLEAR) * SECTOR)
    bootloader(folder, front, BOOT[0])
    print(f"""{disk}: {info.get("MediaName")}, {octets / 1e9:.0f} GB. To erase it and write the card:

diskutil info -plist {disk} | plutil -extract TotalSize raw - | grep -qx {octets} && \\
diskutil info {disk} | grep -q 'Device Location: *External' && diskutil unmountDisk {disk} && \\
sudo sh -c 'dd if={front} of=/dev/r{disk} bs=4m && dd if={back} of=/dev/r{disk} bs=512 seek={sectors - ENTRIES - 1}' && \\
diskutil eject {disk}""")


if __name__ == "__main__":
    main()
