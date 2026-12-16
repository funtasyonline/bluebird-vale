# FUNTASY ONLINE

FUNTASY ONLINE is a 2.5D, class-based pet RPG in Godot 4.8. This offline prototype covers the first errand, from meeting the village head in Town Center to capturing a wild pet in Gion. Use the same GitHub checkout after the name change.

![Gion with a ready hunt at Mika, a new errand at Stein and a full Mage hotbar](docs/funtasy/gion-quest-signs.png)

## Skill buttons and quest signs

- Press **Ctrl+X** and drag a learned active skill by its icon, row or detail card to a traveler slot. Press **1–8** or click the button to use it. Right-click to change or clear it. The field and battle bars share the same bindings. Dropping a spell never casts it. Passive skills and the separate pet bar keep their existing rules.
- The [180 class icons](docs/funtasy/skill-tiles.png) use distinct silhouettes, element colors and small accents. The [class book and drag preview](docs/funtasy/skill-drag.png), picker and [battle menu](docs/funtasy/mage-hotbar.png) use the same icons. The colored brass frames belong to the buttons. Existing characters keep their saved skill IDs and new bars start empty.
- A gold **!** over a name means there is a new quest. A mint **?** means a quest can be handed in. Click the sign to approach the giver. Turn-ins take priority. A quest in progress keeps its journal objective. Spending a required item removes its turn-in sign until you replace it. **F2** hides or restores the HUD, including visible names and their markers.
- The toolbar uses the village illustrations with a slime for Pets, a satchel for Inventory and a sealed scroll for the quest journal. The collection album keeps its red book. The [icon guide](docs/skill-icons.md) covers new artwork and how to run the visual check.
- Reference material included the supplied skill and HUD photos and the [Ironwolves tables](https://wmomusic.org/fl1/Ironwolves2020/). The symbols are original drawings. Class eligibility, costs and effects are unchanged, including the existing Priest and Pontifex paths.

[Earlier plaza view](docs/funtasy/gion-review/plaza.png)

## Gion changes for December 15

- The [twelve starter appearances](docs/funtasy/training/travelers-front.webp) use the supplied Human, Elf and Dwarf portraits on a shared rig. [Traveler models](scripts/traveler_models.gd) fits the clothing and sets each body’s proportions. Elf and Dwarf heads keep their sculpted shape as the body moves, including when wearing hats. The optional Rowan model, save indices, dyes and equipment sockets remain available.
- Starter clothing has no equipment attached. The inventory controls wearable gear. The [wardrobe tests](tests/wardrobe.gd) check that the correct layers show for each combination.
- [Companion poses](scripts/gion_pet.gd) add individual idle gestures. The Wood Rat sniffs and flicks its bud, Metal Slug blinks its shutters in sequence, Water Spider taps one leg at a time, Fire Beetle fans its wings, Earth Slime slumps and rebounds, Light Bull lifts its chin and Dark Sheep looks over its shoulder. Walking and attack poses take priority.
- The [shared theme](scripts/skin.gd) uses parchment, chestnut leather, stitched edges and brass details. The HUD retains its original controls and layout. The [companion lineup](docs/funtasy/gion-review/companions.png) and [plaza](docs/funtasy/gion-review/plaza.png) are Godot development captures. Older walkthrough screenshots may show the previous palette.
- [Gion](scripts/gion.gd) defines the rails, openings and safe rectangle in map coordinates. The [field](scripts/world.gd) and [overview](scripts/minimap.gd) draw the same spans. Each side has a single opening on the main road. The fence, the pond meadow and the village interior are safe. Leave before casting Dark Ritual. A rejected cast costs no mana.
- Regular characters are the default. Ctrl+X shows skills earned by class, level and trials. At level 10, visit Orin in Bluebird to choose a class. The next promotion opens at level 60. The all-skills option still uses separate test saves.
- The battle ends after its last animation. [Main](scripts/main.gd) restores the field and HUD, then opens [the results panel](scripts/battle_rewards.gd) after the fade. The panel keeps movement paused and allows a failed save to be retried without awarding loot twice.

## Gion playtest

Use **Play Gion.cmd** on Windows for the isolated town preview. On other platforms open the Gion scene and press **F6**. Use **F5** to test a regular character and the complete introduction. The preview has a separate save. Do not use it to check progress on an existing account.

- Open **Ctrl+N** to walk to one of [25 numbered landmarks](docs/funtasy/Gion-map.webp). Walk to a building’s front door to enter automatically. Talk to the host inside. Walk to the south door to return to the same spot outside. The second farmhouse is now Orchard Cottage and keeps its unnumbered location. The Town Center at 10 retains its own dungeon and street doors. These room plans share the same furniture library and some layouts. The [healer](docs/funtasy/inside-gion_12.webp) and [Turkey’s house](docs/funtasy/inside-gion_19.webp) show two different plans.
- Press **J**. The 24 Gion entries comprise Defend Gion, three courier errands and [20 staged stories](scripts/gion_stories.gd). Other FUNTASY contracts are still available. The journal stays empty until you accept a quest. Discover offers by talking to residents. Tracking a story sets the preferred conversation when a resident has multiple offers. The objective shows the local exit, then the regional contact and coordinates where known. Off-map stages cannot be completed or rewarded until their destination exists.
- Try a Human after the introduction. Talk to Jeff, the strange old man, the old woman and Jeff again. Check for three lesser healing potions. At level 5 take The Gloves to the north exit and reload. The unresolved step should still name Vins. A traveler of any race can visit Amy with two Ginger, one Shell Herb and one Honey. That earns enough fame to unlock several local errands.
- At level 3 ask Al about the bull, then use **Track & walk** in the journal to challenge the Light Bull northwest of the plaza. This encounter overrides the normal group size and level. Return to Al for 500 coins on success or 300 on defeat. Running keeps the encounter pending.
- The five gathering trades cover 15 local resources. Processing lessons cost 20 Shell Herb at the Healer, 10 Rice at the Tavern, 10 Mutton at the Deli, 10 Copper Ore at the Blacksmith or 10 Sheep Wool at the Tailor. Processing recipes stop before level 30 here. Mining and Gem Cutting remain in the wider catalog. Equipment training stays at the relevant workshops under the project’s building-based learning rule.
- Gion Store at 9 offers **Sell items**, **Caravan goods** and [**Tonics and dolls**](docs/foe-formulas/vale-progression.md#equipment-and-timed-effects). Imports cost twice the base price per unit. Mark pays additional fame for every 20 local raw materials sold in one slot. The bulk rate is three plus half the item level rounded down. This gives a repeatable route to the Power requirement. Prices, the provisional fame curve and the regional drop rate need economy testing.
- The regional loot pool covers Mutton, Shell Herb, Ginger, Peach, Coal, Bronze Ore, Apple, Old Ginger, Yellow Herb, Chicken, Pinellia and Fish. Existing class and collection drops are separate. Fleeing and captured enemies give no regional materials. The seven player-specified elemental species and the existing level scaling differ from the guide’s level 1 to 3 suburb table. The tutorial remains open to all races. Moore can register a Rainbow pass, but the local Bluebird shortcut stays available. A pass never charges for a closed route.
- Cross-region work remains. Northern, Southern and Western Grasslands, Rainbow City, Greenville, Frog Swamp and the cave need playable locations or connectors. The external Absentminded prerequisite, Vulture King, Frog Soul, cave treasure and regional travel are story data only. Power uses the existing Seal Stone for the capture capsule. Some residents still reuse town models, including a fox stand-in for Bobo. Authentication, mail and party behavior are local.

### Implementation and review

The [supplied plan’s coordinates](scripts/gion.gd) drive the field and map. [Room layouts](scripts/gion_rooms.gd) share building keys with work and quest contacts. [Plaza geometry](scripts/gion_square.gd), [the bridge](scripts/gion_ground.gd), [HUD symbols](scripts/town_icons.gd) and [starter wear](scripts/traveler_models.gd) are drawn or built in code. The new visuals coexist with existing scene art, gear and spell assets. Older screenshots elsewhere in this file record previous milestones.

Source references for mechanics and staging include the [walkthrough](https://www.youtube.com/watch?v=IBgwv0cy4_g), [map legend](https://wmomusic.org/fl1/Ironwolves2020/Map_Pages/gion.php), [quest guide](https://wmomusic.org/fl1/Ironwolves2020/Quest_Pages/gion.php), [work guide](https://wmomusic.org/fl1/Ironwolves2020/Work_Skill_Pages/workskills.php), [bulk sales](https://wmomusic.org/fl1/Ironwolves2020/Html_Pages/fameguide.php) and [suburb drops](https://wmomusic.org/fl1/Ironwolves2020/Map_Pages/gionsuburbs.php). The guide does not supply a probability table for regional drops. Dialogue and interiors are original interpretations.

After importing in Godot 4.8, run these additional checks from the project directory.

~~~powershell
godot --headless --fixed-fps 60 --script res://tests/gion_stories.gd
godot --headless --fixed-fps 60 --script res://tests/gion_rooms.gd
godot --headless --fixed-fps 60 --script res://tests/gion_equipment.gd
godot --resolution 1200x852 --fixed-fps 60 --script res://tests/gear_tiers.gd -- --shots=review
godot --headless --fixed-fps 60 --script res://tests/village_rooms.gd
godot --resolution 1440x1020 --fixed-fps 60 --script res://tests/traveler_lineup.gd -- --shots=review --fittings
~~~

## GitHub workflow

Merge completed FUNTASY ONLINE updates into `main` after testing. Verify that `main` includes the changes and share the [latest project ZIP](https://github.com/funtasyonline/bluebird-vale/archive/refs/heads/main.zip).

## Login and character creation

Use **Play.cmd** or **F5** for the complete sequence. **Play Gion.cmd** and F6 on the Gion scene still start the isolated preview.

1. **Open Valley** is the fixed login, server and character layout. The old comparison screens remain available to developers through the arrival test.
2. Enter a local account name and a game-only password. The first login sets a password for that name on this computer. Existing players should use their previous local profile name, including Guest if they used that default. The password field clears on submission.
3. Select **SnowWhite**. It is the only local server. **Test all skills** selects the separate testing slots. It starts off for normal progression. With no characters, the game opens creation directly. Damaged saves still appear as unavailable.
4. Choose a race, sex and model. Human males have a third model, **Rowan**. Turn the character or preview a walk while choosing colors. The base stats reflect the selected race. **Start** saves the traveler. **Exit** returns to the slots. [View the creator](docs/funtasy/training/creator.webp).
5. **Save and switch traveler** returns to the server screen under the same account. Choose **Sign out** to change accounts.

The [account gate](scripts/local_account.gd) runs in a thread. A local account file stores a random 16-byte salt and a 32-byte PBKDF2-HMAC-SHA256 verifier with 600,000 rounds. Character saves keep their original profile keys. This offline prototype has no online authentication service, email recovery or server authority. Local files are editable by anyone with filesystem access. Keep using a separate game-only password.

[Compare the twelve starters](docs/funtasy/training/travelers-front.webp), [their class gear](docs/cast/rowan/travelers-geared.png) and [Rowan’s wardrobe](docs/cast/rowan/rowan-kits.png). The [model definitions](scripts/traveler_models.gd) mount the [Blender sculpts](docs/cast/rowan/README.md#playable-travelers) on a shared articulated body. Each starter has a fitted outfit. Equipped gear takes priority in each occupied slot. The saved model indexes and dyes are unchanged. At **Gion’s Tailor (5)**, Human males can switch between Tobi, Kale and Rowan. Diviners of every race can claim the [Wayfarer kit](docs/cast/rowan/README.md#rowan-and-the-wayfarer-kit) with four free bag slots.

| Race | Male 1 | Male 2 | Male 3 | Female 1 | Female 2 |
| --- | --- | --- | --- | --- | --- |
| Human | Tobi | Kale | Rowan | Rose | Faith |
| Elf | Tarano | Elias | — | Lucee | Hazel |
| Dwarf | Kilroy | Teddy | — | Faye | Ariel |

## Gion companions and abilities

### Inspecting the new models

Click the portrait of any collected Gion companion in **Pets** or **Collection**. Drag left or right on the miniature, or turn it in 45 degree steps with the arrows. **Walk** toggles a stride and **Strike** previews a single attack. **Back to list** returns to the pet’s details. Trying a pose does not summon the pet or spend an action. Undiscovered silhouettes stay hidden. The three legacy companions keep their previous models.

[Inspect Dark Sheep](docs/funtasy/gion-closeup.webp) · [See the battle scale](docs/funtasy/gion-battle-pets.webp) · [Edit the models](docs/cast/gion/README.md)

| Species | Elemental detail and movement |
| --- | --- |
| Wood Rat | A green seed on two feet. Serrated ears frame a pair of shoots, and a thorny stem swings a closed bud behind it. |
| Metal Slug | Each red lens tilts on its own stalk. The foot stretches beneath a brass shell with dark hoops and blue pins. |
| Water Spider | A fractured ice shell rocks over eight black-tipped legs. The two fangs snap forward on a strike. |
| Fire Beetle | Flames trace the open wing cases. On a strike the cases spread and the cracks in the lava glow. |
| Earth Slime | A scowling mound of clay with ochre seams. Its arms swing as the body squashes and springs back. |
| Light Bull | The white bull walks upright. A silver ring hangs from its muzzle and a luminous cross swings below its gold collar. |
| Dark Sheep | Two slit eyes glow through a cracked ivory mask. Violet veins run through the curled horns and smoke trails off the fleece. |

The seven reference images informed the shapes and materials. The editable sculpts live in [the miniature workshop](docs/cast/gion/README.md). The same rigs appear in the field, in battles and in the inspector. The redesign keeps existing species IDs, egg outcomes and stats.

### Starter roster

[See the seven miniature models](docs/funtasy/gion-review/companions.png). The species list in [pet_stats.gd](scripts/pet_stats.gd) drives egg rolls, new preview companions and skill testing. New eggs roll once with a 1 in 7 chance per species. An egg already recorded in a save keeps its result. Earlier companions keep their stats, progress and collection entries.

| Pet | Look for it in Gion | Skill | Spell | Growth |
| --- | --- | --- | --- | --- |
| Wood Rat | Southwest | Bramble Dash | Seed Volley | DEX, LUK |
| Metal Slug | Northeast | Alloy Rush | Silver Shards | CON, STR |
| Water Spider | Southeast, south of the pond | Web Strike | Tide Snare | INT, DEX |
| Fire Beetle | Southern meadow | Horn Charge | Cinder Burst | STR, INT |
| Earth Slime | West, below the crossroads | Mud Bounce | Stone Spire | CON, INT |
| Light Bull | West, above the crossroads | Sun Stampede | Dawn Beam | STR, CON |
| Dark Sheep | North | Night Ram | Dusk Veil | CHA, INT |

[Habitat coordinates](scripts/gion.gd) use the same map units as the landmarks. The wild grass and battle groups also draw from the Gion roster. [Gion pet models](scripts/gion_pet.gd) share their rigs between the field, battle and collection views.

[Technique animations](scripts/technique_fx.gd) group active abilities by effect, including elemental casts, close attacks, healing, wards, status effects and travel. The catalog has 160 active entries and 20 passives. Passives stay automatic and show a preview when selected in the book. Fireball, Blizzard and Prayer keep their dedicated sequences. The [battle stage](scripts/battle_stage.gd) times each result to its impact, including repeated hits and multiple targets. Visual variation never consumes a combat roll.

When adding a technique, assign its effect to an animation family and run [the roster and animation checks](tests/gion_roster.gd). The suite also covers egg persistence, the seven habitats, local lesson availability and recipe visibility.

## Gion starter map

![The Gion field in Godot](docs/funtasy/Gion-street.webp)

- **Blacksmith (16)** uses a [Blender exterior with an animated forge](docs/gion-smith/README.md). Click the arched door to open the workshop and choose **Work Skills**.
- **Start directly** with Play Gion.cmd or F6 on scenes/Gion.tscn. A new Rowan starts with a random Gion companion and uses the gion_preview subfolder of the project save directory. The preview resumes separately from normal slots. Saving and switching travelers restores access to the regular slots. Use F5 for the complete character and quest flow.
- **Navigate** with the existing field controls. Ctrl+N opens the [numbered overview](docs/funtasy/Gion-guide.webp). Click a pin or its entry in the legend. Use the NPC Guide for the nine residents. The gold objective appears when you have an active quest. F2 hides the HUD.
- **Test the field** at the healer (12), in the southwest meadow and on the grassy outskirts in every direction. Press **Ctrl+N** and click gold grass to walk there, or select an orange pet marker for a direct challenge. Cows and sheep are scenery. Defeat returns the traveler to the Town Center steps.
- **Try the errands** by speaking to Stein, Angie or Katz. Deliver the message to Kirk, trade fruit with Mark or take rice to Lars. Return to the giver. These three optional routes pay 500 XP and 10 reputation, 300 XP and 10 reputation, or 500 XP and 100 coins respectively. These amounts use the default quest XP rate. Mika reports balances. Spend coins on Trader techniques or herbs at Sora’s stall in Bluebird Village. Each step and reward saves atomically in an optional Gion section. Older saves start with empty errands.
- **Scope** includes all 19 building interiors, the Newbie Dungeon and the existing Bluebird Village route. The five regional roads and Rainbow City service remain closed. Pin 23 still links to Bluebird for testing.

### Milestone 2 quests and loot

Open the [Quest Journal](docs/funtasy/milestone2/journal.png) with **J** or the book beside the gold objective. It covers the village head’s introduction, the errands above and the quests below. Visit a quest giver to accept a job, follow **Track & walk** in the Active tab, then return for the reward. Finished jobs move to Completed. Progress counts for all active quests. Use **Local advice** for the original directions and Mika’s account balance.

| Giver | Quest | Goal | Reward |
| --- | --- | --- | --- |
| Mika | Trouble in the Orchard | Defeat 2 Wood Rats | 36 XP, 45 coins, Orchard Ring |
| Mika | Sparks in the Meadow | After the orchard, defeat 3 Fire Beetles | 54 XP, 60 coins, Clover Loop |
| Lio | Thread for the Nets | Deliver 2 Silk Cocoons | 32 XP, 35 coins, Tide Charm |
| Taro | Better Together | Clear a Gion encounter with a participating pet | 24 XP, 25 coins, 3 herbs |
| Taro | A Second Companion | After training, catch a pet and finish the battle as a Beastmaster or Beastlord | 24 XP, 25 coins, 3 × Capsule 1 |
| Mika | A Lantern for Home | After Sparks, Nets and Better Together, deliver 2 Coal | 72 XP, 100 coins, Moon Charm |

Bring materials already in your inventory or follow the journal to their source. Delivery removes only the requested quantity at hand-in. The [quest definitions](scripts/quests.gd) specify prerequisites, objectives and payouts. The capture quest is optional for the entire story.

[Fight Result](docs/funtasy/field/fight-result.webp) opens after the final action. A cleared pack rolls once for a material, once for equipment and, in Gion, once for a regional item. A win can give no items. Matching defeats still supply the materials missing from active deliveries. See [drop rates](docs/foe-formulas/vale-progression.md#encounters-and-item-drops). Sealed enemies count toward pet training. They give no individual traveler XP or coins. Sealed or fleeing enemies give no drops or hunt credit. Escape and defeat give no battle payout. The game saves victories while the panel is open. **Retry save** keeps the same payout if writing fails.

| Species | Material | Accessory | Chance |
| --- | --- | --- | --- |
| Wood Rat | Apple | Orchard Ring | 15% |
| Metal Slug | Copper Ore | Quartz Band | 7% |
| Water Spider | Silk Cocoon | Tide Charm | 7% |
| Fire Beetle | Coal | Ember Signet | 3% |
| Earth Slime | Crystal Ore | Quartz Band | 7% |
| Light Bull | Cow Skin | Sun Pendant | 1% |
| Dark Sheep | Sheep Wool | Moon Charm | 7% |
| Dew Slime | Ginger | Tide Charm | 7% |
| Cinder Fox | Meat | Ember Signet | 3% |
| Clover Hare | Peach | Clover Loop | 15% |

Any class can wear the rings and necklaces in the [loot table](scripts/loot.gd). Every copy goes into inventory. Select an item to check its base price. **Gion Store #9**, **Mark in Gion** and **Sora in Bluebird Village** buy tradeable goods. Sora pays more for Field Herbs if you know Bargaining.

The [vendor](scripts/vendor.gd) lists base prices of 1 to 1,000 coins per item. Vendors pay 12 coins for an Uncommon accessory, 30 for Rare, 75 for Epic or 180 for Legendary. Crafted goods use the value of their ingredients plus a bonus based on recipe level, up to the cap. Custom items and capsules sell for half the purchase price, rounded down and limited to the same range.

### Work Skills

Enter the building for a trade and speak to its instructor. Choose **Work Skills**, select a trade and click **Learn**. The instructor lists required supplies. A new trade starts at level 1. Press **W** to open your learned trades. Existing trades with saved XP stay learned, including those with zero XP. The book, search results and recipe links unlock as each trade levels up. Character level does not unlock trade recipes.

The five gathering lessons take place in town. Learn Hunting at the Butcher (3), Farming at the Farmhouse (4), Harvesting at the Farmhouse (4), Woodcutting at the Carpenter (14), and Fishing at the Fish Market (18). Practice at the outdoor sites below. The 23 other local trades are taught and practiced at the same workshop.

The catalog contains 1,178 items across 30 skills. The [Fairyland work tables](https://wmomusic.org/fl1/fl1global/Work_Skill_Pages/workskills.php) informed the skill list, item levels and ingredients. The [catalog](scripts/work_recipes.gd) resolves spelling variants and ambiguous item names so recipes link to their ingredients. It counts the repeated Yellow Tiger Whip once. The Gion filter hides nonlocal lessons, unavailable ingredients in gathering lists and higher-level recipes. Existing saves retain their other trade progress.

Use **Walk to site** from inside Gion or choose a symbol on the [overview](docs/funtasy/work-map.png). Arrival opens the recipe. Press **Start** to work in place. Select **Here** to see the trades at a shared workshop.

[Preview the 30 work animations](docs/funtasy/work-animations.mp4). Each site lends its tool automatically. The recipe panel and the work timer show the tool in use. The [gathering tool list](https://wmomusic.org/fl1/fl1global/Item_Pages/tokenuses.php) distinguishes scissors from a hoe for field crops. Gathering recipes from level 80 use the special tools. The other 24 trade tools are original choices for Gion. Work temporarily hides held gear without changing inventory or equipment bonuses. A pause restores the gear and leaves the movement lock in place until **Stop**.

| Work site | Skills |
| --- | --- |
| Sunlit Orchard | Farming |
| Lily Pond | Fishing |
| Herb Garden | Harvesting |
| Clover Meadow | Hunting |
| Sheepfold and Rice Field | Farming |
| Crown Grove | Woodcutting |
| Tailor (5) | Weaving, Fighting Gloves, Gloves, Hats, Robes |
| Tavern (8) | Brewing |
| Store (9) | Jewelry Making, Book Writing |
| Deli (11) | Cooking |
| Healer (12) | Apothecary |
| Carpenter (14) | Maces and instruments |
| Armory (15) | Armor, helms, leather armor, shields, shoes |
| Blacksmith (16) | Metal Working, abacuses, axes, blades, swords, whips |

Every four seconds, a successful cycle turns the listed materials into one item. Gathering gives 10 work XP and production gives 20. Each skill levels independently at 20 XP per level up to 200. A cycle saves the ingredients, new item and work XP together. **Stop** cancels an unfinished cycle without charging materials. Running out of materials or failing a save pauses production until you stop. Closing the game preserves completed cycles. Loading a traveler always starts idle.

Press **I** to search Inventory. Gathered materials, battle drops and crafted items share the same bag as equipment and supplies. The bag starts with four pages of 15 slots and gains another page when needed. Each stack holds up to 40 units of the same item. The 41st goes into another slot. Each piece of gear, including a second copy of a crafted item, occupies a separate slot.

Recipes count ingredients across all slots. Choose **Inventory** on a recipe to find the finished item or the first ingredient you have. Select a slot to eat cooked meals for HP and food, use remedies for HP or drink brews for MP. Stat tonics and special foods grant timed effects. Vinegar is a crafting ingredient. Some recipes can roll extra maximum HP or MP. Compare individual pieces in Inventory and equip crafted gear directly from its slot. Unequipping returns it to inventory.

### Layout and verification

[Numbered overhead capture](docs/funtasy/Gion-map.webp) from tests/gion.gd. The user supplied a 479 by 479 map. scripts/gion.gd stores the 25 marker centers directly in those pixels. Each map pixel spans 64/4.8 world units. A displayed coordinate step is 64 units horizontally and 16 vertically. The walkable landing can differ from the marker. For instance the Town Center pin is (177,222) on the plan and its doorstep is (37,194) in the field. The roads and pond drive both terrain and overview. The 12-unit pathfinding grid is independent. Tree groups, buildings and farm plots are placed by hand. Scatter uses a fixed seed. Grass, water and the miniature sprite sheets are new art. The reference does not encode source collision shapes or the exact placement of every plant.

The [map key](https://wmomusic.org/fl1/Ironwolves2020/Map_Pages/gion.php) supplies names, approach coordinates and exit numbering. The [walkthrough](https://www.youtube.com/watch?v=IBgwv0cy4_g) informed scale and scenery. The [quest index](https://wmomusic.org/fl1/Ironwolves2020/Quest_Pages/gion.html) supplies routes and rewards. Dialogue is original.

Run the regular tests below and also run the following after import.

```powershell
& $godot --headless --fixed-fps 60 --script res://tests/gion.gd
& $godot --headless --fixed-fps 60 --script res://tests/encounters.gd
```

Use the same command without --headless and append the shots argument shown below for screenshots. The focused test checks route clearance, the 25 map selections, the shore, healing, saved quest stages, duplicate rewards, encounters, defeat and hall travel.

## December 12, 2026 battle update

Gion uses [one territory map](scripts/gion.gd) for the overview, yellow wildflowers and walking encounters. Town, roads, shops, NPC landings and the pond itself are safe. Ground clicks and routes to outer signposts count distance in wild grass. Direct routes to NPCs, shops, doors and tracked hunts preserve their destinations. Standing still and walking on safe ground pause the counter.

In **Settings**, adjust **Outdoor encounters** or **Dungeon encounters** for the current traveler. Outdoors defaults to **20%** and the dungeon to **100%**. The [field controller](scripts/world.gd) counts only distance walked in encounter territory. At 20% you can walk five times as far between fights. **Off** stops random battles. **Reset** restores the [project default](project.godot) for that area type. The [encounter test](tests/encounters.gd) checks saved preferences, walking distance, safe routes and quest encounters.

Pets appear on the battlefield. The overworld and maps have no pet targets. Use **J → Track & walk** to start a specific quest hunt, even when random encounters are off. Assign a combat pet with **P** to keep earning Bond as you walk.

![Eight wild creatures face a three-traveler party](docs/funtasy/formation.webp)

Random encounters and quest hunts trigger a short fade through black. The first turn’s timer starts once the arena is fully visible. The game fades back automatically. Review the rewards on the map and click **Continue** to resume. Both directions use the same [fade timings](scripts/battle_fade.gd).

Hover over a wild creature or its ring to check HP and element. Hovering a weakened pet shows its catch chance when you have a suitable capsule. Click it to queue a basic attack. With a companion out, click a second target or the same one for its basic attack. The **gold arrow** follows the actor awaiting input. A **blue ring** marks the traveler’s queued target and the **gold enemy ring** marks the current selection. The portrait, action counter and shortcut bar change for the pet’s turn. Without a pet the first action commits immediately.

| [Party following](docs/funtasy/field/local-party.webp) | [Choosing the pet’s target](docs/funtasy/pet-turn.webp) |
| --- | --- |
| ![Following Elara with Leave party visible](docs/funtasy/field/local-party.webp) | ![Send the traveler and pet to different enemies](docs/funtasy/pet-turn.webp) |

### Battle presentation

Encounter entry cycles through [shutters](docs/funtasy/field/shutters.webp), a diamond iris and a tiled wipe, with short synthesized noise sweeps. Each switches scenes under full black. Return uses a plain fade. The [results window](docs/funtasy/field/fight-result.webp) separates traveler and pet XP from the loot and growth log. Long results scroll while the buttons stay visible.

Active techniques use their skill silhouettes, movement paths and elemental effects. Rank 25 adds another wave and rank 50 or a quest unlock adds orbiting accents, as seen in [Meteor Blast](docs/funtasy/field/meteor_blast.webp). Most casts last 0.77–1.07 seconds at normal speed. Fireball and Blizzard have separate timelines. Timings shorten for crowded rounds.

### Bring a party

**Play Party.cmd** opens Rowan and Elara side by side in Gion using separate preview slots. For regular play, open a second game window and select a different slot on the same local profile, with the same skill-test setting. Each player needs their own slot. The [local session](scripts/field_party.gd) uses loopback UDP on one computer.

Stand beside a player, right-click their character, then left-click **Party** at the top right. Distance, walls, current area, active session and request preferences are checked. Right-click turns the traveler toward the cursor and fills the whisper field when a player is under it. A distant selection cannot initiate a request. A party has one leader and up to two followers. The leader controls movement, doors and encounters. **Leave party** restores your movement. **Disband** or a leader disconnect releases everyone.

The prototype loads temporary copies of party members for each encounter. They fight automatically with their own appearances, stats and equipped pets. They target the healthiest enemy after your two actions. A fallen ally and its companion stop acting. Damage, captures and rewards never write to the allies’ saves. Live multiplayer remains future work.

Gion rolls one or two enemies per encounter. They start at levels 1–3. From traveler level 4, the range rises with you up to levels 193–195. Dark Ritual adds five levels. In Bluebird, solo travelers encounter one to four creatures, pairs encounter two to six and trios encounter three to eight. The first creature matches the field encounter. Each species has its own [enemy stats and HP curve](docs/foe-formulas/enemies.md). Sprite size is cosmetic. Pack damage scales with party size and enemies spread their attacks across standing travelers.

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

- **Top left** shows green HP, blue MP and yellow Food. The Food meter shows satiety. Use a dish in Inventory for up to 30 satiety. HP returns in pulses every five field seconds. A full serving lasts 150 seconds. A full traveler cannot eat. Satiety falls by one every 30 game minutes.
- **Level Up** appears beside the gauges and pulses while points remain. Each level adds three weighted random points, which can land on the same stat, and three points to [assign freely](docs/funtasy/milestone2/attributes.png). Put them in one stat, split them or save them for later. Click Level Up or Attributes, then a **+** beside STR, DEX, INT, CHA, LUK or CON. Hover over a plus for its effect. Each click saves immediately.
- **Top center** shows the date and clock above EXP. In the field one real second advances one game minute. Each season lasts 30 days. The sun appears at 06:00 and the moon at 18:00. Outdoor lighting follows the clock, including warm doorways and lanterns at night. The clock pauses in battle, in Display settings and while signed out.
- **Top right** holds pigeon mail, the quest journal, party, trade, PvP and the collection book. Right-click a nearby traveler and left-click Party, Trade or PvP. Right-click it to reject incoming requests of that kind by default. A red X marks each blocked type. Right-click again to allow it. Hatching unlocks a card and doll, sealing unlocks a card and victory unlocks a doll. Each set starts with seven Gion species and displays older discoveries on additional pages.
- **Minimap** shows the area, current coordinates, facing, route and objective. Select Map to enlarge it and click a pin to walk there.
- **Chat** sits above the nine shortcuts. The sliders button opens the background mask and separate filters for Local, Whisper, Party, Guild and System messages. Use the channel selector beside it. For a whisper, type the name in the lower field and press Enter, then type the message above.
- **Bottom left** opens Attributes, Work Skills, Pets, Friends, Inventory, Map, Emotes, Motions and Settings in that order. Settings includes encounter rates, Display, nameplates, the objective shortcut, NPC guide, chat options and traveler switching.
- **Bottom right** has eight initially empty slots per bar. The blue book opens Class Skills. Use the two portraits next to it to switch between traveler and pet. Click an empty slot to assign a command. Click a filled slot or press **1–8** to use it. Right-click to change or clear it. The bars carry into battle. Attacks still need a target. The active actor’s bar appears automatically during combat. Pet and traveler actions are chosen afresh each round. Changes made during battle save when you return to the field.

### Testing local delivery

1. Create two differently named travelers under one local profile. **Settings → Save and switch traveler** returns to selection.
2. Open Friends on the first traveler. Choose **Mail** for a letter or **Tell** for a whisper. Send the message and switch to the recipient.
3. Click the pigeon to read, reply or delete. The counter tracks unread mail. A mailbox holds 50 messages of up to 300 characters. Duplicate recipient names stop delivery.
4. In another window, open the other slot. Right-click Trade on the recipient to block requests. Stand next to them, right-click their character and left-click Trade in the sender’s window. Turn requests back on and repeat to receive a letter.

Mail and whispers can also reach offline slots. A live recipient handles their own save. Party and Guild chat are local previews. Trade and PvP send invitations only. Online accounts, shared battles, exchanges and duels are future work.

### Field and encounter features

- The [login screen](docs/funtasy/arrival/login-1.webp) and Godot window use the new name. The [character creator](docs/funtasy/training/creator.webp) shows the live model, base stats and the selected dye. Drag across the traveler or use the arrows to turn. Toggle **Walk** and **Stand** to check the gait. Returning travelers appear with their level, class and active pet.
- Town Center has a jade registry desk, arched windows and warm herringbone paving. The [dungeon](docs/funtasy/dungeon/dungeon-map.webp) uses slate, stone foundations and pools of lamplight. The tan and brown interface leaves the field visible around small parchment conversations.
- A click ends on the selected ground point. The minimap traces the current path. Hold the left button over open ground to steer as the camera follows.
- Every class can use inventory capsules after hatching the starter egg. Hover over a weakened creature to check the chance. Select **Item → Capsule** or **F9** for Capsule 1, then select the target. Esc cancels a pending order.

[Earlier milestone recording](docs/milestone/first-journey.mp4) · [Earlier screenshots](docs/milestone/README.md) · [Earlier art and audio notes](docs/milestone/assets.md)

## Play

On Windows, double-click [Play.cmd](Play.cmd). It imports the assets and launches the game. The launcher looks for `GODOT_BIN`, Godot on PATH, and the extracted Godot 4.8 Windows build in Downloads or Desktop. Alternatively open [project.godot](project.godot) in Godot 4.8 and press **F5**.

Sign in to your local account, then select **SnowWhite**. Existing accounts can pick **Create** in an empty slot. Each profile holds three independent travelers. Use a new traveler to play the first errand. Existing prototype travelers keep their village access.

### Delete a character

From the field, use **Settings → Save and switch traveler**. On the server screen, turn **Test all skills** off to manage regular characters, or leave it on to manage test copies. Choose **SnowWhite** to manage this account’s slots.

1. Click **Delete** next to **Continue** on the character's card.
2. Check the name, level, class, save mode and slot. **Cancel** has focus by default. Press **Esc** to go back.
3. Click **Delete character** to permanently remove that character, including pets, items and progress. The empty slot immediately offers **Create**.

If a regular traveler appears in test mode before you have made a test copy, the button reads **Clear**. **Clear test slot** frees that slot for a new test character and keeps the regular save. The direct Gion preview uses a separate folder.

### Village head rewards

The two answer columns are independent. The random outfit is chosen once when the quiz is saved.

| Answer | First question, middle chest | Second question, upper chest |
| --- | --- | --- |
| 1 | +2 INT ring and robe | Wand |
| 2 | +2 STR ring and armor | Axe |
| 3 | +2 DEX ring and leather armor | Blade |
| 4 | +2 CON ring and a random one of those three outfits | Sword |

### First journey

1. Choose Human, Elf or Dwarf, customize the traveler and select **START**. A new regular traveler begins with an empty bag and no class.
2. In **Town Center**, click the village head by the jade desk. Humans meet Jeff, Elves meet Pra and Dwarves meet Mulim in the same hall. Agree to defend Gion, answer the [ring question](docs/funtasy/dungeon/quiz-ring.webp), then answer the [weapon question](docs/funtasy/dungeon/quiz-weapon.webp). The east stairs open when both answers are saved. You can back out before the last choice.
3. Enter the [Newbie Dungeon](docs/funtasy/dungeon/dungeon-map.webp). The number **1** marks the way back to Gion Village House and [Naco](docs/funtasy/dungeon/naco.webp), who restores HP and MP for free. The number **2** marks the chests. Use Ctrl+N to walk to a marked location. Water Spider, Metal Slug, Wood Rat, Mud Slime and Red Beetle are always level 1 here. Walking in the passages can trigger encounters. The entrance and chest alcoves are safe.
4. Take the upper-right branch for the weapon. Double back to the south passage for the outfit and ring in the middle vault, then continue down to the Beast Egg. Wearing the equipment is optional. The [quiz table](scripts/village_quiz.gd) applies to every race and job.
5. Press **I** and right-click the [egg](docs/funtasy/dungeon/egg.webp), or select **Hatch**. The seven Gion species have equal chances, independent of both equipment answers. Press **P** or click the animal icon below chat to see your companion. The egg cannot be sold or traded. Confirming **Drop** destroys it. Return to the Hatchery for a replacement with the same pet.
6. Return upstairs and choose **Report success**. Walk south across the rug into **Gion**. Visit Mae just east of Town Center at pin 10. Choose a Warrior, Diviner or Journeyman apprenticeship. Jeff handles Gion’s later stories.
7. Follow the cobbles east to the fountain and healer, then take the south road to the pasture west of the gate.
8. Walk through the gold-flowered grass or start a hunt through the journal. Clear a pack, wait for the field to return and review the rewards. Click **Continue** to resume play.
9. Visit Gion Store #9 and open **Caravan goods**. On the second page, buy a capsule and look for it in **[Battle inventory](docs/funtasy/field/items.webp)**. Weaken the target, use the item and order your pet to defend. Open **P** after a successful catch to see your new pet.

## Controls

| Field input | Action |
| --- | --- |
| Left-click ground or a character, chest or door | Walk, replace the current route, or approach and interact. Right-click also works on Ivo. |
| Hold left mouse on open ground | Steer toward the pointer. Release to finish the current route. Starting on a character, door, chest or control keeps the normal click action. |
| Gold objective | Walk to the next NPC, chest or exit, or select the egg in Inventory. |
| Settings → NPC guide | Use Walk on this map to approach a resident. |
| J | Open or close the Quest Journal. |
| Level or Ctrl+Z | Open attributes to spend saved points. |
| 1 through 8 | Activate the selected traveler or pet bar. |
| I or Ctrl+B | Open Inventory on the right. Search by name or change pages. Left-click an item and another slot to move or swap. Right-click to use or equip. Right-click equipped gear to remove it. |
| Ctrl+Z, Ctrl+X, Ctrl+C or P | Independently toggle Attributes, Class skills and the Pet List. The album opens the species collection. |
| W | Open learned trades, search unlocked recipes and walk to work sites in Gion. Press Stop to move again. |
| M, Ctrl+N | M toggles map visibility. Ctrl+N cycles compact, overview and hidden. Select a pin in overview to walk there. Gold rings indicate objectives. Red doors are locked. |
| Esc | Close the current dialog or panel, then open the traveler switcher. |
| Alt+Enter | Toggle fullscreen and restore the previous window. |
| F2 | Hide or restore the field HUD and nameplates. The Working title and Stop button stay visible during work. |
| F5 through F12 | Inventory, Pet List, map, herb, egg, local chat, wave and status. |
| Drag a title bar | Reposition a window. Click to bring it forward. Esc closes the front window. |
| Enter | Focus chat or send to the selected channel. Text editing takes priority over game shortcuts. |

### Pet growth and functions

Press **P**. Click a portrait for the [close view](docs/funtasy/field/close-view.webp). Use the icons on a row to assign Arms, Armor, Magic, Soul or Rest directly. **Stats** opens a detail sheet and **Functions** explains each requirement. One pet can hold each role. Replacing the holder lets it rest. **Call** returns that pet to Combat.

| Function | Bond required | Effect |
| --- | ---: | --- |
| Combat | 0 | Join the party in battle, receive separate orders and use the pet’s own HP and MP. |
| Arms | 30 | Add the pet’s elemental damage to physical attacks, Impact and Feint. Equip a weapon. |
| Armor | 50 | Reduce physical hits while wearing armor. Matching the incoming element increases protection by 50%. |
| Magic | 60 | Boost a Diviner’s Fire Bolt. Soldiers and Journeymen can cast the assigned pet’s spell from **Spell** for 3 traveler MP. |
| Soul | 80 | Reduce incoming spells for the first three rounds of every encounter. Matching the incoming element increases protection by 50%. |

**Bond** measures intimacy. A hatchling begins at 10 and a capture begins at 0. Clearing a pack grants each participating Combat pet and active support pet 3 Bond and separate training XP. Each defeated or captured creature grants 12 base pet XP below level 10, then 6 × its level. Each earns one share even if called several times. Bond caps at 100. The next level costs 24 × the pet’s level, up to level 99. Each capture adds a separate individual. All earlier companions keep their progress. An unequipped weapon or armor pauses its assigned pet’s bonus until the gear is worn again.

Open **Care** to name a pet, mark a favorite or feed a packed meal or cooked dish. **Compare** shows current attributes and each companion's gains per six-level cycle. Every new level adds five points. An individual's growth favors the two [species attributes](#gion-companions-and-abilities). See [individual ownership, Bond and growth](docs/pet-system.md) for the formulas and test results.

| Attribute | What it changes |
| --- | --- |
| STR | Physical attacks, skills and Arms |
| DEX | Skill damage and damage taken for the traveler when defending |
| INT | Spell damage, MP, Magic and Soul |
| CHA | Damage gained from Bond and protection from Soul |
| LUK | Critical hit chance up to 25%. Critical hits deal 50% more damage. |
| CON | HP and Armor |

Water beats Fire, Fire beats Metal, Metal beats Wood, Wood beats Earth and Earth beats Water. Light and Dark each have an advantage against the other. Older companions keep their previous bonuses. Favorable matchups add 25% to pet spells and the basic Magic bonus. Arms uses the [physical element multipliers](scripts/foe_formulas.gd). Hover over an enemy to see its level, element, HP and next move. The seven Gion species use physical attacks in the wild. Dew Slimes, Cinder Foxes and Clover Hares alternate physical hits and spells. The [battle display](docs/funtasy/pet-magic.png) shows support effects and Soul’s remaining rounds.

### Battles

One 25-second clock covers both actions. It sits above the traveler’s green HP and blue MP bars. Menus, targeting and chat keep the clock running. The last five seconds turn the timer yellow. At expiry all uncommitted choices are discarded, no supplies or mana are spent, and each surviving enemy gets one action while the party holds. Animation and results pause the clock.

| Right-side command, in order | How to use it |
| --- | --- |
| Attack · F5 | Arm the sword cursor and click a creature. Clicking empty ground restores the regular cursor. A direct click works without selecting Attack. |
| Defend · F7 | Halve incoming physical damage before armor for one round. A defending pet can take part of a hit for you. Use twice to hold back both actors. |
| Spell | Diviners choose from Fire Bolt and learned battle spells. Other travelers can borrow an elemental spell through Magic. A Combat pet can cast its own spell on its turn. |
| Skill | Choose a learned technique. F6 opens Skill for Soldiers, Journeymen and pets, or Spell for Diviners. |
| Item | F8 uses a field herb for up to 18 HP. F9 selects Capsule 1. All carried capsule tiers can be selected from the inventory or bound to shortcuts. |
| Pet · F10 | Use the traveler’s action to call a different collected pet, then choose that pet’s move. Calling ends its support function once confirmed. Switching back preserves its remaining battle HP and MP. |
| Run · F11 | Queue an escape attempt, then choose the pet’s action if present. Success ends the fight immediately. Failure spends the traveler’s action and the pet and remaining units act normally. |

**Esc** closes the active menu, cancels a targeting mode or undoes the traveler’s queued order. Each press backs up one step. **F12** focuses the same chat box used in the field. The log contains combat messages and chat, with the same channel and filter settings. The inventory and pet shortcuts open the battle versions. Field-only menus are unavailable in combat.

[Class skills](docs/classes.md) unlock by path, level and quest. Impact costs 10 MP, multiplies its starting power by 2.5 and lowers the target’s evasion. See the [skill formula notes](docs/foe-formulas/vale.md) for costs, damage and status rules. Fire Bolt and Feint cost 3 MP. Feint leaves at least 1 HP. Pets refill HP and MP each encounter. At level 1 each pet has 9 MP. A pet skill or spell costs 3 MP from that pet’s pool. Basic attacks are free. Defend redirects up to the pet’s Guard value from each hit to the pet’s HP, leaving the pet at least 1 HP. A tired pet can still hold back for a capture.

The [capsule table](https://wmomusic.org/fl1/Ironwolves2020/Guides/oldbeastmasterguide.php) sets inclusive pet ranges of 1–20, 1–40 and 1–60. Bosses cannot be caught. Success spends one capsule and removes only the selected creature. A resisted attempt uses the action and retains the item. Existing stone stacks and shortcuts count as Capsule 1. A pet whose target fell or was captured redirects to a surviving enemy. Choose Defend to avoid that follow-up. Traveler XP depends on enemy level, species, level difference and equipped pets. Fleeing enemies give half XP and full coins. A successful clear includes a flat 5 XP when battle XP is enabled. See [progression and XP settings](docs/foe-formulas/vale-progression.md) for multipliers and examples. An escape grants no XP. Captures already made remain in the collection. Run succeeds on a 1–100 roll at or below 38 + 4 × LUK, capped at 95%. Defeat restores the player at the safe village landing.

## Saves and migration

[Character selection](scripts/entry.gd) offers deletion only for readable saves. The [profile code](scripts/profile.gd) checks the source path and SHA-256 digest again before removing a file. If it changed, the screen reloads the slots. Deletion never removes another mode's save. When automatic import would refill a cleared slot, a zero-byte `.empty` file blocks that fallback until the slot is reused. The [character slot tests](tests/character_slots.gd) use a temporary folder and exercise deletion, cancellation, save isolation, changed files, damaged saves and slot reuse.

Version 13 saves [equipment bonuses and timed effects](docs/foe-formulas/vale-progression.md#equipment-and-timed-effects). Earlier travelers start with no active timers.

Version 12 records permanent HP and MP growth and independent school ranks and XP. [Earlier saves](docs/foe-formulas/vale-progression.md#loading-earlier-saves) retain their attributes and relative progress through the current level.

Version 11 records apprenticeships and the remaining HP and duration of a meal. Older travelers keep their original job, creation bonuses and inventory.

Version 10 keeps the quiz answers, resolved outfit and dropped egg state. Characters who already started the original class-based introduction keep their old chest contents and progress. A traveler saved on the previous dungeon map restarts safely by the stairs. See [the dungeon test](tests/gion_dungeon.gd) for the complete route, gear combinations, reloading and rollback checks.

Version 9 assigns each pet a stable ID, preserves its earlier attributes and training, and maps support roles and shortcuts to individuals. Old slots gain the new records on save. [Migration tests](tests/profile_cases.gd) cover normal and Test all skills travelers.

Version 8 keeps all items in the main inventory. Loading an older traveler preserves existing slot positions and quantities, splits large stocks into stacks of up to 40 and gives each piece of gear its own slot. The bag adds pages as needed. Moving an item or stack saves its new position.

The journal and random level gains are optional fields in version 7. Older saves keep previous errands, pets and allocated points. Missing random bonuses are calculated once per earned level using a stable seed for that traveler. Reloading before the first save gives the same results. Subsequent saves store the actual totals and tracked quest.

Version 7 enforces class requirements for equipment and weapons. Existing starter headgear, chest pieces, gloves and boots take on the appearance of the traveler's starting class. Previously equipped weapons and crafted gear that no longer fit the class return to inventory, waiting for room if necessary. No replacement is automatically equipped.

Version 6 saves the chosen specialization, advanced promotion, class quests, capture count, travel marks, encounter charms and Prayer progress. Older travelers keep their starting class and can choose any eligible path with **Ctrl+X**. Named skill shortcuts share the existing traveler bar.

Version 5 separates the eight wearable slots from the item IDs. Older saves retain their armour, gloves and boots in Chest, Hands and Feet. Retired capes are removed. Previously claimed starter chests grant any new items on load. If the bag is full, those items wait until there is room. The game retains the pet levels, XP, Bond and assigned functions introduced in version 4. Older rosters start at level 1 and retain their combat pet, discoveries and traveler progress. A known starter receives the hatchling Bond bonus. An empty Combat slot persists across saves.

New saves use Godot’s `user://` directory, normally `%APPDATA%\Godot\app_userdata\FUNTASY ONLINE` on Windows. When a slot is missing there, the game checks the sibling `Bluebird Vale` folder for that same slot and continues to read and write the original file. If both exist, the new folder wins. Keep the same local profile name to resume. The filename combines a hash of the trimmed, lowercased local profile name with the traveler slot. The game saves on creation, after movement stops, on inventory and quest changes, on travel, before a battle and on return from its result. Closing during a battle leaves the pre-encounter checkpoint in place.

Version 3 adds allocated level points, time, food, preferences, action bars, friends, inbox and dolls. Version 2 saves load with three unspent points for each level after the first, empty bars and full food. Saving writes the new format. Back up the slot before using it with an older game build. The save retains the quest stage, three chest claims, rolled egg outcome, hatched species, roster, active pet, bag and equipment, attributes, appearance, supplies, area and location. The Hatchery records its choice before revealing it. Reloading cannot reroll the egg. Failed quest or inventory writes restore the previous in-memory state. Closing or switching travelers after a failed save leaves the current traveler available for a retry.

The first load of a recognized unversioned prototype save writes the current version to the same slot. The former basement maps to Town Center and old outdoor positions move to the village forecourt. These travelers retain existing equipment-independent stats, items, remaining slot assignments, appearance and pets. They retain access, and their three quest chests count as spent. An existing unhatched egg receives a one-time roll. Missing quest data on its own never unlocks access. Unsupported or damaged slots are preserved and blocked from creation.

## Development

The project uses GDScript and GL Compatibility. The default window is 1600 × 900. The logical canvas has an 800 × 600 minimum and expands with the aspect ratio. At 100% zoom the camera shows 600 world units vertically on 4:3 and wider screens. A standing human takes up about 13% of that height. Changing interface size preserves the field of view.

The Blender scale study uses a 1.78 m human in boots and 44 world units per metre. Travelers and residents of the same species share a field scale. Battle uses closer framing to make smaller targets easier to read. The [cedar lantern](assets/vale/cedar_lantern.png) is an orthographic render of an original Blender model. The [village view](docs/funtasy/village.webp) shows its size beside the hall. Characters use separate orthographic 3D stages. The landscape combines textured floor polygons, depth-sorted cutouts and independent actors, shadows and effects.

| Source | Responsibility |
| --- | --- |
| [display_settings.gd](scripts/display_settings.gd) | Window presets, fullscreen, device preferences, UI scale and field zoom |
| [areas.gd](scripts/areas.gd), [world.gd](scripts/world.gd) | Connections, safe landings, obstacles, encounter territory, routing, camera and approach validation |
| [landscape.gd](scripts/landscape.gd), [props.gd](scripts/props.gd), [breeze.gd](scripts/breeze.gd) | Walls, prop origins, water, textured floors and drifting petals |
| [entry.gd](scripts/entry.gd), [main.gd](scripts/main.gd) | Character selection, dialogue, transitions, checkpointing and scene orchestration |
| [profile.gd](scripts/profile.gd) | Save schema, validation, transactional quest and gear actions, progression and roster |
| [vendor.gd](scripts/vendor.gd) | Vendor location checks, slot selection, price confirmation and sales |
| [work_skills.gd](scripts/work_skills.gd), [work_recipes.gd](scripts/work_recipes.gd) | Station requirements, recipe catalog, item values and effects |
| [work_book.gd](scripts/work_book.gd), [work_session.gd](scripts/work_session.gd) | Recipe search, ingredient and inventory links, work timer and Stop control |
| [work_motion.gd](scripts/work_motion.gd), [work_preview.gd](tests/work_preview.gd) | Four-second poses, hand placement and a render of all 30 trades |
| [work_gathering.gd](scripts/work_gathering.gd), [fishing_line.gd](scripts/fishing_line.gd), [work_processing.gd](scripts/work_processing.gd), [work_crafts.gd](scripts/work_crafts.gd) | Tools, workbenches, materials and fishing float |
| [pet_stats.gd](scripts/pet_stats.gd) | Species attributes, growth, Bond, move values, elemental matchups and function thresholds |
| [conversation.gd](scripts/conversation.gd), [field_tools.gd](scripts/field_tools.gd), [post.gd](scripts/post.gd) | Chat, local delivery, requests, friends, album, gestures and settings |
| [action_bar.gd](scripts/action_bar.gd), [hud_art.gd](scripts/hud_art.gd) | Separate pet and traveler shortcuts, icon atlas, gauges and day/night dial |
| [field_hud.gd](scripts/field_hud.gd), [panels.gd](scripts/panels.gd), [minimap.gd](scripts/minimap.gd), [skin.gd](scripts/skin.gd) | Shared controls, guides, inventory, status, pet views and maps |
| [actor.gd](scripts/actor.gd), [figure.gd](scripts/figure.gd), [miniature.gd](scripts/miniature.gd) | Orthographic stages, articulated poses, equipment and materials |
| [enemy_stats.gd](scripts/enemy_stats.gd), [enemy_combat.gd](scripts/enemy_combat.gd) | Wild species, level growth, HP, defense, evasion and incoming attacks |
| [combat.gd](scripts/combat.gd), [arena.gd](scripts/arena.gd) | Combat rules, eligibility, event snapshots, deadline and submission |
| [class_skills.gd](scripts/class_skills.gd), [profession.gd](scripts/profession.gd), [skill_book.gd](scripts/skill_book.gd), [battle_techniques.gd](scripts/battle_techniques.gd) | Class catalog, promotions, trials, field use and battle effects |
| [battle_stage.gd](scripts/battle_stage.gd), [battle_menu.gd](scripts/battle_menu.gd), [spell.gd](scripts/spell.gd), [battle_sound.gd](scripts/battle_sound.gd) | Command panels, formation, motion, impact cues and effects |

The [16-icon toolbar](assets/vale/toolbar.webp), title illustration, registry cutout, four-surface masonry atlas and four nine-slice UI frames are original generated assets in [assets/vale](assets/vale). The UI bindings atlas is lossless, with the two window styles above the two button styles. In the masonry atlas, each floor texture is above its matching wall. The [current screenshots](docs/funtasy) come from the Godot playtest. The previous milestone media retains its original branding.

Network play beyond the same computer and server authority are future work. Gion has seven starter species. Quest, movement, equipment, recruitment and battle rules run offline.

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
& $godot --headless --fixed-fps 60 --script res://tests/arrival.gd
if ($LASTEXITCODE) { throw "Login flow test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/character_slots.gd
if ($LASTEXITCODE) { throw "Character slot test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/playtest.gd
if ($LASTEXITCODE) { throw "Playtest failed" }
foreach ($test in 'milestone2','loot','level_growth','class_rules') {
    & $godot --headless --fixed-fps 60 --script "res://tests/$test.gd"
    if ($LASTEXITCODE) { throw "$test failed" }
}
& $godot --headless --fixed-fps 60 --script res://tests/hud.gd
if ($LASTEXITCODE) { throw "HUD test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/gion_roster.gd
if ($LASTEXITCODE) { throw "Gion companion and animation test failed" }
& $godot --headless --fixed-fps 60 --script res://tests/work_skills.gd
if ($LASTEXITCODE) { throw "Work Skills test failed" }
& $godot --headless --script res://tests/pet_rules.gd
if ($LASTEXITCODE) { throw "Pet rules failed" }
& $godot --headless --fixed-fps 60 --script res://tests/pet_functions.gd
if ($LASTEXITCODE) { throw "Pet functions failed" }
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

The main playtest also checks the Gion map and teleporter. The [formation test](tests/formation.gd) adds headless checks covering pack rules, local allies, all eight rings, the two action phases, pet switching, chat, spell costs, escape and playing without a companion. Graphical formation runs add three screenshots. The [HUD test](tests/hud.gd) covers 47 checks including v2 migration, point spending, delivery, saved preferences and both shortcut bars. Run it with a display and the same shots argument for three additional screenshot checks. The [live resize test](tests/resize.gd) covers 51 checks, including real button clicks from the realm through the first chest. Run [display settings](tests/display_settings.gd) without `--headless` to verify rapid fullscreen toggles and maximized window restoration. Run the resize test in a window with `--resolution 1024x768 --fixed-fps 60 --script res://tests/resize.gd`. Append `-- --large` for 2560 × 1440, ultrawide 3440 × 1440, 3840 × 2160 and a tall 800 × 1024 window. The extended test checks the rendered image dimensions, field framing and pointer alignment at each size. [Profile](tests/profile_cases.gd), [navigation](tests/navigation_cases.gd) and [battle](tests/battle_cases.gd) cases run from the main [playtest](tests/playtest.gd).
