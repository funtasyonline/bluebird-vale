# Mage spells

[Watch both casts in a three-enemy battle](funtasy/mage-spells.mp4)

| Spell | Rank | MP | Effect on the selected row |
| --- | ---: | ---: | --- |
| [Fireball](../assets/skills/fireball.png) | 12 | 15 | A volley arcs from the staff, with a flash and rising embers at each hit. |
| [Blizzard](../assets/skills/blizzard.png) | 24 | 35 | Swirling snow gathers over the row. Falling ice bursts into crystal shards. |

Choose Mage as a Diviner at level 10. Use **Ctrl+X** in the field to inspect the spells. In battle, press **F6**, select a spell and point to an enemy to see its row. Click to cast and confirm your pet's action if prompted. To bind a spell, select an empty traveler shortcut and choose **Class skills**.

The [animation](../scripts/mage_cast.gd) follows the same target order as combat. The [stage](../scripts/battle_stage.gd) updates health, damage numbers and recoil at each impact. The [sound cues](../scripts/battle_sound.gd) use the same release and travel time. The arena speeds up longer rounds.

## Reproduce the preview

Run from the project root with Godot 4.8. The preview creates two temporary battles using a level 40 Mage and writes numbered frames and WAV files to a fresh folder. At 30 fps the log reports the frame where each audio clip begins. To collect only stills, replace `--frames` with `--shots`.

```powershell
$folder = Join-Path $env:TEMP ("mage-" + [guid]::NewGuid())
godot --path . --resolution 1280x960 --fixed-fps 30 --script res://tests/mage_preview.gd -- "--frames=$folder"
```

## Icon artwork

[See both icons in the battle menu and hotbar](funtasy/mage-icons.png)

The built-in image generator used the [battle icons](../assets/vale/icons.png) and [toolbar](../assets/vale/toolbar.webp) as style references. Fireball picks up the sun's curved gold edges. Blizzard uses the blue jewel and pale highlights from the wand. Transparent margins let each menu's background show through. Godot imports the PNGs at 256 pixels with mipmaps for the smaller buttons.

### Fireball prompt

```text
Use case: style-transfer
Create exactly ONE new spell icon for the game in the supplied reference art. Image 1 is the game's existing battle icon sheet and defines the style. Match the gold sun, blue moon, jeweled wand and shield in that sheet. Image 2 shows the same game's small character toolbar, for the friendly rounded proportions and readability.
Draw a single, isolated, chunky little fantasy emblem like a miniature hand-painted inventory item. Match the game's satin gouache color planes, softly rounded volume, warm upper left highlights, short painted strokes, rich plum-brown contour shadow and a narrow honey-gold beveled edge following the actual silhouette. Clean simple value groups for use as a 24 pixel game sprite.
Fireball. A plump, round, golden-amber fireball flying diagonally down to the left. The golden sun from Image 1 is its closest visual relative. One big luminous honey-yellow round heart with a small buttery cream glint, wrapped by a plump curving vermilion and persimmon flame mantle ending in three short, playful curled flame points swept to the upper right. The gold lip outlines the outside of the flame. Warm orange shaded folds. The round heart fills most of the icon.
Square canvas with true transparent alpha. Center the whole single silhouette, filling about 86 percent of the canvas with clear even breathing room around it. Keep all tips inside the frame. No other objects. No face, letters, numbers, text, square, card, frame, background color, ground, shadow beneath the object, smoke, glow, lens flare, scattered particles, weapon, or sprite sheet. Output just the one standalone game icon.
```

### Blizzard prompt

```text
Use case: style-transfer
Create exactly ONE new spell icon for the game in the supplied reference art. Image 1 is the game's existing battle icon sheet and defines the style. Match the gold sun, blue moon, jeweled wand and shield in that sheet. Image 2 shows the same game's small character toolbar, for the friendly rounded proportions and readability.
Draw a single, isolated, chunky little fantasy emblem like a miniature hand-painted inventory item. Match the game's satin gouache color planes, softly rounded volume, warm upper left highlights, short painted strokes, rich plum-brown contour shadow and a narrow honey-gold beveled edge following the actual silhouette. Clean simple value groups for use as a 24 pixel game sprite.
Blizzard. A chunky symmetrical six-armed ice-blue snowflake like the star jewel on the wand from Image 1. Broad short frost branches with one pair of small forks per arm and diamond-cut tips. One small rich sapphire jewel set in a simple honey-gold bezel in the center. Frost-blue enamel faces, creamy white facets, periwinkle shadows, narrow gold lip on the outside. A single tapered pale blue gust curves under the lower point and up the right side, similar to the wind on the boot in Image 1. Keep the six-pointed silhouette instantly clear.
Square canvas with true transparent alpha. Center the whole single silhouette, filling about 86 percent of the canvas with clear even breathing room around it. Keep all tips inside the frame. No other objects. No face, letters, numbers, text, square, card, frame, background color, ground, shadow beneath the object, smoke, glow, lens flare, scattered particles, weapon, or sprite sheet. Output just the one standalone game icon.
```
