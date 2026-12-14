# Gion street art

[Cloudie's house](cloudie.webp) · [Deli and Healer](deli.webp) · [Town Center](../funtasy/Gion-street.webp) · [Numbered map](../funtasy/Gion-map.webp)

![Rowan, his fox and Cloudie's garden at gameplay zoom](cloudie.webp)

The shops and trees use the [Blacksmith's](../gion-smith/README.md) 23° orthographic view. Warm plaster, timber frames, brass and broad clusters of leaves keep the shapes readable beside Rowan. Godot draws the rendered sprites with a thinner version of the characters' warm silhouette stroke. The [contact shader](../../assets/gion/contact.gdshader) follows the lowest part of each sprite. The Blacksmith retains its own shadow and animated hearth.

## Rebuild the sheets

Run from the repository root with Blender 5.2 and Godot 4.8 on the path. The modeling scripts use Blender's bundled Python. Cycles uses OptiX where available and falls back to CPU rendering.

```powershell
foreach ($row in @("homes", "square", "market", "craft")) {
    blender --background --factory-startup --python-exit-code 1 --python docs/gion-art/render.py -- $row
}
blender --background --factory-startup --python-exit-code 1 --python docs/gion-art/foliage.py
godot --headless --import
```

For a half-size render and an editable Blender scene under `.godot/gion-style`, append `preview save` after a row name. For a smaller woodland render, append `-- --draft` to the foliage command.

| Sheet | Contents from left to right |
| --- | --- |
| [homes](../../assets/gion/homes.png) | Leaf, rose, moss and acorn cottages |
| [square](../../assets/gion/square.png) | Town Center, Deli, Healer and Store |
| [market](../../assets/gion/market.png) | Butcher, Farmhouse, Tailor and Tavern |
| [craft](../../assets/gion/craft.png) | Carpenter, Armory, Fish Market and willow cottage |
| [woodland](../../assets/gion/woodland.png) | Oak, apple and fir, then cherry, flowering tree and elm, then three shrubs |

[studio.py](studio.py) defines shared paints and modeling tools. Edit [houses.py](houses.py) for roofs and facades, [shops.py](shops.py) for displays and pictograms, [council.py](council.py) for the Town Center and [foliage.py](foliage.py) for trees and shrubs.

## Check placement

Each building cell measures 768 × 896 pixels. The floor is at y = 864 and the cropped region ends at y = 884. Keep 20 pixels below the floor. The woodland generator reports individual regions and root offsets. Update [props.gd](../../scripts/props.gd) and [gion_prop.gd](../../scripts/gion_prop.gd) if the framing changes. Keep mipmaps enabled for the contact and detail shaders.

In [gion.gd](../../scripts/gion.gd), `FRONT_OFFSETS` moves the artwork, label, obstacle and click area together while preserving travel coordinates. Check the first vertex of the front walk against the rendered steps after rotating or mirroring a building.

```powershell
New-Item -ItemType Directory -Force -Path .godot/gion-check | Out-Null
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/gion.gd -- --shots=.godot/gion-check
```

The graphical test checks transparent borders, ground contact, paved arrivals, planting and interactions. It also saves the street, guide and numbered map for visual review.
