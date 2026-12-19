# FUNTASY ONLINE

![FUNTASY ONLINE login](docs/funtasy/arrival/login-1.webp)

**Start with [Play.cmd](Play.cmd) or F5 in Godot 4.8.** Sign in with your existing local account or choose **Create an account** and enter a game-only password and email. The [optional mail service](services/README.md) sends a six-digit verification code. Offline accounts are marked unverified. To find previous characters, use the same local profile name as before. Choose **SnowWhite** on the server screen. An empty account goes straight to creation.

Sign in over the illustrated kingdom map, choose a server and select a traveler at the castle. Compare [the 12 starters](docs/funtasy/training/adventurers.png) or [try Rowan and the Wayfarer kit](docs/cast/rowan/README.md#rowan-and-the-wayfarer-kit).

**Jump straight into Gion** with [Play Gion.cmd](Play%20Gion.cmd) on Windows or open [Gion.tscn](scenes/Gion.tscn) in Godot 4.8 and press **F6**. This uses an isolated preview traveler. Press **Ctrl+N** to walk to a numbered pin or choose a destination from the map legend. [View all 24 landmarks](docs/funtasy/Gion-map.webp).

**[Open the world atlas](docs/world/index.html)** in a browser to plan a route between the eight main areas and 26 interiors. The map works offline. Dotted roads lead to seven destinations still under construction. In Gion, enter the livestock pasture through the opening on its right to reach Sheep Wool.

**Visit the grasslands** from Gion. Take the northwest road at **#21** for [Northern Grassland](docs/funtasy/north-overview.png), or the south road at **#20** for [Southern Grassland](docs/funtasy/south-overview.png). Walk through the entrance anywhere across the road. Hover over a minimap dot to see its destination. Select the Earth Temple or Fire Temple on the full map to walk inside. Angelica and Fulami offer [elemental lessons](docs/classes.md#earth-and-fire-temple-lessons) to Mages and Priests. Follow the Gion sign in the southeast of the northern map or on the east edge of the southern map to return. Walk off the roads for encounters.

**Western Grassland** connects the southwest road in Northern Grassland with the west road in Southern Grassland. Acolytes of Light can learn from Loma at the Light Temple in the northwest. The south exit in Southern Grassland leads into the **Valley of Fear**. Follow the winding trail to the Guard House. Work sites in these two areas offer crops, fish, animal materials and grinding sand. The [world atlas](docs/world/index.html) shows open roads and destinations that are still closed, including Rat Cavern and Slime Maze.

| Region | Part of map | Creatures and levels |
| --- | --- | --- |
| Northern | West third | Metal Wolf and Earth Lion, 8–9 |
| Northern | Middle third | Metal Spider and Earth Butterfly, 6–7 |
| Northern | East third | Metal Rat and Earth Hedgehog, 4–5 |
| Southern | West half | Fire Crab and Earth Vulture, 13–15 |
| Southern | East half | Fire Bull, 10–12 and Earth Poli, 11–12 |
| Western | East half | Evil Vulture and Light Beetle, 16–18 |
| Western | West half | Light Sheep and Night Eagle, 19–20 |
| Valley of Fear | Northern third | Dark Beetle and Wisp, 4–5 |
| Valley of Fear | Middle third | Black Bull and Light Mouse, 6–8 |
| Valley of Fear | Southern third | Angel Butterfly and Night Monkey, 9–10 |

The northern pool contains Apple, Peach, Chicken, Mutton, Meat and Fish. The southern pool contains Peach, Mutton, Sheep Wool, Cow Skin, Meat, Crystal Ore, Old Ginger, Yellow Herb, Shell Herb, Carp and Bronze Ore. The western pool includes Rice, Peppermint, Peach, Mutton, Meat, Rattan, Sheep Wool, Pinellia, Beef and Cactus. The Valley of Fear pool includes Bronze Ore, Apple, Ginger, Coal, Peach, Old Ginger and Yellow Herb.

The map sheets list the items without weights. Two independent rolls use the existing material and regional chances, with equal weights within each pool. Captures and escapes do not count as defeats.

A playable, offline Godot 4.8 prototype. Create a traveler, answer the village head, hatch a companion and step into Gion.

**Create maps, items and NPCs** with [Edit Content.cmd](Edit%20Content.cmd) or press **F6** on [ContentEditor.tscn](scenes/ContentEditor.tscn). Link maps with two-way portals, customize items and place characters who offer dialogue, quests and shops. Save each tab, then **Playtest** with a temporary traveler. [See the editor guide and screenshots](docs/content-editor.md).

**Find a battle** by pressing **Ctrl+N** in Gion and clicking a gold patch on the outskirts. Walk through the yellow flowers until a battle starts. The minimap says **Wild grass** inside encounter territory. The fence has four gates, one on each main road. Everything inside is safe, including the pond. Wild pets appear in battle.

## The village head’s first quest

Start a **regular character** with **Play.cmd**. The Gion preview and Test all skills start beyond this quest. In Town Center, agree to help the village head, choose a quality for your ring and outfit, then choose your weapon. Humans meet Jeff, Elves meet Pra and Dwarves meet Mulim. All three introductions currently share the Gion map.

| [Choose a ring and outfit](docs/funtasy/dungeon/quiz-ring.webp) | [Choose a weapon](docs/funtasy/dungeon/quiz-weapon.webp) |
| --- | --- |
| ![Jeff offers four qualities and the matching rewards](docs/funtasy/dungeon/quiz-ring.webp) | ![Wand, axe, blade and sword choices](docs/funtasy/dungeon/quiz-weapon.webp) |

Head down the east stairs. Talk to **Naco** for free healing. Use **Ctrl+N** to select a destination, or click a chest in the dungeon. Take the upper passage for your weapon. Return to the fork and head south for the middle chest with your outfit and ring. The last chest holds your Beast Egg.

| [Dungeon overview](docs/funtasy/dungeon/dungeon-map.webp) | [Egg in inventory](docs/funtasy/dungeon/egg.webp) |
| --- | --- |
| ![Numbered map with the entrance, healer, three chests and five level-one creatures](docs/funtasy/dungeon/dungeon-map.webp) | ![The unhatched egg with Hatch and Drop controls](docs/funtasy/dungeon/egg.webp) |

Press **I** and right-click the egg to hatch it. Use **P** or the animal icon below chat to see your companion. The egg is bound to your traveler. If you destroy it with **Drop**, revisit the last chest for a replacement with the same hidden pet. Report back upstairs to enter Gion.

## Explore Gion

![Fountain plaza](docs/funtasy/gion-review/plaza.png)

In Gion and Bluebird Village, hold the left mouse button and steer onto a building’s front steps to enter. You can also click the door or choose its pin on the map. Walk through the south doorway to go back outside. In Bluebird, the inns, cottages and pottery studio lead back to their own steps. Town Center’s south exit leads to Gion.

In Gion, talk to the attendant inside. Visit the [Healer](docs/funtasy/inside-gion_12.webp) for supplies, [Turkey’s house](docs/funtasy/inside-gion_19.webp) for a look at the cottages or the Store for imported ingredients. Press **J** for local quests and requirements. Progress stops at the exit when the next region is unavailable. [Project notes and test routes](project.md#gion-playtest) cover the 24 quests, work sites and loot.

### Buy equipment in Gion

Choose **Buy** at a workshop counter to compare levels **1, 5 and 10**. Hover over a piece to compare it with what you’re wearing. Click its price to buy it, then equip it from **Inventory**. Your class and level must qualify for the piece.

[Compare the three tiers in the bag and on a traveler](docs/funtasy/gion-review/gear-tiers.png). Level 1 uses leather and copper, level 5 adds teal and silver, and level 10 pairs indigo with gold trim and ruby accents. You can mix tiers in the same outfit.

| Workshop | Equipment |
| --- | --- |
| Carpenter #14 | Diviner wands and staves, carved pendants and rings for all classes |
| Blacksmith #16 | Soldier swords, axes, blades, armor, helms, shields, gauntlets and boots |
| Tailor #5 | Diviner robes, Journeyman jerkins, hats, gloves and shoes for all classes |

Each tier adds one more point to the item’s stat. Weapons and chest pieces cost 24, 60 and 120 coins. Other pieces cost 12, 36 and 72 coins. Normal stores pay half the purchase price for unequipped pieces.

## Milestone 2 quests and loot

Press **J** or click the book beside the objective to see active and completed quests. After Jeff opens Gion, speak to Mika for **Trouble in the Orchard**. Accept the quest, follow the objective to the Wood Rats, then report back to Mika. Taro offers companion quests and Lio needs silk for fishing nets.

When the field reappears after a fight, review XP, coins, loot, quest progress and companion gains. Names blink for anyone who leveled up. Look for the green messages in chat for details. Choose **Continue** to walk again. Open [Inventory](docs/funtasy/field/inventory-roster.webp) with **I** to find materials alongside equipment, supplies and crafted goods. Stackable goods fill slots in groups of 40. Each piece of gear gets its own slot, including duplicates. [See the quests and drop rules](project.md#milestone-2-quests-and-loot).

Select an item in **Inventory** to see its **Base price**. A normal store pays that amount for one item, between 1 and 1,000 coins. Visit **Gion Store #9**, **Mark in Gion** or **Sora in Bluebird Village** to sell. Choose one item or the available stack and confirm the total.

Unequip gear before selling it. Bound gifts and the Beast Egg stay with you. Vendors buy Wild Apples beyond the first three and basic capsules beyond the first five.

## Gion through the day

The outdoor clock drives the sunlight, dusk colors, lanterns and moonlight. Right-click the ground or an NPC to turn in place. Right-click another player to fill the whisper field. Party, trade and PvP still require an adjacent player.

| Noon | Sunset | Night |
| --- | --- | --- |
| ![Gion at noon](docs/funtasy/training/gion-12.webp) | ![Gion at sunset](docs/funtasy/training/gion-18.webp) | ![Gion at night](docs/funtasy/training/gion-22.webp) |

## Gion companions

The Beast Egg rolls once from Wood Rat, Metal Slug, Water Spider, Fire Beetle and Earth Slime. Light Bull and Dark Sheep are available through capture. All seven species appear in Gion battles.

![Seven Gion companions and their elemental spells](docs/funtasy/gion-review/companions.png)

**Inspect a pet** with the magnifier in Pets. Drag horizontally to turn it. The arrow buttons turn it 45 degrees. Try **Walk** and **Strike** without leaving town. Only collected Gion pets have [a close-up view](docs/funtasy/gion-closeup.webp).

Press **Ctrl+X** to browse class paths. The skill book covers all 23 classes. Cast an active technique in the field or in battle to see it in motion. Select a passive in the book to preview its effect. [See the project notes](project.md#gion-companions-and-abilities) for training options and habitats.

## Play

[Download the project](https://github.com/funtasyonline/bluebird-vale/archive/refs/heads/main.zip) and extract it. With Godot 4.8 installed, run [Play.cmd](Play.cmd) on Windows or import [project.godot](project.godot) and press **F5**. Sign in before choosing a server. Use an empty slot to add a second or third character.

**[Delete a character](project.md#delete-a-character)** from character selection with **Delete → Delete character**. Turn **Test all skills** off first to manage regular characters. In test mode, **Delete** removes a test copy and **Clear** frees a preview slot while preserving the regular character.

**Test all skills** starts **Off** at server selection. The regular skill book lists learned techniques. To preview every class, switch testing **On**. This mode uses separate saves. New test travelers start in Gion with a pet and access to all 23 classes. Open **Ctrl+X** and select **Diviner → Mage** to try Fireball and Blizzard. Switch testing **Off** before choosing SnowWhite to play the regular tutorial and resume normal saves. [See how test saves work](docs/classes.md#testing-all-skills).

Left-click to move or interact. Click the objective for directions. **I** opens Inventory and **P** opens the Pet List. Drag windows by their title bars. Your local account remembers the positions on this computer. Attributes, Pet List and Work Skills start centered. Use **Esc** to dismiss the front window. With no windows open, **Esc** asks you to save and log out. **F2** hides the interface. Choose **Settings → Movement** to switch between **Run** and **Walk**. Run keeps the original travel speed. Walk moves at 56% of that speed. Your traveler remembers the setting, and your companion changes gait with you.

The Music slider controls the 2.4-second victory fanfare after a win or capture. It uses the three trumpet parts in bars 5–6 of [Mendelssohn’s Wedding March, Op. 61](https://s9.imslp.org/files/imglnks/usimg/2/2d/IMSLP86146-PMLP18079-Mendelssohn_Op61_Wedding_March.pdf), synthesized for the game from the public-domain Breitkopf & Härtel score. Sound effects have their own slider. No background track is assigned. To enable one, set `audio/vale/background_track` to the resource path of an imported track you have permission to use.

| [Inventory and Pet List](docs/funtasy/field/inventory-roster.webp) | [Close view](docs/funtasy/field/close-view.webp) |
| --- | --- |
| ![A traveler surrounded by equipment above a four-column bag](docs/funtasy/field/inventory-roster.webp) | ![Inspecting the Wood Rat while Inventory stays open](docs/funtasy/field/close-view.webp) |

## Gather and craft in Gion

Use **Ctrl+N** to walk to **#18 Fish Market**. Inside, speak to the fishmonger, choose **Learn Fishing**, then **Buy** to pick up a **Fishing Pole**. Open your book with **W** or click the second icon below chat. The lesson is free. The book only lists recipes your learned trades can make at their current levels. Choose **Fishing → Fish → Walk to site**. At the fishing spot, click **Start**. Each four-second cycle adds a fish to your inventory. The **Working** title stays above your traveler until you press **Stop** to move again.

Bring ten Mutton to **#11 Deli** to learn **Cooking** and buy a **Ladle**. Try **Processing → Cooking → Fish Fillet** next. Walk to the Deli, then start cooking. Press **I** to open your inventory. Drag items between slots to swap them or combine matching stacks. Scroll for more rows. Drag the traveler left or right to turn, and right-click a meal or gear to use it. Eating fills the yellow Food meter and restores HP over time. A full traveler keeps the food for later. You can drag Work Skills next to Inventory and keep both open. Click an ingredient to open its recipe if you have learned it. The [town map](docs/funtasy/Gion-map.webp) covers seven gathering sites.

[Watch all 30 trades in action](docs/funtasy/work-animations.mp4). Buy the matching tool from your instructor for 10 coins. Each tool lasts 200 completed cycles. Stopping midway costs no materials or durability. Pick apples with scissors or till rice with a hoe. Your usual gear reappears when work pauses or you press **Stop**.

| [Fishing at Lily Pond](docs/funtasy/working.png) | [Cooking at the Deli](docs/funtasy/work-recipe.png) |
| --- | --- |
| ![A traveler fishing with the Working title and Stop button visible](docs/funtasy/working.png) | ![A Fish Fillet recipe with two fish in inventory](docs/funtasy/work-recipe.png) |

## Choose a class

Press **Ctrl+X** in the field to explore the [class paths and skills](docs/classes.md). New regular travelers start with an empty bag, race stats and no job. The village quest supplies the first gear and egg. After reporting back, step outside Town Center and speak to [Mae](docs/funtasy/training/mentor.webp).

| Apprenticeship | First skills |
| --- | --- |
| Warrior | Impact and Shield (Block) |
| Diviner | Prayer, Enchant Blade and Timber Strike |
| Journeyman | Speed (Acceleration) and Dodge (Play Dead and Hide) |

At level 10, meet [Orin in Bluebird](docs/funtasy/training/guild.webp), just east of Town Center, and confirm a specialization. Advance again at 60. Your specialization determines which skills you keep. The three errands from Stein, Angie and Katz in Gion give a new traveler enough XP for the first choice.

Press **F6** in battle to see your learned actions. [Drag a skill or spell](docs/funtasy/skill-drag.png) from the skill book or battle menu onto the bottom-right traveler bar to assign keys **1–8**. A gold outline marks the selected shortcut while you aim. In **Attributes**, the second button opens Normal Skills, the third opens Magical Skills and the fourth swaps the front and back rows with your pet. Ordinary physical damage in both directions is 120% for two front rows, 80% for two back rows and 100% for mixed rows. Drag a learned technique by its square button or row to assign it. Hover over the Prayer bar to see remaining XP or over the icon for skill details. Apprentice spell rows show their MP cost, with level information on the icon. [Prayer](docs/funtasy/prayer.mp4) is available only outside battle. You stay in place while the angels repeat their blessing, up to six ticks of five seconds each.

| [Preview a class](docs/funtasy/skills-preview.png) | [Cast a spell](docs/funtasy/advanced-spells.png) |
| --- | --- |
| ![Choosing a Diviner path](docs/funtasy/skills-preview.png) | ![Pontifex spell menu](docs/funtasy/advanced-spells.png) |

## Train a companion

Each hatch and successful catch adds an individual companion. In **Pet List**, click the plus to see stats, open Skills, change a name or mark a favorite. Press Enter to save the name. Click the magnifier for a close view. The arrow beside it opens or closes the [function details](docs/funtasy/function-details.png). Each of the [six quick buttons](docs/funtasy/pet-shortcuts.png) toggles its function directly. Hover to check Bond and equipment requirements. The expanded window shows hourly MP recovery and pet upkeep at the top. Your share of enemy XP appears below the roster. Hover over the figures to see how active and resting pets contribute.

Open **P → + → Skills** to see learned moves. Right-click a field ability to use it or drag a battle move to a pet shortcut. Visit **Modrey’s House** in southwest Bluebird for Combo. Visit **Ravel’s House** in Gion (building 13) for Boost or select **Visiting teachers** there for other abilities. Choose **Heal** from stats to spend MP on an injured pet. Kai, the pet guide in Bluebird Village, sells carpets and carts. Drag an item from **Inventory** to **P → + → Accessories** to equip or replace it. Drag it back to an empty inventory slot to remove it. See [pet growth, training and costs](docs/foe-formulas/vale-pets.md).

Click **Combat** to have your pet follow closely, face your direction and join battles. **Walk** lets a pet explore the area where you released it. It gains about one Bond every two minutes in view and loses one per ten minutes out of sight. Right-click your pet to put it away. Click an active function again to turn it off. Combat and support roles cost one traveler MP per pet level to activate. Bond unlocks Arms at 30, Armor at 50, Magic at 60 and Soul at 80.

| Function | What changes when you assign a pet |
| --- | --- |
| Walk | Roam beside the traveler and gain Bond without taking a battle slot. |
| Combat | Your pet joins battles. It has its own HP and shares your MP. Enemies can target it directly. |
| Arms | Your weapon takes the pet’s element. A Fire Beetle turns a sword blade red. Ordinary hits and most physical techniques now deal Fire damage. Hover over a foe in battle to see the matchup. |
| Armor | The chest piece takes the pet’s defensive element. A Wood Rat turns a Mage’s robe green and changes how incoming physical attacks are resisted. |
| Magic | Your pet floats inside an orb above your head. It boosts magic while class spells keep their own elements. |
| Soul | Your companion improves spell resistance and MP recovery for up to one hour of field play. |

Removing a weapon or chest piece pauses its pet’s effect. Equipping a replacement restores it. Moving the pet to another function restores the gear’s usual colors. [Preview the three functions](docs/funtasy/pet-bindings.png) or [compare all seven elements](docs/funtasy/pet-elements.png).

| [Pet stats](docs/pet-phase1/after/journey/pet-list.png) | [Pet functions](docs/pet-phase1/after/journey/pet-functions.png) |
| --- | --- |
| ![Maple’s growth and abilities](docs/pet-phase1/after/journey/pet-list.png) | ![Assigning roles in the Pet List](docs/pet-phase1/after/journey/pet-functions.png) |

## Adjust the display

Open **Display** on the server or sign-in screen, or choose **Settings → Display** in the field. **Alt+Enter** switches between a window and fullscreen. The default window is 1600 × 900 on desktops with enough space.

Choose **Compact**, **Balanced** or **Large** for the interface. Field zoom adjusts the scenery, characters and pets together. Choose **90%** for a wider view or **110%** for a closer look. The game remembers these choices for all travelers on this device.

| [Display settings](docs/funtasy/display.webp) | [Bluebird Village](docs/funtasy/village.webp) |
| --- | --- |
| ![Window, interface and field zoom controls](docs/funtasy/display.webp) | ![A traveler and companion below the village hall](docs/funtasy/village.webp) |

## Cards and dolls

Open the book at the top right, then choose the card or doll below it. Each defeated creature has separate chances to drop its card (1%) or doll (0.5%). You can adjust `loot/card_chance` and `loot/doll_chance` in `project.godot`. Creatures that flee or are captured do not roll these drops.

Select a miniature in the [album](docs/funtasy/card-album.png) to open a full-size illustrated card. Drag any owned plushie on the shelf to rotate it, or click to see a larger turntable. Each species uses the same number in both collections, even before you find its card or doll. The numbers follow the game’s monster IDs, so the list has gaps.

The first page holds the seven Gion species. The remaining twenty creatures share two more pages, sorted by species number. Drag the top edge to move the book or shelf. Use the lower corner buttons to browse pages or individual entries. Press Escape to return to the collection.

Earlier saves convert Dew Slime to Water Spider, Cinder Fox to Fire Beetle, and Clover Hare to Wood Rat. Each companion keeps its identity, level, earned growth, skills, Bond and equipment. If both species were already in a book, the extra collectible returns to inventory.

Right-click a copy in Inventory to file it permanently. The confirmation lets you cancel. To sell a spare, right-click a nearby traveler first, then choose **Trade** on the item. They have 30 seconds to buy it for 25 coins. Unclaimed items return to your bag.

## Try a group battle

![A party and three companions face a wild pack](docs/funtasy/formation.webp)

Hover over an enemy to highlight its ring. **Click once for your traveler and again for your Combat pet.** The two attacks can hit different targets. If all pets are resting or supporting you, your first action commits immediately. The gold marker shows whose action you are choosing. Press **Esc** to undo an order before the round starts.

After hatching the starter egg, every class can try to catch wild pets. Most classes have less than a 1% chance per attempt. Leave one enemy alive, then use **Item → Capsule**. Dropping below half HP improves the odds. Beastmasters and Beastlords use **Ensnare** for at least a 30% chance on an eligible target. **Entrap** lowers its CHA to improve those odds. [Capsules 1, 2 and 3](https://wmomusic.org/fl1/Ironwolves2020/Guides/oldbeastmasterguide.php) cover levels 1–20, 1–40 and 1–60. The pearls are white, green and yellow in tier order, with a gold band and a ruby clasp. A spinning crystal surrounds the target in the matching color. The game spends one capsule on a successful catch. **F9** selects Capsule 1. New travelers start without capsules. Buy them at **Gion Store #9 → Buy**. Use **F10** to switch pets during a fight.

After a victory the party cheers facing the battlefield. When **Fight Result** appears, click a destination on the ground to dismiss the report and walk there. If the game cannot save, choose **Retry save** first.

Click an ally directly to cast a friendly spell. A fallen party member stays on their back until revived. If the battle ends in defeat, the nurses take you to the hospital at zero HP. Ask the healer for treatment. It is free through level 10 and costs 5% of your coins afterward, with a one-coin minimum if you have money.

Open **Friends** and add a traveler by name. Right-click an online friend to whisper. Use pigeon mail to leave a message for someone offline. Global and Market reach active travelers on the same local profile across areas.

Run **[Play Party.cmd](Play%20Party.cmd)** on Windows for a two-window Gion preview with separate saves. Stand next to the other player, right-click their character and left-click **Party** beside the pigeon. Walk in the leader’s window to see the follower move. Use **Leave party** to walk independently or **Disband** as leader. You can also run separate travelers on the same local profile. Trade and PvP send invitations to the selected nearby player.

| [Choosing a capsule](docs/funtasy/field/items.webp) | [Fight result](docs/funtasy/field/fight-result.webp) |
| --- | --- |
| ![The battle inventory lists carried capsules and level limits](docs/funtasy/field/items.webp) | ![Experience per participant, coins, loot and growth](docs/funtasy/field/fight-result.webp) |

## Try the new controls

Every level after the first gives **three random attribute rolls** and **three points to assign**. An attribute can win more than once. Chat shows each roll’s result and the HP and MP gained from CON and INT. Click the flashing **Level Up** button or the graph in **Attributes** in the field. You can put all three points in one stat or save them for later.

Drag a learned skill onto a slot, use **1–8** to trigger it and right-click a slot to clear it. The traveler portrait and paw above the bar switch between your traveler and pet.

Create two characters on one local profile to try pigeon mail. Right-click the party, trade or PvP icon to decline that kind of invitation. Online services are still in development.

[Project notes, controls, save compatibility and tests](project.md)

[Search the offline Fairyland Global reference](docs/fl1/README.md) or [browse maps, quests, NPCs and other topics](docs/fl1/catalog.md).

| Character creation | Town Center |
| --- | --- |
| ![Turn and dye the live character model](docs/funtasy/training/creator.webp) | ![Speak with Jeff](docs/funtasy/town.webp) |
| **Newbie Dungeon** | **Pet battle** |
| ![Recover the gear chests](docs/funtasy/dungeon.webp) | ![Choose the last enemy as the target](docs/funtasy/battle.webp) |
| **Attribute points** | **Cards and dolls** |
| ![Open the graph in Attributes to allocate points](docs/funtasy/attributes.png) | ![Browse the doll cabinet](docs/funtasy/doll-shelf.png) |
