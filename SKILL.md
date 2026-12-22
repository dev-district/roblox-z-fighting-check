---
name: roblox-z-fighting-check
description: Mandatory quadruple-check for Z-fighting on every model in a Roblox map. Run immediately after the map stage passes, before weapons/pets/creatures. Finds coplanar and near-coplanar overlapping surfaces (the flickering/striped glitch where two faces fight for the same depth), fixes them with real offsets, and re-verifies. No model is exempt and no pass may be skipped.
---

# Z-Fighting Check: Quadruple-Check Every Model

Z-fighting is the flickering, striped, shimmering glitch that appears where two
surfaces sit in (or almost in) the same plane: for example a black trim face
flush against a wall face, a sign flat on a building, a floor decal at exactly
floor height, or two overlapping roof/wall parts. The renderer cannot decide
which face is in front, so they alternate per pixel and per camera move.

**This skill is not optional and it is not a quick glance.** After the map is
built, EVERY model in the map gets checked FOUR times, four different ways.
A model only passes when all four passes are clean. "It looked fine from spawn"
is a fail, not a pass.

## When to run

- **Immediately after the map is built**, before weapons, pets, or creatures go in.
- Again after ANY later edit that moves, resizes, duplicates, or adds map
  geometry (new building, moved prop, repaired zone): re-check at least the
  edited models and everything touching them.
- A final spot re-check during playtest from player height, but that
  never replaces the four passes here.

## Scope: what counts as "every model"

Inventory first, then check. List every model/structure in the map: buildings,
shops, houses, towers, roofs, walls, floors, paths/roads, fences, signs,
crates, lamps, rocks, trees/plants, bridges, stairs, spawn pads, boundary
walls, zone props, and anything else visible. For each one record its name and
location/zone. If it is visible to a player, it is in scope. Invisible
collision-only parts (Transparency = 1, CanQuery/CanTouch as intended) are
exempt from the visual passes but must be confirmed actually invisible.

Never sample. Never check "one house and assume the copies are fine": copies
get checked too, because placement offsets differ per copy. Identical models
may share the geometry-scan result only if their internal part offsets are
provably identical AND each copy still gets the visual passes in place.

## The four passes (all four, in order, per model)

### Pass 1: Geometry scan (numbers, not eyes)

Run `scripts/zfight_scan.luau` in Studio (command bar or a plugin)
against the map. It flags:

- **Coplanar faces:** two visible faces in the same plane (distance < 0.001
  studs) with overlapping area. Always a defect if both are visible.
- **Near-coplanar faces:** parallel overlapping faces closer than **0.02 studs**
  apart. Defect: this is the range that flickers at gameplay distance.
- **Flush decals/textures/signs:** Decal/Texture/SurfaceGui planes and thin
  sign/trim parts sitting flush on their host surface with < 0.02 studs gap.
- **Embedded trim:** trim, frames, window/door insets, stripes, and panels
  whose front face is exactly level with the wall/floor/roof face behind them.

Record every flag: model, the two parts, face direction, gap in studs, overlap
area. Zero flags is the only clean result. If the script cannot inspect a
MeshPart/UnionOperation's true faces, it reports it as **UNVERIFIED**, never as
clean: unverified models must be cleared by Passes 2-4 plus an exploded/
isolated look in Studio (move a copy aside or hide neighbours, inspect every
seam where parts meet).

### Pass 2: Visual sweep (every side, close up)

For each model, look at **every visible side** in Studio: front, back, left,
right, top, and underside if a player can ever see it: at close range
(roughly 5-15 studs), slowly orbiting. Z-fighting hides at one angle and
screams at another, so a single screenshot per model is not a sweep.

Watch specifically for: flicker/shimmer while the camera moves, striped or
checkerboard patches, a face that changes colour as you orbit, edges that
crawl, and the classic half-and-half face (part one colour, part another).
Check seams: roof-to-wall, trim-to-wall, sign-to-wall, floor-to-path,
window/door frames, stacked crates, overlapping rocks/plants, fence rails
against posts, stairs against landings.

Screenshot each model from its most player-visible angle. Any flicker seen =
defect, even if Pass 1 was clean (mesh faces and unions can hide from the scan).

### Pass 3: Distance, angle, and material stress

The same model, stressed the ways players actually see it:

1. **Gameplay distance:** view from 40, 80, and 150+ studs (or the farthest a
   player can see it). Near-coplanar faces that look fine close up flicker
   hard at distance because depth precision drops.
2. **Grazing angles:** view almost edge-on along walls, floors, roofs, and
   paths. Flush surfaces reveal themselves at grazing angles first.
3. **Player height:** walk/stand where players stand: spawn, paths, shop
   fronts, zone entries: and look at the model from character eye height,
   including looking up at roofs/signs and down at floors/paths.
4. **Lighting/material change:** check under the game's actual lighting and,
   if the game has day/night or zone lighting changes, under each. A face pair
   hidden by shadow at noon can flicker at golden hour.

Any shimmer at any distance/angle/lighting = defect. Record where it was seen
from so the fix can be re-verified from the same spot.

### Pass 4: Fix, then re-verify everything you touched

Fix every defect from Passes 1-3, then prove the fix:

1. Re-run the geometry scan (Pass 1) on the fixed models: must be zero flags.
2. Re-do the visual sweep (Pass 2) on the fixed models: every side again.
3. Re-check from the exact distance/angle/lighting where Pass 3 caught it.
4. Check the neighbours: moving one part to fix a fight can create a new
   coplanar pair with the part behind/next to it. The fix is not done until
   the model AND everything touching it are clean.

If a fix creates a new flag, loop Pass 4 until clean. Never declare done on
"should be fixed now": only on re-verified clean.

## How to fix (in order of preference)

1. **Offset the overlay surface out.** Signs, decals, trim, stripes, panels,
   window/door frames: move the front face at least **0.02-0.05 studs** proud
   of the host surface. Invisible at gameplay scale, kills the fight.
2. **Inset the under-surface.** If the overlay must stay flush (floor inlay,
   path on ground), sink the host or raise the inlay so the visible faces
   differ by ≥ 0.02 studs. Paths/roads sit 0.02-0.05 above ground, never level.
3. **Resize to break the plane.** Shrink/grow one part so its face no longer
   shares the other's plane (e.g. trim slightly narrower than the wall section,
   roof slab overhanging instead of ending flush with the wall face).
4. **Delete the hidden face's part.** If two parts fully overlap and one is
   never visible, remove it or shrink it inside the other. Do not leave
   duplicate stacked parts (a common copy-paste accident).
5. **For MeshParts/Unions:** fix in the source (Blender/union rebuild) so
   overlapping shells are separated or merged into one surface; do not paper
   over mesh z-fighting by nudging the whole model.

Never fix by: changing colours so the flicker is "less noticeable", making one
face transparent-ish, relying on shadows/darkness to hide it, or moving the
camera. The planes must actually separate by ≥ 0.02 studs (0.05 preferred for
large flat areas like floors, roofs, and walls seen from far away).

## Report format (required at the gate)

```markdown
# Z-Fighting Report: [game]: Stage 1C
- Models inventoried: [count] (list by zone)
- Pass 1 geometry scan: [flags found / 0]: [model: partA vs partB, gap, overlap]
- Pass 2 visual sweep: [models swept, defects seen]
- Pass 3 distance/angle/material: [defects + where seen from]
- Fixes applied: [model: what was offset/resized/removed, by how much]
- Pass 4 re-verify: scan 0 flags / sweep clean / stress spots clean / neighbours clean
- UNVERIFIED items (mesh/union faces the scan could not read): [list + how cleared]
- Result: PASS (all four passes clean on every model) / FAIL (list remaining)
```

Save the report and proof screenshots with your game project files.

## Gate

The check passes only when: every inventoried model has all four passes clean,
the geometry scan reports zero flags, no UNVERIFIED item is left uncleared, and
the report above is written. If anything still flickers, the map is not done -
fix and re-verify before Stage 2. Record in build state:
`Z-fighting (Stage 1C): PASS: [N] models, 4 passes clean, report in 10-Proof`.

## Research notes (online check 2026-12-19)

- **Every axis fights, Y most often.** Two part tops at identical height where
  volumes touch/overlap (stacked slabs, ring/road segments, thresholds) shimmer
  like trim flush on a wall. Check X, Y and Z coincident faces on any touching
  or overlapping pair, not just the obvious front face.
- **Embed + differ beats micro-gaps.** Close seams by extending a part
  0.1-0.3 studs INTO its neighbour (joint buried) while making sizes differ so
  no faces are coplanar. Deliberate hairline gaps read as cracks.
- **Corners:** one wall runs full length, the other stops at its inside face.
  Both running to the corner creates coincident faces.
- **Decals:** for flat details prefer a Decal/Texture on the host face over a
  paper-thin part. Several decals/textures on the same face are ordered with
  `Decal.ZIndex` (higher renders in front) - same ZIndex on one face can flicker.
- **CSG/Unions:** near-coplanar cuts cause holes/artifacts; extend negate cuts
  fully through, offset cut faces 0.01+ from host faces, never paper-thin cuts.
- **Not everything flickering is Z-fighting:** transparent/glass overlap
  popping is transparency sorting; thin repeated detail shimmer at distance is
  aliasing. Diagnose before offsetting - sorting needs transparency/order
  changes, aliasing needs thicker detail or texture, neither is fixed by 0.02.
- **Moving/jointed parts:** doors, animated props, welds - check every pose
  (closed/open/mid-swing); never auto-nudge jointed parts, fix weld offsets by hand.
- **Exact duplicates** (same part copied in place) fight everywhere; scan flags
  them, delete one.
- Offset consensus online: 0.01 studs minimum, 0.01-0.05 normal, more for big
  far surfaces/mobile. This skill's 0.02 / 0.05-large rule sits inside that.
