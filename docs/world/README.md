# Funtasy Online world atlas

In the game, press **Ctrl+N** to enlarge the area map, then choose **World Atlas** at the bottom. It opens a separate, draggable window. The atlas starts at your current area. It shows routes and field notes without moving your traveler.

Open [index.html](index.html) in a browser to use the standalone version. This single file works offline, including the game artwork, fonts and their licenses. Select a landmark to inspect exits, interiors and grassland encounters. **Find a route here** follows the shortest chain of open doors from your chosen starting point. The arrows matter. Bluebird Village returns to Gion through Town Center.

The diagram shows travel after the starter quest. Both Northern and Southern Grassland lead to Western Grassland and its Light Temple. The south road from Southern Grassland descends into the Valley of Fear. Along the valley, encounters change from north to south. In the grasslands, they change from west to east.

Dotted connections represent closed roads, Slime Maze and Rat Cavern. Destinations mentioned only in conversations do not count as separate stops. The drawing shows connections and does not measure distance.

## Updating the atlas

After Godot has imported the game, run this from the project root.

```sh
godot --headless --script res://docs/world/export.gd
```

The exporter refreshes the `atlas-data` block inside `index.html` and the game’s `assets/vale/world_atlas.tres` using the same routes, room parents, signposts, encounter groups and sprite sheets. It checks that every interior has an entrance and a return door. Review the changes and commit the page alongside changes to the game.

The `layout` table in the HTML’s `atlas-layout` JSON block controls each landmark’s desktop coordinates, phone coordinates, sprite key, category and field notes, in that order. New main areas without coordinates appear below the diagram until you position them. Update the `tips` table for new door labels and `notes` for room descriptions. Check both wide and narrow screens when moving landmarks.
