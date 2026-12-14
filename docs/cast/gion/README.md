# Gion miniature workshop

![All seven in the game camera](../../funtasy/Gion-companions.png)

Each Python file describes one original companion in its resting pose. The shapes include curved sweeps, painted gradients, overlapping leaves, sculpted flames and faceted ice. [clay.py](clay.py) joins the shapes at each animated pivot, bakes soft contact shading and writes the seven GLBs in [assets/cast/gion](../../../assets/cast/gion). Those files ship with the project. Players only need Godot.

## Editing one sculpt

With Python 3 and NumPy installed, run the following from the repository root. Omit the species to rebuild all seven.

~~~powershell
python docs/cast/gion/build.py dark_sheep
godot --headless --import
godot --headless --script res://tests/cast_rig.gd
godot --resolution 1728x1080 --fixed-fps 60 --script res://tests/gion_lineup.gd -- --shots=review
~~~

Keep +Z forward and Y up. Place the resting soles at zero. Model points are absolute at rest. The exporter makes each coordinate relative to its joint. Preserve **Body**, **Head**, **Eyes** and **Crest**. **Flap0** and **Flap1** carry ears, wing cases, arms, fangs or eye stalks. Legs come in left and right pairs starting at the back. Wood Rat and Light Bull walk on two feet. Water Spider uses eight legs and Fire Beetle uses six. Earth Slime and Metal Slug move by deforming the body. **Tail** is optional.

[The runtime rig](../../../scripts/gion_pet.gd) applies the stride, blink, attack and recoil, then gives each species its own secondary motion. Foot centers come from the lowest vertices of each limb. [Actor](../../../scripts/actor.gd) uses them for contact shadows. Adjust the portrait height and physical scale there if a crest grows substantially. Retest the card view and battle rings after changes.

Vertex RGB is linear color. Alpha encodes the finish number from 0 to 16 divided by 16. Preserve that attribute on re-export. [The game shader](../../../assets/cast/gion/companion.gdshader) reads the finish and uses mesh coordinates to keep cracks and veins anchored to the moving surface. Dark Sheep’s **Crest** uses a separate [smoke shader](../../../assets/cast/gion/wisp.gdshader). Its blue gradient controls the amount of motion and transparency along each wisp. External GLB viewers can display different highlights and will show the resting pose.

The [roster test](../../../tests/gion_roster.gd) checks saved eggs, battle actions, collection access and the read-only inspection view. It also produces [a close-up](../../funtasy/gion-closeup.webp) and [a battle view](../../funtasy/gion-battle-pets.webp) when run with the same screenshot arguments.
