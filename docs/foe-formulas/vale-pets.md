# Companion rules in Vale

Save version 14 gives each companion its own growth rolls, current HP, learned actions, accessory, fractional Bond and Soul timer. The [FOE source report](pets.md) gives the underlying server calculations and exceptions. This page covers the ten species available in Vale.

## Playing with a companion

1. Hatch the Beast Egg. Its single roll chooses Earth Slime, Wood Rat, Water Spider, Fire Beetle or Metal Slug. Light Bull and Dark Sheep are available through capture. A saved egg keeps its roll.
2. Open **P → + → Skills** for the selected pet. Visit the [teacher](#pet-teachers) to learn or upgrade. Right-click a learned field ability to use it. Kai, the pet guide in Bluebird Village, sells carpets and carts. Drag one from **Inventory** into **Accessories** to equip it. Drag it back to an empty inventory slot to remove it, or onto another pet accessory to swap.
3. In battle, choose a traveler command and then an action for the Combat pet. Both actors share one MP balance. Pet skills and spells use the MP left after the traveler’s order. A rejected plan spends nothing. A pet cannot spend MP after a finishing blow, a successful escape or an expired turn.
4. Use **Defend** to halve physical damage to the actor who chose it. Enemies can attack pets directly. At defeat the pet returns to Rest with 1 HP. You can call it again after battle. **Stats → Heal** spends up to one traveler MP per five missing HP. Resting at a healer restores the roster.

The [action catalog](../../scripts/foe_pet_actions.gd) maps 42 active battle abilities, five field actions and the Sacrifice passive. Transfer HP works in both contexts. Teaching uses the species permissions and slots in the [template table](pets-species.csv) and the [trainer requirements](pets-teaching.csv). The skill testing mode previews species-eligible battle moves for free. Ordinary play requires training.

## Pet teachers

Talk to the teacher, choose **Teach pet a skill**, select a pet and confirm the lesson. You can choose any companion on the roster. Use **Next page** if you have more than five pets. The teacher checks the selected pet’s species and level. A high-level traveler with a level 4 Light Bull still needs to raise that pet one level before Ravel will teach it Boost.

| Where to go | Who teaches there | Examples |
| --- | --- | --- |
| Gion, Ravel’s House (building 13) | Ravel | Boost at pet level 5, Super Boost at 15 and Berserk at 30 |
| Bluebird, Modrey’s House (southwest cottage) | Modrey | Combo at pet level 1 for eligible species such as Wood Rat |
| Ravel’s House → **Visiting teachers** | 23 teachers from regions outside the playable map | Wilf teaches Timber Strike to a level 10 Wood Rat. Ninja Little Peach teaches La La Dance to a level 75 Cinder Fox. |

The visitor list initially shows teachers for the species in your roster. Use **Show all visitors** to browse the rest. Each visitor teaches only their own abilities. The [teacher list](../../scripts/foe_pet_trainers.gd) records their original locations.

Learning is free. The MP shown is for using the ability. The first rank occupies one slot. Each upgrade requires the previous rank and replaces it, even if the pet has no free slots. To free a slot, return to the same teacher and choose **Erase a pet skill**. Confirming removes the entire skill line for that pet. Relearning starts at the first rank.

## Acquisition and growth

Normal captures require one living, eligible non-boss opponent within capsule range. **F9** previews Capsule 1. A failed attempt uses a turn and keeps the capsule. Below half HP, reducing the enemy’s HP improves the chance. Equal CHA at half HP gives an ordinary traveler 0.25% and a Beastmaster with the minimum Beast Lore factor 30%. Ensnare gives Beastmasters and Beastlords the specialist formula. Entrap divides target CHA by ten. Ordinary travelers have at most 0.5% odds at or above half HP and less than 1% at 1 HP, even with high CHA or an ally’s Entrap. Tame applies three turns of paralysis, giving you time to try again.

| Rule | Vale implementation |
| --- | --- |
| Hatch | Level 1, six attributes at 2, 55 HP and 30 Bond |
| Capture | Keep the enemy level. Each attribute is `int(2 + species ratio × level)`. Initial HP is `int(1.25 × CON × level / 2.75 + CON / 1.5 + 2 × level + 46)`. Start at 30 Bond. |
| Growth | Seven rolls from the [element and growth distribution](pets-growth.csv) per level. The HP increase is a random integer from 50% to 100% of `(new CON + 1.5 × old level)`, truncating both endpoints. The pet refills HP. |
| Thresholds | Use the character level table through 200. Apply all complete levels first. When a level gain ends at 50 or above, discard the remaining partial award. |
| XP | Only the final equipped pets earn battle XP. Use each pet’s level penalty, the enemy CON ratio, equipment bonuses and a 10% reduction per equipped pet. Fleeing enemies give half. Captured enemies give no individual XP. A pet over three levels above the owner gets the victory bonus alone. |
| Rates | [Project settings](vale-progression.md) default to 5× pet XP. Zero disables the whole pet award, including the five-point victory bonus. Fractional Bond still advances. |

[Growth helpers](../../scripts/foe_pet_growth.gd) use a per-pet seed. Splitting the same XP across awards produces the same rolls for a given level. Older records lack the original random rolls. Migration preserves identity and progress where possible and reconstructs missing growth from the saved seed. Existing shortcuts are checked against the new skill requirements.

## Combat and support

Pet physical damage starts at `5 + 4 × STR + floor(STR / 50) × level`. The ordinary hit calculation uses a 1.6 coefficient, bounded to 5–95%. Damage applies element, position, the above-level-50 multiplier, combat effects and randomized defense in sequence. Pet spells use their own INT, hit and effect curves. The [battle rules](../../scripts/combat.gd) preserve HP across encounters and record HP at each impact for playback.

| Role | Bond | Benefit |
| --- | ---: | --- |
| Combat | 0 | Independent orders and incoming hits. The pet stays off the field map. |
| Arms | 30 | Weapon element, 0.28% of base damage per pet STR, 0.2% of base hit per pet DEX and a technique bonus from INT. |
| Armor | 50 | Armor element, 0.5% of base defense per CON and 0.2% of base dodge per LUK. |
| Magic | 60 | Pet INT scales spells, with a further benefit when elements match. |
| Soul | 80 | Resistance increases by 0.05 percentage points per INT for matching spells or 0.02 for other spells. MP recovery increases by `5 + 0.2 × INT`. |

Assigning a role costs the pet’s level in MP. The initial hatch and Rest are free. Soul lasts 3,600 field seconds and builds three seconds of cooldown for every five active seconds. Each field hour takes 60 seconds of field play. It applies food, CON, INT, equipment, Soul and cart recovery, then charges each active pet `floor(level / 8)` MP. Resting pets share a single charge of `min(6, floor(combined resting levels / 24))` MP. One active and five resting level 30 pets cost 3 + 6 = 9 MP each hour. Active pets eat first. If the remaining MP falls short, each resting pet risks losing one Bond with a 20% chance. The pet list shows expected recovery before the maximum MP limit, upkeep and the traveler’s enemy XP share. Normal walking checks Bond every 1,060 world units. Victories use the owner and pet CHA ratio. Owner defeat costs each pet up to five Bond.

## Pet attack tuning

Combo makes two strikes, each worth 85% of a basic hit after its defense roll, with a minimum of 1 on contact. A successful opening hit guarantees the follow-up. Direct pet spells use the higher of INT and `floor((3 × STR + INT) / 4)` for accuracy, resistance checks and damage. Single-target spells cap at 85% accuracy. The original INT still applies to status effects. Teacher requirements and MP costs are unchanged.

## Checks and scope

The [balance simulation](../../tests/enemy_balance.gd) runs 112 seeded Gion encounters per class and level, with a same-level Metal Slug using basic attacks. Characters wear their starter gear and choose an available class attack. These are fresh encounters with full resources. The MP column counts traveler orders. The [action tests](../../tests/foe_pet_actions.gd) exercise the actual costs of learned pet orders separately.

| Level 1 | Wins | Mean rounds | Mean MP spent | Pet withdrawals |
| --- | ---: | ---: | ---: | ---: |
| Soldier | 112/112 | 1.58 | 15.80 | 0 |
| Diviner | 112/112 | 4.05 | 12.16 | 1 |
| Journeyman | 111/112 | 5.84 | 17.30 | 5 |

Vale keeps its traveler-first turn order, encounter settings, pack-level loot, legacy enemy spell selection and apprentice attacks. The Volks, Advanced and Cool Carpets cost 1,200, 4,000 and 9,990 coins. The four starter carts cost 20,000 coins each. All retain their original pet level gates. Field Heal caps at maximum HP. Sacrifice uses the active Combat pet. The field clock supplies upkeep and Soul timers. The current game has no Circulation timer, Pet Patter, Pet Staff or faith-earning quest line.

The [trainer tests](../../tests/foe_pet_trainers.gd) compare all ten playable species with the FOE tables. The [NPC test](../../tests/pet_teaching.gd) covers both houses, a visiting teacher, cancellation, upgrades, erasure and save failure. The source rules are in `Scripts/NPC/PetSkillTeachingNPCs.cs` and `LittleNinjaPeach.cs`. The [local Ironwolves snapshot](../fl1/README.md) also lists pet skills and teachers under `Skill_Pages/petskills.php`.

For source comparisons, see `Pet.cs` lines 448–655 and 780–794, `Pets.cs` lines 64–134 and 1131–1203, `Battles/Battle.cs` lines 2062–2146, 6602–6668, 7922–8023 and 8451–8584, and the handlers under `Scripts/Skills/PetSkills` and `Scripts/Skills/PetSpells` in the local FOE source.
