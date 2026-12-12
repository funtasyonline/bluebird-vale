# FUNTASY ONLINE

FUNTASY ONLINE is a 2.5D, class-based pet RPG in Godot 4.8. This offline prototype covers the first errand, from meeting Elder Nori in Town Center to capturing a wild pet east of Bluebird Village. Use the same GitHub checkout after the name change.

![The FUNTASY ONLINE starter hall, with the traveler facing Elder Nori](docs/funtasy/town.webp)

## December 12, 2026 interface update

The new field interface keeps combat resources, time and social controls across the top. The bottom corners hold chat, menus and two customizable shortcut bars. The screens below come from Godot 4.8.

| [Level up](docs/funtasy/level-up.webp) | [Pigeon mail](docs/funtasy/mail.webp) | [Album](docs/funtasy/album.webp) |
| --- | --- | --- |
| ![An evening level-up with trade and PvP turned off](docs/funtasy/level-up.webp) | ![Send a local letter](docs/funtasy/mail.webp) | ![Collect creature dolls](docs/funtasy/album.webp) |

### Reading the HUD

- **Top left** shows green HP, blue MP and yellow Food. Click Food to eat one meal for up to 30 satiety. Travelers start with three meals. Resting with Ivo restores the gauges and restocks meals. Satiety falls by one every 30 game minutes. There is no penalty at zero in this build.
- **Level** pulses while points remain. Each level after the first grants three points, separate from the three creation points. Click the level or Attributes, then a **+** beside STR, DEX, INT, CHA, LUK or CON. Hover over a plus for its effect. Each click saves immediately.
- **Top center** shows the date and clock above EXP. In the field one real second advances one game minute. Each season lasts 30 days. The sun appears at 06:00 and the moon at 18:00. The clock pauses in battle and while signed out.
- **Top right** holds pigeon mail, party, trade, PvP and the collection book. Left-click an invitation icon to write a request. Right-click it to reject incoming requests of that kind by default. A red X marks each blocked type. Right-click again to allow it. Hatching unlocks a card and doll, sealing unlocks a card and victory unlocks a doll. There are three species in each set.
- **Minimap** shows the area, current coordinates, facing, route and objective. Select Map to enlarge it and click a pin to walk there.
- **Chat** sits above the nine shortcuts. The quill opens the background mask and separate filters for Local, Whisper, Party, Guild and System messages. Use the channel selector beside it. For a whisper, type the name in the lower field and press Enter, then type the message above.
- **Bottom left** opens Attributes, Work Skills, Pets, Friends, Inventory, Map, Emotes, Motions and Settings in that order. Settings includes nameplates, the objective shortcut, NPC guide, chat options and traveler switching.
- **Bottom right** has eight initially empty slots per bar. Use the two portraits above slot eight to switch between traveler and pet. Click an empty slot to assign a command. Click a filled slot or press **1–8** to use it. Right-click to change or clear it. The bars carry into battle. Attacks still need a target. Field pet orders set the starting order for the next fight. Changes made during battle save when you return to the field.

### Testing local delivery

1. Create two differently named travelers under one local profile. **Settings → Save and switch traveler** returns to selection.
2. Open Friends on the first traveler. Choose **Mail** for a letter or **Tell** for a whisper. Send the message and switch to the recipient.
3. Click the pigeon to read, reply or delete. The counter tracks unread mail. A mailbox holds 50 messages of up to 300 characters. Duplicate recipient names stop delivery.
4. Right-click Trade on the recipient, switch back and try sending a trade invitation. The sender should see a decline and the recipient should receive no letter.

Mail, whispers, friends and invitations use the other two save slots on the same computer and profile. Use one game instance at a time. Party and Guild chat are local previews. Invitations do not start a multiplayer party, item exchange or duel. A future server will need to own identity, message delivery and invite permissions.

### Field and encounter features

- The [realm screen](docs/funtasy/title.webp) and Godot window use the new name. The [character creator](docs/funtasy/creator.webp) shows the live model, the class skill and the selected dye. Drag across the traveler or use the arrows to turn. Toggle **Walk** and **Stand** to check the gait. Returning travelers appear with their level, class and active pet.
- Town Center has a jade registry desk, arched windows and warm herringbone paving. The [dungeon](docs/funtasy/dungeon.webp) uses slate, stone foundations and pools of lamplight. The blue and gold interface leaves the field visible around small parchment conversations.
- A click ends on the selected ground point. The minimap traces the current path. Hold the left button over open ground to steer as the camera follows. The pet retraces turns at a fixed distance.
- Hover over a wild pet to see its element, health and capture threshold. When eligible, click **Seal** below the pet or press **F9**, then [confirm the target](docs/funtasy/battle.webp). Cancel with **Esc** before confirming to keep the stone.

[Earlier milestone recording](docs/milestone/first-journey.mp4) · [Earlier screenshots](docs/milestone/README.md) · [Earlier art and audio notes](docs/milestone/assets.md)

## Play

On Windows, double-click [Play.cmd](Play.cmd). It imports the assets and launches the game. The launcher looks for `GODOT_BIN`, Godot on PATH, and the extracted Godot 4.8 Windows build in Downloads or Desktop. Alternatively open [project.godot](project.godot) in Godot 4.8 and press **F5**.

Select **SnowWhite**, use a local profile name and pick **Create** in an empty slot. The profile name selects local files and has no network login. Each profile holds three independent travelers. Use a new traveler to play the first errand. Existing prototype travelers keep their village access.

### First journey

1. Choose Human, Elf or Dwarf and one of Soldier, Diviner or Journeyman. Customize the traveler, spend up to three bonus points and select **START**.
2. In **Town Center**, click Elder Nori by the jade desk. Accept the errand. The red street rug stays locked while the east passage opens. Click the gold objective in the top strip at any point to walk to the next interaction.
3. Take the wooden stairs inside the east passage to the **Newbie Dungeon**. From Mina, walk east for the Armory, south around the crates for the Storeroom, then east along the lower passage for the Hatchery. Click each chest to approach and open it. You can go upstairs at any stage.
4. The Armory holds the apprenticeship’s starter weapon. The Storeroom grants Scout Armour and a Clover Ring together. The Hatchery requires both gear chests and grants one Beast Egg. Wearing the gear is optional.
5. Open **Inventory** with **I**. Right-click the egg or select it and press **Hatch** either downstairs or in the hall. Your first companion will be a Dew Slime, Cinder Fox or Clover Hare. Each has an equal chance.
6. Return to Elder Nori and choose **Report success**. This conversation opens the street. Walk across the red rug into **Bluebird Village**. Both interior areas remain accessible through the timber hall.
7. Follow the cobbles east to the fountain. Keeper Ivo restores health, mana, herbs and seal stones. Visit the market and workshop to the north, or follow the south lane past the inn and pond. The lanes reconnect. Cross the stone bridge to reach the meadow.
8. Click a wild pet or walk through the gold-flowered grass. For a first capture, set the companion to **Guard** with **F10**, strike or cast until the target has half HP or less, then press **F9** and click the target. After returning to the field, open **P** and **Call** the new companion.

## Controls

| Field input | Action |
| --- | --- |
| Left-click ground or a character, chest or door | Walk, replace the current route, or approach and interact. Right-click also works on Ivo. |
| Hold left mouse on open ground | Steer toward the pointer. Release to finish the current route. Starting on a character, door, chest or control keeps the normal click action. |
| Gold objective | Walk to the next NPC, chest or exit, or select the egg in Inventory. |
| Settings → NPC guide | Use Walk on this map to approach a resident. |
| Level or Ctrl+Z | Open attributes to spend saved points. |
| 1 through 8 | Activate the selected traveler or pet bar. |
| I or Ctrl+B | Inventory on the right. Left-click an item and another slot to move or swap. Use the Roman numerals to change page. Right-click to use or equip. Right-click equipped gear to remove it. |
| Ctrl+Z, Ctrl+X, Ctrl+C or P | Switch the left window between Player Status, Work Skills and Pet List. The Collection tab shows numbered species discoveries. |
| M, Ctrl+N | M toggles map visibility. Ctrl+N cycles compact, overview and hidden. Select a pin in overview to walk there. Gold rings indicate objectives. Red doors are locked. |
| Esc | Close the current dialog or panel, then open the traveler switcher. |
| F2 | Hide or restore the field HUD and nameplates for screenshots. |
| F5 through F12 | Inventory, Pet List, map, herb, egg, local chat, wave and status. |
| Drag a title bar | Reposition a window. Inventory and the left window can stay open together. |
| Enter | Focus chat or send to the selected channel. Text editing takes priority over game shortcuts. |

### Battles

The 25-second decision clock continues during menus, pet orders, targeting and chat. The last five seconds show a warning. At the deadline the traveler and companion hold, no resources are spent and the enemy acts once. The clock stops during resolution and results. A new round starts only after the actors settle.

| Battle key | Action |
| --- | --- |
| F5 | Strike, then click the enemy or confirm the focused target with Enter. |
| F6 | Open the current skill list. Each skill uses 3 MP. |
| F7 | Guard this turn. An assisting companion can still attack. |
| F8 | Use a field herb to restore up to 18 HP. |
| F9 | Select a seal stone, then confirm a target at or below half HP. |
| F10 | Toggle Assist and Guard without spending the turn. |
| F11, F12 | Flee or focus local chat. |
| Esc | Cancel the pending target or close the active command panel. |

The right strip includes separate Magical Skills, Class Skills, Item, Pet List and battle log panels. Soldier’s Impact reduces retaliation. Diviner’s Fire Bolt is a ranged spell. Journeyman’s Feint leaves at least 1 HP, but an assisting pet can still finish the enemy. Seals are guaranteed at the threshold. Victory and capture each award 12 XP. The first level requires 24 XP. Defeat restores the party at the safe village landing.

## Saves and migration

New saves use Godot’s `user://` directory, normally `%APPDATA%\Godot\app_userdata\FUNTASY ONLINE` on Windows. When a slot is missing there, the game checks the sibling `Bluebird Vale` folder for that same slot and continues to read and write the original file. If both exist, the new folder wins. Keep the same local profile name to resume. The filename combines a hash of the trimmed, lowercased local profile name with the traveler slot. The game saves on creation, after movement stops, on inventory and quest changes, on travel, before a battle and on return from its result. Closing during a battle leaves the pre-encounter checkpoint in place.

Version 3 adds allocated level points, time, food, preferences, action bars, friends, inbox and dolls. Version 2 saves load with three unspent points for each level after the first, empty bars and full food. Saving writes the new format. Back up the slot before using it with an older game build. The save retains the quest stage, three chest claims, rolled egg outcome, hatched species, roster, active pet, bag and equipment, attributes, appearance, supplies, area and location. The Hatchery records its choice before revealing it. Reloading cannot reroll the egg. Failed quest or inventory writes restore the previous in-memory state. Closing or switching travelers after a failed save leaves the current traveler available for a retry.

The first load of a recognized unversioned prototype save writes version 3 to the same slot. The former basement maps to Town Center and old outdoor positions move to the village forecourt. These travelers retain existing equipment-independent stats, items, remaining slot assignments, appearance and pets. They retain access, and their three quest chests count as spent. An existing unhatched egg receives a one-time roll. Missing quest data on its own never unlocks access. Unsupported or damaged slots are preserved and blocked from creation.

## Development

The project uses GDScript and GL Compatibility. The logical canvas is 800 × 600 with proportional expansion on wider screens. The camera follows the traveler at fixed scale. The field traveler is approximately 15% of the view height. Characters use separate orthographic 3D stages. The landscape combines textured floor polygons, depth-sorted cutouts and independent actors, shadows and effects.

| Source | Responsibility |
| --- | --- |
| [areas.gd](scripts/areas.gd), [world.gd](scripts/world.gd) | Connections, safe landings, obstacles, encounter territory, routing, camera, follower and approach validation |
| [landscape.gd](scripts/landscape.gd), [props.gd](scripts/props.gd), [breeze.gd](scripts/breeze.gd) | Walls, prop origins, water, textured floors and drifting petals |
| [entry.gd](scripts/entry.gd), [main.gd](scripts/main.gd) | Character selection, dialogue, transitions, checkpointing and scene orchestration |
| [profile.gd](scripts/profile.gd) | Save schema, validation, transactional quest and gear actions, progression and roster |
| [conversation.gd](scripts/conversation.gd), [field_tools.gd](scripts/field_tools.gd), [post.gd](scripts/post.gd) | Chat, local delivery, requests, friends, album, gestures and settings |
| [action_bar.gd](scripts/action_bar.gd), [hud_art.gd](scripts/hud_art.gd) | Separate pet and traveler shortcuts, icon atlas, gauges and day/night dial |
| [field_hud.gd](scripts/field_hud.gd), [panels.gd](scripts/panels.gd), [minimap.gd](scripts/minimap.gd), [skin.gd](scripts/skin.gd) | Shared controls, guides, inventory, status, pet views and maps |
| [actor.gd](scripts/actor.gd), [figure.gd](scripts/figure.gd), [miniature.gd](scripts/miniature.gd) | Orthographic stages, articulated poses, equipment and materials |
| [combat.gd](scripts/combat.gd), [arena.gd](scripts/arena.gd) | Combat rules, eligibility, event snapshots, deadline and submission |
| [battle_stage.gd](scripts/battle_stage.gd), [battle_menu.gd](scripts/battle_menu.gd), [spell.gd](scripts/spell.gd), [battle_sound.gd](scripts/battle_sound.gd) | Command panels, formation, motion, impact cues and effects |

The [16-icon toolbar](assets/vale/toolbar.webp), title illustration, registry cutout, four-surface masonry atlas and four nine-slice UI frames are original generated assets in [assets/vale](assets/vale). The UI bindings atlas is lossless, with the two window styles above the two button styles. In the masonry atlas, each floor texture is above its matching wall. The [current screenshots](docs/funtasy) come from the Godot playtest. The previous milestone media retains its original branding.

Networking and server authority are future work. Chat is local, stores are scenery and Work Skills has an empty state. The current pet pool has three species. The quest, movement, equipment, recruitment and battle rules run offline.

## Verification

Run in PowerShell from the repository root. Test profiles use an isolated temporary directory. The graphical run saves snapshots of in-engine play. On this desktop fullscreen avoids the Windows title bar reducing the 1080p capture height.

```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --import
if ($LASTEXITCODE) { throw "Import failed" }
& $godot --headless --fixed-fps 60 --script res://tests/playtest.gd
if ($LASTEXITCODE) { throw "Playtest failed" }
& $godot --headless --fixed-fps 60 --script res://tests/hud.gd
if ($LASTEXITCODE) { throw "HUD test failed" }
foreach ($size in '800x600','1024x768','1280x720','1920x1080') {
    $shots = Join-Path $env:TEMP "funtasy-shots\$size"
    New-Item -ItemType Directory -Force -Path $shots | Out-Null
    $display = @('--resolution', $size)
    if ($size -eq '1920x1080') { $display += '--fullscreen' }
    & $godot @display --fixed-fps 60 --script res://tests/playtest.gd -- "--shots=$shots"
    if ($LASTEXITCODE) { throw "Playtest failed at $size" }
}
```

For a continuous recording, run the separate [journey driver](tests/journey.gd) in Movie Maker mode. It uses isolated saves, a fixed companion for repeatability, 1.32× travel speed for the middle stretch and a frame-based battle clock for offline rendering. Normal play uses a monotonic clock.

```powershell
& $godot --fixed-fps 30 --write-movie ".godot/first-journey.avi" --script res://tests/journey.gd
```

The current headless playtest covers 644 checks. Graphical runs add 37 screenshot checks. The [HUD test](tests/hud.gd) covers 47 checks including v2 migration, point spending, delivery, saved preferences and both shortcut bars. Run it with a display and the same shots argument for three additional screenshot checks. The [live resize test](tests/resize.gd) covers 31 checks, including real button clicks from the realm through the first chest. Run it in a window with `--resolution 1024x768 --fixed-fps 60 --script res://tests/resize.gd`. [Profile](tests/profile_cases.gd), [navigation](tests/navigation_cases.gd) and [battle](tests/battle_cases.gd) cases run from the main [playtest](tests/playtest.gd).
