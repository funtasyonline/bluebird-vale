# Map, item and NPC editors

Open [Edit Content.cmd](../Edit%20Content.cmd) from the project folder on Windows. In Godot 4.8, open [ContentEditor.tscn](../scenes/ContentEditor.tscn) and press **F6**. The game still starts with **F5** or [Play.cmd](../Play.cmd).

## Make a first map

1. In **Maps**, choose **New map**. Name it *Lantern Grove*, choose **Meadow** and keep **Include starter scenery** checked. Leave **Connect to** set to Gion.
2. Choose **Create map**. The teal pin marks the playtest spawn. The gold pin marks a two-way portal. The editor has already placed the other end in Gion.
3. Choose **Scenery**, pick a tree and click the map to place it. Press **Esc** to return to **Select**. Drag the tree to move it, or select it to change its width, flip it or let travelers walk through it.
4. Choose **Save maps**, then **Playtest**. Click the portal in the field to travel to Gion. Click it again to return. **Ctrl+N** shows the area overview.

![Lantern Grove in the map editor, with the scenery palette, spawn point and portal to Gion](funtasy/map-editor.webp)

### Connect two maps

Create another map with **Connect to** set to Lantern Grove. You can also link two existing maps. Open the source, choose **Link**, pick the destination in the inspector and click open ground. The editor switches to the destination. Click there to place the return portal, or press **Esc** to cancel.

Under **Custom portals**, click a destination to locate the portal. Drag its marker to move it. **Show other end** jumps to the return point. **Remove both ends** deletes the pair. You can add portals and NPCs to Gion, Town Center, Bluebird Village and Newbie Dungeon. Their original layouts and characters stay in place. In normal play, finish Jeff’s errand to unlock the portals.

### Edit the layout

| Control | Action |
| --- | --- |
| Wheel, right-drag, **Fit** | Zoom around the cursor, pan, or see the whole map. |
| **Select** | Click empty ground for the name, ground style and dimensions. Duplicate a layout to reuse its scenery and barriers. |
| **Snap** | Align placements to the game's 12-pixel walking grid. Use the inspector for exact coordinates. |
| **Block** | Drag a rectangle to keep travelers out. **Collision** shows blocking footprints in red. |
| **Spawn** | Set the playtest starting point. Travelers entering through a portal arrive at that portal. |
| **Delete** | Remove the selected object while the canvas has focus. |

Each custom map needs a route back to the original world. Save checks both directions between the spawn and each portal with the game's pathfinding. If a route fails, check the message at the bottom, turn on **Collision**, and move the obstacle or the portal. Scenery such as houses and chests is decorative. It does not create an interior or grant rewards.

## Add an item

1. In **Items**, choose **New item** and pick **New material**, **New consumable** or **New gear**. To start from an existing example, double-click one of the built-in templates. The original stays unchanged.
2. Set the display name, description and buy price. Click an icon to see it in the inventory preview. For *Orchard Tonic*, choose a consumable and set Health to 18 and Mana to 6.
3. Choose **Save items**, then **Playtest**. The preview opens in Gion with the selected item in the bag. Try **Use**, **Eat** or **Equip**. Closing the preview discards its temporary traveler.
4. Add the item to a shopkeeper under **Shop**. Visit that shopkeeper in a fresh game session to purchase it. Sell spare goods to Mark in Gion or Sora in Bluebird Village.

![Orchard Tonic showing its icon, price, health and mana effects in the item editor](funtasy/item-editor.webp)

Materials and consumables stack in groups of 40. Consumables must restore health, mana or food. Gear uses an existing equipment model, which determines the slot, appearance and class restriction. Choose an attribute and bonus. The inventory icon is independent of the model.

After the first save, the item ID, type and equipment model stay fixed so existing characters can keep using their copies. **Duplicate** creates a new editable item. **Archive** removes an item from the store and keeps owned copies usable. **Restore** puts it back on sale.

## Place a shopkeeper or quest giver

1. Save your map and items in their own tabs. For this example, save *Lantern Grove*, *Orchard Tonic* and a material named *Wild Ginger* priced at 4 coins.
2. Open the map and choose **Edit NPCs here**, or select **NPCs** and choose a map. Click **New NPC**, then click open ground. The teal dot marks where the traveler will stand to talk. Leave room below the character and keep a clear path to the spawn.
3. Name the character *Nell* and set her role to *Herbalist*. Choose a race and outfit under **Looks**. Any outfit can offer a shop or quests.
4. In **Dialogue**, write a greeting. Choose **Add page** to continue the conversation. Use **Earlier** and **Later** to reorder up to eight pages of 220 characters each.
5. In **Shop**, check *Wild Ginger* and *Orchard Tonic*. Prices come from **Items**. Clear all checks to close the shop.
6. In **Quests**, check **Offer a delivery quest**. Give it a title and request, require one *Wild Ginger*, and choose *Orchard Tonic* as the reward. You can also award coins and XP.
7. Choose **Save NPCs → Playtest**. The preview starts in conversation with Nell. Accept the quest, buy the ginger and collect the reward. Press **J** to check the journal. Closing the preview discards the temporary traveler.

![Nell on Lantern Grove with her conversation, quests and shop configured](funtasy/npc-editor.webp)

Each NPC can offer one custom delivery and any of the six listed Gion quests. The Gion quests keep their original givers, prerequisites, progress and rewards. Travelers can complete each quest once, even if multiple characters offer it. Normal travelers unlock these quests after Jeff’s introduction. The multi-stage stories and errands stay with their original characters.

Drag a character to reposition them. To change maps, choose **Move**, select a destination and click the new location. Moving or renaming an NPC preserves delivery progress. **Duplicate** creates a separate character with independent delivery progress. **Delete** removes a custom character and their assignments. You can undo this before saving.

Move or delete a map’s NPCs and save them before removing that map. Archiving an item hides it in shops. If a delivery requires or rewards the item, update the quest and save the NPC first.

## Save and share changes

**Ctrl+S** saves the active tab. An asterisk marks a tab with unsaved changes. Switch tabs freely. **Undo** and **Redo** work independently in each tab until you save or reload. While typing, **Ctrl+Z** edits the text field. **Reload** reads the active file from disk and asks before discarding a draft.

Maps and portal pairs live in [content/maps.json](../content/maps.json). Items live in [content/items.json](../content/items.json). Characters, dialogue, quest assignments and shop stock live in [content/npcs.json](../content/npcs.json). Commit the corresponding files with the project. Restart any running game or launch a new playtest to load changes. If a file changes outside the editor, saving stops so you can preserve your changes and reload the other version.

The editors require a writable project folder. When making an exported game, include all three JSON files in the export's non-resource file filter.

## Check the editors

Run these from the project root with Godot 4.8. The tests use temporary files and in-memory drafts.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/content_editor.gd
godot --headless --script res://tests/item_editor.gd
godot --headless --script res://tests/content_preview.gd
godot --headless --fixed-fps 60 --script res://tests/custom_maps.gd
godot --headless --fixed-fps 60 --script res://tests/custom_items.gd
godot --headless --fixed-fps 60 --script res://tests/npc_editor.gd
godot --headless --fixed-fps 60 --script res://tests/npc_inspector.gd
godot --headless --fixed-fps 60 --script res://tests/npc_interaction.gd
godot --headless --fixed-fps 60 --script res://tests/npc_quests.gd
```
