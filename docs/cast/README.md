# Rowan and companions

**Travelers** · The [twelve starter models](../../assets/cast/adventurers/) use their original skinned meshes and embedded textures. The [pose adapter](../../scripts/adventurer_rig.gd) maps the run, combat and gesture pivots into each skeleton’s rest frame. When players equip items or work with a tool, their new face and hair follow the tailored body’s neck socket so sleeves, grips, boots and moving robes still fit. The [lineup test](../../tests/traveler_lineup.gd) exercises both forms and checks the imported arms and knees during a sprint.

**Optional traveler** · [Rowan’s starting outfit, modular gear and Blender source](rowan/README.md). The four-character comparison below preserves the earlier art pass.

Open [Rowan-and-companions.blend](Rowan-and-companions.blend) in Blender 5.2. **Fairyland • Comparison** opens on frame 1. Use **Rendering** to see the packed 2000 × 1485 Cycles still or press **F12** to rerender. **Market • cast** retains the original studio. Both scenes share the same four animated collections.

![Rowan, Clover Hare, Cinder Fox and Dew Slime in the stone lane](lineup.png)

[Open the offline comparison](refinement/index.html) in a browser or [read the illustrated review history](refinement/README.md). The [original Blender file](refinement/00-original.blend) preserves the starting point.

The orthographic camera uses a 24.5° elevation estimated from the [reference](refinement/target.webp). In camera view, select the camera and enable **Camera Data Properties → Background Images** for the packed 50% overlay. This guide stays out of renders. The courtyard uses a warm daylight key, sky fill, rim light, face reflector, short-range occlusion and indirect light.

Press **Spacebar** over the 3D viewport to play the 360° turntable. It loops over frames 1–192 at 24 fps. Orbit with the middle mouse button, scroll to zoom and press Numpad 0 to return to the camera. You can also [watch the eight-second Cycles render](turntable.mp4).

## Find the models in Bluebird Vale

Choose **Human · Male · Looks I · Diviner · Juniper** with the default hair and skin. Players begin in a linen shirt, pants and sandals. The Newbie Dungeon’s Armory gives a Diviner the Willow Staff and Spellbook. The Storeroom gives this Diviner a Starlight Hat and Starlight Robes along with the necklace, gloves, ring and boots. Equip each item from Inventory to change the outfit. All playable races share the wearable rig and keep their individual faces. NPCs retain their own outfits.

The [village close-up](meadow.png) and [normal camera view](market.png) stage all three companions together for comparison. The close-up uses a zoomed test camera with supersampled portraits. Normal play still has one active follower. The [walk sheet](poses.png) enlarges each row independently to show all eight headings.

## Edit the models

Each Blender collection contains a `Body` root and a hierarchy of pivots. Rotate a pivot to pose its mesh and descendants. Edit the corresponding `_Art` mesh to change its shape or material slots. The models use rigid parts with object parenting. Delta transforms refine the pose while preserving the original animation curves. Armour and ring meshes start hidden in both scenes.

The nine recipes in [finishes.py](finishes.py) cover skin, hair, cloth, leather, gold, wood, gemstones, fur and slime. Look for the `Finish` custom property on a material. The procedural shaders use object coordinates and a `Wash` color attribute for warm cheeks, auburn roots, fur gradients and the slime’s body tint. All dependencies are packed or procedural.

## Hands and equipment

The [equipment sheet](grips.png) shows all three classes alongside the unarmed pose. The [staff close-up](palm.png) shows the curved grip. Each hand has two sculpted shapes with shared wrist pivots. In the studio `RestL` and `GripR` are visible. To put down the staff, hide the meshes under `Staff` and `GripR` and reveal the one under `RestR` in both the viewport and render. The hand changes as a single piece. The fingers have no independent animation controls.

The four GLB files under `assets/cast` contain the articulated models in their rest poses, including the optional equipment. A raw GLB viewer may show both hand shapes and all equipment at once. Godot selects the visible hand and aligns the handle to its local Y axis. The showcase animation lives in Blender. In Godot, `scripts/figure.gd` binds the pivots and drives idle, blink, walk and combat poses. Keep the pivot names, hierarchy, and the `Skin`, `Hair`, and `Trim` material prefixes intact. The display scale for each species is set in `scripts/actor.gd`. Each actor can change dyes without recoloring the other characters.

[shadows.py](shadows.py) bakes contact into the red component of `COLOR_0` and tint into green and blue. Alpha carries an inverse mask for the hair brush strokes. The game shader uses those channels and view-space highlights to approximate the Cycles materials at gameplay distances. The courtyard is confined to Blender.

## Verify or reproduce the comparison

Run these commands from the repository root. The first compares the saved project’s hierarchy, animation curves, material coverage and loop to the backup. The second transfers the refined meshes onto the original pivots in a background process and saves a separate comparison scene. Omit `--apply rowan fox hare slime` for a matching baseline. Add `--portrait` for Rowan alone.

```powershell
blender -b docs/cast/Rowan-and-companions.blend --python-exit-code 1 -P docs/cast/verify.py
blender -b docs/cast/refinement/00-original.blend --python-exit-code 1 -P docs/cast/comparison.py -- build/cast-history/review/lineup.png --apply rowan fox hare slime --lane --save --samples 56 --size 2000
```

## Rebuild from the Python sources

Run the following from the repository root in PowerShell with Blender 5.2 on your path. This creates a fresh studio scene from the Python files and replaces the four game GLBs. Manual edits to a saved Blender file are independent of these scripts. Omit `--export` to leave the game files alone.

```powershell
blender --background --factory-startup --python-exit-code 1 -P docs/cast/build.py -- "$PWD/.godot/rowan" all --save --export
```

The staging directory receives `Rowan and companions.blend` and `all.png`. Use `rowan`, `fox`, `hare`, or `slime` in place of `all` for a single portrait. Add `--skip-render` to omit the still.

## Verify with Godot 4.8

```powershell
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/cast_rig.gd
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/cast.gd -- "--shots=$PWD/.godot/cast-shots"
```

The first test checks equipment, dye isolation, motion and alternate character choices. The second uses an isolated traveler save to create eight captures and measure the visible pixels against the portrait bounds.
