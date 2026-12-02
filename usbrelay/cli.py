#!/usr/bin/env python3
"""
usbrelay — control a USB-HID power relay for autonomous power-cycling of
IoT/embedded targets (e.g. power-cycling to catch a U-Boot autoboot countdown
and interrupt it).

Hardware this was written for
-----------------------------
A 1-channel USB *HID* relay module (NOT a serial/CDC device):
    USB VID 0x5131  PID 0x2007   (shows in dmesg as "[HID 5131:2007]")
    Energize coil  (relay ON) : A0 01 01 A2
    De-energize    (relay OFF): A0 01 00 A1
    (checksum = sum of first 3 bytes, low byte)

The module enumerates as a raw HID device at /dev/hidrawN. Commands are written
as 4-byte HID output reports (no report-ID prefix), equivalent to:
    printf '\\xA0\\x01\\x01\\xA2' > /dev/hidrawN   # energize
    printf '\\xA0\\x01\\x00\\xA1' > /dev/hidrawN   # de-energize

DEVICE-POWER vs COIL state  (READ THIS)
---------------------------------------
With a NORMALLY CLOSED (NC) rig, the target is powered when the coil is
DE-energized (idle). Energizing the coil OPENS the contact and CUTS power, so
coil state is INVERTED relative to device power:

    wiring = nc (default):
        device ON   -> coil OFF -> send A0 01 00 A1
        device OFF  -> coil ON  -> send A0 01 01 A2
    wiring = no:
        device ON   -> coil ON  -> send A0 01 01 A2
        device OFF  -> coil OFF -> send A0 01 00 A1

Fail-safe (nc): if USB drops or this process dies mid-energize, the coil
de-energizes and the target powers back ON.

These modules are fire-and-forget and do NOT reliably report state, so this tool
tracks the last commanded state locally rather than reading it back.

Permissions
-----------
/dev/hidraw* is root-only by default. Either run with sudo, or install the udev
rule (udev/90-usb-relay.rules) so your user (in group 'dialout') can write it.
"""
import argparse
import glob
import os
import sys
import time

__all__ = [
    "RELAY_VID", "RELAY_PID", "CMD_COIL_ON", "CMD_COIL_OFF",
    "detect_node", "device_power", "power_cycle", "coil", "send", "main",
]

RELAY_VID = 0x5131
RELAY_PID = 0x2007

CMD_COIL_ON = bytes([0xA0, 0x01, 0x01, 0xA2])    # energize
CMD_COIL_OFF = bytes([0xA0, 0x01, 0x00, 0xA1])   # de-energize


def _checksum_ok(frame: bytes) -> bool:
    return len(frame) == 4 and (sum(frame[:3]) & 0xFF) == frame[3]


def _hid_ids(hidraw_sys: str):
    """Return (vid, pid, name) for a /sys/class/hidraw/hidrawN path, or None."""
    uevent = os.path.join(hidraw_sys, "device", "uevent")
    try:
        with open(uevent) as fh:
            data = fh.read()
    except OSError:
        return None
    vid = pid = None
    name = ""
    for line in data.splitlines():
        if line.startswith("HID_ID="):
            parts = line.split("=", 1)[1].split(":")
            if len(parts) == 3:
                try:
                    vid = int(parts[1], 16)
                    pid = int(parts[2], 16)
                except ValueError:
                    pass
        elif line.startswith("HID_NAME="):
            name = line.split("=", 1)[1]
    return (vid, pid, name)


def detect_node(vid: int = RELAY_VID, pid: int = RELAY_PID, verbose: bool = False):
    """Return /dev/hidrawN for the first matching relay, or None.

    Linux only: resolves VID/PID via /sys/class/hidraw/*/device/uevent.
    """
    if not glob.glob("/sys/class/hidraw/hidraw*") and not sys.platform.startswith("linux"):
        if verbose:
            print("  (hidraw lookup is Linux-only; this host is "
                  f"{sys.platform})", file=sys.stderr)
    match = None
    rows = []
    for sysnode in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        dev = "/dev/" + os.path.basename(sysnode)
        info = _hid_ids(sysnode)
        if not info:
            continue
        v, p, name = info
        is_match = (v == vid and p == pid)
        rows.append((dev, v, p, name, is_match))
        if is_match and match is None:
            match = dev
    if verbose:
        if not rows:
            print("  (no /dev/hidraw* devices present)", file=sys.stderr)
        for dev, v, p, name, is_match in rows:
            vs = f"{v:04x}" if v is not None else "----"
            ps = f"{p:04x}" if p is not None else "----"
            tag = " <== RELAY MATCH" if is_match else ""
            print(f"  {dev:16} vid={vs} pid={ps} {name}{tag}", file=sys.stderr)
    return match


def send(node: str, frame: bytes, label: str) -> None:
    try:
        fd = os.open(node, os.O_WRONLY)
    except PermissionError:
        raise SystemExit(
            f"permission denied writing {node} — run with sudo or install the "
            f"udev rule (udev/90-usb-relay.rules)")
    except FileNotFoundError:
        raise SystemExit(f"no such device: {node}")
    try:
        os.write(fd, frame)
    finally:
        os.close(fd)
    print(f"[{node}] {label}: wrote {frame.hex(' ').upper()}")


def coil(node: str, energize: bool) -> None:
    send(node, CMD_COIL_ON if energize else CMD_COIL_OFF,
         "coil ON (energize)" if energize else "coil OFF (de-energize)")


def device_power(node: str, on: bool, wiring: str = "nc") -> None:
    """Set TARGET power on/off, honoring wiring mode ('nc' or 'no')."""
    energize = (not on) if wiring == "nc" else on
    state = "ON" if on else "OFF"
    print(f"[{node}] DEVICE POWER -> {state}  (wiring={wiring}, "
          f"coil={'ON' if energize else 'OFF'})")
    coil(node, energize)


def power_cycle(node: str, wiring: str = "nc", off_seconds: float = 3.0) -> None:
    print(f"[{node}] POWER-CYCLE: cutting power for {off_seconds}s ...")
    device_power(node, on=False, wiring=wiring)
    time.sleep(off_seconds)
    device_power(node, on=True, wiring=wiring)
    print(f"[{node}] POWER-CYCLE complete — target repowered.")


def _resolve(node_arg):
    node = node_arg or detect_node()
    if not node:
        raise SystemExit(
            "No hidraw node given and relay not auto-detected. Plug it in "
            "(on VMware, enable 'Show all USB input devices') or pass -d.")
    return node


def build_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(prog="usbrelay",
                                 description="USB-HID power-relay control")
    ap.add_argument("-d", "--hidraw",
                    help="hidraw node (default: auto-detect by VID/PID)")
    ap.add_argument("--wiring", choices=["nc", "no"], default="nc",
                    help="relay contact wiring (default nc: target powered when coil idle)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("detect", help="list hidraw devices and identify the relay")
    sub.add_parser("power-on", help="restore power to the target")
    sub.add_parser("power-off", help="cut power to the target")
    pc = sub.add_parser("power-cycle", help="cut power, wait, restore")
    pc.add_argument("--off-seconds", type=float, default=3.0)
    sub.add_parser("coil-on", help="raw: energize coil (ignores wiring)")
    sub.add_parser("coil-off", help="raw: de-energize coil (ignores wiring)")
    rw = sub.add_parser("raw", help="send arbitrary hex bytes")
    rw.add_argument("bytes", nargs="+", help="hex bytes, e.g. A0 01 01 A2")
    return ap


def main(argv=None) -> int:
    args = build_parser().parse_args(argv)

    if args.cmd == "detect":
        print("Scanning hidraw devices for relay "
              "(VID 0x5131 / PID 0x2007):", file=sys.stderr)
        node = detect_node(verbose=True)
        if node:
            print(node)
            return 0
        print("No matching relay found.", file=sys.stderr)
        return 2

    node = _resolve(args.hidraw)

    if args.cmd == "power-on":
        device_power(node, on=True, wiring=args.wiring)
    elif args.cmd == "power-off":
        device_power(node, on=False, wiring=args.wiring)
    elif args.cmd == "power-cycle":
        power_cycle(node, args.wiring, args.off_seconds)
    elif args.cmd == "coil-on":
        coil(node, energize=True)
    elif args.cmd == "coil-off":
        coil(node, energize=False)
    elif args.cmd == "raw":
        frame = bytes(int(b, 16) for b in args.bytes)
        if len(frame) == 4 and not _checksum_ok(frame):
            print(f"warning: checksum byte {frame[3]:#04x} != "
                  f"{(sum(frame[:3]) & 0xFF):#04x}", file=sys.stderr)
        send(node, frame, "raw")
    return 0


if __name__ == "__main__":
    sys.exit(main())
