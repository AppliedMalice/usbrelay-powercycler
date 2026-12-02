# Hardware

Wiring, bill of materials, and the 3D-printed enclosure for the USB power relay.

## The module

- NOYITO 1-channel USB **HID** relay ("HID Drive-Free USB Computer Control
  Switch", part `NOHID1248CH`, Amazon ASIN `B0B537CDBZ`).
- USB **VID `0x5131` / PID `0x2007`**.
- About 61 × 16 × 17 mm overall, with a USB-A plug on one end and a 3-screw
  terminal block (NO / COM / NC) on the other.
- Contact rating: check the board silkscreen (commonly 10 A / 250 VAC,
  10 A / 30 VDC). The relay switches but does not limit current.
- Wire the **COM** and **NC** terminals in series with the target's supply for a
  fail-safe "powered when idle" rig (see the root README on the NC inversion).

## 3D-printed case

The bare module has exposed solder joints and relay contacts right next to a
USB plug, so it shorts easily on a cluttered bench. The case in [`case/`](case/)
encloses the board completely and leaves only the plug and the wiring exposed.

![Case v3, exploded and underside](case/case_v3_preview.png)

| File | What it is |
|------|------------|
| `case/relay_case_v3_tray.stl` | Bottom half. Print flat side down. |
| `case/relay_case_v3_lid.stl` | Top half. Already flipped to print roof-down. |
| `case/usb_relay_case_v3.scad` | Parametric OpenSCAD source for both parts. |
| `case/case_v3_preview.png` | Render of the parts. |

### Features

- The USB-A plug sticks out of a fitted opening at the front. Enough of the plug
  stays exposed for it to seat fully in a port.
- An opening at the rear lines up with the terminal block's wire entries.
- Three insulated screwdriver tubes in the lid line up with the terminal
  screws. You can tighten the wires with the case closed, and nothing else on
  the board can be touched through the holes.
- The halves are held by **four corner screws into heat-set inserts**, with a
  tongue-and-groove joint to keep them aligned. Earlier snap-fit versions (v1
  and v2) didn't hold well in PLA, so v3 uses screws only.
- Outside size: about **54 × 30.5 × 22 mm**. The screw posts make it wider than
  the bare board, so it may block the USB port next to the one it's plugged
  into.

### What you need

| Qty | Part | Notes |
|-----|------|-------|
| 1 | NOYITO 1-ch USB HID relay | See [The module](#the-module). |
| 4 | M3 heat-set threaded insert | About 4 mm OD, up to 6 mm long (Ruthex, CNC Kitchen or Voron-style M3 short inserts). The holes are 4.0 mm wide and 7 mm deep. |
| 4 | M3 × 8 mm screw | Socket-head or button-head. The heads sit recessed in the bottom of the tray. |
| | Soldering iron | To install the inserts. A heat-set tip helps. |

### Printing

Earlier versions of the case were printed on a Bambu Lab X1C in PLA. The settings below
assume the same printer.

- **Material:** PLA works for a bench tool. Use PETG or ASA if the relay will
  switch heavy loads for long periods, because the coil and contacts get warm.
- **Supports:** none. Both STLs are already in print orientation.
- **Layer height:** 0.2 mm.
- **Walls:** 4 walls (or 100% infill) so the inserts have solid plastic to bite
  into.
- **Infill:** 20% or more for the rest.

### Assembly

1. **Install the inserts.** Press the four inserts into the holes in the lid's
   corner posts with a soldering iron, at about 220 °C for PLA. Keep them square
   and flush with the mating face.
2. **Fit the board.** Drop the relay board into the tray with the USB plug
   through the front opening. The board rests on ledges along both sides.
3. **Close the case.** Fit the lid over the tray. The tongue-and-groove lines
   the two halves up.
4. **Screw it together.** Drive the four M3 × 8 screws up through the bottom of
   the tray into the inserts. Snug is enough; don't crush the plastic.
5. **Wire it.** Feed the wires in through the rear opening and tighten the
   terminal screws through the tubes in the lid.

### Other fasteners or board sizes

Open `case/usb_relay_case_v3.scad` in OpenSCAD and change the `fastener` line to
one of these, then export new STLs (set `part = "tray"` or `part = "lid"`):

- `"m3_heatset"` (default)
- `"m2_5_heatset"`
- `"m2_heatset"`
- `"m3_selftap"` (plain screws driven straight into the plastic, no inserts)
- `"m2_selftap"`

If your board differs, the dimensions marked `<-- CHECK` at the top of the file
(board size, plug position, terminal screw spacing, relay height) are the ones
to measure.

## Still to do

- `wiring.md`: how the relay is wired into the target's power path, and whether
  it is **normally closed (NC)** or **normally open (NO)**. This decides the
  `--wiring` default (`nc` vs `no`) for `usbrelay`.
- `bom.md`: cabling, connectors, and where to buy them.
- A photo of the assembled unit.
