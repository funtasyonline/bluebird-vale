# Bluebird Vale

Bluebird Vale is the working title for a local Godot prototype of the Fairyland-style MMORPG. The playtest asks one question: does walking across a village, meeting a wild pet, and choosing a round of combat feel good enough to build on? A full run from a blank traveler slot to a captured companion takes about five minutes.

## Run the prototype

Use the standard Godot **4.8 stable** editor with the Compatibility renderer. Import `project.godot` in the Project Manager, open the project, and press **F5**. The entry scene is `scenes/Main.tscn`. The game loads all required assets from this checkout.

On Windows you can also double-click `Play.cmd`. It imports the assets and launches the game. It finds Godot on PATH, via the `GODOT_BIN` environment variable, or in the desktop Godot 4.8 folder used for this playtest.

## First playtest

1. Select **Snow White**, sign in locally as **Guest**, and choose **Create** on a blank page. A different local profile name gives you another three slots.
2. Choose Human, Elf, or Dwarf. Try a cloak dye, assign up to three attribute points, select an apprenticeship, and name the traveler.
3. Open **Bag** or press **I**. Hatch the egg. Close the bag and left-click the cobbles beyond the fountain. Watch the traveler turn, route around its base, and lead the Dew Slime along the same path.
4. Walk east into the meadow for a distance-triggered encounter. To repeat a specific fight, click the visible Cinder Fox or Clover Hare. Your traveler approaches it before battle begins.
5. Set the companion to **Guard** when trying for a capture. **Strike** or use the apprenticeship skill to lower the enemy to half HP or less. **Seal stone** then recruits it. An assisting pet can accidentally defeat the target.
6. Return to the field, open **Pets** or press **P**, and call the captured companion. Click the fountain for HP, MP, herbs, and stones. Press **Esc**, save and switch travelers, then sign in under the same profile and continue.

| Input | Result |
| --- | --- |
| Left-click open ground | Walk to the destination. A second click replaces the route. |
| Left-click fountain or field pet | Walk into range, then rest or battle. |
| I / P | Open or close the bag or pet book. |
| Esc | Close an open window or open the traveler menu. |
| Companion order | Toggle Assist or Guard for the following round. |
| Strike, skill, Guard, herb, seal, or Flee | Commit one player turn. The companion and surviving enemy then act. |

## What the numbers mean

| Apprenticeship | Skill at 3 MP | Reason to test it |
| --- | --- | --- |
| Soldier | Impact | Melee damage with protection against the counterattack. |
| Diviner | Fire Bolt | The strongest single hit. Useful for fast wins. |
| Journeyman | Feint | Reduces incoming damage and leaves at least one enemy HP. Pair with pet Guard to preserve a capture. |

Strength affects normal attacks. Dexterity affects guarding and Feint. Intelligence affects MP and Fire Bolt. Charisma can increase companion damage. Luck of 8 or more finds a field herb after victory or capture. Constitution determines maximum HP. A win or seal gives 12 XP. Level two takes 24 XP.

The pet book records species. Capturing a second individual of the same species awards encounter XP and keeps a single entry. Defeat returns the traveler to the fountain with restored supplies. Flee returns to the encounter location.

## Reference and scope decisions

The working slice uses painted isometric scenery, depth-sorted sprites, a central character preview, side panels, three traveler slots, a compact player HUD, a right-hand toolbar, a field journal, and a separate turn-based arena. The village, meadow, sprites, icons, and balance values were made for this project. The source footage is a visual reference only.

| Reference | What informed this build |
| --- | --- |
| [Fairyland Global database](https://wmomusic.org/fl1/fl1global/) and [class guide](https://wmomusic.org/fl1/Ironwolves2020/Html_Pages/characterclass.php) | Soldier, Diviner, Journeyman and the apprenticeship structure. |
| [New-player pet guide](https://wmomusic.org/fl1/Ironwolves2020/Html_Pages/newplayers.php) and [official pet FAQ](https://fairyland.alta.hk/index/service/) | An inventory egg, a following battle companion, weakening a target, and sealing it. |
| [Character creation footage](https://www.youtube.com/watch?v=p3NWQWgGrYc) | Snow White realm picker, patchwork background, central avatar, side attributes and appearance controls. |
| [Gameplay footage](https://www.youtube.com/watch?v=r1M8juSXGIA) and [trailer](https://www.youtube.com/watch?v=1iLHdPGmhxI) | Camera angle, relative character scale, status bars, toolbar, journal and encounter transition. The gameplay link supplied in chat used these two different video IDs in its text and destination. |

For repeatable short tests, every ancestry starts in this village and every apprenticeship can capture. The first egg is already in the bag, class selection happens during creation, and an eligible seal always succeeds. The two field creatures are repeatable test encounters. Meadow travel also triggers battles after a variable distance. A round contains one opponent, with hero, companion, and enemy acting in that order.

The sign-in selects profiles on the same computer. Online identity, a shared world server, synchronized movement, parties, trading, and persistent online accounts are future systems. The original client offers more appearance controls, maps, sprite frames, occupations, and pet systems than this slice.

## Code map

| Path | Responsibility |
| --- | --- |
| `scripts/main.gd` | Switches screens, builds the field HUD, and handles inventory, companion selection, and autosave. |
| `scripts/entry.gd` | Realm selection, local profile sign-in, traveler slots, live preview, and creation. |
| `scripts/world.gd` | Walkable polygon and fountain footprint in 1536 × 1024 art-space, 12-pixel A* grid, movement, camera, destination marker, follower trail, and encounters. |
| `scripts/actor.gd` and `assets/dye.gdshader` | Foot-anchored sprites, front and rear views, procedural stride, shadows, and cloth dye. |
| `scripts/profile.gd` | Species, classes, attributes, roster, XP, inventory, and local serialization. |
| `scripts/combat.gd` | Owns legal actions, resource costs, damage, capture, and rewards. Returns ordered events with HP snapshots. |
| `scripts/arena.gd` | Consumes combat events, animates attacks, and locks player input during resolution. |
| `scripts/skin.gd` | Shared panel, type, button, texture, and meter construction. |
| `tests/playtest.gd` | Drives the gameplay flow through the actual scene and tests combat rules separately. |

The walkable outline and object footprints belong to the background art. Update the corresponding points in `world.gd` whenever the map changes. The fountain has its own foreground slice for occlusion. Keep actor origins at their feet so Y sorting works.

## Saves and collaboration

The game writes one ConfigFile per local profile and slot in Godot's `user://` directory. Profile lookup ignores case. The editor's **Project → Open User Data Folder** opens that directory. State is saved at character creation, after movement settles, when inventory or companion selection changes, and when returning from combat. Closing the game during a fight resumes the pre-encounter checkpoint.

Use a short feature branch per change, for example `feat/meadow-navigation`. Commit source assets, scripts, Godot UID files and import settings. Godot rebuilds the ignored `.godot/` cache. When balancing combat, update the rules in `combat.gd` and run the test before opening a pull request.

## Verification

Run these commands from the repository root with the Godot executable on PATH.

```shell
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/playtest.gd
```

The test creates a temporary save directory. It checks creation, legal and rejected actions, all nine race/class pairings, click-to-move, obstacle avoidance, follower distance, egg hatching, a visible pet encounter, a walking encounter, capture, switching companions, victory, fleeing, defeat, recovery, progression, and reloading a traveler. It exits with a nonzero status on a failed check.

For visual review, run the same test without `--headless`, followed by `-- --shots=/absolute/existing/folder`. It captures the realm picker, creator, bag, village, and battle.

During a two-person playtest, record the race and apprenticeship, starting position, click destination, and observed result. Useful comparison points are the distance between the traveler and pet when turning around the fountain, how soon a meadow encounter starts, and whether both players can tell when sealing becomes available.

