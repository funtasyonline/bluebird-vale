# Individual companions in Funtasy Online · Version 9 archive

> For the current game, use [companion rules and training](foe-formulas/vale-pets.md). This archive records the original individual pet rollout and its historical tests.

Phase 1 keeps the existing species, capture rules, artwork and battle roles. Each hatch or successful seal grants a distinct companion. The player can follow, name, feed, compare and train each one.

## Baseline and references

Through save version 8, the species string identified the follower, every support assignment, the shortcut and the progression record. A repeat seal spent a stone and counted for quests but reused the existing record. All members of a species had the same attributes at a given level. Only wins raised Bond. See the [original panels](pet-phase1/before/).

The [local Fairyland collection](fl1/README.md) is historical context. In the snapshot, `Html_Pages/introtopets.php` blocks 1 to 4, 7 and 16 to 28 describe hatching, intimacy through walking and victory, feeding with owner MP and role gates. `Guides/beastmasterguide.php` blocks 18 to 24 and 33 to 34 link growth to roles, Animal Training to battle and Beast Lore to capture. Funtasy keeps the five thresholds and the Beastmaster and Beastlord restriction. It has no passive MP drain, neglect penalties or companion loss.

The [FOE report](foe-formulas/pets.md), [probabilities](foe-formulas/pets-growth.csv), [templates](foe-formulas/pets-species.csv) and [XP tables](foe-formulas/progression.md) describe a separate game. Its 35 profiles combine species and element. The columns use STR, INT, DEX, CON, CHA, LUK order. Its Wood Rat favors INT, also shown in the snapshot's Wood finder block 5. Funtasy keeps its own Wood Rat's DEX and LUK and Water Spider's INT and DEX. The existing Slug and Bull durability and Sheep's magical support fit their historical counterparts. Element still controls matchups and gear colors.

## Using the Pet List

Press **P**. Choose **Stats** to inspect another companion while your current follower stays with you. Click a Gion portrait to turn the model, drag it, or preview Walk and Strike. Dew Slime, Cinder Fox and Clover Hare retain their original smaller portraits.

- **Care** shows the owner, acquisition, feeding status and walk progress. Enter a unique nickname of up to 12 characters and choose **Rename**. Clear the field to restore the default. **Favorite** adds a gold star. It has no effect on progression.
- **Compare** keeps the selected pet on the left. Use **Previous** and **Next** to change the right side. Current values include all earned points. Growth columns show the individual's point allocation over a complete six-level cycle. The bottom row previews base function bonuses at the current level. Hover for eligibility.
- **Functions** shows available, locked, active or paused assignments. Choose **Rest** to clear a slot or **Call** to make a pet your Combat companion. A new holder displaces the old holder to Rest. Removing the corresponding gear pauses Arms or Armor without removing the assignment.
- **Collection** shows one discovery per species. Three Wood Rats occupy three rows in the Pet List and one card in Collection. Dolls remain a separate record.

## Individual ownership

[Profile](../scripts/profile.gd) owns the following data. The caller always uses the pet's own traveler, including for local party members.

| Data | Meaning |
| --- | --- |
| `pet_key` | A persistent namespace for this traveler. New profiles draw 16 bytes independently of combat. |
| `roster` | Ordered array of individual IDs. An ID is `pet_` plus 24 hex digits of SHA-256 over the namespace, acquisition index and species, separated by slashes. Acquisition skips any occupied key. |
| `pet_progress[id]` | Species, nickname, favorite, original owner name, origin, location, level, XP, six attributes, seed, Bond, recent change, partial walking distance and meal status. |
| `pet` and `pet_roles` | Combat ID or empty, plus support role to individual ID. An ID absent from both rests. |
| `bindings[1]` | Pet actions or calls to individual IDs. Changing a nickname leaves bindings intact. |
| `egg_roll`, `hatched_species`, `dolls` | Species facts independent of assignment. Wild opponents also use species. |

[PetStats](../scripts/pet_stats.gd) holds species names, descriptions, elements, base attributes, growth tendencies and moves. The species key selects the existing [model and animation rig](../scripts/gion_pet.gd) and attack effects. The game derives sheets and gear bonuses from the record. A level change updates the stored six attributes. A panel or assignment change never draws new points.

[Combat](../scripts/combat.gd) snapshots the starting sheets and owns current HP and MP by individual ID. Switching preserves both pools. A new capture gets its own full pools. Outside combat, companions return to full strength. The save retains the pre-battle checkpoint until results, so it needs no second copy of transient pools or derived maxima.

## Version 9 migration and recovery

The reader validates the old roster, progression and references. For pre-9 profiles it derives the namespace from the first 32 hex digits of SHA-256 over the normalized local profile, slot and traveler name. It converts in order and remaps the follower, roles and pet shortcuts. Version 4 and later can deliberately have no follower. Earlier versions with no usable active reference select the first available companion. A missing historical shortcut target clears that slot. Conflicting, unknown or duplicate current assignments and invalid records fail the load and leave the old file and prior in-memory data intact.

Known hatchlings retain their origin. Old records lack acquisition maps, so their location reads **Unknown**. For pre-4 records without training, the known starter receives 10 Bond and others receive zero. Later records retain level, XP, Bond, optional valid nickname and attributes. The original format stored three progression values and derived attributes. For `g = level − 1`, the reader restores the species base plus `2g` primary, `g` secondary and `floor(g/2)` for each remaining attribute. Odd numbers of gains therefore retain the original two-point shortfall. New gains begin at the next level. No prior level is simulated again.

The next ordinary save persists the converted records. The original unversioned prototype keeps its existing immediate conversion to protect the saved egg roll. The writer checks the encoded temporary file before renaming it into place. If this fails during care, the profile restores the previous inventory, stack layout, pet record and relationship. The battle reward screen retains its retry action without replaying the result. Test all skills can copy a regular slot, then saves to the separate test path.

## Growth, XP and balance

All new members of a species start with the same balanced 42 points. Their potential is visible at level 1. Each level costs `24 × current level` XP. The loop consumes as many full levels as the award covers and carries the remainder. At 99 it discards excess XP and displays Max level. FOE instead uses 80 for the first threshold, a level 200 ceiling and conditional loss of overflow starting at 50.

A cleared encounter awards the existing combat XP once to each participating ID. It includes active supports and Combat companions that took part before or after a switch. A valid order counts even when the traveler finishes the final opponent. Timeouts, escape, defeat, inactive supports, unused captures and guests earn no personal share. Guests use their own sheets in battle. An earned quest bonus can still reach a new capture without giving it XP.

FOE draws seven times with replacement. For example, its Fire profile with STR growth gives STR a 45% chance per draw, averaging 3.15 points per level. Seven rolls per level would grant 686 points by level 99. Funtasy's previous formula grants 490 at that level. Phase 1 keeps 490 to avoid inflating attack, pools and support. Every new level grants exactly five points.

1. The first eight hex digits of SHA-256 of the ID give the stored growth seed. A private Godot random generator chooses a uniform bias of −1, 0 or +1.
2. A block of six levels allocates 12 plus the bias to the primary attribute and 6 minus the bias to the secondary. The other four receive 3 apiece, with one point transferred between two different, uniformly chosen minor attributes.
3. Each level guarantees one primary point. Draw the other four from the remaining block without replacement. At any draw the probability of an attribute is its remaining count divided by the total remaining. No individual stat gains more than five points in a level.
4. A second private generator uses the hash of the seed and block start level. It repeats the earlier draws for an incomplete block and applies only this level's four draws. The aligned blocks start at levels 1, 7, 13 and so on. Every completed block grants 11 to 13 primary points, 5 to 7 secondary and 2 to 4 per minor attribute. The engine's global, combat and loot streams stay independent.

### Simulation

[The simulation](../tests/pet_growth.gd) trained 256 fixed IDs per species. All ten retained their primary and secondary ranking by average gain at every sampled level above 1. At 99, giving all XP at once produced the same attributes as leveling one step at a time. Two runs produced identical [CSV results](pet-phase1/growth.csv), including mean, minimum, maximum and population standard deviation for six attributes, HP and MP. The extrema below describe the sample.

| Wood Rat level | Mean DEX | Minimum | Maximum | Standard deviation |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 10.000 | 10 | 10 | 0.000 |
| 10 | 28.145 | 24 | 32 | 1.648 |
| 25 | 58.266 | 54 | 62 | 3.101 |
| 50 | 108.543 | 99 | 119 | 6.334 |
| 75 | 158.922 | 144 | 172 | 9.454 |
| 99 | 207.176 | 188 | 225 | 12.756 |

| Gion species | Primary and secondary | Mean primary at 99 | Observed range |
| --- | --- | ---: | ---: |
| Wood Rat | DEX, LUK | 207.176 | 188 to 225 |
| Metal Slug | CON, STR | 206.082 | 189 to 226 |
| Water Spider | INT, DEX | 206.758 | 188 to 224 |
| Fire Beetle | STR, INT | 205.453 | 187 to 224 |
| Earth Slime | CON, INT | 205.160 | 188 to 225 |
| Light Bull | STR, CON | 206.543 | 188 to 225 |
| Dark Sheep | CHA, INT | 203.758 | 187 to 224 |

### Attributes in combat

Let `g = level − 1` and `support = floor(traveler CHA / 8) + floor((Bond + 2 × pet CHA) / 30)`. The sheet shows base values before situational effects.

| Stat | Pet action or pool | Support function |
| --- | --- | --- |
| STR | Attack = 2 + floor(0.4 × STR) + support. Physical skills use Attack. | Arms adds 1 + floor(STR / 4) to ordinary damage and scales the physical rating by 0.0028 per STR. |
| DEX | Skill = Attack + 2 + floor(DEX / 3). Guard intercepts up to 1 + floor(DEX / 5). | Arms raises hit rating by 0.002 per DEX and affects trained weapon accuracy. |
| INT | Spell = 5 + floor(0.6 × INT) + support. MP = 9 + 3 × floor((g + INT − base INT) / 3). | Magic adds 1 + floor(INT / 3) to basic spell damage. INT also affects class spell multipliers, the Arms weapon technique bonus and Soul. |
| CHA | Raises the damage bonus from Bond. | Soul reduces spell damage by 1 + floor((INT + CHA) / 10) for the first three rounds. |
| LUK | Critical chance = min(25, LUK) percent. Critical pet attacks, skills and spells deal 1.5 times damage, rounded. | Armor increases the traveler's evasion by 0.002 per LUK. |
| CON | HP = 12 + 2 × CON + 2g. | Armor adds 1 + floor(CON / 7) physical protection and scales defense by 0.005 per CON. |

For physical attacks that check accuracy, pet hit rating starts at `4 × (DEX + LUK)`. Guard leaves at least one pet HP. A pet evasion effect enables a check on redirected damage using DEX plus LUK. There is no separate persistent pet defense or magic defense rating. The [incoming attack code](../scripts/enemy_combat.gd) uses traveler defenses, Armor and Soul. Matching defensive elements multiply the relevant flat protection by 1.5. Favorable pet spells and the basic Magic bonus gain 25%. Arms uses the existing [physical element table](../scripts/foe_formulas.gd). See [physical techniques](../scripts/foe_physical.gd) for weapon multipliers and caps.

## Bond and food

Hatching starts at 10 Bond and sealing at zero. The maximum is 100. The relationship titles at 0, 10, 30, 50, 60, 80 and 100 are New friend, Friendly, Trusting, Devoted, Loyal, Kindred and Inseparable. Combat requires 0, Arms 30, Armor 50, Magic 60 and Soul 80. Arms also needs a weapon and Armor needs chest gear. The list shows the latest gain and next threshold. A heart accompanies feeding the follower or reaching a walking milestone.

| Activity | Credit and limit |
| --- | --- |
| Win | +3 for each eligible participant, once per encounter. Winning restores appetite. |
| Train | +1 for a successful Whip, Strengthen, Companion, Spur or Primal on the player's own participating pet. Once per individual per victory, regardless of casts. |
| Travel | +1 per 6,000 world units walked with that follower. Partial distance persists per pet. Only actual path movement counts, before encounter modifiers. Teleports, idle time, changing roles and reopening windows give nothing. A completed walk restores appetite. |
| Better Together | +2 to each participant when the objective first becomes ready. |
| A Second Companion | +2 to the first pet sealed in the qualifying victory. Hand-in and later victories cannot repeat either objective bonus. |
| Feed | One packed meal gives +2. One item with a positive food effect, including cooked dishes, gives +3. The preview shows the actual gain remaining to 100. |

Use **Care** to review the item, count and effect before pressing **Feed**. In Inventory, **Feed pet** opens the selected stack and lets you choose a recipient. A pet can eat once before its next qualifying win or long walk. A full pet, maximum Bond, unsuitable item or empty stock blocks consumption. Ivo refills packed meals. There is no offline cost or loss of progress.

## Acceptance and verification

Godot 4.8 stable `6b1d9928d` on Windows passed [54 headless suites and three graphical runs](pet-phase1/verification.txt). The graphical runs used GL Compatibility on a GeForce RTX 5060. The tests used disposable travelers in isolated directories. The [decision log](pet-phase1/decisions.tsv) records the changes and the checks for each milestone.

| Milestone | Acceptance check | Evidence |
| --- | --- | --- |
| A · Baseline | The original book, stats, functions, inspection and battle rewards are available for comparison. The local lookup began with `python docs/fl1/search.py --topics`. | [Original screens](pet-phase1/before/) |
| B · Ownership | Repeating a capture creates an independent record. Switching, party play, roles, gear, shortcuts, collection and quests resolve the right pet. Importing the same old slot twice yields the same IDs and prior progress. | [Individuals](../tests/pet_individuals.gd), [saves](../tests/profile_cases.gd), [formation](../tests/formation.gd), [gear](../tests/pet_gear.gd) |
| C · Growth | All 2,560 pets stayed within the point limits through level 99. Batch XP, earned attributes and calculated HP and MP agreed. The regenerated 480 data rows matched the saved CSV byte for byte. | [Simulation](../tests/pet_growth.gd), [results](pet-phase1/growth.csv) |
| D · Bond | Participation, walking, training and first quest completions earned the intended credit. Invalid meals and failed saves preserved stock and progression. All five role gates held. | [Care](../tests/pet_care.gd), [training](../tests/pet_training.gd), [roles](../tests/pet_rules.gd) |
| E · Interface | All 87 graphical checks passed across four resolutions and Compact, Balanced and Large settings. Mouse and Enter changed the comparison and Escape preserved selection. Switching recipients kept the selected food. Renaming updated the bound call. | [Display and controls](../tests/pet_display.gd) |
| F · Gameplay | The regular journey passed 116 graphical checks. A separate Test all skills run passed 49 checks. The two modes retained separate saves. | [Regular journey](../tests/pet_journey.gd), [Test all skills](../tests/skill_testing.gd) |

### What happened in the regular journey

Briar finished the introduction as a Journeyman, hatched a Wood Rat, named the hatchling Maple and tried the rotation and animation controls. Six wins brought Maple to level 3 and 28 Bond. A packed meal raised Bond to 30. Briar assigned Arms with a weapon equipped, removed it with Rest and called Maple back. Walking for errands earned more Bond and completing the errands qualified Briar for Beastmaster.

Briar used Feint and two stones to seal two more Wood Rats. Oak fought in the second capture and advanced to level 2. Willow started at level 1 with zero Bond. Collection still counted one species. Comparing the three pets left Oak active. Reloading restored all three records, their order and the follower. The check allows a difference below 0.000001 world units for fractional travel and requires equality for every other record field.

This scripted playthrough fixes the starter species, identity seed, single-enemy encounters and battle rolls for repeatability. It accelerates playback and starts the six training encounters directly. It uses the game's own leveling, healing, feeding, promotion and capture rules. The display test uses a separate prepared roster to exercise layout and controls.

### Screenshot comparison

| Feature | Before | After |
| --- | --- | --- |
| Roster | [Book](pet-phase1/before/companions-book.png) | [Maple, Oak and Willow](pet-phase1/after/journey/pet-list.png) |
| Attributes | [Original stats](pet-phase1/before/pet-stats.png) | [Growth](pet-phase1/after/journey/pet-growth.png) and [comparison](pet-phase1/after/journey/pet-compare.png) |
| Appearance | [Portrait](pet-phase1/before/gion-closeup.png) | [Maple walking](pet-phase1/after/journey/pet-inspect.png) |
| Relationships | [Original functions](pet-phase1/before/pet-functions.png) | [Meal preview](pet-phase1/after/journey/pet-care.png), [30 Bond](pet-phase1/after/journey/pet-fed.png) and [Arms](pet-phase1/after/journey/pet-functions.png) |
| Results | [Original rewards](pet-phase1/before/pet-rewards.png) | [Maple levels up](pet-phase1/after/journey/pet-rewards.png) and [Oak helps seal Willow](pet-phase1/after/journey/pet-seal.png) |

Balanced setting captures show [Care at 800 × 600](pet-phase1/after/care-800.png), [Compare at 1280 × 720](pet-phase1/after/compare-1280.png), [Functions at 1600 × 900](pet-phase1/after/functions-1600.png) and [Stats at 1920 × 1080](pet-phase1/after/stats-1920.png).

### Changed files and limits

- [Profile](../scripts/profile.gd) and [PetStats](../scripts/pet_stats.gd) manage ownership, save conversion, care, derived attributes and progression. Entry, world, actors and companions resolve the species for each displayed individual.
- [Combat](../scripts/combat.gd), the battle stage, menu, arena, formula helpers, [rewards](../scripts/battle_rewards.gd) and [quests](../scripts/quests.gd) track the individual who acted, earned a bonus or joined the roster.
- [Panels](../scripts/panels.gd), [Care](../scripts/pet_care.gd), [Compare](../scripts/pet_compare.gd), the field HUD, input and hotbar handle selection, naming, feeding, inspection, role changes and feedback.
- The six new suites above accompany updates to existing fixtures and assertions. The [skill icon test](../tests/skill_icons.gd) failed on baseline `493a432` because the shared wand uses a cached image texture. It now checks the actual shared wand texture. All 51 icon checks passed. The artwork is unchanged.
- Older saves cannot identify an acquisition map or recover previously merged captures. Each existing record becomes one companion. Migration tests use representative saves from the supported formats. The balance figures describe the fixed sample, and graphical coverage is limited to the settings and hardware listed above.

### Repeating the checks

Run these PowerShell commands at the project root with the Godot 4.8 console executable on the path as `godot`. The CSV and screenshots go to a new temporary directory.

```powershell
$out = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
godot --headless --script res://tests/pet_growth.gd -- "--csv=$out/growth.csv"
Get-FileHash "$out/growth.csv", "docs/pet-phase1/growth.csv"
foreach ($suite in 'pet_journey', 'pet_display', 'skill_testing') {
    $shots = New-Item -ItemType Directory -Path (Join-Path $out $suite)
    godot --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script "res://tests/$suite.gd" -- "--shots=$shots"
}
```

For a headless run, use each name preceding `PASS` in the [verification summary](pet-phase1/verification.txt) with `godot --headless --fixed-fps 60 --script res://tests/NAME.gd`. Use 30 fps for `journey`.
