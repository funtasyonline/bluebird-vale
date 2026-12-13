# Skill and spell icon style

Use [the battle sheet](../assets/vale/icons.png) for the light, edge and color treatment and [the toolbar](../assets/vale/toolbar.webp) for the rounded proportions. Compare each new icon with these three in the game before adding it.

| Reference | Silhouette | Color and material |
| --- | --- | --- |
| <img src="../assets/skills/fireball.png" width="68" alt="Fireball"> [Fireball](../assets/skills/fireball.png) | Round core with three curling flames | Honey yellow, orange and vermilion with a gold rim like the sun |
| <img src="../assets/skills/blizzard.png" width="68" alt="Blizzard"> [Blizzard](../assets/skills/blizzard.png) | Six broad arms and one curved gust | Pale ice, periwinkle shadows and a sapphire like the wand |
| <img src="../assets/skills/prayer.png" width="68" alt="Prayer"> [Prayer](../assets/skills/prayer.png) | Winged heart under a halo | Rose crystal, ivory feathers and lavender shadows like the dove |

## Drawing the icon

- Give each action one distinct silhouette. Check that its shape identifies the spell even without color. Center it on a square, transparent canvas. Aim for about 86% coverage along the longest dimension. Keep every tip in frame and leave the upper-left corner clear for the shortcut number.
- Paint broad gouache strokes and rounded volumes. Use warm light from above left, one cream highlight, a strong middle tone, and a plum-brown shadow. Follow the silhouette with a narrow honey-gold bevel. Keep the bevel width consistent with Fireball and Blizzard.
- Choose one dominant element color and a small accent. At 22 pixels, the outline and large shapes should carry the design. Leave out text, baked-in backgrounds, frames, floating particles, drop shadows and surrounding glow. The game supplies button states, cost, text and visual effects.
- When generating a new icon, provide the two reference sheets and the closest finished icons. Use the [Mage prompts](mage-spells.md#icon-artwork) or the Prayer prompt below and replace the subject paragraph.

## Adding it to Godot

1. Save the transparent PNG as `assets/skills/<skill_id>.png`. Keep the catalog ID stable so existing shortcuts keep working.
2. Import with mipmaps enabled and a 256-pixel size limit. Register it once in [SkillIcons.ICONS](../scripts/skill_icons.gd). The book, battle menu, drag preview, picker and hotbar all read from that registry.
3. Check the 22–26 px rows, 32–34 px drag and hotbar icons, and 64–84 px detail cards. Inspect the normal, selected and unavailable states against their actual backgrounds. Check the hotkey number at 800 × 600. Run `godot --path . --resolution 800x600 --fixed-fps 60 --script res://tests/skill_icons.gd` with a graphical display.

[See the battle menu](funtasy/mage-icons.png) · [See a drag in progress](funtasy/skill-drag.png) · [Watch Prayer in the field](funtasy/prayer.mp4)

## Prayer prompt

The built-in image generator used the battle sheet, toolbar, Fireball and Blizzard as images 1 through 4.

```text
Use case: style-transfer
Create exactly ONE new spell icon for the game in the supplied reference art. Image 1 is the game's existing battle icon sheet and defines the style. Match the gold sun, blue moon, jeweled wand and shield in that sheet. Image 2 shows the same game's small character toolbar, for the friendly rounded proportions and readability. Images 3 and 4 are matching icons from the exact same spellbook. Copy their painted trim width, value range and relative size on the canvas.
Draw a single, isolated, chunky little fantasy emblem like a miniature hand-painted inventory item. Match the game's satin gouache color planes, softly rounded volume, warm upper left highlights, short painted strokes, rich plum-brown contour shadow and a narrow honey-gold beveled edge following the actual silhouette. Clean simple value groups for use as a 24 pixel game sprite.
Prayer. A golden four-pointed star with a plump faceted pink rose crystal heart in its center, cradled between two small upward-curled ivory angel wings. Just three broad, rounded feather tips on each wing with soft lavender-blue shading, like the dove in the reference. A single thick golden elliptical halo floats just above the star. Readable, tender, cheerful, symmetric. Keep the heart and wings large and visually joined as a compact single shape. Just the symbolic emblem.
Square canvas with true transparent alpha. Center the whole single silhouette, filling about 86 percent of the canvas with clear even breathing room around it. Keep all tips inside the frame. No other objects. No face, letters, numbers, text, square, card, frame, background color, ground, shadow beneath the object, smoke, glow, lens flare, scattered particles, weapon, or sprite sheet. Output just the one standalone game icon.
```
