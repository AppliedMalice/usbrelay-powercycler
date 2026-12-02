# Changelog

## [0.1.0] — 2026-12-02

Initial standalone release, spun out of the `iot-pentest-mcp` project.

### Added
- `usbrelay` CLI / importable package: `detect`, `power-on`, `power-off`,
  `power-cycle`, `coil-on`, `coil-off`, `raw`; auto-detect by VID/PID; `--wiring
  nc|no` to handle normally-closed vs normally-open rigs.
- udev rule for non-root (`dialout`) access to the relay's hidraw node.
- Claude Code skill `usb-power-relay` (SKILL.md + reference), usable standalone.
- Hardware and docs placeholders for a 3D-printed case and extended narrative.

### Notes
- Relay control verified on Linux against the HID module VID `0x5131` /
  PID `0x2007`. The autonomous boot-interrupt loop is built from verified
  primitives but not yet run against a live booting target.
- No license chosen yet — see `docs/README.md`.
