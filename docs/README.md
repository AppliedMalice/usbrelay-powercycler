# Docs

Extended narrative and design notes for usbrelay-powercycler.

> **Placeholder — to be filled in.** This is the home for the longer story: why
> the bundle exists, how it fits an IoT/embedded testing workflow, build log,
> and any write-up you want to attach.

## Suggested contents

- `why.md` / `motivation.md` — the problem (racing a physical power switch to
  catch a U-Boot countdown) and how autonomous power-cycling solves it.
- `workflow.md` — where this sits in a hardware pentest: console up
  (`uart-serial-interaction`) → autonomous power-cycle (this tool) → bootloader
  interrupt (`uart-uboot-interrupt`).
- Photos / diagrams of the rig in use.

## TODO before publishing

- [ ] **Choose a license.** The repo currently ships with **no license**
      (= all rights reserved). Add a `LICENSE` file and set the `license` field
      in `pyproject.toml`. Common choices: MIT (simplest), Apache-2.0 (adds a
      patent grant), GPL-3.0 (copyleft).
- [ ] Set `[project.urls] Homepage` in `pyproject.toml` to the published repo.
- [ ] Confirm the `--wiring` default matches how the enclosure is wired
      (document it in `hardware/wiring.md`).
- [ ] Shake out the autonomous boot-interrupt loop against a live booting target.
