#!/usr/bin/env python3
"""Types at one of the board's serial ports on the USB-C cable, and prints what it says.

  tools/usb.py log 'boot complete' help 'reboot: ' entries
  tools/usb.py console 'Passphrase: ' 'bench otter violin candle' 'storage starts'

The port is log (with the boot monitor's commands), console, or a device's path. Then come, in turn, a text to
wait for (a regular expression, or '' for none) and a line to type, with Enter after it. A line that begins
with ~ is typed as it is, with Python's escapes and no Enter: '~\\x1d' is Control-]. The last text may stand
alone. It gives up after 120 s, or $LIMIT, and then ends with status 1. What is typed isn't printed by this.
"""
import os
import re
import select
import sys
import termios
import time

PORTS = {"log": "/dev/cu.usbmodemaspis1", "console": "/dev/cu.usbmodemaspis3"}


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    port, steps = PORTS.get(sys.argv[1], sys.argv[1]), sys.argv[2:]
    end = time.monotonic() + float(os.environ.get("LIMIT", "120"))
    # The board may still be starting. Its driver may start again, too, and then the port comes back.
    fd, said, at = None, b"", 0

    def look(seconds):
        nonlocal fd, said
        if fd is None:
            try:
                fd = os.open(port, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
                mode = termios.tcgetattr(fd)
                mode[0] = mode[1] = mode[3] = 0
                mode[2] |= termios.CREAD | termios.CLOCAL
                termios.tcsetattr(fd, termios.TCSANOW, mode)
                # A program there may ask anew when somebody comes.
                opened = time.monotonic() + 0.7
                while time.monotonic() < opened:
                    look(0.1)
            except (OSError, termios.error):
                fd = None
                time.sleep(0.2)
                return
        try:
            if select.select([fd], [], [], seconds)[0]:
                got = os.read(fd, 4096)
                if not got:
                    raise OSError
                said += got
        except BlockingIOError:
            pass
        except OSError:
            os.close(fd)
            fd = None

    failed = None
    for n in range(0, len(steps), 2):
        want = steps[n]
        while fd is None or want and not (found := re.search(want.encode(), said[at:])):
            if time.monotonic() > end:
                failed = want or "the port"
                break
            look(0.1)
        if failed:
            break
        if want:
            at += found.end()
        if n + 1 < len(steps):
            line = steps[n + 1]
            octets = line[1:].encode().decode("unicode_escape") if line.startswith("~") else line + "\r"
            for octet in octets.encode("latin1"):
                os.write(fd, bytes([octet]))
                look(0.01)
    last = time.monotonic() + 1
    while not failed and time.monotonic() < last:
        look(0.1)
    text = said.decode("latin1").replace("\r\n", "\n").replace("\r\x1b[K", "\r").replace("\r", "\n")
    print(text)
    if failed:
        sys.exit(f"not seen: {failed}")


main()
