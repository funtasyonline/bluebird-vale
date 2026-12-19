# Gion and grassland miniature workshop

![All seven in the game camera](../../funtasy/Gion-companions.png)

Each species file describes an original companion in its resting pose. The shapes include curved sweeps, painted gradients, overlapping leaves, sculpted flames and faceted ice. [clay.py](clay.py) joins the shapes at each animated pivot, bakes soft contact shading and writes the GLBs in [assets/cast/gion](../../../assets/cast/gion). Those files ship with the project. Players only need Godot.

## Editing one sculpt

With Python 3 and NumPy installed, run the following from the repository root. Omit the species to rebuild all companions.

~~~powershell
python docs/cast/gion/build.py dark_sheep earth_butterfly
godot --headless --import
godot --headless --script res://tests/cast_rig.gd
godot --resolution 1728x1080 --fixed-fps 60 --script res://tests/gion_lineup.gd -- --shots=review
godot --resolution 1440x1080 --fixed-fps 60 --script res://tests/grassland_cast.gd -- --shots=review
godot --resolution 1440x1080 --fixed-fps 60 --script res://tests/twilight_cast.gd -- --shots=review
~~~

Keep +Z forward and Y up. Place the resting soles at zero. Model points are absolute at rest. The exporter makes each coordinate relative to its joint. Preserve **Body**, **Head**, **Eyes** and **Crest**. **Flap0** and **Flap1** carry ears, wing cases, arms, fangs or eye stalks. Legs come in left and right pairs starting at the back. Rats, mice, bulls, vultures, Metal Wolf, Night Monkey and Night Eagle walk on two feet. Both sheep have four hooves. Beetles have six legs and spiders have eight. Earth Slime and Metal Slug move by deforming the body. **Tail** is optional.

[The runtime rig](../../../scripts/gion_pet.gd) applies the stride, blink, attack and recoil, then gives each species its own secondary motion. Foot centers come from the lowest vertices of each limb. [Actor](../../../scripts/actor.gd) uses them for contact shadows. Adjust the portrait height and physical scale there if a crest grows substantially. Retest the card view and battle rings after changes.

Vertex RGB is linear color. Alpha encodes the finish number from 0 to 16 divided by 16. Preserve that attribute on re-export. [The game shader](../../../assets/cast/gion/companion.gdshader) reads the finish and uses mesh coordinates to keep cracks and veins anchored to the moving surface. Dark Sheep’s **Crest** uses a separate [smoke shader](../../../assets/cast/gion/wisp.gdshader). Its blue gradient controls the amount of motion and transparency along each wisp. External GLB viewers can display different highlights and will show the resting pose.

The northern and southern grassland sculpts use [steppe.py](steppe.py) for faceted stone, brass, inset lamps and articulated paws. Earth Butterfly flaps on a continuous clock that carries through changes in pace. Earth Poli balances on a gravel ball. The limbs of Fire Crab and Metal Spider alternate in groups, while the four-legged companions use a short canter. The crab has a separate basalt setting in the shared glaze to keep its cooled plates legible at field scale.

The Western Grassland and Valley of Fear companions use [twilight.py](twilight.py) for enamel, smoke and wing details. Each **Mist** surface inherits motion from the nearest wing, hoof, head or tail pivot. [The veil shader](../../../assets/cast/gion/veil.gdshader) applies a ripple and softens the smoke tips. The Wisp's scalloped body moves as a single surface, with separate controls for the halo and drifting lights. [The family test](../../../tests/twilight_cast.gd) compares matching species side by side and checks all eight camera angles, foot contact, attacks and recoil.

For a new species, match its family's limb count and proportions, then register the sculpt in [build.py](build.py). Include a numbered illustrated card and matching rotatable shelf doll with every companion. Review them at inventory size and in the enlarged views.

The [roster test](../../../tests/gion_roster.gd) checks saved eggs, battle actions, collection access and the read-only inspection view. It also produces [a close-up](../../funtasy/gion-closeup.webp) and [a battle view](../../funtasy/gion-battle-pets.webp) when run with the same screenshot arguments.
