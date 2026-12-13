# Skill rules, mana and spell formulas

Use the [action browser](index.html) to search by numeric ID, script, school, effect or expression. [All action rows](skills.csv) include the base cost, applied deductions, XP writes, trainer gates and line numbers. [All 76 battle spell formulas](spell-formulas.csv) give the player-side starting expressions. The browser shows the subsequent math in source order, including separate mob and pet branches. Paths below start at `E:\FOE_LATEST`.

## Reading the spell formulas

The compact equations cover the initial damage, healing, multiplier or control check. Further casts, caps, status checks, scaling and resistance can change the result substantially. Use the [combat report](combat.md) for shared routines. The compact expressions use real division except where truncation is shown. When reproducing boundary values, keep the source order of operations and C# types.

| Symbol | Meaning |
|---|---|
| `I`, `J` | Current caster INT and selected target INT. Pine Forest and Pine Groove read the selected target before iterating. |
| `L`, `G`, `S` | Relevant skill level, matching weapon and shield bonus, and `L + G`. An isolated `L` or `G` means the parentheses differ. |
| `P`, `M` | Magic pet INT or zero if absent. `M` is 1 if the pet element matches the spell and 0 otherwise. |
| `B` | `1 + 0.0025 × P × (1 + 0.000625 × P × M)` |
| `Q` | `1 + 0.0023 × P × (1 + 0.000625 × P × M)` |
| `F` | `1 + faith points in the scripted element / faith_divisor`. Use the divisor from that row. |
| `T(x)`, `R(a,b)` | Truncate toward zero and draw an inclusive integer, respectively. `clamp(x,low,high)` applies the lower and upper bounds. |

For an example, take Element Control 24, INT 100, zero gear bonuses, no magic pet, no faith and an empty weapon slot. Fireball starts at `T(145 × 0.85 + 24 × 1.7) = 164` and Blizzard at `T(170 × 1.9 + 24 × 2.2) = 375`. The empty weapon slot adds one to **each**, so the values after that step are **165 and 376**. With a neutral 1× matchup the next step adds 16 and 37 respectively, reaching **181 and 413** before other effects. See `Scripts/Skills/Spells/Fireball.cs:83–140`, `Blizzard.cs:82–140` and `Skills/SkillUtils.cs:904–925`.

Three differences matter when applying those equations elsewhere.

- **Where the pet multiplier goes.** Battle Recovery uses `T((45 + 2.6I + 0.4S) × (1 + (B − 1) × F))`. With no magic pet this term gains nothing from faith. Map Recovery uses `T((45 + 2.6I + 0.4S × B) × F)`. The battle version then adds `R(T(−0.1 × heal), heal)`, caps at 12,000,000 and checks missing HP. See `Spells/Recovery.cs:28–51,97–155` and `Spells/MapRelated/RecoveryMap.cs:12–25,63–103` under `Scripts/Skills`.
- **Integer constants.** Combustion and Wave Armor initialize double fields with integer expressions `1/3000` or `1/2700` and `1/9000`. These evaluate to zero before conversion. See `Spells/Combustion.cs:23–34,133–151` and `Spells/WaveArmor.cs:25–34,107–125`.
- **Class and target branching.** Timber Strike has a separate apprentice formula. Tidal Wave only sets its level bonus for the exact Mage and Priest classes. Whirlpool divides its clamped value by 100, giving a lower bound of 0.05% for positive inputs. Tunneling uses the clamped fraction directly and guarantees escape at 200 DEX. See `Spells/TimberStrike.cs:96–185`, `TidalWave.cs:123–139`, `Whirlpool.cs:93–110` and `Tunneling.cs:39–88`.

## How much MP is actually spent

`Skills/SkillUtils.cs:252–272` checks the player and connection, rejects costs below one or above current MP, then subtracts the requested amount. Player battle spells normally charge once before a hit check, even on misses. Pet casts generally debit the owner. Map handlers typically change `Stats.CurrentMP` directly, an unclamped integer property (`Stats.cs:102`). The table uses paths under `Scripts/Skills`. The browser lists all debit lines.

| Action | Listed MP | What the script does | Evidence |
|---|---:|---|---|
| Acceleration | 5 | A cast that proceeds costs 10. | `ContainedSkills/Acceleration.cs:48–61` |
| Breaking Fist | 10 | A cast that proceeds costs 20. | `ContainedSkills/BreakingFist.cs:49–54` |
| Fist Bust | 25 | A cast that proceeds costs 50. | `ContainedSkills/FistBust.cs:55–60` |
| Whirlpool | 15 | 15 initially. Mage attempts another 15 and ignores failure. A Mage with 15–29 spends 15, one with at least 30 spends 30. | `Spells/Whirlpool.cs:60–85` |
| Recovery on map | 10 | Checks 10 once, subtracts 10 twice, then another 10 for an injured combat pet if affordable. The initial two debits can put MP below zero. | `Spells/MapRelated/RecoveryMap.cs:54–93,124–147` |
| Healing Spring on map | 10 | First debit of 10 without a balance check in the handler. A further 10 for an injured combat pet if affordable. | `Spells/MapRelated/HealingSpringMap.cs:32–52,87,118–141` |
| Holy Glow and Miracle on map | 20 and 40 | One base charge and possibly the same amount for an injured combat pet. | `Spells/MapRelated/HolyGlowMap.cs:52,92,123–145` and `MiracleMap.cs:52,89,120–143` |
| Cart Pulling | 25 | Requires 25 but has no MP subtraction in the map action. | `PetSkills/MapRelated/CartPulling.cs:8–82` |
| Prayer | None | Spends `INT // 4` HP and regenerates MP. | `ContainedSkills/MapRelated/Pray.cs:31–144` |

For the first three rows let `c` be the listed cost. After other checks, `ModStat(CurMP, −c)` sets MP to `max(0, MP − c)`. The ordinary helper then tries to deduct `c` again. Below `2c` the action stops while the first deduction remains. See `Battles/Battle.cs:528–562`. For the four targeted map heals above, the capped pet-heal branch adjusts the local amount but only the other branch actually adds it to the pet. A second payment need not produce a pet HP increase.

**Prayer per callback** uses `gain = T(INT × 2 / 15.0 × (R(88,100) × 0.01) × 2.5)`. For positive Prayer equipment bonuses `g`, recast as `T(gain + gain × 0.04g)`. Stop at full MP or expiration of the 30-second timer. The initial HP must exceed the cost. The event list rejects duplicate references. The actual event dispatch runs in `UserInfo.cs:2731–2754,3099–3114` through the tick paths, including `Network/PacketHandlers.cs:3740` and `Battles/Battle.cs:2663`. The code comments give inconsistent tick intervals, so this is a per-callback formula. See `Handlers/UserEventHandlers.cs:17–26`.

On the map, Lesser Healing Force heals up to 22 + 4 × effective Force. Healing Force uses 45 + 6 × effective Force, compared with the 3.6 coefficient in its battle version. Innocent and Magnet each check for 50 MP and set 1,200-second timers, requiring Disguise 15 or 30 respectively. See the four corresponding files under Scripts/Skills/ContainedSkills/MapRelated, lines 8–70.

## Skill XP and leveling

There are 25 ordinary leveling skills and seven manually raised skills. Advance Sword, Blade, Axe, Qi and Fist, Expert Beast Lore and Expert Animal Training use static levels up to 3. All other non-leveling containers start at 1 with zero TNL. See `Skills/SkillContainer.cs:10–67,181–248`. Examples of trainer raises include `Scripts/NPC/Yarex.cs:56–74,312`, `Buliloya.cs:142–151,1300,2400` and `Goldburg - NPC Inside houses/Ticklocy.cs:65,511`.

1. **Casting XP** is zero for a nonpositive mana argument, otherwise `T(2 + mana / 8.0)`. The argument is the script's cost, independent of how many debits occurred. Fireball gives 3, Blizzard 6, Super Burst 9 and Meteor Blast 33 per qualifying call. The 76 battle spell files all reference this helper. Conditions vary by class and battle type. See `Core/Settings.cs:80–81`, `Skills/SkillUtils.cs:167–177` and the XP lines in [skills.csv](skills.csv).
2. **Damage XP** selects the first threshold strictly greater than damage, falling back to 258. Thus 45 awards 2, 46 awards 3, 105 awards 4, and 9,000,000 already awards 258. [All boundaries](damage-xp.csv) come from `Skills/SkillUtils.cs:21–103,152–164`. The ordinary helper routes by equipped weapon to Sword, Blade, Axe, Magic Wand, Accounting, Whip Skill or Fist Martial Artist. Bare hands prefer Fist Traveller if available (`Skills/SkillUtils.cs:179–249`). Some actions use maximum or average damage instead.
3. **Battle end** applies `fd` or `ldfd` ×2, otherwise `afd` ×`(2 + characterLevel // 40)`. Multiply by server `SkillExp`, or 1 with `NoBoosts`, then truncate. Active new-client Super Blessing applies `min(int.MaxValue, amount × 120 // 100)`. See `Skills/SkillContainer.cs:76–143`, `Items/BlessingBenefits.cs:9–29`, `Battles/Battle.cs:6726,6987` and `Scripts/CommonServerSettingsSetup/ServerBoosts.cs:31–44,69–78`.
4. **Thresholds** use `skill_tnl[current level]`, with a fresh level 1 costing 5. When rollover is enabled, spend each threshold repeatedly and carry the remainder into the next. With rollover disabled, level once and discard excess. The code checks level 200 on entry and can fill the final TNL to zero without a new level. The rollover loop has no separate level-200 guard inside it. See `Skills/SkillContainer.cs:129–179,239–249` and `appsettings.json:14`. The [progression report](progression.md) gives the exact table fits and [200-level lookup](progression-xp.csv).

| Other XP event | Amount before multipliers | Source |
|---|---|---|
| Collecting at battle setup | `T(sum over mobs of (0.5 + 0.5 × (level // 10)))` to each collector | `Battles/Battle.cs:1036–1038,1067–1091` |
| Protected or shield-blocked hits | Protector branch `R(3,6)`. Other branches use `1 + attackerLevel // 10`, one with an extra `R(0,1)` when shield level is within 20 above attacker level. | `Battles/Battle.cs:3874–3875,3996–4009,4036–4045` |
| Dodge on a miss | `attackerLevel // 10 + R(0,2)` if Dodge level ≤ attacker level | `Battles/Battle.cs:4164–4174` |
| Eligible pet hit | Animal Training receives the damage table award. | `Battles/Battle.cs:4997–5005` |
| Capture | Beast Lore receives `2 × mobLevel` or 1 in the alternate branch. | `Battles/Battle.cs:8606–8625` |

Read each XP write in context. Cash adds two lots of 2 to Coin Strike before its MP check. Acceleration credits 2 to Speed before the two debits. Double Combo guards its later award with `!gotSkillExp`. A list of writes is not a total. See `Scripts/Skills/ContainedSkills/Cash.cs:37–55`, `Acceleration.cs:48–58` and `DoubleCombo.cs:73–132`.

## Physical skill damage

The table records successful-hit arithmetic. `D` is the source's battle damage stat. `P(x)` below means `CalculatePhysicalDamage`, `N(x)` means `CalculateNonElementDefenseDamage` and `U(x)` means `CalculateResistancelessDamage`. These functions include their own modifiers, so placing a multiplier outside versus inside matters. The [combat report](combat.md) gives the shared functions. Line numbers refer to the named `Scripts/Skills/ContainedSkills/<script>.cs` files.

| Script | Damage calculation | Lines |
|---|---|---|
| BreakingFist, SmashingFist | `P(2(D+1))`. Smashing Fist's secondary hit uses another opponent’s evasion but passes the original target to the damage function. | 79–80, 96–116 |
| FistBust, FistWave | `P(8(D+1))` for Bust. Wave uses `P(6(D+1))` on the primary and `P(5(D+1))` on secondary hits. | 85–86, 79–80 and 167–169 |
| QiFist | `U(6(D+1))`. Its extra multiplier `1 + T(R(0,100) × 0.001)` always equals 1, as does Fist Wave's similar multiplier. | 85–87, 175–177 |
| FlyingSword, WindySword, Quaker | `P(2(D+5))`, `P(3(D+5))`, `P(5(D+1))` | 82–83, 83–84, 90–91 |
| AirSword, Draco | `N(T(6.8(D+1)))`. Draco uses `N(8(D+1))` on the primary and `N(6(D+1))` on others. | 86–87, 76–77 and 160–161 |
| LightningBlade, SlashingBlade | `T(1.7 × P(D+1))` and `T(2.5 × P(D+1))` | 89–91, 86–88 |
| BladeWave, AirBlade, Phoenix | `8 × P(D+5)`, `4 × P(D+1)`, `6 × P(D+1)` | 84–86, 88–90, 89–91 |
| WindyAxe, ThunderAxe | `P(T(1.5(D+5)))` and `P(T(2.5(D+5)))` | 89–90, 83–84 |
| AxeRain, AxeFlash, Haymaker | `P(3(D+1))`, `P(5(D+5))`, `N(6(D+5))` | 91–92, 85–86, 85–86 |
| Impact, Rush, Charge | `P(T(2.5(D+5)))`, `P(T(3.4D))`, `P(T(4.8D))` | 79–80, 84–85, 83–85 |
| DoubleCombo, TripleCombo, QuadrupleCombo | Calculate `X = P(D+5)` once. Double uses `T(X × R(97,103)/100)` on each landed strike. Triple and Quad use `X` for the first strike and that variation on later ones. A miss can reroll the hit check. | 62–167, 61–217, 61–240 |
| Cash, CashFlow, CashRain | `K = min(6,0.9 + 0.04 × CoinStrike) + 0.01 × Accounting`. Respectively `P(T((D+2500) × max(3.5,K)))`, `P(T((D+2000) × max(3,K)))`, `P(T((D+2000) × max(2.5,K)))`. Cash costs 100, 500 or 1,000 coins. | 12–14 and 79–99, 13–15 and 92–108, 13–15 and 85–102 |
| Synchron | `X = P(T(4000 + 2.75D + 4 × petDamage + 1.5 × CHA))`. Then add `R(T(−0.1X),T(0.1X))`. | 89–94 |
| Merge | `P(T(4000 + 3.5D + 4 × petDamage + 1.5 × CHA) + R(−400,400))`. Pet loses up to 500 HP and retains at least 1. | 103–109, 200–217 |
| GodOfBeastImpact | `P(6(D+2000) + 4 × min(petDamage,8000) + R(−200,200))`. Player loses up to 250 HP and retains at least 1. | 95–119, 141–146 |
| Unleash | Per acting pet, `X = P(T(1000 + 6 × petDamage + 1.5 × CHA))`. Both variation bounds are positive, so add `T(0.1X)`. | 98–123 |

## Other action skills

For these rows `L` is the named skill level and `G` its gear bonus. The expressions describe the normal multiplier branch. Existing effects may cancel, prevent or replace an application, and scaled battles may intervene. Use the same `ContainedSkills` path pattern.

| Script and skill | Formula or stored effect | Lines |
|---|---|---|
| LesserHealingForce, HealingForce, GreaterHealingForce, QiFlow | Let `S = Force + gear`. Respectively `H = T(22 + 4S)`, `T(45 + 3.6S)`, `T(90 + 12S)`, `T(1400 + 60S)`. Add `R(T(−0.1H),H)` and cap by missing HP. Awards 2, 6, 6 or 9 XP in eligible branches. Greater Healing Force also has the conflicting flat handler below. | 12–22, 48–95 in each |
| QiHeal | Map self-heal `min(missing HP, T(1400 + 60S))` for Kungfu Master with Advance Qi ≥ 2. | 10–73 |
| Acceleration, Illusion | Speed, `min(25,1.5 + 0.02L + G)` for hit or evasion, 3–6 turns. | 70–105, 68–96 |
| Concentration, Rage, Fury | Fighting Will, respectively `min(26,1.5 + 0.02L + G)`, `min(29,1.6 + 0.021L + G)`, `min(34,1.7 + 0.02L + G)`. Duration 3–6 for Concentration and 4–6 for Rage or Fury. | 69–141, 71–146, 68–140 |
| Morale | `min(10,1.7 + 0.008 × STR + 0.0075 × (FightingWill + G))` for four turns. | 18–25, 87–121 |
| Companion, Primal | Companion uses `min(36,1.7 + AnimalTraining + 0.025G)` for 3–6 turns. Primal uses `min(10,2.5 + 0.035 × ExpertAnimalTraining + G)` for 4–6. Both use Animal Training gear. | 83–163, 79–158 |
| Strengthen, Spur | With Animal Training gear, Strengthen applies `min(1,1.5 + 0.0015 × CHA + 0.06 × (AnimalTraining + G))`. The cap reduces typical results to 1. Spur applies `min(50,1.5 + 0.002 × CHA + 0.06 × (BeastLore + G))`. Both last 4–7 turns. | 108–132, 107–132 |
| Hide, PlayDead, Invisibility | `min(1,0.5 + 0.0025 × (Dodge + weaponDodgeBonus))`. The first two store duration zero. Invisibility stores 6–7. | 80–90, 104–113, 94–103 |
| Fool | `max(0.35,min(0.77,0.0077L) + 0.0023 × max(0,L−100))` using Disguise. Target must not already have acted. Qualifying XP = `2 + L // 11`. | 85–110 |
| Bribe, Treachery | For mob level `m`, tax `20m` or `40m`. Successful effects last 6–8 or 10–12 turns and grant `1 + m // 4` or `1 + m // 2` Trading XP. Tax can precede later effect rejection. | 73–143, 67–105 |
| Counter, CriticalHit, SureHit | Stored three-turn values 2,000, 5,000 and 1. The consumers determine how each value is used. | 77, 80–85, 71 |
| Mirage, Protection, Observe | FullEvade 1 turn, Protected 6–9 turns storing source slot, Observing 10 turns. | 70, 89, 71 |
| Entrap, Tame | HasEntrapped stores duration 0. Tame stores ParalyzedSure3Turns with duration 3 and value 1. Capture formulas are in the pet report. | 70, 75 |

## Learning spells and earning faith

[75 teacher requirements](spell-teachers.csv) join the normal and Priest dictionaries to the menu lists and the advanced class flag in `Scripts/NPC/SpellTeachers.cs:60–257`. The NPCs filter by occupation, school level, known spells and advanced status, usually offering the first eligible unknown spell in ascending level order (`:394–958`). These are learning checks. Individual action handlers have their own validation.

- Super Burst requires Dark Magic 61 and an advanced occupation. The quest count check is `min(60,25 + 2 × prior reborns)` (`SpellTeachers.cs:196–199,230–257,911–948`).
- Meteor Blast requires Archmage, at least 15,000 Fire faith, `min(60,40 + 2 × prior reborns)` completed quests and normally level 80 plus all ten listed spells. Element Control ≥110 with Fire faith ≥75,000 lowers the level to 60 and bypasses the spell-list check. See `Scripts/NPC/Mitiru.cs:17–29,39–45,81–140`.
- Timber Strike appears on two menus without a matching threshold. The apprentice code grants it directly (`Scripts/NPC/ApprenticeNPCs.cs:237`). Gate of Chaos, the sage spells and Meteor Blast have separate NPC paths. The browser points to those entry checks. Quest progress and item conditions can still apply.
- For the sage faith quests, the current element's cap is `1,000,000 × (1 + prior reborns)`. The award is limited to the space remaining under that cap. Letter delivery gives `level + current LUK + base` with base 70 for Wood or Earth, 90 for Fire, Water or Light, and 110 for Dark or Metal. GetOre and RaiseFame use `140 + level + current LUK + standard bonus`. Kill10Mobs and Kill10InMap use base 100 with that standard bonus. RaiseExp uses base 100 with the separate XP bonus. [All 25 level bands](faith-bonuses.csv) cite `Scripts/NPC/SageNPCs.cs:34–41,167–219,612–641,680–943,1004`. The cap belongs to this quest path.

## Registration conflicts and gaps

The first accepted registration for a key remains in the dictionary. See `Battles/Events/BattleActionInfo.cs:16–35`, `SpecialSkillInfo.cs:16–35` and `SpecialTurnBasedSkill.cs:12–34,58–78`. The runtime initialization order was not observed. For a positive static turn `a`, the turn callback matches `turn = a` or later turns with positive interval `b` and `(turn − a) % b = 0`. Without positive `a` it matches positive multiples of `b`.

| Registry key | Competing files under `Scripts/Skills` |
|---|---|
| Battle 2083, GreaterHealingForce | `ContainedSkills/GreaterHealingForce.cs` spends 20 MP and uses Force. `SpecialSkills/GreaterHealingForce2500.cs` heals up to 2,500 with no local MP debit. |
| Special EccentricMiracle | `SpecialSkills/EccentricDoctorP2Miracle.cs` and `SpecialSkills/SkyslugMiracle.cs` |
| Special IceSpikeAR1 | `SpecialSkills/IceSpikeAR1.cs` and `SpecialSkills/IceSpikeMirror9500.cs` |
| Special SpiritualShieldType1 | `SpecialSkills/SpiritualShieldType1.cs` and `SpecialSkills/WoodenSkinAR1.cs` |
| Turn SuccubusT3Dodge1 | `TurnBasedSpecialSkills/Succubus/SuccubusT3Dodge.cs` and `SuccubusT3Dodge2.cs` specify turns 9 and 11. |

[23 unmatched action names](unmatched-actions.csv) are enum members above 36 without a same-name registration in this script tree. Some have other handling. For example, Picking shares 2013 with Windy Sword, Sacrifice is checked in `Battles/Battle.cs:6622,6784` and `Spells/Regeneration.cs:19–23` registers RegeneratePriest 502. The file name alone would suggest Regeneration 616. A missing registration does not establish that a feature is absent.


