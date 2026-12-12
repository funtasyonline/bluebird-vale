# Milestone one · Art and audio sources

The team used the built-in OpenAI image generator to make seven original PNG sheets. The generator received text only. The client screenshots and concept views informed the camera, scale, palette and material choices. They remain under `docs/`, which Godot excludes via `.gdignore`.

[Props](../../scripts/props.gd) assigns a rectangle and foot origin to each cutout. [Landscape](../../scripts/landscape.gd) and the [ground shader](../../assets/vale/ground.gdshader) construct the three surfaces in world coordinates. [Skin](../../scripts/skin.gd) slices the illustrated buttons. Godot import settings travel with every source texture.

The five equipment icons in [assets/gear](../../assets/gear) are original path-based SVG drawings. The traveler, NPCs, clothing, equipment and pets use original procedural meshes and animation in [figure.gd](../../scripts/figure.gd), [miniature.gd](../../scripts/miniature.gd) and [actor.gd](../../scripts/actor.gd). [Battle sound](../../scripts/battle_sound.gd) synthesizes short original cues. The realm and creation backdrops are the existing project artwork. Fonts use local system faces with Godot fallback.

The [gameplay recording](first-journey.mp4) comes from Godot Movie Maker. FFmpeg encoded the MP4 locally. The encoder is a development utility and is absent from the game.

## Generation record

### [roofs.png](../../assets/vale/roofs.png)

Transparent PNG

```text
Create an ORIGINAL production sprite atlas for Bluebird Vale, a polished old-school East Asian PC fantasy RPG. Beautiful hand-painted pre-rendered sprites in warm tempera, intricate fine edges, realistic materials and proportions, richly varied subtle color, crisp silhouette and texture even when scaled down. Natural matte afternoon light from upper left. Fixed elevated orthographic GAME camera looking down by 33 degrees, front faces oriented toward the bottom of the screen and horizontal, no perspective, no horizon. Transparent background, clean cutouts. No ground tiles, NO people, NO letters or UI, no labels, no frames, no contact shadows outside the objects. Do not crop or overlap sprites. Invisible regular grid with generous space between sprites, each sprite centered and fully contained in its own cell, no grid lines. SQUARE image. Exactly FOUR similarly substantial individual detailed large buildings in a two-by-two grid. Warm medieval timber town influenced by Gion and decorative storybook guild halls, curved shingled sweeping eaves, hand-carved beams and ivory stucco, stone bases, windows with deep blue glass, fine tile textures and copper ornaments. Entire buildings visible from foundations to roof crests. TOP LEFT: a wide impressive civic hall with sage green tiled roof, prominent open dark arched doorway centered below wide carved cedar lintel with bluebird ornament sign. TOP RIGHT: a timbered inn with blue slate roof, stone chimney and amber lanterns. BOTTOM LEFT: a large ocher plaster workshop with burnt sienna russet tiled roof, smoking chimney, stacked lumber at side. BOTTOM RIGHT: a cozy cottage with indigo blue-gray roof, hanging flowers, tiny dormer window and carved door. Real architectural proportions, not cartoon icons; no lawns or bases.
```

### [grove.png](../../assets/vale/grove.png)

Transparent PNG

```text
Create an ORIGINAL production sprite atlas for Bluebird Vale, a polished old-school East Asian PC fantasy RPG. Beautiful hand-painted pre-rendered sprites in warm tempera, intricate fine edges, realistic materials and proportions, richly varied subtle color, crisp silhouette and texture even when scaled down. Natural matte afternoon light from upper left. Fixed elevated orthographic GAME camera looking down by 33 degrees, front faces oriented toward the bottom of the screen and horizontal, no perspective, no horizon. Transparent background, clean cutouts. No ground tiles, NO people, NO letters or UI, no labels, no frames, no contact shadows outside the objects. Do not crop or overlap sprites. Invisible regular grid with generous space between sprites, each sprite centered and fully contained in its own cell, no grid lines. SQUARE image. Exactly NINE individual original objects, a precise three by three sprite grid for an outdoor Japanese-inspired fantasy village in spring, warm sunlit greens with blue-green shadows and dappled light. Top row: a broad detailed deciduous oak with many layers of leaves in green, a Japanese pink flowering cherry tree with twisting trunk, a tall green conifer pine. Middle row: a sunny leafy shrub dotted with small blue and white flowers, low cluster of meadow stones with moss and grass, a little patch of wildflowers with daisies and golden buttercups. Bottom row: rustic wooden split rail fence with two posts, a wooden arrow signpost with two unmarked opposing directions, a beautiful round tiered stone public fountain with sparkling blue water. Keep whole silhouettes inside respective cells, fine detailed leaves and branches, no ground.
```

### [civic.png](../../assets/vale/civic.png)

Transparent PNG

```text
Create an ORIGINAL production sprite atlas for Bluebird Vale, a polished old-school East Asian PC fantasy RPG. Beautiful hand-painted pre-rendered sprites in warm tempera, intricate fine edges, realistic materials and proportions, richly varied subtle color, crisp silhouette and texture even when scaled down. Natural matte afternoon light from upper left. Fixed elevated orthographic GAME camera looking down by 33 degrees, front faces oriented toward the bottom of the screen and horizontal, no perspective, no horizon. Transparent background, clean cutouts. No ground tiles, NO people, NO letters or UI, no labels, no frames, no contact shadows outside the objects. Do not crop or overlap sprites. Invisible regular grid with generous space between sprites, each sprite centered and fully contained in its own cell, no grid lines. SQUARE image. Exactly NINE highly detailed furniture props on a perfectly spaced 3 columns by 3 rows sprite atlas. TOP row: round table with sage green cloth trimmed in golden embroidery with delicate flower vase on top, a matching elegant high-backed curved mahogany chair with sage upholstery, an elegant brass planter with a tall twisting leafy topiary. MIDDLE row: curved elegant reception counter jade green marble top and dark carved wood sides with a stack of papers and a small bell on it, ornate tall full bookcase, a tall golden standing lamp with lit ivory shade. BOTTOM row: CLOSED small domed wooden treasure trunk with brass fittings and large gold latch, matching OPEN wooden treasure trunk with dark empty interior same size and direction, large wooden stairs (a single straight flight of 8 steps receding upward from front towards top of screen with raised posts and ropes at both sides, bottom step nearest viewer, stairway rises straight back, NO floor underneath). Finely detailed and grounded, regular proportions.
```

### [surfaces.png](../../assets/vale/surfaces.png)

Opaque PNG

```text
Square production-ready map texture atlas, 2x2 equally sized square quadrants. Absolutely NO spacing, borders, frames, shadows or text, completely edge to edge. DIRECTLY overhead orthographic seamless texture samples from a beautifully illustrated painterly fantasy East Asian PC RPG. The texture itself is all you see. TOP LEFT: bright warm olive leaf-green spring meadow grass with tiny blades and subtle dappled variations no big flowers, no path. TOP RIGHT: warm pale grey and cream medieval cobblestones, small irregular rounded angular stones with natural muted beige highlights and mossy seams, around 16 stones across. BOTTOM LEFT: a continuous floor of dusty mauve gray worn stone tiles with dark thin seams in a regular diamond pattern, about 10 tile diamonds across. BOTTOM RIGHT: deep midnight sapphire blue luxurious woven cloth carpet decorated with small subtle repeating stylized teal curling vine scroll motifs in rows, evenly spaced regular repeats like damask. No fringe, no divider lines. Meticulously detailed natural soft materials in bright diffused daylight. Matte, sophisticated, high-resolution, hand-painted fine grain. No perspective, just the four flat textures filling each quarter to the very edges.
```

### [trade.png](../../assets/vale/trade.png)

Transparent PNG

```text
Create a production sprite atlas for Bluebird Vale, a polished old-school East Asian PC fantasy RPG. Beautiful hand-painted pre-rendered sprites in warm tempera, intricate fine edges, realistic materials and proportions, richly varied subtle color, crisp silhouette and texture even when scaled down. Natural matte afternoon light from upper left. Fixed elevated orthographic GAME camera looking down by 33 degrees, front faces oriented toward the bottom of the screen and horizontal, no perspective, no horizon. Transparent background, clean cutouts. NO people, NO letters or UI, no labels, no frames, no grid lines. Do not crop or overlap sprites. SQUARE image, 2 columns x 2 rows. Exactly FOUR finely-detailed original objects for a medieval Gion inspired village market. TOP LEFT: a beautiful wood market stall with a striped blue and ivory canvas awning selling piles of fresh fruit, baskets, sacks. TOP RIGHT: wooden artisan stall with red and cream awning and handmade blue ceramic pots in a row. BOTTOM LEFT: a short arched stone bridge seen broadside from above, walk LEFT to RIGHT continuously, cobbled paved surface horizontal, short stone railings and ornaments on the back and front, no river, NO land. BOTTOM RIGHT: cluster of round wooden barrels and wooden shipping crates with sacks stacked for storage. Entire props visible, realistic proportions, separated.
```

### [walls.png](../../assets/vale/walls.png)

Opaque PNG

```text
A production texture asset for an original premium retro fantasy RPG. ONE extremely wide LANDSCAPE straight-on orthographic strip of medieval Japanese interior plaster wall. Perfectly flat facing the viewer, zero perspective. The entire image is filled edge-to-edge by the single wall surface with no framing or floor. Worn warm pale cream limewash plaster with fine hand painted ochre and umber color variation, interrupted at regular intervals by five vertical carved warm old cedar support beams with brass rivets. Across very top and very bottom a wide dark wooden horizontal moulding with subtle gold detailing, a slim muted sage wooden chair rail runs across the whole width one third of the way up from bottom. Only the surface of this wall. No windows, no text, no doors, NO people, no lanterns, no roof or floor or ceiling visible. Horizontal edges parallel to screen top. Classic hand painted high resolution pre-rendered environment art, light from upper left. Wide ratio 3:1.
```

### [icons.png](../../assets/vale/icons.png)

Opaque PNG

```text
A production item inventory icon sheet for an original handpainted Japanese fantasy PC RPG. SQUARE 4 by 4 uniform grid. Exactly 16 equally sized icons, placed centrally on 16 perfectly equal dark midnight navy-blue square backgrounds that seamlessly touch, no grid lines, outlines or visible dividers, no text or labels. Polished handpainted miniatures in vibrant gemstone colors, very strong readable silhouettes and beautiful gold edges. Keep each icon away from its cell edges. Row 1, left to right: white dove in flight, a folded green map, brown leather backpack, closed turquoise book with a golden paw print. Row 2: golden sun, blue crescent moon, silver sword diagonal on red, blue kite shield. Row 3: a golden staff with blue star tip, spotted white and orange egg, cluster of green healing leaves, pink faceted crystal. Row 4: ivory chat bubble, smiling yellow happy face, pouch of coins, running winged leather boot. Each item centered and with ample breathing room (10% margin).
```
