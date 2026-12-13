# Player progression, reborn and recovery

All source references are relative to `E:\FOE_LATEST`. These are static findings from server code, scripts and local SQL dumps. The running database and active timers were not inspected. In the formulas, `L` is the current level **before** a change, `R` is the number of reborns already completed and `T` is XP remaining. `int` truncates toward zero, `//` is C# integer division, and `roll(a,b)` includes both ends after sorting them (`Utils.cs:426–439`). All worked examples use the source defaults.

## XP needed at every level

[Download the 200-level XP table](progression-xp.csv). Each row gives the character and skill cost **from** that level, the sum of earlier costs **to reach** it, and the lines in `Database/Scripts/foe.sql`. The cumulative columns assume no excess XP lost, deaths or reborns.

| Level | Character XP remaining on entry | Total XP to reach this level | Skill XP remaining on entry |
|---:|---:|---:|---:|
| 1 | 80 | 0 | 5 |
| 10 | 8,720 | 25,680 | 36 |
| 50 | 607,730 | 4,901,626 | 27,716 |
| 71 | 14,911,971 | 80,782,300 | 162,464 |
| 100 | 1,041,899,801 | 6,800,905,483 | 375,761 |
| 101 | 306,030,000 | 7,842,805,284 | 386,094 |
| 130 | 507,000,000 | 19,409,455,284 | 847,918 |
| 200 | 1,200,000,000 | 77,093,305,284 | 5,663,352 |

**The server reads tables.** `Network/NetState.cs:54–76,1184` loads `char_tnl` and `skill_tnl` by level. `NPCs/Player/PlayerSkillInfo.cs:12–27` also loads skill costs. Character and pet level-ups use `CharTNL` (`UserInfo.cs:5938`, `PetLevelUp.cs:102`). Leveled skills use `SkillsTNL` (`Skills/SkillContainer.cs:191–249`). The row at 200 exists even though further ordinary character levels are blocked. The sharp drop at level 101 appears in all three dumps.

**Inferred formulas, verified against every row.** These recurrences reproduce all 400 values exactly in `Database/Scripts/foe.sql:445–644,32085–32284`, `Database/Scripts/foe_ruben-WIPES-DATA.sql` and `Database/Scripts/old scripts/2018-08-01 foe_full_backup.sql`. No original table generator was identified. Use the previous **integer** result at each step.

```text
Character C(L)
    1–40    80 × (L × (L + 1) − 1)
   41–59    C(L−1) + floor(L³ / 2)
   60–100   floor(115 × C(L−1) / 100) + L³
  101–200   30,000 × L²

Skill S(L)
    1       5
    2–100   floor(S(L−1) × (35 − sqrt(L)) / 25)
  101–200   floor(411 × S(L−1) / 400)
```

Use wide intermediates when evaluating the recurrences. To avoid a floating-point boundary at level 100, the middle skill expression also equals `(35 × P − ceil(sqrt(P² × L))) // 25` for `P = S(L−1)`.

## How XP turns into a level

1. `UserInfo.AddExp` subtracts `T` from the grant and levels repeatedly while the grant covers `T`, leveling is unlocked, and the character is below level 50, or below 10 for legacy characters. Each new level loads its own cost. A smaller remainder reduces the new `T`.
2. At or above the automatic threshold, or with `lockLevel`, the grant reduces `T` to a minimum of zero. Excess XP is discarded. The `ROLLOVER_CHAR_EXP` flag appears in a seed warning and does not control this loop. Legacy status comes from the saved `Legacy` variable.
3. With `T <= 0`, Klaya, Noravia or Wurley can advance the character through the class menu. The player command `levelup` opens the same choices. At 60 and above the menu requires an advanced class before further leveling.
4. Ordinary characters have a guild level ceiling of `min(200, 130 + 10 × R)`. Legacy characters have a 200 ceiling. At exactly level 80, legacy characters need class base skill level **55**. The helper tests `L − 25` despite the dialogue saying `L − 15`. Noravia also calls the helper at payment but does not return after that warning. The separate `LevelUp` method refuses any level at or above `FOE_MaxCharLevel`, set to 200 locally.
5. The guild fee is zero below 50. Otherwise it is `1,000 + max(0, 20,000 + (L − 50) × 1,000 − (Fame // 1,000) × 1,000)` coins. For example, 50 → 51 with 12,900 fame costs 9,000 coins. Fame is retained.

Evidence in `UserInfo.cs:2174,5765–5792,5964–6000`, `Core.cs:1195–1208`, `appsettings.json:7,12`, `Scripts/Commands/Misc & Tests.cs:219,4092–4166`, `Scripts/NPC/Klaya.cs:50–65,194–303`, `Scripts/NPC/Noravia.cs:61–85,246–355`, `Scripts/NPC/Goldburg - NPC Inside houses/Wurley.cs:48–63,157–268` and `Skills/SkillUtils.cs:106–150`.

## Starting stats and growth

Each cell under a stat is the starting value followed by the chance to receive that stat **on each random roll**. The hard-coded cutoffs give probabilities equal to the starting stat divided by 40. They stay fixed as the character grows. The older current-stat weighting block is commented out.

| Character | STR | CON | DEX | INT | CHA | LUK | HP / MP |
|---|---|---|---|---|---|---|---|
| Human male | 7 · 17.5% | 7 · 17.5% | 7 · 17.5% | 7 · 17.5% | 7 · 17.5% | 5 · 12.5% | 85 / 60 |
| Human female | 7 · 17.5% | 6 · 15% | 8 · 20% | 7 · 17.5% | 8 · 20% | 4 · 10% | 80 / 60 |
| Elf male | 5 · 12.5% | 6 · 15% | 7 · 17.5% | 9 · 22.5% | 8 · 20% | 5 · 12.5% | 80 / 70 |
| Elf female | 4 · 10% | 5 · 12.5% | 6 · 15% | 10 · 25% | 9 · 22.5% | 6 · 15% | 75 / 75 |
| Dwarf male | 10 · 25% | 9 · 22.5% | 4 · 10% | 3 · 7.5% | 4 · 10% | 10 · 25% | 95 / 40 |
| Dwarf female | 9 · 22.5% | 8 · 20% | 5 · 12.5% | 4 · 10% | 5 · 12.5% | 9 · 22.5% | 90 / 45 |

Creation sets `HP = 50 + 5 × CON`, `MP = 25 + 5 × INT`, level 1, zero AP and 80 XP left. Each level grants **three random points and three spendable AP** by default. Each roll uses 1–1,000 and adds one to both base and current values. Repeats are possible. After those rolls, still using the **old** level and **current** CON and INT, the server permanently increases the two base maxima.

```text
H = current CON + 1.5 × L
M = current INT + 1.5 × L
base max HP += roll(int(0.5 × H), int(H))
base max MP += roll(int(0.4 × M), int(M))
```

At level 50 with post-roll CON 100 and INT 120, the gains are 87–175 HP and 78–195 MP. Gear and active stat bonuses can thus affect permanent growth. The server increments level, recalculates current stats and refills HP and MP. Spending AP later raises the chosen base and current stat one-for-one. It does not reroll prior gains.

Evidence in `Network/LoginCharHandler.cs:858–909`, `Network/CharHandler.cs:429–480`, `Core/Settings.cs:137–143`, `UserInfo.cs:5794–5938` and `Stats.cs:228–291`.

### Reassigning points

| Item | Required values before use | Effect |
|---|---|---|
| Tuner or individual tuner | Level ≥ 10, chosen base stat ≥ `(2 × L) // 3` | −1 chosen stat, +1 AP |
| Attribute Tuner | Level ≥ 10, every base stat ≥ `L // 2` | −1 from each, +6 AP |
| Tuning potion | Chosen base stat ≥ 10 | −3 chosen stat, +3 AP |
| Tuning syrup | Chosen base stat ≥ 10 | −5 chosen stat, +5 AP |

Evidence in `Scripts/Items/AttributeTuners.cs:109–185,194–317,526–557`, `Scripts/Items/TuningPotions.cs:104–336` and `Scripts/Items/TuningSyrups.cs:104–336`.

## Reborn at Great Pontifex Ethel

[All 50 reborn requirements and costs](progression-reborn.csv) include the stat cap at the lowest and highest eligible guild level. The amounts use source defaults and exclude guild fees. Reborn 1 opens at level 71 for 1,000,000 coins. Reborn 50 requires level 200 and costs 148,000,000. All 50 together cost 3,725,000,000 coins.

Use the character's **pre-reset** level, base stats and base HP/MP maxima. The six stats share a cap. HP and MP have separate ceilings equal to their old values.

```text
minimum level   = min(200, 71 + 5 × R)
coin cost       = 1,000,000 + 3,000,000 × R
stat cap        = int(L × (9 + 0.9 × max(0, R − 9)))
raw stat(s)     = int(10 + s × (10 × R + s / 2.0 + L / 2.0) / 1000)
new stat(s)     = min(stat cap, raw stat(s))
new base HP     = min(H, 100 + int(H × (10 × R + H / 1000.0 + L / 2.0) / 1000))
new base MP     = min(M, 100 + (M × (10 × R + M // 1000 + L // 2)) // 1000)
```

The cap multiplier starts rising on the **11th** reborn. The MP computation uses integer divisions throughout. For a first reborn at 71 with both base maxima at 12,345, the resulting HP is 690 and MP is 680. The per-stat cap is 639. The actual C# MP expression and the death XP penalty below use 32-bit integer products, so very large values can overflow before division.

- Legacy characters are excluded. Equipment slots from head through weapon must be empty. The limit is 50 reborns. After the first, `(DateTime.Today − RebornDate).Days` must reach 30. The comparison uses local midnight and the previous timestamp, which can delay eligibility beyond the anniversary hour.
- Unspent AP normally blocks the ritual. The exception requires the raw new values of STR, INT, DEX, CON and LUK to all reach the cap. CHA is omitted from this test but still receives the cap. A second AP warning does not return, and the reset has no explicit assignment clearing AP.
- Confirmation charges cash, changes class data, computes results using the old count, increments the count and records before/after values in `character_reborn`. It resets level to 1 and remaining XP to `CharTNL[1]`, replaces the base values and recalculates stats, damage and weight. Current HP/MP are clamped during recalculation, with no explicit full refill in the ritual.

Evidence in `Core/Settings.cs:83–91`, `Scripts/NPC/GreatPontifexEthel.cs:51–200,203–351,574–587` and `UserInfo.cs:1996–2019,4271–4301`. The display command in `Scripts/Commands/Misc & Tests.cs:4499–4501` truncates the cap multiplier **before** multiplying by level. Ethel truncates **after** multiplication. At level 200 with ten previous reborns the display reports 1,800 and the ritual allows 1,980.

### Class changes and removals

Ethel removes the specific entries below. Other base proficiencies are outside this cleanup. Spell and skill names follow the code identifiers. The quest column abbreviates quest IDs. Source ranges refer to `Scripts/NPC/GreatPontifexEthel.cs`.

| Change | Removed spells or skills | Removed quests | Lines |
|---|---|---|---|
| Archmage → Mage | BloodBoil, Hephaestus, MetalCrush, Ares, IceSpike, IceWorm, WoodenSkinArchmage, GiantMalletArchmage, RockSpike, Atlas, MeteorBlast | Vulcan, Summon Mars, Ice Dragon, Rock Demon | 364–394 |
| Pontifex → Priest | RegenParty, RegenerateX, WoodenSkin, GiantMallet, ForceOfNature, Spellsbane, IceSpikePontifex, FlameBlade, FlameShield, FlameBlast, DeadlyGlimmer, MetallicFlash | — | 395–421 |
| ArchitectOfLight → AcolyteOfLight | HolyStar, AngelCall, HolyGhost, CherobicChorus, Miracle, RainOfGrace | Divine Star, Angels | 423–446 |
| SchemerOfDarkness → AcolyteOfDarkness | Poisoncloud, SuperBurst, DeathToll, Paralyzing, LifeDraw, Weakness | — | 447–466 |
| KungfuMaster → MartialArtist | AdvanceQi, AdvanceFist | Morale, Qi Fist | 467–483 |
| BeastLord → Beastmaster | ExpertBeastLore, ExpertAnimalTraining, SpecialSkillGobi | Merge, Unleash | 484–501 |
| MerchantPrince → Trader | — | — | 502–506 |
| SwordSage → Swordsman | SpecialSkillCounter, AdvanceSword | Sword | 507–522 |
| BladeMaster → Blademan | SpecialSkillCritHit, AdvanceBlade | Blade | 523–538 |
| Berserker → Axeman | SpecialSkillSureHit, AdvanceAxe | Axe | 539–557 |

Reborn also changes other requirements. God of Beast Impact and the advanced Super Burst check use `min(60, 25 + 2 × R)` completed quests. Meteor Blast uses `min(60, 40 + 2 × R)`, at least 15,000 fire faith and level 80 with the ten other Archmage spells listed above. With Element Control ≥ 110 and fire faith ≥ 75,000, its level gate falls to 60 and skips the spell-list check. [Scaled battles with variable mob HP](combat.md#scaled-mob-hp-and-reborn-interaction) apply a factor of `1 + R × hp_reborn_multiplier` to the player's contribution before combo and pet adjustments.

Evidence in `Scripts/NPC/Noravia.cs:71–77,448–462`, `Scripts/NPC/SpellTeachers.cs:910–944`, `Scripts/NPC/Mitiru.cs:14–29,39–45,81–120` and `Battles/ScaledBattleUtils.cs:112–148`.

## Battle XP and coins

This is the winning character's path in `Battles/Battle.cs`. The reward branch excludes PK, disconnection and running away. Encapsulated mobs are skipped. Full calculations use Normal and Boss battles. The special-quest case returns zero from the mob XP function but the later +5 can still apply. Pwar and BlueWar force these ordinary rewards to zero. See lines 95–142, 1652–1719, 1889–1934, 1990–1997, 2326–2341 and 2441–2456.

### Player XP per mob

Let `P` and `M` be the player and mob battle levels, `q` be the template's `ConRate` (fallback 1.2), and `N` be the number of equipped Combat, Arms, Armor, Magic and Soul pets. The multiplier starts at `CharExp` or 1 for `NoBoosts`. Apply the following additions.

- `PartyExp × max(0, living winning-side participants − 1)`. The count includes any participant with positive HP on that side. The field defaults to zero in this tree. Its config assignment at `Core.cs:1299` is in a commented block.
- Add 1 for ExpBoost or DurableExpBoost. Otherwise add `1 + L / 40.0` for SuperExpBoost.
- Add 0.1 if PetStaff is active and `N > 0`. The loaded `BossExp` variable is unused in this calculation.

```text
base    = int(30 + 18 × M × q × (1.25 if M > 90 else 1))
penalty = max(1, (P − M − 5) × 0.05)
scaled  = max(1, mobMaxHP // profileDivider) for scaled mobs, otherwise 1
xp      = int(int(base / penalty) × (multiplier × scaled))
xp      = int(xp × (1 − N × 0.1)) unless PetStaff is active
gear    = 1 + max(0, More_experience_from_combat) × 0.01
mobXP   = min(15,000,000, int(xp × (0.5 if mob fled else 1) × gear))
```

PetPatter sets the player's per-mob XP to zero and suppresses the +5. The level penalty branch starts above five levels of difference, but its divisor first exceeds 1 at **26 levels**. After summing mob XP, add **5 once per eligible battle**, apply `(total × 120) // 100` with active Super Blessing in new-client mode, then cap the character award at **1,500,000**. The faith quest XP counter sees the sum before blessing and the final cap. `AddExp` applies the leveling rules above.

A solo level 50 character defeats one level 50 mob with ratio 1.2, multiplier 1, no pets, bonuses or scaling. The mob gives `30 + 18 × 50 × 1.2 = 1,110` and the total is 1,115. With the 7× character rate from the full dump the same victory gives 7,775. See [pet battle XP](pets.md#battle-xp) for the separate pet calculation.

Evidence in `Battles/Battle.cs:95–142,1677–1719,1914–1934,1957–2025,2062–2093,2143–2151,2326–2331,2368–2384,2441–2456,2526–2559`, `Battles/ScaledBattles.cs:445,522`, `Items/BlessingBenefits.cs:9–29`, `Core/Settings.cs:78,114–115,182–189`, `Core.cs:1273–1365`. `Scripts/CommonServerSettingsSetup/ServerBoosts.cs:9–76` supplies stored boosts or 1 when missing. Active values may vary.

| Settings source under `Database/Scripts` | CharExp | PetExp | SkillExp | WorkExp | CashBoost | BossExp |
|---|---:|---:|---:|---:|---:|---:|
| `foe_ruben-WIPES-DATA.sql:94577–94590` | 7 | 7 | 7 | 2.6 | 7 | 1 |
| `old scripts/2024-02-07 server_settings.sql:40–53` | 7 | 7 | 7 | 2.6 | 7 | 1 |
| `old scripts/2024-26-12 temp server settings dump for local debug.sql:40–52` | 1.8 | 1.8 | 1.6 | 2.6 | 1.4 | 1 |

### Coins and death

For each eligible mob, add `floor(M × roll(1000,2000) × 0.001 × (1 + max(0, Better_loot) × 0.01) × partyFraction × CashBoost)`. The party fraction is `1 / charsInParty` when in a party with a positive count, otherwise 1. `NoBoosts` uses a cash multiplier of 1. The collector bonus is calculated **inside the loop on accumulated cash**. It pays `floor(cash × min(limit, CollectingLevel + weaponAndShieldCollecting × 0.01))`, with limit 3 for the collector and 1 for other recipients. Both base and super blessings together multiply each such payout and final ordinary cash by 110% with integer division. See `Battles/Battle.cs:1944–1955,2007–2016,2032–2060,2441–2462` and `Items/BlessingBenefits.cs:19–24`.

On the non-PK death path at HP below 1, HP becomes 1. A Health Card is consumed first to prevent coin and XP loss. Otherwise at level **above 10**, the loss is `int(cash × 0.05)` and `T += ((C(L) − T) × 3) // 100`. This is 3% of progress earned at the current level under ordinary arithmetic. The signed 32-bit multiplication can overflow once the progress exceeds 715,827,882. See `Battles/Battle.cs:1748–1821,2773–2796`, `Core/Settings.cs:248–250` and `UserInfo.cs:6002–6015`.

### Other XP sources

[NPC and object XP awards](progression-quest-xp.csv) lists 68 direct `AddExp` call sites under `Scripts/NPC` and `Scripts/StaticObj`. These are code locations, including alternate outcomes. They do not establish which quests are active on a server.

- Hamini's quiz awards 15,000 plus 5,000 per right answer up to seven correct. With eight to ten correct the rate becomes 10,000 per right answer for the full count. Jabba exchanges each merit point for `5,000 × L` XP below level 200, capped in whole points by remaining XP and available merit. See `Scripts/NPC/HaminiTheWise.cs:1123–1148,1169–1294` and `Scripts/NPC/Dimension Fortress/TheFinancialMinisterJabba.cs:427–489`.
- Bronze, Steel, Silver, Gold, Diamond, Pearl and Sapphire seeds grant 5,000, 10,000, 30,000, 50,000, 100,000, 150,000 and 200,000 XP respectively through level 100. Legacy characters must be at least 80 for these fixed amounts. Glass gives `T // 3` through 100. Lazurite gives `T // 2` at 80–100. See `Scripts/Items/EXPSeeds.cs:11–14,29–141,192–210,240–260,263–399`.
- At 101–199, Mysterious, Element, Soul, Energy and Arcane seeds grant `int(T × percent × 0.01)` for 5, 10, 15, 20 and 30 percent respectively. The fractional seed warning compares remaining character XP with 5% of the **skill** table entry. See `Scripts/Items/OverLv100ExpSeeds.cs:11–19,92–125,156–209` and `Scripts/Items/EXPSeeds.cs:312–325,386–399`.

## Current stats, regeneration and medicine

Recalculation starts from base values, adds matching stat and maximum HP/MP attributes on armor and weapons with positive durability in slots 0–7, then applies matching timers. Goodwill adds the integer encoded in its timer name to LUK. Each other matching timer below contributes once.

| Timer | Current stat bonus |
|---|---|
| Accelerator / EnhancedAccelerator | DEX +10 / +60 |
| StrengthBoost / EnhancedStrengthBoost | STR +10 / +60 |
| MillenniumElixir | CON +70 |
| PotionOfHero | STR and DEX +75 each |
| FactorOfOcean | INT and STR +75 each |
| WitchEssence | DEX and LUK +90 each |
| EnchantressRation | INT +70 |
| JohnStaminaDrink | LUK +70 |
| SpicyHotPot / WitchHerbDrink | INT and LUK +75 / +90 each |

Life Doll multiplies max HP by 1.1, Advanced Life Doll by 1.25. Magic Doll and Advanced Magic Doll do the same for max MP. The checks are independent with truncation after each multiplication. Kailin Curse then halves max HP with integer division. Current pools are capped at the resulting maxima. Carry capacity recalculates as `2,000 + current STR × 150` for Trader, Merchant Prince or a character with Trading, otherwise `2,000 + current STR × 50`. The creation insert instead starts at `1,000 + STR × 50`. Carried weight sums `weight × quantity` over equipment and bag slots.

Evidence in `Core/Settings.cs:145–163`, `UserInfo.cs:4005–4301,4332–4386` and `Network/LoginCharHandler.cs:909`.

### Recovery tick

One game hour advances every nominal real minute. After initialization, a user tick with a positive elapsed game-hour count runs one recovery pass. Battles defer it until afterward. The calculation uses **pre-decay** satiation and current stats.

```text
F = 1 + 0.006 × satiation
A = 1.4 for Circulation, else 1.8 for EnhancedCirculation, else 1
S = 5 + 0.2 × soulPet.currentINT if equipped, else 0
HP gain = int(((current CON + HP_recovery_rate) × F + cartHP) × A)
MP gain = int(((current INT / 2.0 + MP_recovery_rate) × F + cartMP + S) × A)
```

Cart bonuses require a cart in use and a qualifying combat pet accessory. Both pools are capped at current maxima. Satiation and physical status decay by at least one toward zero using the respective `Increase_food_effect` and `Rate_of_poison_dissipation` gear values cast to bytes after `max(1,value)`. The gear helper sums matching attributes across the eight equipment slots without a durability test.

**Pet upkeep follows healing.** Every pet in the list costs `petLevel // 4` MP in Walk or Normal mode and `petLevel // 8` otherwise. Sufficient MP pays the cost and awards 0.02–0.06 fractional intimacy when intimacy is below 30. Insufficient MP sends other modes back to Normal or causes a 20% chance of losing one intimacy in Walk or Normal.

Evidence in `WorldState.cs:47–60,87–107`, `GameDate.cs:81–101,286–288,313`, `Network/PacketHandlers.cs:3734–3740`, `UserInfo.cs:2779–2820,2857–3034,3136–3177,3214–3404,3407–3441`, `Battles/Battle.cs:2661–2664`, `Skills/SkillUtils.cs:1426–1607` and `Utils.cs:447–451`.

### Consumables

The ordinary potion handlers calculate each gain as `roundToEven(amount × (100 − physicalStatus) / 100)` with decimal arithmetic. They then increase physical status by medicine strength up to 100. The **HP-only** handler additionally adds the full unadjusted HP amount a second time, capped at max HP. A 100 HP potion with physical status 30 can therefore restore 170 HP when enough is missing. The MP-only and dual-pool handlers apply the adjusted gains once. Dual-pool food outside battle requires satiation below 100, adds food quantity up to 100 and grants its listed HP and MP.

Evidence in `Items/PotionHPItem.cs:40–90`, `Items/PotionMPItem.cs:40–80`, `Items/PotionHPMPItem.cs:43–84`, `Items/FoodHPMPItem.cs:41–87` and `UserInfo.cs:3407–3441`.
