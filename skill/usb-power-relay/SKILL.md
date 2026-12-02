---
name: usb-power-relay
description: This skill should be used to power-cycle, hard-reboot, or cut power to an IoT/embedded target under test using a USB-controlled power relay — especially for autonomous, repeatable power cycling to catch a bootloader autoboot countdown (U-Boot breakout), recover a hung device, or force a cold boot without touching the hardware. Triggers on "power cycle", "power-cycle the device", "reboot the target", "hard reset", "cut power", "USB relay", "power relay", "hidraw relay", "catch the boot", "cold boot", "autonomous reboot".
---

# USB Power Relay — Autonomous Power-Cycling

Drive a USB-controlled power relay to cut and restore power to a target device
under test. The headline use is **catching a bootloader countdown**: power-cycle
the target on demand while a serial console listens, so you can interrupt U-Boot
autoboot reliably instead of racing a physical power switch by hand.

This skill ships inside the standalone **usbrelay-powercycler** bundle, which
also works as a plain CLI outside any AI session. For getting a serial console
up and for bootloader-to-root once you've caught the prompt, use the companion
skills `uart-serial-interaction` and `uart-uboot-interrupt` if they're installed
(they ship with the `iot-pentest-mcp` project).

## The hardware this skill drives

A 1-channel USB **HID** relay module (not a serial/CDC device):

- USB **VID `0x5131` / PID `0x2007`** — appears in `dmesg` as `[HID 5131:2007]`
  and as a `/dev/hidrawN` node (NOT `/dev/ttyUSB*`).
- 4-byte commands written as HID output reports (checksum = low byte of the sum
  of the first 3 bytes):
  - Energize coil (relay ON): `A0 01 01 A2`
  - De-energize coil (relay OFF): `A0 01 00 A1`
- Fire-and-forget: the module does **not** report state back. Track the last
  commanded state yourself.

Control it with the bundled CLI, which hides all of the above: `usbrelay`
(installed via `pip`/`pipx`) or `python3 -m usbrelay` from the repo.

## Device power vs coil state — THE critical detail

A **normally closed (NC)** rig powers the target when the coil is **idle
(de-energized)**. Energizing the coil **opens** the contact and **cuts** power.
So coil state is *inverted* relative to device power:

| Intent | Coil | Command sent | NC result |
|--------|------|--------------|-----------|
| Target **ON** | de-energized | `A0 01 00 A1` | contact closed → powered |
| Target **OFF** | energized | `A0 01 01 A2` | contact open → unpowered |

Always think and speak in **device power** (`power-on` / `power-off` /
`power-cycle`), never raw coil state. `usbrelay` does this translation via
`--wiring nc` (default); a normally-open rig uses `--wiring no`.

**Fail-safe:** with NC wiring, if USB drops or the controlling process dies
mid-cut, the coil de-energizes and the target powers **back on**. The safe
resting state is "target running".

## When to Use

- You need to interrupt a bootloader countdown but can't react fast enough with a
  manual power switch — automate the cut/restore and spam the interrupt key.
- A target has hung or needs a clean cold boot between test iterations, and you
  want it scripted/repeatable.
- You want unattended, looped power cycles (fuzzing recovery, boot-glitch timing).

## When NOT to Use

- The target can be rebooted in software (SSH `reboot`, web UI, a reset GPIO) —
  do that; it's cleaner than yanking power.
- The load exceeds the relay's printed contact rating. Don't switch mains loads
  you haven't confirmed are in spec.
- You need to interrupt autoboot but have no serial console yet → get the console
  working first; the relay only gives you the *timing*, not the console.

## Safety First

- **Know your load.** The relay switches but doesn't limit current. Confirm the
  target's V/A is within the module's printed contact rating. Contacts arc on
  break under load — fine occasionally, bad at high frequency into heavy loads.
- **Mains = real hazard.** Prefer switching the low-voltage DC side (barrel jack /
  USB power lead) over mains where you can.
- **NC fail-safe** leaves the target powered on an unexpected disconnect — good
  for keeping a device alive, but you can't rely on "USB unplug = target off".

## Setup (one time per host)

### 1. Confirm the relay enumerated
```bash
usbrelay detect          # or: python3 -m usbrelay detect
```
Expect `/dev/hidraw1  vid=5131 pid=2007 HID 5131:2007 <== RELAY MATCH`. If
nothing matches, see **VMware / USB pass-through** in
`references/relay-reference.md` — this HID device is hidden from VMware's menu by
default and needs "Show all USB input devices" enabled.

### 2. Grant non-root access
```bash
sudo cp udev/90-usb-relay.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=hidraw
```
(Be in the `dialout` group.) Without the rule, run `usbrelay` with `sudo`.

## Workflow

### Basic control
```bash
usbrelay power-off                      # cut power to target
usbrelay power-on                       # restore power
usbrelay power-cycle --off-seconds 3    # cut, wait, restore (one shot)
```
Add `--wiring no` for a normally-open rig; `-d /dev/hidrawN` to pin a node.
`coil-on`/`coil-off`/`raw` bypass the wiring translation.

### Autonomous U-Boot breakout (the main event)
Drive the relay and serial console together — power-cycle, then immediately flood
the console with the interrupt key. Full recipe in
`references/relay-reference.md` → "Autonomous boot-interrupt loop". In outline:

1. Open the serial console and start writing the interrupt key continuously
   (often a bare newline, Esc, or Ctrl-C — learn the exact key from a captured
   boot).
2. `usbrelay power-cycle --off-seconds 4` to force a clean cold boot.
3. The flood lands during the autoboot window → you drop to the bootloader
   prompt. Hand off to `uart-uboot-interrupt` for `init=/bin/sh`.
4. Missed the window? Power-cycle again — looping is the whole point.

## Verification

- `usbrelay detect` prints the relay's `/dev/hidrawN` with `vid=5131 pid=2007`
  and `RELAY MATCH`.
- A `power-off` audibly clicks the relay and the target goes dark; `power-on`
  clicks again and it boots. Bench-test against a lamp/LED first — confirm OFF
  corresponds to `power-off`, not the reverse. If reversed, use `--wiring no`.
- During an autonomous breakout, the serial capture shows the boot restart right
  after `power-cycle`, and the autoboot countdown gets interrupted.

## References

- `references/relay-reference.md` — raw HID protocol, manual `hidraw` one-liners,
  the full autonomous boot-interrupt loop, multi-relay handling, and the VMware /
  USB HID pass-through troubleshooting that got this device working.
- Bundle root `README.md` — install, packaging, and standalone usage.
- Companion skills (from `iot-pentest-mcp`, if installed): `uart-serial-interaction`,
  `uart-uboot-interrupt`.
