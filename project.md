# Bluebird Vale

A native Godot playtest of Fairyland-style exploration, turn-based combat, and pet collecting. New travelers start in Town Basement. The blue door leads outside to Bluebird Village, and the stone cellar arch takes you back downstairs.

[Watch the recorded playthrough](docs/playthrough.mp4) · [View the six game screens at native resolution](docs/screens.jpg)

## Run

Open `project.godot` in Godot 4.8 and press **F5**. The Windows launcher `Play.cmd` also imports and starts the project using Godot on PATH, `GODOT_BIN`, or the desktop installation described in the launcher. This revision was also imported, rendered, and playtested with Godot 4.7.2 on Linux using the Compatibility renderer.

The client draws at **800 × 600** and keeps its 4:3 aspect ratio when resized. Artwork, actor models, and UI skins are included in the checkout. No account or game server is required.

## First playtest

1. Select **SnowWhite**, sign in locally, and choose an empty character slot. Set race, appearance, apprenticeship, name, and optional nickname. Spend up to three bonus points.
2. In Town Basement, open the bag with **I**. Right-click the egg or select it and press **Hatch**. Close the bag. Click the floor on the far side of the supplies to watch the traveler route around the crates and the pet follow.
3. Click the fox to the east. The traveler walks into range, then the match switches to a fixed formation on the same location's floor. Walking in the eastern encounter area can also start a battle.
4. Set the pet to **Guard** with **F10**. Click the sword and then the fox to strike. The wand opens class skills and item commands. Weaken the foe to half HP or less, select **Seal stone**, and click the foe to capture it.
5. Return to the field and open **P** to choose the captured companion. Click the keeper to recover HP, MP, herbs, and stones. Use **Esc** to switch travelers.

| Field input | Behavior |
| --- | --- |
| Left-click floor | Walk. A new click replaces the current route. Walls, void, the keeper, and stacked supplies block routes. |
| Click a door, keeper, or wild pet | Approach before traveling, resting, or entering a battle. Right-click also works on the keeper. |
| I / P / M | Open the inventory, open the pet book, or toggle the minimap. Drag a window by its title bar. |
| Left-click an item, then a slot | Move or swap it. Roman numeral tabs select four inventory pages. Layout persists with the character. |
| Right-click an egg or herb | Hatch it or heal. A seal stone is used in battle. |
| F5–F12 | Activate the corresponding bottom-right shortcut. The shortcuts change in battle. |
| Chat entry / Enter | Add a message to the local chat log. |

| Battle input | Behavior |
| --- | --- |
| Sword / F5 | Select Strike, then click the enemy. |
| Shield / F7 | Guard this turn. |
| Wand / F6 | Open the class skill, item, companion order, and flee commands. |
| F8 / F9 | Use a herb, or select a seal stone and click a weakened enemy. |
| F10 / F11 | Toggle the pet's Assist or Guard order, or flee. |
| Esc | Cancel targeting and close the command menu. |

## Visual references

| Screen | Implemented details |
| --- | --- |
| Realm and creation | Patchwork title art, paired gold realm rows, raised indigo headers, jade attribute and appearance controls, RGB sliders, and a live traveler on a golden compass. [Creator footage](https://www.youtube.com/watch?v=p3NWQWgGrYc) |
| Field | Fixed isometric projection, rose stone pavers, cream cutaway walls, a black exterior, offset character shadows, and a second outdoor map with bulbous trees and rounded cottages. [Field and battle footage](https://www.youtube.com/watch?v=r1M8juSXGIA) · [Outdoor reference](https://www.youtube.com/watch?v=1iLHdPGmhxI) |
| HUD and inventory | Edge-mounted status strips, a floating map with facing and coordinates, an open chat log, hotkeys, a paper doll, a status area, and five-column inventory pages. [Official interface guide](https://fairyland.alta.hk/index/newbie/index_01_04.html) · [English inventory reference](https://www.wmomusic.org/fl1/Ironwolves2020/Html_Pages/school.php) |
| Battle | Enemy upper left, party lower right, ground rings, HP at the feet, three orange command buttons at the right edge, and the persistent lower dock. Melee units approach, strike, and return. Fire Bolt and sealing have traveling effects. |

The maps, character models, pets, wordmark, panels, and icons are original artwork. The prototype recreates the composition and controls by eye. The original client textures, models, fonts, and animation frames are not part of the project. The food gauge is a visual placeholder. The three red toolbar slots are reserved. The local battle waits for a player command without a countdown.

## Gameplay and saves

Human, Elf, and Dwarf can select Soldier, Diviner, or Journeyman. Each class skill costs 3 MP. Soldier's Impact reduces the next hit. Diviner's Fire Bolt deals high single-target damage. Journeyman's Feint can leave the target at one HP. A pet in Assist mode can finish a target before it is sealed.

A victory or capture gives 12 XP. The first level takes 24 XP. An eligible seal always succeeds in this playtest. The pet book keeps one entry per species. Defeat returns the traveler to a safe point in the current map. The [Fairyland database](https://wmomusic.org/fl1/fl1global/) informed the race, class, and pet concepts. Combat values are prototype tuning.

Each local profile has three save slots under Godot's `user://` directory. The game saves at creation, when a route finishes, on inventory or companion changes, at map transitions, and after battles. Quitting during battle resumes the pre-encounter checkpoint. Saves from the first prototype retain their characters and rosters and open in the revised village. A position outside its new walkable outline falls back to a safe spawn.

This slice runs on one computer. Network accounts, server-authoritative movement and combat, trading, and a shared persistent world remain future work.

## Developer notes

| File | Responsibility |
| --- | --- |
| `scripts/world.gd` | Both maps, walkable outlines, prop footprints, path smoothing, projected movement speed, camera, following, and encounter triggers. Each backdrop uses 1536 × 1024 art coordinates. |
| `scripts/figure.gd` and `actor.gd` | Jointed 3D miniatures, race and color variations, eight headings, and walking poses. Each figure renders into a transparent orthographic viewport. The field sorts its sprite by the position of its feet. |
| `scripts/skin.gd` and `minimap.gd` | Shared panel frames, icon atlas, shortcut docks, movable title bars, and the map display. |
| `scripts/entry.gd` and `main.gd` | Realm and character selection, creation, travel, chat, inventory placement, companions, and saving. |
| `scripts/profile.gd` and `combat.gd` | Save schema, attributes, resources, roster, legal moves, damage, capture, and rewards. |
| `scripts/arena.gd` and `spell.gd` | Battle targeting, approach and return movement, hit and spell feedback, action locking, and results. |
| `tests/playtest.gd` | Drives the game scene, saves, navigation, field and battle inputs, combat rules, and optional screenshot capture. |

When changing a map, update its walk polygon, portal landing, and interactable footprints together. Preserve the foot origin for every depth-sorted sprite. Keep the logical 800 × 600 client rectangle when repositioning the HUD. Use a feature branch for collaborative changes and commit Godot UID and import settings alongside new assets.

## Verification

From the project directory, run the following commands after a fresh checkout.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/playtest.gd
```

For visual checks, create a screenshots folder and run the test in graphical mode.

```sh
godot --resolution 800x600 --fixed-fps 60 --script res://tests/playtest.gd -- --shots=/absolute/path/to/screenshots
```

The script uses temporary profiles and returns a nonzero exit code on a failed assertion. The run covers all nine race/class combinations, starting and resuming a character, color and nickname persistence, both map entrances, route clearance and following, inventory pages, hatching, targeted strikes and skills, sealing, pet orders, fleeing, defeat, rest, and rewards.

