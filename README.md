# FUNTASY ONLINE

![The first steps outside Gion Town Center](docs/funtasy/Gion-street.webp)

**Jump straight into Gion** with [Play Gion.cmd](Play%20Gion.cmd) on Windows or open [Gion.tscn](scenes/Gion.tscn) in Godot 4.8 and press **F6**. This uses an isolated preview traveler. Press **Ctrl+N** to walk to a numbered pin or choose a destination from the map legend. [View all 25 landmarks](docs/funtasy/Gion-map.webp).

A playable, offline Godot 4.8 prototype. Create a traveler, take Elder Nori’s errand, hatch a companion and step into Gion. Find wild pets in the southwest meadow.

## Play

[Download the project](https://github.com/funtasyonline/bluebird-vale/archive/refs/heads/main.zip) and extract it. With Godot 4.8 installed, run [Play.cmd](Play.cmd) on Windows or import [project.godot](project.godot) and press **F5**. Choose **SnowWhite**, enter a local profile name and pick an empty character slot. Existing travelers can resume under the same profile.

Left-click to move or interact. Click the objective at the top of the screen for directions. **I** opens the inventory, **P** opens the pet list and **F2** hides the interface.

## Adjust the display

Open **Display** on the realm or sign-in screen, or choose **Settings → Display** in the field. **Alt+Enter** switches between a window and fullscreen. The default window is 1600 × 900 on desktops with enough space.

Choose **Compact**, **Balanced** or **Large** for the interface. Field zoom adjusts the scenery, characters and pets together. Choose **90%** for a wider view or **110%** for a closer look. The game remembers these choices for all travelers on this device.

| [Display settings](docs/funtasy/display.webp) | [Bluebird Village](docs/funtasy/village.webp) |
| --- | --- |
| ![Window, interface and field zoom controls](docs/funtasy/display.webp) | ![A traveler and companion below the village hall](docs/funtasy/village.webp) |

## Try a group battle

![A party and three companions face a wild pack](docs/funtasy/formation.webp)

Hover over an enemy to highlight its ring. **Click once for your traveler and again for your pet.** The two attacks can hit different targets. The gold marker shows whose action you are choosing. Press **Esc** to undo an order before the round starts.

To capture a creature, weaken it to half HP, choose **Item → Seal stone**, select the target and choose **Defend** for your companion. **F10** lets you call a different pet.

For a party, create another traveler under your local profile. Open **Join party** in the field and choose **Add to party**. Your ally and their active pet join the next fight automatically.

## Try the new controls

Clear two creatures to reach level 2. Click the glowing level button to spend **three points**. Click an empty slot to assign an action, use **1–8** to trigger it and right-click to reassign it. The two portraits above the bar switch between your traveler and pet.

Create two characters on one local profile to try pigeon mail. Right-click the party, trade or PvP icon to decline that kind of invitation. Online services are still in development.

[Project notes, controls, save compatibility and tests](project.md)

| Character creation | Town Center |
| --- | --- |
| ![Turn and dye the live character model](docs/funtasy/creator.webp) | ![Speak with Elder Nori](docs/funtasy/town.webp) |
| **Newbie Dungeon** | **Pet battle** |
| ![Recover the gear chests](docs/funtasy/dungeon.webp) | ![Confirm a weakened fox as the target](docs/funtasy/battle.webp) |
| **Attribute points** | **Cards and dolls** |
| ![Allocate three points after leveling up](docs/funtasy/level-up.webp) | ![Browse the doll album](docs/funtasy/album.webp) |
