# FUNTASY ONLINE

FUNTASY ONLINE is a 2.5D, class-based pet RPG in Godot 4.8. This offline prototype covers the first errand, from meeting Elder Nori in Town Center to capturing a wild pet in Gion. Use the same GitHub checkout after the name change.

![The FUNTASY ONLINE starter hall, with the traveler facing Elder Nori](docs/funtasy/town.webp)

## GitHub workflow

Merge completed FUNTASY ONLINE updates into `main` after testing. Verify that `main` includes the changes and share the [latest project ZIP](https://github.com/funtasyonline/bluebird-vale/archive/refs/heads/main.zip).

## Gion starter map

![The Gion field in Godot](docs/funtasy/Gion-street.webp)

- **Start directly** with Play Gion.cmd or F6 on scenes/Gion.tscn. Rowan starts with a Dew Slime and uses the gion_preview subfolder of the project save directory. The preview resumes separately from normal slots. Saving and switching travelers restores access to the regular slots. Use F5 for the complete character and quest flow.
- **Navigate** with the existing field controls. Ctrl+N opens the [numbered overview](docs/funtasy/Gion-guide.webp). Click a pin or its entry in the legend. Use the NPC Guide for the nine residents. The gold objective points to the trainer or the next errand contact. F2 hides the HUD.
- **Test the field** at the healer (12), in the southwest wild grass and around the southeast pond. Cows and sheep are scenery. Foxes and hares use the existing turn-based encounter system. Defeat returns the traveler to the Town Center steps.
- **Try the errands** by speaking to Stein, Angie or Katz. Deliver the message to Kirk, trade fruit with Mark or take rice to Lars. Return to the giver. These three optional routes pay 500 XP and 10 reputation, 300 XP and 10 reputation, or 500 XP and 100 coins respectively. The original XP amounts advance several levels in this prototype. Mika reports balances. Coins and reputation are counters with no spending system yet. Each step and reward saves atomically in an optional Gion section. Older saves start with empty errands.
- **Scope** includes the outdoor map, the existing Town Center and dungeon, a working healer, and exterior dialogue for houses and shops. The five regional exits are marked but closed. The teleporter (23) currently links to Bluebird Village for regression testing. Use its hall to return to Town Center. Additional quests, interiors, trade, harvesting and regional maps remain unbuilt.

### Layout and verification

[Numbered overhead capture](docs/funtasy/Gion-map.webp) from tests/gion.gd. The user supplied a 479 by 479 map. scripts/gion.gd stores the 25 marker centers directly in those pixels. Each map pixel spans 64/4.8 world units. A displayed coordinate step is 64 units horizontally and 16 vertically. The walkable landing can differ from the marker. For instance the Town Center pin is (177,222) on the plan and its doorstep is (37,194) in the field. The roads and pond drive both terrain and overview. The 12-unit pathfinding grid is independent. Tree groups, buildings and farm plots are placed by hand. Scatter uses a fixed seed. Grass, water and the miniature sprite sheets are new art. The reference does not encode source collision shapes or the exact placement of every plant.

The [map key](https://wmomusic.org/fl1/Ironwolves2020/Map_Pages/gion.php) supplies names, approach coordinates and exit numbering. The [walkthrough](https://www.youtube.com/watch?v=IBgwv0cy4_g) informed scale and scenery. The [quest index](https://wmomusic.org/fl1/Ironwolves2020/Quest_Pages/gion.html) supplies routes and rewards. Dialogue is original.

Run the regular tests below and also run the following after import.

```powershell
& $godot --headless --fixed-fps 60 --script res://tests/gion.gd
```

Use the same command without --headless and append the shots argument shown below for screenshots. The focused test checks route clearance, the 25 map selections, the shore, healing, saved quest stages, duplicate rewards, encounters, defeat and hall travel.

## December 12, 2026 battle update

![Eight wild creatures face a three-traveler party](docs/funtasy/formation.webp)

Hover over a wild creature or its ring to check HP, element and capture threshold. Click it to queue a basic attack. With a companion out, click a second target or the same one for its basic attack. The **gold arrow** follows the actor awaiting input. A **blue ring** marks the traveler’s queued target and the **gold enemy ring** marks the current selection. The portrait, action counter and shortcut bar change for the pet’s turn. Without a pet the first action commits immediately.

| [Local party](docs/funtasy/party.webp) | [Choosing the pet’s target](docs/funtasy/pet-turn.webp) |
| --- | --- |
| ![Add two local allies](docs/funtasy/party.webp) | ![Send the traveler and pet to different enemies](docs/funtasy/pet-turn.webp) |

### Bring a party

Create up to two more travelers under the same profile. Each traveler can hatch a pet and choose an active companion before switching characters. From the field, left-click the party icon beside the pigeon and select **Add to party** or **Remove**. A red X on the other traveler’s party preference blocks joining. These choices last for the current session and clear when switching travelers. Sending a letter is separate from forming the local party.

The prototype loads temporary copies of party members for each encounter. They fight automatically with their own appearances, stats and equipped pets. They target the healthiest enemy after your two actions. A fallen ally and its companion stop acting. Damage, captures and rewards never write to the allies’ saves. Live multiplayer remains future work.

Solo packs range from one to four creatures, two travelers encounter two to six, and three travelers encounter three to eight. The first creature matches the field encounter. Other creatures can vary in species, size and health. Enemy damage scales with pack size, and surviving enemies spread their attacks across standing travelers.

## December 12, 2026 interface update

The new field interface keeps combat resources, time and social controls across the top. The bottom corners hold chat, menus and two customizable shortcut bars. The screens below come from Godot 4.8.

| [Level up](docs/funtasy/level-up.webp) | [Pigeon mail](docs/funtasy/mail.webp) | [Album](docs/funtasy/album.webp) |
| --- | --- | --- |
| ![An evening level-up with trade and PvP turned off](docs/funtasy/level-up.webp) | ![Send a local letter](docs/funtasy/mail.webp) | ![Collect creature dolls](docs/funtasy/album.webp) |

### Display and scale

Use **Display** before signing in or **Settings → Display** in the field. Changes apply immediately. **Alt+Enter** toggles fullscreen. **Esc** or **Done** closes the menu. Window presets that exceed the available desktop are disabled. Manual resizing and maximized windows also work.

| Option | Effect |
| --- | --- |
| Compact | Fits up to 840 logical pixels vertically. Best on larger displays. |
| Balanced | Default. Fits up to 720 logical pixels vertically. |
| Large | Fits 600 logical pixels vertically for larger text and controls. |
| Field zoom | 90%, 100% or 110%. All field objects scale together. |

On smaller displays the menu explains when available space limits a choice. The [display settings](docs/funtasy/display.webp) use `user://display.cfg`, shared by all local travelers. Headless and scripted runs ignore that file.

### Reading the HUD

- **Top left** shows green HP, blue MP and yellow Food. Click Food to eat one meal for up to 30 satiety. Travelers start with three meals. Resting with Ivo restores the gauges and restocks meals. Satiety falls by one every 30 game minutes. There is no penalty at zero in this build.
- **Level** pulses while points remain. Each level after the first grants three points, separate from the three creation points. Click the level or Attributes, then a **+** beside STR, DEX, INT, CHA, LUK or CON. Hover over a plus for its effect. Each click saves immediately.
- **Top center** shows the date and clock above EXP. In the field one real second advances one game minute. Each season lasts 30 days. The sun appears at 06:00 and the moon at 18:00. The clock pauses in battle, in Display settings and while signed out.
- **Top right** holds pigeon mail, party, trade, PvP and the collection book. Left-click an invitation icon to write a request. Right-click it to reject incoming requests of that kind by default. A red X marks each blocked type. Right-click again to allow it. Hatching unlocks a card and doll, sealing unlocks a card and victory unlocks a doll. There are three species in each set.
- **Minimap** shows the area, current coordinates, facing, route and objective. Select Map to enlarge it and click a pin to walk there.
- **Chat** sits above the nine shortcuts. The sliders button opens the background mask and separate filters for Local, Whisper, Party, Guild and System messages. Use the channel selector beside it. For a whisper, type the name in the lower field and press Enter, then type the message above.
- **Bottom left** opens Attributes, Work Skills, Pets, Friends, Inventory, Map, Emotes, Motions and Settings in that order. Settings includes Display, nameplates, the objective shortcut, NPC guide, chat options and traveler switching.
- **Bottom right** has eight initially empty slots per bar. Use the two portraits above slot eight to switch between traveler and pet. Click an empty slot to assign a command. Click a filled slot or press **1–8** to use it. Right-click to change or clear it. The bars carry into battle. Attacks still need a target. The active actor’s bar appears automatically during combat. Pet and traveler actions are chosen afresh each round. Changes made during battle save when you return to the field.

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
- Hover over a wild pet to see its element, health and capture threshold. Use **Item → Seal stone** or **F9** and [confirm the target](docs/funtasy/battle.webp). Press **Esc** to cancel targeting or undo the traveler’s queued action.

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
6. Return to Elder Nori and choose **Report success**. This conversation opens the street. Walk across the red rug into **Gion**. Re-enter the Town Center at pin 10.
7. Follow the cobbles east to the fountain and healer, then take the south road to the pasture west of the gate.
8. Click a wild pet or walk through the gold-flowered grass. For a first capture, strike or cast until the target has half HP or less. Use **F7** to hold your pet back. On the next round press **F9**, click the weakened target and choose **Defend** for the pet. Clear the remaining enemies. After returning to the field, open **P** and **Call** the new companion.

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
| Alt+Enter | Toggle fullscreen and restore the previous window. |
| F2 | Hide or restore the field HUD and nameplates for screenshots. |
| F5 through F12 | Inventory, Pet List, map, herb, egg, local chat, wave and status. |
| Drag a title bar | Reposition a window. Inventory and the left window can stay open together. |
| Enter | Focus chat or send to the selected channel. Text editing takes priority over game shortcuts. |

### Battles

One 25-second clock covers both actions. It sits above the traveler’s green HP and blue MP bars. Menus, targeting and chat keep the clock running. The last five seconds turn the timer yellow. At expiry all uncommitted choices are discarded, no supplies or mana are spent, and each surviving enemy gets one action while the party holds. Animation and results pause the clock.

| Right-side command, in order | How to use it |
| --- | --- |
| Attack · F5 | Arm the sword cursor and click a creature. Clicking empty ground restores the regular cursor. A direct click works without selecting Attack. |
| Defend · F7 | Skip the current actor’s attack and reduce incoming damage. Use twice to hold back both actors. |
| Spell | A Diviner casts Fire Bolt. Pets can use an elemental spell on their turn. |
| Skill | Soldier uses Impact and Journeyman uses Feint. Pets can use a physical skill. F6 opens the traveler’s class action or the pet’s physical skill. |
| Item | Use a field herb for up to 18 HP with F8, or select a seal stone with F9 and click a creature at half HP or less. |
| Pet · F10 | Use the traveler’s action to call a different collected pet, then choose that pet’s move. Switching back preserves its remaining battle MP. |
| Run · F11 | Queue an escape attempt, then choose the pet’s action if present. Success ends the fight immediately. Failure spends the traveler’s action and the pet and remaining units act normally. |

**Esc** closes the active menu, cancels a targeting mode or undoes the traveler’s queued order. Each press backs up one step. **F12** focuses the same chat box used in the field. The log contains combat messages and chat, with the same channel and filter settings. The inventory and pet shortcuts open the battle versions. Field-only menus are unavailable in combat.

The original class names are preserved for existing saves. Soldier is the warrior role and Journeyman is the wayfarer role. Traveler techniques cost 3 MP. Impact reduces incoming damage and Feint leaves at least 1 HP. Each pet starts the encounter with 9 MP. A pet skill or spell costs 3 MP from that pet’s pool. Basic attacks and defending are free.

Capturing removes only the selected enemy and spends one stone. A pet whose target fell or was captured redirects to a surviving enemy. Choose Defend to avoid that follow-up. Clearing the pack grants 12 XP per creature, including captures. An escape grants no XP. Captures already made remain in the collection. Run succeeds on a 1–100 roll at or below 38 + 4 × LUK, capped at 95%. Defeat restores the player at the safe village landing.

## Saves and migration

New saves use Godot’s `user://` directory, normally `%APPDATA%\Godot\app_userdata\FUNTASY ONLINE` on Windows. When a slot is missing there, the game checks the sibling `Bluebird Vale` folder for that same slot and continues to read and write the original file. If both exist, the new folder wins. Keep the same local profile name to resume. The filename combines a hash of the trimmed, lowercased local profile name with the traveler slot. The game saves on creation, after movement stops, on inventory and quest changes, on travel, before a battle and on return from its result. Closing during a battle leaves the pre-encounter checkpoint in place.

Version 3 adds allocated level points, time, food, preferences, action bars, friends, inbox and dolls. Version 2 saves load with three unspent points for each level after the first, empty bars and full food. Saving writes the new format. Back up the slot before using it with an older game build. The save retains the quest stage, three chest claims, rolled egg outcome, hatched species, roster, active pet, bag and equipment, attributes, appearance, supplies, area and location. The Hatchery records its choice before revealing it. Reloading cannot reroll the egg. Failed quest or inventory writes restore the previous in-memory state. Closing or switching travelers after a failed save leaves the current traveler available for a retry.

The first load of a recognized unversioned prototype save writes version 3 to the same slot. The former basement maps to Town Center and old outdoor positions move to the village forecourt. These travelers retain existing equipment-independent stats, items, remaining slot assignments, appearance and pets. They retain access, and their three quest chests count as spent. An existing unhatched egg receives a one-time roll. Missing quest data on its own never unlocks access. Unsupported or damaged slots are preserved and blocked from creation.

## Development

The project uses GDScript and GL Compatibility. The default window is 1600 × 900. The logical canvas has an 800 × 600 minimum and expands with the aspect ratio. At 100% zoom the camera shows 600 world units vertically on 4:3 and wider screens. A standing human takes up about 13% of that height. Changing interface size preserves the field of view.

The Blender scale study uses a 1.78 m human in boots and 44 world units per metre. The same species uses one scale across travelers, residents, followers and wild encounters in the field. Battle uses closer framing to make smaller targets easier to read. The [cedar lantern](assets/vale/cedar_lantern.png) is an orthographic render of an original Blender model. The [village view](docs/funtasy/village.webp) shows its size beside the hall. Characters use separate orthographic 3D stages. The landscape combines textured floor polygons, depth-sorted cutouts and independent actors, shadows and effects.

| Source | Responsibility |
| --- | --- |
| [display_settings.gd](scripts/display_settings.gd) | Window presets, fullscreen, device preferences, UI scale and field zoom |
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
& $godot --headless --fixed-fps 60 --script res://tests/display_settings.gd
if ($LASTEXITCODE) { throw "Display test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/resize.gd
if ($LASTEXITCODE) { throw "Resize test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/playtest.gd
if ($LASTEXITCODE) { throw "Playtest failed" }
& $godot --headless --fixed-fps 60 --script res://tests/hud.gd
if ($LASTEXITCODE) { throw "HUD test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/formation.gd
if ($LASTEXITCODE) { throw "Formation test failed" }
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

The main playtest also checks the Gion map and teleporter. The [formation test](tests/formation.gd) adds 96 headless checks covering pack rules, local allies, all eight rings, the two action phases, pet switching, chat, spell costs, escape and playing without a companion. Graphical formation runs add three screenshots. The [HUD test](tests/hud.gd) covers 47 checks including v2 migration, point spending, delivery, saved preferences and both shortcut bars. Run it with a display and the same shots argument for three additional screenshot checks. The [live resize test](tests/resize.gd) covers 51 checks, including real button clicks from the realm through the first chest. Run [display settings](tests/display_settings.gd) without `--headless` to verify rapid fullscreen toggles and maximized window restoration. Run the resize test in a window with `--resolution 1024x768 --fixed-fps 60 --script res://tests/resize.gd`. Append `-- --large` for 2560 × 1440, ultrawide 3440 × 1440, 3840 × 2160 and a tall 800 × 1024 window. The extended test checks the rendered image dimensions, field framing and pointer alignment at each size. [Profile](tests/profile_cases.gd), [navigation](tests/navigation_cases.gd) and [battle](tests/battle_cases.gd) cases run from the main [playtest](tests/playtest.gd).
