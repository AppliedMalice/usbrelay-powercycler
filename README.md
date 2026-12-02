# usbrelay-powercycler

Control a cheap **USB-HID power relay** to cut and restore power to a device
under test — from the command line, a script, or (optionally) as a Claude Code
**skill**. The headline use is **catching a bootloader autoboot countdown**:
power-cycle a target on demand while a serial console listens, so you can
interrupt U-Boot reliably instead of racing a physical power switch by hand.

It also covers the everyday jobs: hard-reboot a wedged device, force a clean
cold boot between test iterations, or script unattended power-cycle loops.

> **Status:** the relay control (detect / power-on / power-off / power-cycle) is
> verified working on Linux against this exact module. The autonomous
> boot-interrupt loop is assembled from verified primitives but should be shaken
> out against a live booting target. **No license is set yet** — see
> [License](#license).

---

## The hardware

A 1-channel USB **HID** relay module (not a serial/CDC device):

- USB **VID `0x5131` / PID `0x2007`** — appears in `dmesg` as `[HID 5131:2007]`
  and as a `/dev/hidrawN` node (**not** `/dev/ttyUSB*`).
- 9600-era protocol, but delivered as 4-byte **HID output reports** (checksum =
  low byte of the sum of the first three bytes):

  | Action | Bytes | Checksum |
  |--------|-------|----------|
  | Energize coil (relay ON) | `A0 01 01 A2` | `A0+01+01 = A2` |
  | De-energize coil (relay OFF) | `A0 01 00 A1` | `A0+01+00 = A1` |

- Fire-and-forget: the module does **not** report state back. The tool tracks the
  last commanded state for you.

> The vendor quotes the IDs as "5131 / 2007" — these are **hex** (`0x5131` /
> `0x2007`), not decimal. Reading them as decimal sends you hunting for the wrong
> device.

### Device power vs coil state — the one thing to get right

If the rig is wired **normally closed (NC)**, the target is powered when the coil
is **idle (de-energized)**; energizing the coil **opens** the contact and **cuts**
power. So coil state is *inverted* relative to device power:

| You want | Coil | Command | NC result |
|----------|------|---------|-----------|
| Target **ON** | de-energized | `A0 01 00 A1` | contact closed → powered |
| Target **OFF** | energized | `A0 01 01 A2` | contact open → unpowered |

`usbrelay` hides this: you say `power-on` / `power-off` / `power-cycle` and it
does the right thing for `--wiring nc` (default) or `--wiring no` (normally-open).

**NC fail-safe:** if USB drops or the controlling process dies mid-cut, the coil
de-energizes and the target powers **back on**. The safe resting state is
"target running".

### Printed case

The bare module has exposed contacts right next to its USB plug and shorts
easily on a bench. A 3D-printable enclosure is in
[`hardware/case/`](hardware/case/): two parts held by four M3 screws into
heat-set inserts, with insulated access to the terminal screws. Print files,
hardware list, print settings and assembly steps are in
[`hardware/README.md`](hardware/README.md#3d-printed-case).

![Printed case](hardware/case/case_v3_preview.png)

---

## Install

Requires **Python 3.7+** on **Linux** (control is via `/dev/hidraw*`). No
third-party dependencies — pure standard library.

### Run without installing (clone and go)
```bash
git clone https://github.com/AppliedMalice/usbrelay-powercycler.git
cd usbrelay-powercycler
python3 -m usbrelay detect
```

### Install the `usbrelay` command
```bash
pipx install .        # recommended: isolated, puts 'usbrelay' on your PATH
# or
pip install --user .
```

### Grant non-root access (so you don't need sudo)
`/dev/hidraw*` is root-only by default. Install the udev rule once:
```bash
sudo cp udev/90-usb-relay.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=hidraw
```
You must be in the `dialout` group (`id -nG | grep dialout`). Without the rule,
run `usbrelay` with `sudo`.

---

## Usage

```bash
usbrelay detect                          # find the relay's /dev/hidrawN
usbrelay power-off                       # cut power to the target
usbrelay power-on                        # restore power
usbrelay power-cycle --off-seconds 3     # cut, wait, restore (one shot)

usbrelay --wiring no power-cycle         # normally-open rig
usbrelay -d /dev/hidraw2 power-cycle     # pin a specific node (multiple relays)

usbrelay coil-on                         # raw: energize coil (ignores wiring)
usbrelay coil-off                        # raw: de-energize coil
usbrelay raw A0 01 01 A2                 # send arbitrary bytes (warns on bad checksum)
```

(Equivalently, `python3 -m usbrelay <args>` without installing.)

### Use it from Python
```python
from usbrelay import detect_node, power_cycle
node = detect_node()                     # '/dev/hidraw1'
power_cycle(node, wiring="nc", off_seconds=4)
```

### No-dependency fallback (no Python package at all)
```bash
printf '\xA0\x01\x01\xA2' > /dev/hidraw1   # energize  (NC: target OFF)
printf '\xA0\x01\x00\xA1' > /dev/hidraw1   # de-energize (NC: target ON)
```

---

## Catching a U-Boot countdown (the main event)

The timing problem: you must hit the interrupt key during a 1–3 s autoboot window
right after power-on. Solve it by driving the relay and the serial console
together — start flooding the console with the interrupt key, then power-cycle.
A worked loop is in [`skill/usb-power-relay/references/relay-reference.md`](skill/usb-power-relay/references/relay-reference.md)
→ "Autonomous boot-interrupt loop".

---

## Use as a Claude Code skill

This repo doubles as a [Claude Code skill](https://docs.claude.com/en/docs/claude-code/skills).
Symlink (or copy) it into your skills directory:

```bash
ln -sfn "$PWD/skill/usb-power-relay" ~/.claude/skills/usb-power-relay
```

Then `Skill(usb-power-relay)` (or just ask Claude to power-cycle the target). The
skill's `SKILL.md` drives the same `usbrelay` command documented here.

---

## Repo layout

```
usbrelay/                 Python package (CLI + importable API)
udev/90-usb-relay.rules   non-root access rule
skill/usb-power-relay/    Claude Code skill (SKILL.md + references/)
hardware/                 module details, wiring notes  (see hardware/README.md)
hardware/case/            3D-printed case: STLs + OpenSCAD source
docs/                     extended narrative / design notes
pyproject.toml            packaging; installs the `usbrelay` command
```

---

## Safety

- The relay switches but does not limit current. Keep the load within the board's
  printed contact rating (commonly 10 A / 250 VAC or 10 A / 30 VDC).
- Contacts arc on break under load (a visible spark switching a lamp is normal) —
  avoid high-frequency switching of heavy or inductive loads.
- **Mains is a real hazard.** Prefer switching the low-voltage DC side (barrel
  jack / USB power lead) over mains where you can.
- Only power-cycle devices you are authorized to test.

---

## License

**Not chosen yet.** Until a `LICENSE` file is added this is "all rights
reserved." Pick one before publishing — see the TODO in [`docs/`](docs/).
