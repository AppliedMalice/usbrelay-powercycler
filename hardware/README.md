# Hardware

Wiring, bill of materials, and the 3D-printed enclosure for the USB power relay.

> **Placeholder — to be filled in.** Drop your files here as you add them.

## Suggested contents

- `case/` — 3D-printable enclosure: STL/STEP source and slicer notes
  (printer, material, supports, infill), plus a photo of the assembled unit.
- `wiring.md` — how the relay is wired into the target's power path, and whether
  it is **normally closed (NC)** or **normally open (NO)**. This decides the
  `--wiring` default (`nc` vs `no`) for `usbrelay`.
- `bom.md` — the relay module, cabling, connectors, and where to buy them.

## The module (for reference)

- 1-channel USB **HID** relay, USB **VID `0x5131` / PID `0x2007`**.
- Contact rating: check the board silkscreen (commonly 10 A / 250 VAC,
  10 A / 30 VDC). The relay switches but does not limit current.
- Wire the **COM** and **NC** terminals in series with the target's supply for a
  fail-safe "powered when idle" rig (see the root README on the NC inversion).
