# Bluebird Vale | Milestone 1 — The Village Head’s First Quest

Act as the lead Godot developer and art director for **Bluebird Vale**, an original 2.5D pet RPG. Work in `C:\Users\Shawn\Documents\GitHub\bluebird-vale` or the supplied checkout containing `project.godot`. Give a short plan, then implement, play, test, and refine the game.

**Ship three connected, playable areas in the first milestone.** Use Fairyland Online as inspiration for the pace of exploration, the feel of a busy starter town, and turn-based pet battles. Keep Bluebird Vale’s own layout, characters, stories, artwork, and interface.

> **Required first journey**
>
> Create traveler → **Town Center** → speak to the **Village Head** to start the quest → descend inside the hall to the **Newbie Dungeon** → collect all three chest rewards → hatch the **Beast Egg** from Inventory → report back to the **Village Head** → step outside into **Bluebird Village**.

Only the final conversation after a successful hatch unlocks the outdoor exit. All three areas and this quest are required before milestone one is complete. A new character must be able to earn their first pet, take it into the village, and finish a timed encounter there in a single play session.

## Start here

- Read `project.md` and `tests/playtest.gd`. Check `git status` and preserve existing work, including local settings and import files. Run the tests and play `scenes/Main.tscn` in Godot 4.8 with GDScript and GL Compatibility. Capture before views.
- Review the [current game screens](./screens.jpg) for the baseline and open the five location images in section 2 before building. Use the supplied screenshots to calibrate the camera and scale. Keep the reference images in documentation. Build walkable environments with independent actors, scenery, and interface.
- Implement the three-area route and the quest first. Verify the locked exit and save/resume behavior before polishing encounters, field panels, and art. This brief supersedes the prototype’s basement start, free egg, guaranteed Dew Slime, direct basement-to-village shortcut, untimed battle, and single-window field UI.

## 1. Build the first quest

Give the traveler a short, persistent objective that changes after each step. Show the relevant NPC, unopened chest, or exit on the current map. Quest progress belongs to each traveler separately.

| Stage | Required behavior |
| --- | --- |
| Arrival | Every new traveler spawns inside **Town Center** within sight of the Village Head. Start with no quest gear, egg, or pet. The quest is available, never auto-accepted. The outdoor door and dungeon entrance are locked. Either one directs the player to the Village Head. |
| First conversation | Click the Village Head, walk into range, and accept the first quest in dialogue. If the player backs out, offer it again. Acceptance opens the **interior staircase only**. The Head explains what to collect and where to return. |
| Newbie Dungeon | Let the player walk to each chest and open it at close range. Record each claim once. The stairs back to Town Center stay usable even with partial progress. The Head reminds returning players of the next missing step. |
| Hatch | After taking the Beast Egg, show **Open Inventory → Beast Egg → Hatch**. Selecting Hatch or right-clicking the egg consumes it once, reveals a random companion, records the discovery, and makes the pet follow the traveler. Allow hatching underground or in the hall. |
| Ready to report | Once all three chests have been claimed and the quest egg has hatched, mark the Village Head for turn-in. Returning to the hall, having a pet, or standing by the exit cannot complete the quest. The outdoor door is still locked. |
| Completion | The player speaks to the Village Head again and reports success. Acknowledge the hatched species, save completion, and visibly open the outdoor route. Let the player walk out when ready. Keep the hall and dungeon accessible on return. |

### Three chests, four rewards

| Chest | Give the traveler | Interaction |
| --- | --- | --- |
| 1 · Armory | One starter weapon usable by their chosen apprenticeship | Add it to Inventory and enable its proper equipment slot. |
| 2 · Storeroom | One armour piece **and** one ring | Grant both together. They occupy separate inventory and equipment slots. |
| 3 · Hatchery | One **Beast Egg** | Open after both gear chests are claimed. Put the egg in Inventory and wait for the player to hatch it. |

Lay out the rooms in this order. Gear can be equipped, unequipped, moved, and inspected. Show equipped items on the paper doll. Count chest claims regardless of where the gear is now. Equipping gear, leveling up, or winning a battle is never a condition for leaving.

As a starting balance choice, use a configurable starter pool of **Dew Slime, Cinder Fox, and Clover Hare** with equal chances. Save a hidden per-egg seed or outcome when granting the egg. Reveal it only when hatched. Reloading must preserve the outcome. Derive the hatch message, follower, Pet List, Pet Collection, and battle participant from the actual result. Never hardcode the Dew Slime. Keep the quest egg safe from discard or sale before hatching. Prevent any other route to a pet before this first hatch.

Keep opened chests visibly open. A full bag or failed save must leave the step retryable without partial rewards. Save each chest’s state, the egg roll, hatched species, quest stage, inventory layout, equipment, and current area. Duplicate clicks, revisits, and reloads cannot award extra items or pets.

## 2. Connect the three maps

Treat each reference as a **view through the gameplay camera**. Rooms and streets extend beyond the edges of the screen. The supplied client screenshots set the scale. The three revised concepts below illustrate how to bring that scale into Bluebird Vale. The [art prompts](./milestone-1-art-prompts.md) record how each view was made.

| Area | Visual reference | Playable layout |
| --- | --- | --- |
| **Town Center** | [Client view](./town-center-reference.png) · [Updated concept](./town-center-gameplay-concept.png) | A safe civic hall with a blue patterned carpet, service desk, tables, a few residents, and clear paths. Put the Village Head by the desk. Put the dungeon stairwell **inside** the hall, down a short side passage. Give the separate street door a distinctive rug and a visible locked or unlocked state. |
| **Newbie Dungeon** | [Client landing](./town-basement-reference.png) · [Updated concept](./newbie-dungeon-gameplay-concept.png) | The supplied screenshot calls this landing Town Basement. Use **Newbie Dungeon** in the game. Arrive at the foot of a wooden stair beside a guide. The first chest is just visible along the passage. Follow a bend past storage crates to the second, then another stretch to the third. Walk back upstairs to the hall. Keep the quest route safe and traversable with a follower. |
| **Bluebird Village** | [Updated street view](./bluebird-village-gameplay-concept.png) | An original, Gion-inspired starter town large enough to explore across several camera widths. Step out through the Town Center’s timber doorway onto the main cobbled street. Meet townspeople, visit the Keeper, explore the side streets, and follow a trail out to wild pets. |

### Village plan

- A broad east–west road connects the Town Center forecourt to a busy junction with a fountain and signpost. A north lane leads to market stalls and a workshop. A south lane passes an inn, cottages, and a pond. Join the lanes behind the buildings to give the player a second way home.
- Include the Keeper’s recovery service, a guide with directions, and a resident who explains the meadow or pet orders. Give them names, distinct idle animations, and short useful dialogue. Show actual coordinates in the NPC Guide. Keep storefronts decorative unless their interactions work.
- Across a small stone bridge, the road becomes a dirt path through grass and trees. This outer meadow is part of the village map. Put the visible Cinder Fox and Clover Hare here and enable walking encounters in the marked grass. Keep the arrival area, central streets, services, and return route free of forced battles. Preserve enough open ground for small parties to pass.
- Give all three areas compact and overview maps with correct boundaries, facing, coordinates, and marked connections. Indicate the current objective and visually distinguish a locked door from an open path.

**Travel rules**

The dungeon and village each connect to Town Center. There is no direct dungeon–village route. Allow the traveler to return upstairs at any time. Allow outdoor travel only after the Village Head has accepted the report. Validate this in the transition logic for every route, including alternate interactions, map shortcuts, defeat and resume. Land clear of doors so a follower or repeated click cannot cause a transition loop.

## 3. Make the encounter feel connected to exploration

The player demonstrated a walking encounter with a level 1 Cow in Gion. The scenery stayed recognizable, both units moved away from their formation rings to attack, and the blue decision bar continued to drain with a skill menu open. Use those observations to direct an encounter with Bluebird Vale’s own Cinder Fox or Clover Hare.

1. **Enter from the field.** Keep both walking-triggered and visible creature encounters in the village outskirts. On entry, stop the route, save the pre-battle checkpoint, and keep the current location in view. Soften the scenery slightly and remove the field-only HUD and minimap. Keep chat and the bottom shortcut dock visible. Use the actual camera framing or a matching local view. Keep participants clear of foreground scenery and menus.
2. **Form up.** Place the enemy upper left and the traveler and active pet lower right, facing each other. Leave open ground between them. Draw subtle rings where each belongs. The rings stay in place when a unit moves. Anchor HP bars near the feet. Indicate who needs a command.
3. **Choose.** Show vitals and a blue countdown at upper left. Use a vertical command strip along the right edge. The observed strip had eight icons. For Bluebird Vale use Strike, Guard, Magic, Class Skills, Items, Pets, Flee, and a battle log. This is a proposed mapping. The four confirmed panel labels were Magical Skills, Class Skills, Item, and Pet List. Give each button a distinct icon, tooltip, keyboard focus, and accessible label.
4. **Browse.** Magic, Class Skills, Items, and Pets open mutually exclusive lists beside the strip. Keep the arena visible. Put Fire Bolt under Magic and Impact or Feint under Class Skills for the appropriate apprenticeship. Show a useful empty state when nothing is learned or owned. Display MP costs, herb and stone quantities, and precise reasons for unavailable actions. Show the current Assist or Guard order and the capture threshold before committing. Keep F6 as a quick path to the current traveler’s skill.
5. **Target.** Choosing Strike, an offensive skill, or a stone enters targeting. On hover or focus, highlight the valid target’s ring in gold and show its name and level near the unit and in the lower information strip. Confirm on the actual actor. Esc cancels the pending selection or closes the top panel. Changing Assist or Guard does not spend a turn.
6. **Resolve.** Lock command input and hide or dim the command strip. Melee attackers turn, run to contact, strike, recoil, and return to their rings. Hold ranged casters in place. Synchronize hit flashes, floating values, sound, and HP changes to impact. Play each event once. Use a brief ember trail for Fire Bolt and a rising swirl for a seal. The live client showed “Miss” feedback. Support that presentation when the rules report a miss, without adding random misses to existing deterministic combat.
7. **Recover.** After all movement settles, start a new decision window only if combat continues. At victory, capture, defeat, or escape, stop the clock and show Bluebird Vale’s result panel. Restore the prior field view, HUD, and follower on return. Keep the safe respawn on defeat. The demonstration ended during combat, so retain the project’s existing rewards and exit flow.

### Round timing and edge cases

- Use a configurable **25-second** default for each player decision. This is an estimate from the visible gauge. Show seconds alongside the bar and give a clear low-time warning. Opening panels, changing targets, adjusting pet orders, typing in chat, and pressing Esc must never pause or refill the gauge.
- At expiry, discard any unconfirmed target and let the enemy act once. Spend no MP, herbs, or stones. The demonstrated traveler had no pet. For this build, an assisting pet also holds on timeout to protect a possible catch. Keep the selected order for the next round. Implement an explicit timeout action. The current Guard action can still trigger an Assist attack. A browsing panel may stay visible during enemy movement as it did in the demonstration. Disable its commands during resolution and clear any stale targeting.
- Route click, keyboard, and expiry through one guarded submission per round. A valid action committed before the deadline wins. At or past the deadline, expiry wins. Ignore stale callbacks and repeated clicks. Stop the decision clock throughout resolution and results. Make the clock independently controllable in tests.
- Keep the existing F5–F12 battle bindings in order. They are Strike, current skill, Guard, herb, seal stone, pet order, Flee, and chat. Keep controls inactive while a text field owns the corresponding keystrokes.

## 4. Make the field useful with several windows open

In Gion, the inventory stayed open as the player switched between the left-hand lists. Make that comparison possible while keeping the traveler visible.

- Keep status, XP, and a small world-time indicator across the top, a coordinate minimap upper left, chat and menu icons lower left, and contextual hotkeys lower right. Use a local clock for atmosphere only. Include drifting petals, an occasional breeze, or changing light. Keep important silhouettes and walkable paths clear.
- Let Status, Work Skills, and Pet List switch within the left side while Inventory stays open on the right. Keep panels draggable, constrained to the screen, and independently closable. Leave the center visible. Prevent clicks through controls, including when moving items. Close panels cleanly on battle entry.
- Inventory should show the dressed traveler, equipment positions, and meaningful stats above the items. Keep four pages, 60 slots, item swaps, and right-click use. Adapt the grid for narrow windows. Preserve every saved slot. Only show statistics the game actually tracks.
- Separate **Pet List** for companions and follower selection from **Pet Collection** for discovered species. Give the collection stable numbered entries, unknown silhouettes, and animated previews for discovered pets. Both views read the same saved roster. Include the Village Head, dungeon guide, and Keeper in the NPC Guide.
- Keep existing I, P, M, Esc, and F5–F12 behavior. Add these field shortcuts from the live client. Preserve normal text editing when chat or a name field has focus.

| Shortcut | Field action |
| --- | --- |
| Ctrl+Z | Player Status with attributes, class, XP, HP, and MP |
| Ctrl+X | Work Skills with a clear empty state until professions exist |
| Ctrl+C | Pet List |
| Ctrl+B | Inventory |
| Ctrl+N | Cycle compact map → area overview → hidden → compact |

Use M for the existing quick map toggle. Keep local chat clearly labeled. The client also showed Relationships (Ctrl+V), Emotes (Ctrl+M), Actions (Ctrl+comma), a Title Log, and a Compendium. Treat those as later features where no equivalent exists. Keep the current build usable offline.

## 5. Match the scale of the supplied gameplay

**Preserve the proportions and rhythm of the field view.** Use a fixed elevated orthographic camera, pre-rendered or modeled environments, and animated eight-direction characters with a polished classic PC RPG look. Use the [original banner](./fairyland-style-reference.png) only for mood. The two supplied gameplay captures and the three revised concepts in section 2 take precedence over any older art explorations.

- **Calibrate before detailing.** At 1024 × 768, aim for a standing human about 95–110 pixels high, roughly one eighth of the screen. Apply that ratio at other sizes, allowing for race and pet silhouettes. Keep the same world scale across all three maps. A chair seat comes to the knee, a table to the waist, and a doorway comfortably clears the character. Test the traveler beside a chair, a chest, a stair, and the village door before committing to final environment art.
- **Composition.** Let rooflines, counters, roads, and corridors continue past the viewport. The camera follows the traveler through a larger world. Use dark negative space outside cutaway interior walls, broad walkable surfaces, and gentle detail near path edges. Reserve whole-map framing for the overview. Avoid tiny isolated rooms, oversized chests, stretched furniture, and models that look like glossy toys.
- **Materials and motion.** Use matte cloth, natural grain, softly worn stone, small repeated patterns, consistent light direction, and short contact shadows. Improve edges, lighting, and readability. Give the cast legible faces, natural limbs, grounded footsteps, and believable weight shifts. Preserve appearance choices and show the same traveler in creation, inventory, field, and battle.
- **Pets.** Distinguish the Dew Slime’s springy landing, the Cinder Fox’s alert ears and tail, and the Clover Hare’s light hop. Keep each recognizable at follower scale and able to round corners behind the traveler. The pet pictured in the village is one possible result of the egg.
- **Interface.** Keep a compact illustrated fantasy HUD with legible type, restrained blue, ivory, and brass, and clear hover, focus, and disabled states. Preserve the central field of view. Remove blank realm rows, unused red slots, and the static food gauge until it has a real value.
- **Display.** Keep 800 × 600 usable. Match 1024 × 768 against the supplied screenshots. At 1280 × 720 and 1920 × 1080, show more scenery horizontally and anchor UI to the edges. Keep geometry proportional, text crisp, and hit targets aligned. Render actors, interactive objects, shadows, and effects separately. Keep concept images out of the game build.

## 6. Integrate with the existing game

Keep all nine race and apprenticeship combinations, three save slots per profile, bonus allocation, click-to-walk, rerouting, approach before interaction, XP, and Keeper recovery. Retain 3 MP class skills, a guaranteed seal with a stone at or below half HP, a one-entry-per-species roster, and 12 XP for victory or capture. Save before each encounter so quitting mid-battle resumes the checkpoint.

| Files in `scripts/` | Implementation priorities |
| --- | --- |
| `profile.gd` and `entry.gd` | Replace the default `basement` spawn and `egg = true`, expand the three-item bag schema, and replace the fixed `recruit("slime")` hatch path. Version saves. Store chest claims, equipped slots, egg state, and quest progress per traveler. |
| `main.gd` and `world.gd` | Replace the two-area toggle and shared `x > 895` trigger with per-area definitions, explicit destinations and landing points, walkable outlines, interactable footprints, safe spawns, and encounter boundaries. Share one quest state across dialogue, chests, doors, and the HUD. |
| `minimap.gd` and `arena.gd` | Derive bounds and map artwork from the active area. Let the village extend beyond the original 1536 × 1024 art size. Remove fixed battle crops and keep portal landings, collisions, minimap pins, and ground clicks aligned. |
| `skin.gd`, `actor.gd`, `figure.gd` | Support side-by-side panels and responsive text. Preserve foot-based sorting and on-demand animation. Adapt the original 136 × 154 actor render resolution to larger displays while keeping actor size consistent. |
| `combat.gd`, `arena.gd`, `spell.gd` | Keep rules separate from animations. Share one command eligibility check across UI and resolution. Coordinate the timer, targeting, event order, and results. |

**Legacy saves.** Make a one-time migration for pre-milestone travelers who already had access to the village. Preserve existing items, pets, appearance, progress, and slot assignments. Keep their outdoor access without granting another starter set. Map a legacy basement location to a safe interior landing and relocate invalid positions safely. Never use a missing quest flag alone to unlock a new traveler. Document how the migration works.

Use original or appropriately licensed additions, record their sources, and include needed Godot import settings. Keep milestone one playable offline. Reserve networking, guilds, full shops, production professions, and additional chapters for later.

## 7. Verify the complete milestone

Extend `tests/playtest.gd` using isolated temporary profiles, a controllable clock, and deterministic test seeds. Replace the old assertions that assume a basement spawn, preloaded egg, or fixed slime. Retain the existing coverage of races, controls, navigation, combat, and saves.

1. **Check both gates.** Spawn in Town Center. Try the outdoor door and dungeon stairs before speaking to the Village Head. Back out of dialogue, then accept. Confirm only the stairs open. Return after each chest, before hatching, and after hatching. The outdoor door must stay closed until the player reports to the Head. Confirm free travel in both directions afterward.
2. **Check the rewards.** Verify all four items across the three chests. Try repeated clicks, a partial return, re-entry, moving and equipping items, a full bag for chest two, and save/reload before and after hatching. Force each possible pet in separate tests. Confirm one egg consumed, one correct active follower, no rerolls, and no duplicate items or turn-in.
3. **Check persistence.** Resume before acceptance, during the dungeon, ready to report, and after completion. Confirm two travelers cannot share progress. Verify copies of old saves keep their data and access. Try a save failure and ensure retry is safe.
4. **Check the outdoor loop.** Walk the safe village circuit, rest with the Keeper, cross the bridge, trigger a walking battle, then try a visible encounter. Use Guard, seal a different species from the starter, change follower, and return to Town Center. Test escape, defeat, and mid-battle quit without changing quest state.
5. **Check the timer and UI.** Exercise the new Items path and both sides of the seal threshold. Test Esc, switching panels, timeouts with Assist enabled and a pending seal, simultaneous clicks and expiry, repeated input, a fresh round, and no callbacks after results. Test resizing, simultaneous panels, chat focus, panel dragging, and viewport clicks across all three maps.

Run from the repository root in PowerShell. Substitute an equivalent Godot 4.8 executable if needed.

```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --import
if ($LASTEXITCODE -ne 0) { throw "Godot failed with exit code $LASTEXITCODE" }
& $godot --headless --fixed-fps 60 --script res://tests/playtest.gd
if ($LASTEXITCODE -ne 0) { throw "Godot failed with exit code $LASTEXITCODE" }
foreach ($size in '800x600','1024x768','1280x720','1920x1080') {
    $shots = Join-Path $env:TEMP "bluebird-vale-shots\$size"
    New-Item -ItemType Directory -Force -Path $shots | Out-Null
    & $godot --resolution $size --fixed-fps 60 --script res://tests/playtest.gd -- "--shots=$shots"
    if ($LASTEXITCODE -ne 0) { throw "Godot failed with exit code $LASTEXITCODE" }
}
```

Inspect the rendered output at all four sizes. Update `project.md` with the route, controls, saved quest state, timer, and launch steps. Deliver the playable project, test results, known limitations, and a short recording or ordered in-engine screenshots. Show the locked hall, first dialogue, staircase, three separate chest rewards, Inventory hatch, return conversation, unlocked exit, wider village route, and one complete battle. Include matching 1024 × 768 field views with the HUD on and off for scale review. Label concept art separately from actual gameplay.
