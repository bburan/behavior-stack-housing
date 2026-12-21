# Stack housing

Snap-together 3D-printed case for the stacked behavior boxes, 77.6 x 67.6 mm. The **power box is always at the
bottom**. Supported today: the power box alone, or the power box with one or more strobe boxes above it.

![stack](stack.png)

## Parts

Print the files in `stl/` as they come, without supports (the caps are already lid-down). PETG is best, because the
snap arms flex.

| File | Goes |
|---|---|
| `base.stl` | under the power box |
| `stacker_<below>_<above>.stl` | between two boxes, named bottom box first: `stacker_power_strobe`, `stacker_strobe_strobe` |
| `cap_<box>.stl` | on the top box: `cap_power` (power box alone) or `cap_strobe` |

Power box alone: base + `cap_power`, 24.5 mm tall. Each box above it adds a stacker (15.6 mm). A stacker carries the
openings for the box **below** it, so use the one named for the pair it sits between.

- To assemble: set the power box in the base, snap on a stacker, press the next box into the header, and finish with the cap.
- To open: pull the arm tips on the left and right walls outward with a fingernail.
- The strobe box's 5 V jack has no opening. In a stack the power box feeds +5 V and drives the strobe bus, and an
  adapter in a strobe box would fight it.

## Rebuilding

Positions come from the KiCad boards in the sibling folders (`../stack_power`, `../IR_sensor_strobe/IR sensor strobe`).
After a board change, run `python build.py` (needs OpenSCAD). It rewrites `boards.scad` from the board files, checks every
supported combination for fit (boards against parts, parts against each other, and that the snap arms hold), then
rewrites the STL files and pictures.

## Measure before printing

- **The pitch of two mated boards** (`pitch` in `housing.scad`, 15.6 mm). The power box's socket is a standard 8.5 mm
  one, so the strobe box's pins go about 5.6 mm into it (about 8.3 mm into a strobe box's 11 mm socket).
- **The pins under the power box** (`tail`, 6.0 mm): header 3.2 mm, barrel jack about 4 mm, DC-DC converter assumed 4.5 mm.

## Not yet supported

The relay box: its pluggable terminals (left), toggles (front, 13.1 mm tall, so nothing fits directly above it) and
indicator LEDs need their own openings, and its terminals sit where the left snap arms are.
