# Rowan · Player wardrobe

[Base Blender studio](rowan.blend) · [Diviner Blender studio](diviner.blend) · [Diviner turntable in Godot](turntable.mp4) · [Art reference](../refinement/target.webp)

![Soldier, Diviner and Journeyman starter outfits from the Godot player scene](classes.png)

| Class | Head | Chest | Hands | Feet | Weapon | Off-hand |
| --- | --- | --- | --- | --- | --- | --- |
| [Soldier](soldier.png) | Scout Helm | Scout Armour | Scout Gauntlets | Scout Sabatons | Oak Sword | Scout Shield |
| [Diviner](equipped.png) | Starlight Hat | Starlight Robes | Starlight Gloves | Starlight Boots | Willow Staff | Spellbook |
| [Journeyman](journeyman.png) | Scout Hat | Trail Jerkin | Trail Gloves | Trail Boots | Trail Dagger | Empty |

[Starter clothes and all three kits](wardrobe.png) · [Walking](classes-stride.png) · [Rear view](classes-back.png) · [Base views](turnaround.png) · [Empty slots](inventory.png) · [Village camera](05-market.png) · [Hand poses](08-grips.png) · [Spellbook grip](book-grip.png)

## Using the kit

All players start in a plain linen shirt, rolled trousers and leather sandals. The Armory gives the class weapon and any matching off-hand. The Storeroom gives class-specific headgear, chest protection, gloves and boots along with a shared ring and necklace. Ordinary crafted gloves and shoes keep their own bonuses and take on the wearer’s class style. Each chest piece grants +2 CON. Selecting **Unequip** restores the base layer. The preview and live actor wear the same items.

Class gear checks the starting job, including after promotion. Inventory shows the required class for an incompatible item. When a pre-restriction save contains a weapon from another class, it moves to the bag or waits for the first free slot. Older starter pieces keep their slots and gain the corresponding class appearance automatically.

[Look I](wardrobe-i.png) and [Look II](wardrobe-ii.png) show the starter clothes and equipped sets on Humans, Elves and Dwarves.

## Adding an item

1. Register a stable item ID in `GEAR_ITEMS` in [profile.gd](../../../scripts/profile.gd). Reuse a slot and a visual when possible. The save maps slots to IDs. Set `job` for class gear. The starter keys `weapon`, `hat`, `armour`, `gloves` and `boots` resolve to specific item IDs via `CLASS_OUTFITS`.
2. For a new silhouette, model at the scale of [rowan.blend](rowan.blend). The pivots use the prefix `Rowan • ` in Blender and the short names below in Godot. Register the visual in [traveler_gear.gd](../../../scripts/traveler_gear.gd). Use `LAYERS` for built-in pieces or `ATTACHMENTS` for a dictionary of pivot names and preloaded scenes. Standalone scenes should use the portrait material or an unshaded material. Set the scene origin on the attachment point and author any offsets inside that scene.
3. Add the inventory icon and a loot or shop source. Check both the equipped and empty state, the moving pose and the inventory at both resolutions.

| Slot | Pivot or group | Fitting notes |
| --- | --- | --- |
| Head | Head | Fit hats and helms around the hair and check both looks. |
| Necklace | Chest | Check that the pendant clears both the shirt and the armour. |
| Hands | ElbowL, ElbowR | Each class has its own cuff model. The palm material changes on the active hand pose. |
| Chest | Chest, Waist, ArmL, ArmR | Each chest piece replaces the shirt. The robe has two arm pieces and a separate skirt. Its LeftStep and RightStep shape keys follow the leg animation. |
| Weapon | GripL or GripR | Center the handle along local Y. The sword and dagger use GripL and the staff uses GripR. |
| Off-hand | OffHand or HandL | The shield follows the free wrist. The spellbook uses BookHold on the left wrist with the cover and curled palm in a single local frame. |
| Ring | HandL | The ring follows BookRing when the spellbook is in use. Check the resting hand and grip as well. |
| Feet | KneeL, KneeR, FootL, FootR | Replace both calf and sandal pairs. Keep the sole at local Y −0.14 in Godot. |

## Reproduce

Use Blender 5.2 and Godot 4.8 from the project root. The two studios show [the starting outfit](rowan.png) and [the equipped Diviner](diviner.png). The first command publishes the separate garments and accessories to `assets/gear/models`. The second exports the player and built-in layers to `assets/cast/rowan.glb`.

```powershell
blender -b --factory-startup --python-exit-code 1 -P docs/cast/accessories.py
blender -b --factory-startup --python-exit-code 1 -P docs/cast/build.py -- "$PWD/.godot/studio" rowan --base --save --export
blender -b --factory-startup --python-exit-code 1 -P docs/cast/build.py -- "$PWD/.godot/diviner" rowan --save
godot --headless --import
godot --headless --script res://tests/cast_rig.gd
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/rowan.gd -- "--shots=$PWD/.godot/portraits"
godot --resolution 1600x900 --fixed-fps 60 --script res://tests/wardrobe.gd -- "--shots=$PWD/.godot/wardrobe"
```

The player GLB contains the built-in alternatives. A raw model viewer can display overlapping clothes and both hand poses. The actor selects the visible layers. Use the Blender studio or the game to assess fit.
