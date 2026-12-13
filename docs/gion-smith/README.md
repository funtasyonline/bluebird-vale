# Gion blacksmith · landmark 16

[Watch Rowan walk past the forge](smithy.mp4) · [Normal gameplay view](gameplay.png) · [Previous shop at the same scale](before.png)

![Rowan and his fox on the street at Gion’s new blacksmith](gion.png)

## Art source

The [packed Blender scene](gion-smith.blend) contains the workshop, camera, daylight rig and a transparent contact-shadow receiver. Meshy Desktop generated the original textured exterior from a single concept. The starting mesh had 2,074,568 triangles. UV-aware simplification brought the shell down to 175,000 triangles before cutting the flue and adding the modeled details. The 4096 × 4096 color texture is embedded in the scene.

The warm clay, ivory plaster, chestnut beams and brass fittings follow [Rowan’s third look](../cast/rowan/rowan-wayfarer.png). The jade cabochon echoes the stone on his staff. The gable crest, anvil sign, paving, coals and flame shapes can be edited separately. The camera looks down 23° at a 48° rotation so the forge and the door on the next wall are both visible.

## Update the artwork

1. Edit the source in Blender 5.2. Use the camera view and keep the ground plane in the daylight collection enabled for rendering. It bakes contact shadows into the transparent image.
2. Render frame 1 in Cycles. To save directly to [the field texture](../../assets/gion/smith.png), run the following from the repository root with Blender on your path.

   ```powershell
   blender --background docs/gion-smith/gion-smith.blend --python-expr "import bpy; bpy.ops.render.render(write_still=True)"
   ```

3. Keep the transparent 1280 × 1247 frame and the 50 pixels beneath the masonry for the shadow. If the framing changes, update the region and floor offset in [props.gd](../../scripts/props.gd) and align the fire, lantern and chimney UVs in [smith.gdshader](../../assets/gion/smith.gdshader).
4. Reimport in Godot 4.8. The field draws the orthographic view as a mipmapped sprite. The canvas shader animates the forge and smoke and inherits the building fade. The original Gion pin, collision, safe landing and work lessons remain in [the map](../../scripts/gion.gd) and the existing shop logic.

## Test the shop

Run from the project root with Godot on your path.

```powershell
godot --headless --import
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/gion_smith.gd -- --shots=.godot/smith-check
```

The [field test](../../tests/gion_smith.gd) puts Rowan in his Wayfarer outfit with a fox, checks the view behind the roof, clicks the right-hand door, opens Work Skills and verifies that learning Mining persists in a temporary save. The final comparison pans the field camera without changing the gameplay zoom.
