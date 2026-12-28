"""HIDRAW device discovery, 60% key layout table, and feature-report I/O."""

import fcntl
import glob
import os

VID_PID = "00001038:00001620"
REPORT_LEN = 513
CLEAR_LEN = 65
CMD_DIRECT = 0x40
CMD_CLEAR = 0x41

# Physical 60% layout: (HID usage, normalized x 0..1, normalized y 0..1)
# Includes both US Mini keys and ISO 0x32 / 0x64.
LAYOUT = [
    # Row 0 (numbers)
    (0x29, 0.00, 0.00), (0x1E, 0.07, 0.00), (0x1F, 0.14, 0.00), (0x20, 0.21, 0.00),
    (0x21, 0.29, 0.00), (0x22, 0.36, 0.00), (0x23, 0.43, 0.00), (0x24, 0.50, 0.00),
    (0x25, 0.57, 0.00), (0x26, 0.64, 0.00), (0x27, 0.71, 0.00), (0x2D, 0.79, 0.00),
    (0x2E, 0.86, 0.00), (0x2A, 0.96, 0.00),
    # Row 1 (QWERTY)
    (0x2B, 0.02, 0.25), (0x14, 0.11, 0.25), (0x1A, 0.18, 0.25), (0x08, 0.25, 0.25),
    (0x15, 0.32, 0.25), (0x17, 0.39, 0.25), (0x1C, 0.46, 0.25), (0x18, 0.54, 0.25),
    (0x0C, 0.61, 0.25), (0x12, 0.68, 0.25), (0x13, 0.75, 0.25), (0x2F, 0.82, 0.25),
    (0x30, 0.89, 0.25), (0x31, 0.97, 0.25), (0x32, 0.92, 0.50),
    # Row 2 (home)
    (0x39, 0.03, 0.50), (0x04, 0.13, 0.50), (0x16, 0.20, 0.50), (0x07, 0.27, 0.50),
    (0x09, 0.34, 0.50), (0x0A, 0.41, 0.50), (0x0B, 0.48, 0.50), (0x0D, 0.55, 0.50),
    (0x0E, 0.63, 0.50), (0x0F, 0.70, 0.50), (0x33, 0.77, 0.50), (0x34, 0.84, 0.50),
    (0x28, 0.95, 0.50),
    # Row 3 (bottom alpha)
    (0xE1, 0.04, 0.75), (0x64, 0.10, 0.75), (0x1D, 0.16, 0.75), (0x1B, 0.23, 0.75),
    (0x06, 0.30, 0.75), (0x19, 0.38, 0.75), (0x05, 0.45, 0.75), (0x11, 0.52, 0.75),
    (0x10, 0.59, 0.75), (0x36, 0.66, 0.75), (0x37, 0.73, 0.75), (0x38, 0.80, 0.75),
    (0xE5, 0.93, 0.75),
    # Row 4 (mods & space)
    (0xE0, 0.02, 1.00), (0xE3, 0.11, 1.00), (0xE2, 0.20, 1.00), (0x2C, 0.45, 1.00),
    (0xE6, 0.70, 1.00), (0xE7, 0.79, 1.00), (0xF0, 0.88, 1.00), (0xE4, 0.97, 1.00),
]


def hidiocsfeature(length: int) -> int:
    return (3 << 30) | (length << 16) | (ord("H") << 8) | 0x06


def find_device() -> str | None:
    for d in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        try:
            with open(os.path.join(d, "device/uevent"), "r", encoding="utf-8") as f:
                ue = f.read()
            if VID_PID not in ue.upper():
                continue
            with open(os.path.join(d, "device/report_descriptor"), "rb") as f:
                rd = f.read()
            if rd[:3] == b"\x06\xc0\xff":
                return "/dev/" + os.path.basename(d)
        except OSError:
            continue
    return None


def send_frame(fd: int, buf: bytearray) -> None:
    fcntl.ioctl(fd, hidiocsfeature(len(buf)), buf, True)


def send_solid(dev: str, rgb: tuple[int, int, int]) -> None:
    buf = bytearray(REPORT_LEN)
    buf[0] = 0x00
    buf[1] = CMD_DIRECT
    buf[2] = len(LAYOUT)
    r, g, b = rgb
    for i, (k, _, _) in enumerate(LAYOUT):
        o = 3 + i * 4
        buf[o : o + 4] = bytes((k, r, g, b))
    fd = os.open(dev, os.O_RDWR)
    try:
        send_frame(fd, buf)
    finally:
        os.close(fd)


def send_clear(dev: str) -> None:
    buf = bytearray(CLEAR_LEN)
    buf[0] = 0x00
    buf[1] = CMD_CLEAR
    fd = os.open(dev, os.O_RDWR)
    try:
        os.write(fd, buf)
    finally:
        os.close(fd)
