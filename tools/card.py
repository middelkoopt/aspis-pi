#!/usr/bin/env python3
"""Makes what goes on an SD card that the Pi 400 starts from by itself: two systems, a and b, a recovery system, and
ASPIS's store.

  tools/card.py disk5 recovery=build/bench a=build/aspis-test normal=a     a new card, which the Mac has as disk5
  tools/card.py bench idle=build/aspis-test                                for the card in the Pi: tools/install.sh
  tools/card.py bench recovery=build/bench a=build/aspis-test b=build/aspis-test normal=a

A system is a boot folder's config.txt, boot.img and boot.sig. The card gets a GUID Partition Table with

  1  recovery, FAT32, 64 MiB: a system for when neither of the others starts, and autoboot.txt, which says which of
     them the bootloader starts, and which it tries once when it is asked to
  2  ASPIS's store, 16 GiB, behind the others: ASPIS formats it, once a person has typed a new passphrase twice
  3  a, and 4  b, FAT32, 224 MiB each; 2 and 3 to the bootloader, which doesn't count the store

For a disk this writes build/card/front.img and back.img, the table's copy for the card's end, and nothing to the card:
that takes sudo. The commands it prints check that the disk is an external one of the same size. Everything on the card
is lost.

For bench it makes build/card-bench, a boot folder with bench and what was named, which bench writes to the card. The
rest of the card stays as it is. idle= is for whichever of a and b isn't the normal one. With recovery= it writes the
partition table too, which leaves the store in place.
"""
import os
import plistlib
import re
import struct
import subprocess
import sys
import uuid
import zlib

SECTOR = 512
MIB = 2048  # sectors
RECOVERY = (MIB, 64 * MIB)  # first sector, sectors
STORE = (513 * MIB, 16384 * MIB)
A = (65 * MIB, 224 * MIB)
B = (289 * MIB, 224 * MIB)
CLEAR = 4 * MIB  # of the store, by whose first blocks ASPIS sees that it is empty
ENTRIES = 32  # sectors

# The kinds are the UEFI specification's and ASPIS's (aspis/crates/gpt); the others are ours, from uuidgen.
EFI_SYSTEM = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
ASPIS_STORE = "a591b5ed-951b-4b8d-b631-926a1281e4ea"
DISK = "7d0f7c1e-52a5-4b0e-9a55-0c3f3c0c8a11"
PARTITIONS = [  # bench wants the store to be the second
    (EFI_SYSTEM, "e1b2c0d4-6d0b-4a5e-8f43-2b7d5a9c1e60", RECOVERY, "recovery"),
    (ASPIS_STORE, "2f9a6c58-0b1d-4c7e-a3f2-91d4e85b7c03", STORE, "ASPIS store"),
    (EFI_SYSTEM, "8c3e5b72-41f6-4d19-b0a8-5f27c6d9e314", A, "ASPIS a"),
    (EFI_SYSTEM, "d47a1f09-9b2c-4e85-8d63-0ae1b75c42f8", B, "ASPIS b"),
]
NUMBER = {"a": 2, "b": 3}  # the bootloader counts only the partitions of its own kind
PLACE = {"recovery": RECOVERY, "a": A, "b": B, "idle": (0, A[1])}  # bench knows where
CHOICE = 4099  # the sector of autoboot.txt, the first file of its partition; bench has it too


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


def choice(normal):
    """autoboot.txt, which is always one sector long, so that another choice is one write."""
    other = "b" if normal == "a" else "a"
    text = f"[all]\ntryboot_a_b=1\nboot_partition={NUMBER[normal]}\n[tryboot]\nboot_partition={NUMBER[other]}\n"
    return text.encode().ljust(SECTOR, b"\n")


def file_system(name, folder, image, first, normal):
    """Makes a partition's file system at a sector of an image, with a boot folder's files."""
    at = f"{image}@@{first * SECTOR}"
    env = dict(os.environ, SOURCE_DATE_EPOCH="1767225600", TZ="UTC0")  # as tools/bootimg.sh
    # FAT32 wants 65525 clusters at least.
    subprocess.run(["mformat", "-i", at, "-F", "-T", str(PLACE[name][1]), "-h", "64", "-s", "32",
                    "-c", "1" if name == "recovery" else "4", "-H", str(PLACE[name][0]), "-N", "41535049", "-v",
                    "RECOVERY" if name == "recovery" else "SYSTEM", "::"], check=True, env=env)
    if name == "recovery":  # first, so its place is always the same
        subprocess.run(["mcopy", "-i", at, "-", "::autoboot.txt"], input=choice(normal), check=True, env=env)
    files = [os.path.join(folder, file) for file in ("config.txt", "boot.sig", "boot.img")]
    subprocess.run(["mcopy", "-i", at, *files, "::"], check=True, env=env)


def fat(f, first):
    """A FAT32 partition's sectors before its clusters, the sectors of a cluster, and its table."""
    f.seek(first * SECTOR)
    head = f.read(SECTOR)
    cluster, reserved, fats = struct.unpack_from("<BHB", head, 13)
    size, = struct.unpack_from("<I", head, 36)
    f.seek((first + reserved) * SECTOR)
    return reserved + fats * size, cluster, struct.unpack(f"<{size * SECTOR // 4}I", f.read(size * SECTOR))


def for_bench(parts, normal, out):
    image, system = os.path.join(out, "part.img"), os.path.join(out, "system.bin")
    pieces = []  # first sector on the card, and the octets
    for name, folder in parts.items():
        with open(image, "wb") as f:
            f.truncate(PLACE[name][1] * SECTOR)
        file_system(name, folder, image, 0, normal or "a")
        with open(image, "rb") as f:
            before, cluster, table_ = fat(f, 0)
            last = max(n for n, entry in enumerate(table_) if entry & 0x0FFFFFFF)
            f.seek(0)
            pieces.append((PLACE[name][0], f.read((before + (last - 1) * cluster) * SECTOR)))
            at = (CHOICE - RECOVERY[0]) * SECTOR
            if name == "recovery" and pieces[-1][1][at:at + SECTOR] != choice(normal or "a"):
                sys.exit("autoboot.txt isn't where bench looks for it")
    if "recovery" in parts:
        front, back = table(card_in_the_pi())
        pieces += [(card_in_the_pi() - ENTRIES - 1, back), (1, front[SECTOR:])]
    elif normal:
        pieces.append((CHOICE, choice(normal)))
    with open(system, "wb") as to:
        head = b"ASPISCR2" + struct.pack("<I", len(pieces))
        for first, octets in pieces:
            head += struct.pack("<II", first, len(octets) // SECTOR)
        to.write(head.ljust(SECTOR, b"\0") + b"".join(octets for _, octets in pieces))
    here = os.path.dirname(out)
    subprocess.run([os.path.join(here, "..", "tools", "bootimg.sh"), os.path.join(here, "bench.bin"),
                    os.path.join(here, "card-bench")], check=True, env=dict(os.environ, INITFS=system))


def card_in_the_pi():
    """How many sectors the card in the Pi has, by the last word of a program there."""
    here = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
    with open(os.path.join(here, "build", "pi400.log"), "rb") as f:
        said = re.findall(rb"an SD card of (\d+) sectors|\] +(\d+) sectors of 512 octets", f.read())
    if not said:
        sys.exit("the log doesn't say how large the card is: s at bench does")
    return int(said[-1][0] or said[-1][1])


def main():
    if len(sys.argv) < 3 or not all("=" in arg for arg in sys.argv[2:]):
        sys.exit(__doc__)
    disk, parts = os.path.basename(sys.argv[1]), dict(arg.split("=", 1) for arg in sys.argv[2:])
    normal = parts.pop("normal", None)
    if normal not in (None, "a", "b") or not set(parts) <= set(PLACE):
        sys.exit(__doc__)
    out = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "build", "card")
    os.makedirs(out, exist_ok=True)
    if disk == "bench":
        return for_bench(parts, normal, out)
    if "recovery" not in parts or normal not in parts or "idle" in parts:
        sys.exit("a new card needs recovery=, and the system that is the normal one")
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
    for name, folder in parts.items():
        file_system(name, folder, front, PLACE[name][0], normal)
    print(f"""{disk}: {info.get("MediaName")}, {octets / 1e9:.0f} GB. To erase it and write the card:

diskutil info -plist {disk} | plutil -extract TotalSize raw - | grep -qx {octets} && \\
diskutil info {disk} | grep -q 'Device Location: *External' && diskutil unmountDisk {disk} && \\
sudo sh -c 'dd if={front} of=/dev/r{disk} bs=4m && dd if={back} of=/dev/r{disk} bs=512 seek={sectors - ENTRIES - 1}' && \\
diskutil eject {disk}""")


if __name__ == "__main__":
    main()
