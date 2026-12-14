# Gion miniature workshop

![All seven in the game camera](../../funtasy/Gion-companions.png)

Each Python file describes one original companion in its resting pose. The shapes include curved sweeps, painted gradients, faceted crystals and overlapping fur. [clay.py](clay.py) joins the shapes at each animated pivot, bakes soft contact shading and writes the seven GLBs in [assets/cast/gion](../../../assets/cast/gion). Those files ship with the project. Players only need Godot.

## Editing one sculpt

With Python 3 and NumPy installed, run the following from the repository root. Omit the species to rebuild all seven.

~~~powershell
python docs/cast/gion/build.py dark_sheep
godot --headless --import
godot --headless --script res://tests/cast_rig.gd
godot --resolution 1728x1080 --fixed-fps 60 --script res://tests/gion_lineup.gd -- --shots=review
~~~

Keep +Z forward and Y up. Place the resting soles at zero. Model points are absolute at rest. The exporter makes each coordinate relative to its joint. Preserve **Body**, **Head**, **Eyes** and **Crest**. **Flap0** and **Flap1** can carry ears, wing cases, stone fists or magnetic poles. Legs come in left and right pairs starting at the back. The Wood Rat holds its acorn with the second pair. **Tail** is optional.

[The runtime rig](../../../scripts/gion_pet.gd) applies the stride, blink, attack and recoil, then gives each species its own secondary motion. Foot centers come from the lowest vertices of each limb. [Actor](../../../scripts/actor.gd) uses them for contact shadows. Adjust the portrait height and physical scale there if a crest grows substantially. Retest the card view and battle rings after changes.

Vertex RGB is linear color. Alpha encodes the finish number divided by eight. Preserve that attribute on re-export. [The game shader](../../../assets/cast/gion/companion.gdshader) interprets it as fur, satin, metal, glass, light, eye, ember or stone. External GLB viewers can display different highlights and will show the resting pose.

The [roster test](../../../tests/gion_roster.gd) checks saved eggs, battle actions, collection access and the read-only inspection view. It also produces [a close-up](../../funtasy/gion-closeup.webp) and [a battle view](../../funtasy/gion-battle-pets.webp) when run with the same screenshot arguments.
