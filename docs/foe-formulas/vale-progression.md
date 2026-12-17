# Character growth, battle rewards and school XP

## Changing the rates

Edit the existing `[progression]` section of [project.godot](../../project.godot) and restart the game. The settings apply to future rewards across all slots. They leave existing balances and level thresholds unchanged.

```ini
[progression]
character_xp_multiplier=5.0
skill_xp_multiplier=5.0
battle_coin_multiplier=5.0
quest_xp_multiplier=1.0
pet_xp_multiplier=5.0
```

Vale sets the four battle rewards to 5×. The original FOE settings at lines 94578–94587 of the full dump used 7×. Quest and work XP remain independent.

- Use `1.0` for the base award, `0.5` for half or `0.0` to disable a reward. Negative, nonnumeric, nonfinite or above-one-million rates fall back to the corresponding default.
- Character XP affects battles only. Quest XP, school XP, pet XP and battle coins are independent. Setting pet XP to zero still allows Bond gains. Setting character XP to zero also disables the flat victory bonus.
- [Rates and thresholds](../../scripts/foe_progression.gd) use the [200 recorded costs](progression-xp.csv) and [damage XP table](damage-xp.csv). Rates apply once at payout. The game truncates fractional gains. Character XP carries through successive levels up to 200. [Pet XP](vale-pets.md) has a separate spill rule from level 50.

## Encounters and item drops

These are Vale balance settings in [project.godot](../../project.godot). They apply independently of XP and coin multipliers.

| Section | Key | Default | Effect |
| --- | --- | ---: | --- |
| encounters | outdoor_percent | 10 | Count one tenth of each step in wild grass |
| encounters | dungeon_percent | 100 | Count the full distance in dungeon passages |
| loot | material_chance | 0.20 | 20% chance for one ordinary material |
| loot | regional_chance | 0.05 | 5% chance for one extra Gion ingredient |
| loot | equipment_multiplier | 0.25 | Multiply the defeated species’ accessory chance by 0.25 |
| loot | herb_chance | 0.05 | 5% base chance for an extra herb when another item drops and the traveler has at least 8 LUK or the collector knows Looting |

**Settings** changes the two encounter percentages for the current traveler. Each ranges from 0 to 200. Reset clears that override, so the traveler uses the project value again. Existing saves with no override use the same defaults. The party leader controls walking encounters. The original outdoor distances are 135–215 world units on entry and 164–258 after a battle. At 10% these become 1,350–2,150 and 1,640–2,580. The dungeon base distance is 680–980. Charms and active cart equipment modify the distance counted. Setting either percentage to zero pauses that counter and keeps tracked hunts available.

[Item rolls](../../scripts/loot.gd) happen once per cleared pack in each eligible category. Only defeated enemies count. Each ordinary material or accessory roll selects one eligible defeat uniformly. The equipment setting gives an effective chance of 0.25–3.75% depending on species. Looting can increase the herb chance. Set an optional category to zero to disable it.

Matching enemies first supply outstanding delivery items, up to one per defeat and capped at the amount missing. That replaces the ordinary material roll for the pack. Sparks also supplies the two Coal needed for Lantern. Explicit quest rewards are unchanged. The [loot test](../../tests/loot_rates.gd) checks the default distribution, disabled rates, quest shortages and packs of different sizes.

## Character growth

[Starting attributes and growth](../../scripts/foe_growth.gd) use the six FOE race and sex combinations. Creation bonuses count toward the initial `50 + 5 × CON` HP and `25 + 5 × INT` MP.

Each level grants three free points and three independent rolls weighted by the original 40 starting points. An attribute can win more than once. After those rolls, use the old level and current attributes including worn gear and active stat buffs. Roll permanent HP between 50% and 100% of `CON + 1.5 × old level`, and permanent MP between 40% and 100% of `INT + 1.5 × old level`. Truncate each endpoint and include both endpoints. Later equipment changes and stat spending affect future rolls.

System chat shows each level separately, even when a single battle or quest grants several levels. A line such as `Level 2  ·  STR +1, INT +2  ·  +6 HP, +4 MP` combines repeated rolls on the same attribute. HP and MP show the permanent increases to your maximums. The free refill is excluded. Fight Result also shows the total increases for the battle.

Vale retains automatic advancement and its class and quest requirements. FOE's manual guild promotions, fees and reborn rules remain outside these three phases. See [FOE progression](progression.md) for the source behavior.

## Equipment and timed effects

Open **Gion Store #9 → Tonics and dolls** and use purchases from Inventory. The timer beside the minimap shows the first effect to expire. Click it to see the individual countdowns in Attributes. Hover over the vitals there to see the contributions from permanent growth, equipment and active effects. Timers keep running during fights and while offline.

The [FOE equipment catalog](../../scripts/foe_equipment.gd) covers 808 recipes. Of these, 124 have pool bonuses, with 56 HP and 80 MP possibilities. Twelve recipes can roll both. The same catalog supplies normal weapon damage, hit, armor and defense ranges, plus the available skill, elemental and reward modifiers. Each new craft draws distinct bonus types from its FOE list, reserving a priority slot where applicable. It rolls the HP and MP values within the inclusive SQL ranges. Vale retains its existing ordinary gear stats. Each copy keeps its own result, including a roll without either bonus. For example, an Amethyst Necklace has one slot with eight possible types. Its chance of rolling +20 to +40 max HP is one in eight.

Pieces without recorded rolls use the matching minimum ratings and supported pool bonuses. Previously rolled pieces keep the bonuses stored on that copy. The carpenter at **Gion #14** also offers fixed versions with the same minimums.

| Shop item | Required level | Wearer | Maximum bonus |
|---|---:|---|---|
| Notebook | 1 | Diviner | +10 MP |
| Amethyst Necklace | 5 | All | +20 HP |
| Coral Necklace | 10 | All | +10 MP |

[Timed consumables](../../scripts/foe_buffs.gd) use the following rules. The inventory shows each modifier and duration before use. A rejected use leaves the item and current timer intact.

| Item | Modifier | Duration |
|---|---|---:|
| Life Doll / Magic Doll | +10% max HP / MP | 60 min |
| Advanced or Lonely Life Doll / Magic Doll | +25% max HP / MP | 60 min |
| Bumper Doll / Lonely Bumper Doll | Halve physical damage before defense | 60 min |
| Strength Booster / Accelerator | +10 STR / DEX | 10 min |
| Enhanced Strength Boost / Enhanced Accelerator | +60 STR / DEX | 15 min |
| Millennium Elixir | +70 CON | 15 min |
| Enchantress Ration | +70 INT | 15 min |
| John's Stamina Drink | +70 LUK | 15 min |
| Potion of Hero | +75 STR and DEX | 15 min |
| Factor of Ocean | +75 INT and STR | 15 min |
| Witch Essence | +90 DEX and LUK | 15 min |
| Spicy Hot Pot | +75 INT and LUK | 15 min |
| Witch Herb Drink | +90 INT and LUK | 15 min |

Equipped bonuses add to the permanent maximum first. Each doll multiplier then truncates separately. FOE permits a regular doll after an advanced or lonely one for the same pool. Activating the regular one first blocks the stronger version. The calculation always applies 1.10 before 1.25. For example, 110 permanent HP with a +20 necklace gives 130. Both effects together give `floor(floor(130 × 1.10) × 1.25) = 178` max HP.

Raising a maximum leaves current HP or MP unchanged until recovery. Removing gear or losing a buff clamps the current amount to the new maximum. A level-up uses current CON and INT, so the higher roll earned during a stat buff is permanent. Flat equipment and doll bonuses disappear when removed or expired.

Vale sells regular and advanced dolls at FOE template prices in stacks of ten uses. Its single-use Lonely dolls cost 800 coins each, the per-use cost of the corresponding advanced doll. This substitutes for the FOE token draw. Worn gear in Vale has no durability meter and counts as usable. The FOE sources are `Equipment/EquipmentBonuses.cs` lines 92–211, `UserInfo.cs` lines 4022–4318 and 6320–6395, `Core/Settings.cs` lines 145–163 and the individual handlers under `Scripts/Items`.

## Winning a battle

[Battle rewards](../../scripts/foe_rewards.gd) use enemy level, species CON ratio, the bonus above level 90, level difference and equipped pets. The character award caps are 15,000,000 per enemy and 1,500,000 per battle. Add five once before the battle cap. Coins use a separate roll, the local party share and the best eligible collector. Local party members count as sharing one client. Gear can increase combat XP and coin awards. The configurable encounter and item rates remain independent.

At the default rates a level 1 traveler with one equipped pet defeating a level 1 Wood Rat receives `floor(51 × 5 × 0.9) + 5 = 234` XP. A fresh traveler spends 80 XP to reach level 2 and keeps 154 of 400 XP.

Fortuna adds a single bonus to the final coin share for a pack. The collector earns 5% plus one percentage point per effective Collecting rank, capped at 50%. Each ally earns a third of that percentage on their own share. Round the bonus down to whole coins. For example, at rank 25 a 200-coin share earns 60 extra coins for the collector or 20 for an ally.

Fleeing enemies give half character and pet XP and full coins. Captured enemies give no individual XP or coins. Each eligible recipient still gets the five-point victory award when its XP rate is enabled. [See pet progression](vale-pets.md) for the final-slot check, pet level penalty, training and support. Escape and defeat pay no battle rewards.

## Training a school

The [25 schools](../../scripts/foe_mastery.gd) start at rank 1 on new travelers. The class book shows each ability's required school rank or traveler level and the relevant school's current rank and XP. Training one school affects the abilities sharing it. Leveling the traveler alone leaves school ranks unchanged.

Eligible combat actions accumulate training through the fight. A win or successful clear by sealing pays it once. Field casts and Test All Skills give no school XP. For example, an 8 MP Timber Strike contributes 3 Element Control XP before the multiplier, even if it misses. At 5× this grants 15 XP. From rank 1 the first two thresholds cost 5 and 6, leaving rank 3 with 4 of 7 XP. Vale's Mage variants of Tunneling and Combustion train Element Control. FOE registers those spells only for Divine Guardianship.

## Loading earlier saves

Version 14 includes companion progression and learned actions. [Save version 13](../../scripts/profile.gd) stores absolute effect deadlines and the HP/MP rolls on individual copies of crafted equipment. Version 12 and earlier saves load without active buffs. The game restores permanent maxima before adding worn and active modifiers. Changing equipment, reloading or leveling cannot add the same flat bonus twice.

Version 12 introduced permanent HP and MP, attribute rolls, the original starting-stat rules, starting school rank and earned school progress. Travelers from before version 12 keep their level, original attributes, builds, companions and inventory. Each school starts at their former effective rank, capped at 200. Travelers above level 200 keep their level and stop accumulating character XP.

Pre-12 saves lack historical HP and MP rolls. Migration uses a repeatable reconstruction with earned INT and CON spread across completed levels and no assumed historical equipment. Each maximum is at least its previous value. Current HP, MP and progress through the level retain their previous proportions within integer rounding. Saves predating stored attribute rolls use the old deterministic growth calculation. Saving records the result so future loads reuse it.

Run the Godot headless tests for [growth](../../tests/foe_growth.gd), [rewards](../../tests/foe_rewards.gd), [mastery](../../tests/foe_mastery.gd) and [progression and migration](../../tests/foe_progression.gd) to check these rules.
