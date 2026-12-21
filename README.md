# Stack housing

Snap-together 3D-printed case for the stacked behavior boxes, 77.6 x 67.6 mm. Every stack is built the same way,
bottom to top:

1. **Base** with the **power box** (always the bottom box).
2. **Any number of strobe boxes**, each on a stacker.
3. **Optionally one relay box**, as the last box.
4. A **top ring** above the last box. It carries that box's openings (the relay box's toggles need its full height).
5. The **cap**: one plain lid that fits every stack.

![stack](stack.png)

## Parts

Print the files in `stl/` as they come, without supports (the cap is already lid-down). PETG is best, because the
snap arms flex. Each ring carries the openings of the box **below** it, so the file names give the box below, then the
box above.

| File | Goes |
|---|---|
| `base.stl` | under the power box |
| `stacker_power_strobe.stl`, `stacker_power_relay.stl` | on the power box, under the first strobe box or the relay box |
| `stacker_strobe_strobe.stl`, `stacker_strobe_relay.stl` | on a strobe box, under the next strobe box or the relay box |
| `stacker_power_top.stl`, `stacker_strobe_top.stl`, `stacker_relay_top.stl` | the top ring, on the last box |
| `cap.stl` | on the top ring |

Examples: power + 2 strobe + relay is `base`, `stacker_power_strobe`, `stacker_strobe_strobe`, `stacker_strobe_relay`,
`stacker_relay_top`, `cap`. Power alone is `base`, `stacker_power_top`, `cap`.

Height: base 9.5 mm, each ring 15.6 mm, cap 15 mm, so a stack of n boxes is 24.5 + 15.6 n mm (power alone 40.1 mm).

- To assemble: set the power box in the base, snap on a ring, press the next box into the header, and so on; finish with
  the top ring and the cap.
- To open: pull the arm tips outward with a fingernail. Most joints have two arms on the left and two on the right. The
  joint above a relay box has them on the right and at the front-left and rear-left corners, because the output plugs
  fill its left wall.
- The strobe box's 5 V jack has no opening. In a stack the power box feeds +5 V and drives the strobe bus, and an
  adapter in a strobe box would fight it.

## Rebuilding

Positions come from the KiCad boards in the sibling folders (`../stack_power`, `../IR_sensor_strobe/IR sensor strobe`,
`../stack_relay`). After a board change, run `python build.py` (needs OpenSCAD). It rewrites `boards.scad` from the board
files and checks that no snap arm lands on an opening. It then checks every supported pair of boxes for fit: each board
against the parts around it while they are pushed together, the boards against each other, parts against each other,
and that the snap arms and tabs hold. Finally it rewrites the STL files and pictures.

## Measure before printing

- **The pitch of two mated boards** (`pitch` in `housing.scad`, 15.6 mm). The power box's socket is a standard 8.5 mm
  one, so the box above it plugs in about 5.6 mm (about 8.3 mm into the 11 mm sockets of the other boxes).
- **The pins under the power box** (`tail`, 6.0 mm): header 3.2 mm, barrel jack about 4 mm, DC-DC converter assumed 4.5 mm.
- **A real toggle switch** (relay box): bushing diameter (`bushing_d`, assumed 6.0 mm, opening 7.0 mm) and its centre
  height above the board (`toggle_z`, assumed 6.55 mm, half the 13.1 mm body). The datasheet does not give either.
- **A pushed-in output plug** (relay box): the opening is 12.0 x 11.6 mm from the Kefa drawing (plug 11.3 x 11.1 mm),
  assuming the plug's underside is level with the board.
- **The toggle pins under the relay box** (assumed 2.5 mm). When the relay box sits directly on the power box, the CH 2
  and CH 3 toggle pins end only about 0.5 mm above the power box's 11 mm DC-DC converter. Trim them short, or keep a
  strobe box between the two.
