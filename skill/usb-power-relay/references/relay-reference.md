# USB Power Relay — reference (loaded on demand)

Deep detail for the `usb-power-relay` skill. The SKILL.md workflow uses the
`usbrelay` CLI; drop to these when you need the raw protocol, a manual command,
the autonomous loop, or to debug USB pass-through.

## Raw HID protocol

This is a **USB HID** relay (VID `0x5131`, PID `0x2007`), not a serial/CDC
device. It presents a `/dev/hidrawN` node. Commands are 4-byte HID output
reports, no report-ID prefix:

| Action | Bytes | Checksum |
|--------|-------|----------|
| Energize coil (relay ON) | `A0 01 01 A2` | `A0+01+01 = A2` |
| De-energize coil (relay OFF) | `A0 01 00 A1` | `A0+01+00 = A1` |

General form: `A0 <channel> <state> <checksum>`, checksum = `(A0+channel+state) &
0xFF`. For a multi-channel board, `channel` is `01`, `02`, … and `state` is `01`
(on) / `00` (off). `usbrelay raw <bytes…>` sends arbitrary frames and warns on a
bad checksum.

Remember the **NC wiring inversion** (see SKILL.md): coil ON = target power OFF.

## Manual one-liners (no package)

Find the hidraw node for this VID:PID:
```bash
# dmesg shows the HID id (hex) on insertion:
dmesg | grep -i 'hid.*5131:2007'
# resolve VID:PID -> /dev/hidrawN:
ls $(find /sys/devices -iname '*:5131:2007.*')/hidraw   # -> hidrawN
# or enumerate:
for h in /sys/class/hidraw/hidraw*; do
  printf '%s ' "$h"; grep -h HID_ID "$h/device/uevent"; done
```

Send commands directly (needs root or the udev rule):
```bash
printf '\xA0\x01\x01\xA2' > /dev/hidraw1   # energize coil  (NC: target OFF)
printf '\xA0\x01\x00\xA1' > /dev/hidraw1   # de-energize    (NC: target ON)
```
`printf` is safer than `echo -e` across shells. These are exactly what
`usbrelay coil-on` / `coil-off` do.

## Non-root access (udev rule)

`udev/90-usb-relay.rules`:
```
KERNEL=="hidraw*", ATTRS{idVendor}=="5131", ATTRS{idProduct}=="2007", MODE="0660", GROUP="dialout", TAG+="uaccess"
```
Install:
```bash
sudo cp udev/90-usb-relay.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=hidraw
```
Note `idVendor`/`idProduct` in udev are the **hex** digits `5131`/`2007`.

## Autonomous boot-interrupt loop

Combine the relay (timing) with the serial console (the interrupt key) to catch
a U-Boot autoboot window hands-free. Learn the exact interrupt key and baud from
a captured boot first. Example against `/dev/ttyUSB0` @ 115200 where a bare
newline interrupts (needs `pyserial` for the console half: `pip install pyserial`):

```bash
PORT=/dev/ttyUSB0 ; BAUD=115200 ; RELAY_OFF=4

# 1) Flood the console with the interrupt key in the background.
python3 - "$PORT" "$BAUD" <<'PY' &
import serial, sys, time
port, baud = sys.argv[1], int(sys.argv[2])
ser = serial.Serial(port, baud, timeout=0.1)
end = time.time() + 20          # spam for 20s to cover the boot window
while time.time() < end:
    ser.write(b'\r\n')          # <-- change to b'\x03' (Ctrl-C), b'\x1b' (Esc), etc.
    time.sleep(0.02)
PY
SPAM=$!

# 2) Force a clean cold boot right after the flood starts.
usbrelay power-cycle --off-seconds "$RELAY_OFF"

# 3) Let the flood finish landing on the autoboot prompt.
wait $SPAM
```
Then confirm you're at the bootloader prompt and inject `init=/bin/sh` bootargs
(`uart-uboot-interrupt`). If you missed the window, re-run — looping is the point.

## Multiple relays / disambiguation

If several HID relays are attached they share VID:PID, so `detect` returns the
first. Pin one explicitly:
```bash
usbrelay -d /dev/hidraw2 power-cycle
```
Map nodes to physical relays by toggling one and watching which load switches, or
by their USB topology (`/sys/class/hidraw/hidrawN/device` → the port path).

## VMware / USB HID pass-through (hard-won)

Getting this module into a VMware Linux guest is the usual battle:

1. **It's HID, not serial.** On a Windows host it appears under **Human Interface
   Devices** (`VID_5131&PID_2007`), **never** under "Ports (COM & LPT)". Don't
   look for a COM port.
2. **VMware hides HID devices from pass-through by default.** They won't appear in
   *VM → Removable Devices* until you enable, in **VM → Settings → USB
   Controller**, the box **"Show all USB input devices."**
3. **"Driver error" on connect → restart the VMware USB Arbitration Service** on
   the host (`services.msc`), then reconnect to the VM.
4. **Connect to the virtual machine**, not the host, on the pop-up.
5. **USB controller compatibility:** this is a full-speed USB-1.1/2.0 device; if
   flaky on a pure USB-3.1 virtual controller, set VM USB compatibility to USB 2.0.
6. **VID/PID are hex.** "5131 / 2007" means `0x5131` / `0x2007`, not decimal.
   Match via `/sys/class/hidraw/*/device/uevent`'s
   `HID_ID=0003:00005131:00002007`.

## Load / rating notes

- The relay switches but does not limit current. Keep the load within the board's
  printed contact rating (commonly 10A/250VAC or 10A/30VDC).
- Contacts arc on break under load (a visible spark switching a lamp is normal) —
  avoid high-frequency switching of heavy or inductive loads.
- For embedded targets, prefer switching the **low-voltage DC supply** over mains.
