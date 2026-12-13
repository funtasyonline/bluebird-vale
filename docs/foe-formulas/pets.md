# Pet formulas

Pets roll **seven stat points per level** using a 35-profile table, use the character XP thresholds, and draw mana from their owner. Capture, a paid reset, an item downgrade and fusion each set starting stats differently.

This is a static reading of the C# server and its SQL snapshots. All source paths below are relative to `E:\FOE_LATEST`. The full dump refers to `Database/Scripts/foe_ruben-WIPES-DATA.sql`, read as text. The running server can load different data. `T(x)` truncates toward zero, `//` denotes integer division and `R(a,b)` is a uniform inclusive integer roll with the bounds sorted. Probability rolls use a fraction approximation with tolerance 0.000001 (`Utils.cs:426-457`).

| Lookup | What to use it for |
|---|---|
| [Growth probabilities](pets-growth.csv) | All 35 element and species profiles, percentages per roll and expected points per level |
| [Pet templates](pets-species.csv) | 986 mob records with capture ratios, growth types, number of slots and space-separated skill IDs |
| [Pet skill requirements](pets-teaching.csv) | All 54 IDs with teacher, minimum level, rank where applicable, template count and available Universe Secret gems |
| [Rare encounters](pets-rare.csv) | 180 encounter records across 142 areas, with the number of candidates in each area |

## XP and level-up

**Thresholds.** A fresh `Pet(user, mobData, level)` starts with 2 in each of six attributes, HP 55, intimacy 30 and 80 XP remaining. Subsequent thresholds come from `char_tnl.ExpTNL` keyed by the new level. The full dump gives 80 at level 1, 545,230 at 49, 607,730 at 50 and 1,200,000,000 at 200. The level cap is 200 even with a nonzero threshold. A missing threshold after leveling becomes zero. See `Pet.cs:138-199`, `Network/NetState.cs:54-64`, `PetLevelUp.cs:52-114` and the full dump at lines 128–327.

**Remainder rule.** `Pet.AddExp` consumes whole levels while the remaining award covers `ToNext` and the pet is under 200. It subtracts any leftover XP from the next threshold **only if the final level is under 50 or no level was gained**. A level 49 pet needing 10 XP that earns 100 reaches 50 with the entire level 50 threshold still due. At 200, subsequent awards can reduce a positive remaining counter to zero without advancing the level. See `Pet.cs:630-659`.

**Growth.** Match the stored `ElementGrowth` and `SpecieGrowth`. Roll seven times from 1 to 100. Each roll adds one to both the base and current value of the chosen attribute. In STR, INT, DEX, CON, CHA, LUK order, the ranges begin at 1 and the five thresholds in `PetLevelUp.cs:15-49`. For example, Fire with STR growth gives 45%, 10%, 10%, 10%, 10%, 15%. The expected STR gain is 3.15 per level. After the seven rolls, use current CON and the **old** level `L` to compute `x = CON + 1.5L`. Add `R(T(0.5x), T(x))` to base maximum HP, refill HP, then increase level and recalculate combat stats while keeping HP. A missing growth profile logs a failure and skips growth. See `PetLevelUp.cs:52-115,132-140`.

### Battle XP

The win branch collects equipped Combat, Arms, Armor, Magic and Soul pets. Let `N` be this count, `L` the pet level, `P` the owner level and `M` the mob level. Skip encapsulated mobs. For normal and boss battles, compute each pet's award separately.

```text
C = mob template CON ratio, falling back to 1.2
base = T(30 + 18 × M × C × (1.25 if M > 90 else 1))
penalty = max(1, (L − M − 5) × 0.05)
adjusted = T(T(base / penalty) × owner.Stats.ExpMultiplier)
gear = 1 + max(0, extra combat XP attribute) × 0.01
share = 1.1 with PetPatter, otherwise 1 − 0.1 × N
boost = server pet multiplier + active pet XP timer bonus
perMob = min(1,500,000, T(adjusted × share × gear × boost × (0.5 if mob ran else 1)))
```

- The 5-level allowance and 0.05 coefficient are source defaults. At those settings, the divisor first exceeds 1 when the pet is **26 levels above** the mob. The owner's personal multiplier starts at 1. The party, boss and scaled boosts from the separate player XP calculation do not enter this pet expression. The older pet overload is inside a block comment.
- The server multiplier comes from `PetExp`, default 1, with 7 in the full dump at line 94584. `NoBoosts` sets this component to 1. `PetExpBoost` adds 1, otherwise `SuperPetExpBoost` adds `1 + P/40.0`. Having `PetStaff` zeros pet XP. Having `PetPatter` gives the 1.1 share even with multiple pets.
- If `L > P + 3`, the per-mob accumulator is zeroed. After the mob loop each equipped pet still receives the minimum bonus (default 5) unless PetStaff, PK or war rewards prevent it. SpecialQuest returns zero from the mob formula but can reach the minimum bonus. Pwar and BlueWar zero the result. The 1.5 million limit applies **per mob** for pets.

Sources are `Battles/Battle.cs:95-144,1659-1719,1888-1934,1967-1997,2063-2129,2326-2341,2446-2455,2526-2559`, `Core/Settings.cs:69-78,114-115`, `Stats.cs:63-67` and `Scripts/CommonServerSettingsSetup/ServerBoosts.cs:20-24,68-70`.

### Other XP sources

- Standard jellies target the combat pet through level 100. Bronze, Steel, Silver, Golden, Diamond, Pearl and Emerald grant 5,000, 10,000, 30,000, 50,000, 100,000, 150,000 and 200,000 XP. Ruby, Sapphire and Glass grant remaining `ToNext // 5`, `// 4` and `// 3`. The percentage warning compares the **owner's** remaining XP to `SkillsTNL[owner level] / 0.05`. The award itself uses the pet's remaining XP. See `Scripts/Items/PetJellies.cs:12-14,27-121,236-254,305-334,394-424`.
- Tempered Glass variants call `PetLevelUp.LevelUp` directly for one level. The initial band is 1–99, then ten-level bands from 100–109 through 190–199. A pet already at or above owner level + 5 fails the use check. See `Scripts/Items/PetTemperedJellies.cs:15-143,213-238`.

## Capture and sealing

The capsule action expects one remaining mob, a normal battle outside Dead Gion, inventory space and `mob level ≤ capsule.Attributes[0]`. Let `r = owner current CHA / mob CHA`, `h = 1 − min(0.5, mob HP / mob max HP)`, `b = max(0.45, BeastLore level / 400.0)`, and `t = 0.25` for Tamed or zero otherwise. These are real-number divisions.

| Class | Ordinary capsule success probability | Item name starts with Seal Pot |
|---|---|---|
| Beastmaster or BeastLord with Beast Lore | `min(1, (clamp(0.1r, 0.15, 0.5) + b) × (h + t))` | `min(0.98, 0.8 + b)`, always 98% |
| Other classes | `min(0.5, 0.005r) × h` | 50% |

The two specialist classes require Beast Lore. HP loss only improves the ordinary roll below half HP. With equal CHA, a full-health untamed mob and Beast Lore ≤ 180, specialist success is 30% and other-class success is 0.25%. A successful capture adds twice the mob level to the Beast Lore battle accumulator when known. A failed roll adds 1. See `Battles/Battle.cs:8403-8506,8587-8626`.

**Starting stats.** For each stat, use `T(2 + templateRatio × A)`. Ordinarily `A = mob level`. Above level 100 only, Seal Stone Lv.7–9 uses 100 and Capsule Level 6 uses `mob level // 2`. The sealed item still stores the original mob level. HP is `T(1.25 × CON × (A / 2.75) + CON / 1.5 + 2A + 46)`, except Bright Orange takes the mob's maximum HP. Capture sets intimacy to 30. Opening a capsule uses stored remaining XP or the character threshold at the stored level and sets current and max HP to the stored HP. See `Battles/Battle.cs:8516-8584` and `Scripts/Items/EncapsulatedPet.cs:64-94,160-175,347-371,439-456`.

**Rare encounters.** Pick one random rare record from the first matching area by descending priority. Outside Dark Ritual, the selected record's probability is `min(0.5, AppearChance × (serverBoost + min(0.5, 0.001 × LUK) + min(1, 0.001 × CHA)))`. The per-record probability before selection divides that by the area's candidate count. On success, check SoloChance for a party of one, then FullMobPartyChance for ten if solo failed. The rare fills the first slot. The normal boost defaults to 1 and is 7 in the full dump. `NoBoosts` sets the server component to 1. The dump's `UnhurtedFleeChance` field is loaded, but no consumer was found in the scanned server C#. See `Network/GameHandler.cs:1257-1338`, `RareMobs.cs:11-34`, `Scripts/CommonServerSettingsSetup/ServerBoosts.cs:56-76` and full dump lines 56699–56893, 94585–94586.

## Pet reset, downgrade and fusion

In this section `L` is the pre-reset level, `S` an old base stat, and `K = 1 + (L − 1) // 10`. The shop logic is in `Scripts/NPC/PetShopBasicPetFunctionsNPCs.cs`.

| Action | Cost | Result |
|---|---|---|
| Seal an owned pet, lines 479–602 | `2,000 + 50 × K × L` | Stores level, element, base max HP, current attributes, growth, skills, intimacy, remaining XP and soul timing. Needs a free slot, 10 weight and no accessory. |
| Paid reset, lines 750–759, 821–847 | `2,000 + 500 × K × L` | Level 1. Each new stat is `2 + S // 20`. New HP is `2 × new CON + old current HP // 10`. No derived-stat recalculation appears in this reset handler. |
| Downgrade with gem, lines 1148–1154, 1244–1453 | Downgrade item and gem | Level 1 with boosted stats and HP as below. Calls `RecalculateStats(true)`. |

Both reset paths set remaining XP to `CharTNL[1]`. For item downgrades, each unselected stat becomes `min(cap, S // 20 + L // 20 + B)`. The chosen stat becomes `T(min(cap, S / d + L / d + G))` with floating-point division. The code resets the level first when computing new HP, so HP is `T(min(500000, old current max HP / d + 1 / d + G))`. Red, Blue, Yellow, Azure and Green Jade select STR, DEX, LUK, CHA and CON, respectively. Mythyst selects INT.

| Item | B | d | G | Stat cap | Explicit level minimum in switch |
|---|---:|---:|---:|---:|---:|
| Milk | 8 | 10 | 4 | 3,000 | — |
| Juice | 12 | 8 | 6 | 3,000 | — |
| Coffee | 16 | 6 | 8 | 3,000 | — |
| Soda | 20 | 5 | 10 | 3,000 | — |
| Cola | 28 | 4 | 12 | 3,000 | — |
| Champagne | 41 | 3.2 | 14 | 3,000 | — |
| Water | 54 | 2.3 | 16 | 3,000 | 120 |
| Chicken Essence | 76 | 1.55 | 22 | 3,000 | 160 |
| Ginseng Soup | 102 | 1.34 | 32 | 3,500 | 200 |

Water, Chicken Essence and Ginseng Soup also reject legacy owners and legacy pets.

**Fusion.** Each ordinary output starts at level 1. Each new base stat is `2 + (parent1 base + parent2 base) // 20`. HP is `55 + (parent1 base max HP + parent2 base max HP) // 50`. The ordinary cash check is 5,000 coins, with additional items for some paths. In `Scripts/NPC/PetFusionNPCs.cs` the selection rules are as follows.

- Basic fusion chooses equally among the two originals and two crossed element/species combinations. Element or species fusion fixes the selected property and chooses between two candidates at 50% each. These paths can reject the rolled outcome, including different parent capsule tiers or output above tier 3 or above the parent tier. See lines 1312–1377, 1593–1669, 1742–1798, 2005–2125, 2212–2266, 2473–2561.
- Growth fusion chooses among four candidates and copies the selected parent's growth pair. It rejects a new rare outcome unless its ID matches a parent. See lines 2660–2812.
- All four previous paths test a 0.5% mutation first. A mutation draws from the mutation list and uses the standard level 1 constructor, bypassing the usual inheritance calculation. See lines 26, 1320–1356, 1747–1788, 2217–2256, 2667–2706. Ordinary outputs in these four paths assign base attributes after construction with no visible immediate refresh of the six current attributes. `Pets.AddPet` only sets owner, appends and sends the list (`Pets.cs:424-430`).
- Life Core takes selected growth, element and species, matches by element and model, assigns both base and current stats and recalculates (lines 3001–3084). Universe Secret also records an inborn skill from the 17 gem mappings in `Scripts/NPC/Guersain.cs:27-43,605-680`.

**Equipment morph.** Costs `100 × (pet level + equipment level)`. A weapon gains `T(STR × weapon damage / 600.0 + INT // 2 + 10)` damage and `DEX × weapon hit // 600 + 10` hit. Body gear gains `CON × gear defense // 400 + 20` defense, `LUK × gear AC // 600 + 10` AC and `INT // 2` resistance to the pet's element. The pet supplies the attack or defense element. See `Scripts/NPC/PetShopBasicPetFunctionsNPCs.cs:1732-1784,1869-1946`.

## Combat stats and pet modes

`CalculateStats` copies base stats and adds the accessory's fourth attribute value to the stat named by its third attribute if the array has exactly four entries. `RecalculateStats` uses current stats directly. For level `L`, both compute the following values (`Pet.cs:420-550`).

```text
hit     = 4 × (DEX + LUK)
damage  = 4 × STR + (STR // 50) × L
dodge   = DEX + LUK + (DEX // 50 + LUK // 50) × L
defense = 10 × CON
```

If the owner knows Animal Training, let `a` be skill level plus weapon and shield bonuses (`Skills/SkillUtils.cs:1609-1641`). Apply `dodge += T(dodge × a × 0.02)` and `hit += T(hit + a × 0.02)`. The hit expression really does add the original hit a second time. `RecalculateStats(false)` also resets HP using the capture HP formula with base CON and current level. The separate command path `GenRandStats` uses `ceil(ratio × level)`, damage `2 × STR + 1`, hit `5 × DEX + 7` and defense `10 × CON + 1` (`Pet.cs:554-594`, `Scripts/Commands/Pets.cs:649`).

| Mode | Minimum intimacy | Effect on owner |
|---|---:|---|
| Combat | 0 | Pet participates separately. Pet actions that spend MP charge the owner. |
| Arms | 30 | Sets attack element. Adds `T(base damage × pet STR × 0.0028)` and `T(base hit × pet DEX × 0.002)`. |
| Armor | 50 | Sets defense element. Adds `T(defense × pet CON × 0.005)` defense and `T(AC × pet LUK × 0.002)` AC before equipment. |
| Magic | 60 | Spell-specific. Fireball multiplies by `1 + 0.0025 × pet INT × (1 + match × 0.000625 × pet INT)`, with match 1 for the spell's element and 0 otherwise. |
| Soul | 80 | Adds `pet INT × 0.0005` resistance for matching attacks, `pet INT × 0.0002` otherwise. Adds `5 + 0.2 × pet INT` to MP regeneration before the circulation multiplier. |
| Normal or Walk | 0 | No equipped XP slot. |

Arms also adjusts weapon-skill bonuses separately. For existing skill bonus `D` to damage or `H` to hit, the results are `T(D + D × min(3, pet INT / 400.0))` and `T(H + min(2, 1 + pet DEX × 0.001))`. The latter is additive. Soul mode has a 3,600-second duration and accrues 3 seconds of cooldown per timer callback. Its end time is the recorded cooldown start plus the accumulated seconds.

Sources are `Enumerations.cs:1393-1402`, `Core/Settings.cs:73`, `Pets.cs:33,64-68,223-234,1131-1172`, `UserInfo.cs:2954-2966,3592-3629,3666-3667,3734-3735,4413-4455`, `Skills/SkillUtils.cs:1082-1093,1210-1221,2152-2234` and `Scripts/Skills/Spells/Fireball.cs:28-29,93-106`.

### Owner MP and intimacy

- Outside battle, setting any equipped mode costs the pet's level in MP. Walk and Normal have no activation charge. The low-MP handling in `Pets.SetPetMode` does not return before the debit. In battle, even the Normal handler subtracts the pet level. See `Pets.cs:103-136,325-344` and `Scripts/BattlePetModeChanges/BattlePetModeChange` files Combat line 31, Weapon/Armor/Magic line 37, Soul line 41 and Normal line 43.
- Each regeneration check after an elapsed game hour feeds each pet from the owner's MP. Equipped costs `L // 8`, Normal and Walk cost `L // 4`. Below 30 intimacy successful feeding adds `R(2,6) × 0.01` to the fractional meter. Insufficient MP outside battle removes equipped mode, or gives Normal/Walk a 20% chance of losing 1 intimacy. Battle can defer the check. See `UserInfo.cs:2779-2819,2972-3034,3146-3176,3329-3390` and `Battles/Battle.cs:2661-2663`.
- Manual pet healing costs `missing HP // 5` for full healing. If short on MP, spend the available MP and heal five HP per MP. This makes a 1–4 HP deficit free (`Pets.cs:1175-1204`). Pet Fireball, for example, costs the owner 30 MP (`Scripts/Skills/PetSpells/FireballPet.cs:15,42-60`, `Skills/SkillUtils.cs:252-268`).
- Fractional gains apply below 100 intimacy. When the meter goes **strictly above 1**, intimacy increases by exactly one and the fraction resets to zero. Standard reductions stop at 1. Kiss and Sweetheart candies directly add 6 and 12 respectively, capped at 100 (`Pet.cs:780-815`, `Scripts/Items/PetCandies.cs:152-184`).
- On a normal win with winner code 1, a gain roll is `choice(0.10, 0.11, 0.12) × charismaFactor × (1 + max(1, victory gear bonus))`. The factor is 1 unless pet CHA exceeds owner CHA, then `max(0.5, owner CHA / pet CHA)`. The no-argument death check rolls once per equipped pet. In the overload with a killer, the pet gain calls sit **inside** the loop over leveled skill containers, so the number of rolls can differ (`Battles/Battle.cs:6587,6705-6751,6764,6970-7042`).
- Walking on the same map and in range below 70 intimacy gives `choice(0.01, 0.015) × (1 + max(1, walk gear bonus))` per movement check. Out of range gives an 18% chance of losing 1 (`Pets.cs:875-907,1045-1050`). Both walking and victory gains therefore use a gear factor of at least 2.
- On non-PK owner death with HP below 1, every owned pet loses `min(5, intimacy // 20)` (`Battles/Battle.cs:1748-1804`). Sacrifice checks for at least 50 intimacy, succeeds with probability `intimacy / 100` and restores `min(owner max HP, 1 + 5 × (pet level + 1))`. The pet is marked dead in battle and loses 4 intimacy only if at least 70. Both death checks use `PetList[0]` for the skill and stats while separately finding the active combat participant (`Battles/Battle.cs:6621-6668,6783-6822`). A successful Desperate Strike requires 80 intimacy, spends 10 MP before the hit check, leaves the pet at 1 HP and subtracts 10 intimacy (`Scripts/Skills/PetSkills/DesperateStrike.cs:15,52-77,101-113`).

### Pet skills on the map

All five handlers are in `Scripts/Skills/PetSkills/MapRelated/`. Goodwill uses the owner's character timer in seconds and the stat recalculation reads its stored luck value (`UserInfo.cs:1809,4146-4159`).

| Handler | Owner MP | Effect |
|---|---:|---|
| `Heal.cs:10-44` | 25 | For an injured pet start with half max HP, rounded down. If this would leave at least 2 HP missing, heal the entire deficit instead. Otherwise add the half amount without a cap in this handler, so 90/100 becomes 140/100. |
| `FullHeal.cs:10-40` | 30 | Restore all missing pet HP. |
| `Goodwill.cs:10-104` | 10 | Replaces the previous timer. Grants `10 + min(550, pet INT // 3)` LUK for `500 × (10 + pet INT)` seconds. |
| `TransferHPMap.cs:15-38` | 0 | For an injured owner restore `min(owner missing HP, T(pet HP × intimacy × 0.01))` and set pet HP to 1. |
| `CartPulling.cs:8-77` | 25 required, 0 deducted | Toggles cart use on a combat pet. Cart HP and MP regeneration values are read from item attributes (`UserInfo.cs:2935-2950`). |

## Skill learning and data limits

The server loads species growth and skill slots from `mob_data`, and allowed skills by mob ID from `mob_petskill_map` (`PetsInfo.cs:17-92`, `Mobs/MobData.cs:69-95,121-134`). Each ordinary trainer offers the next rank in a chain if that skill is allowed and the pet meets its level. A new chain requires `known count < slots + (1 if InbornSkill exists else 0)`. Upgrading replaces the previous skill. See `Scripts/NPC/PetSkillTeachingNPCs.cs:161-301,680-742,769-805,858-883`.

The three separate Ninja Little Peach lessons require level 75 and the corresponding template permission. Triple Combo Strike checks plain slot count again. The Soul Reave and LaLa Dance branches test for Triple Combo Strike when checking prior ownership, and their full-slot messages do not immediately return. `Pet.AddSkill` itself only rejects duplicate skill IDs. See `Scripts/NPC/LittleNinjaPeach.cs:122-161,290-323,451-484` and `Pet.cs:742-751`.

The CSVs use the following source records. Template presence alone does not establish that a mob can be encountered or captured.

- `Database/Scripts/New modified table dumps/2025-02-09 mob_data.sql:47-1032` and full dump lines 27861–28846 agree on every column except the growth type of **14 templates**. The CSV keeps both values. IDs 856, 859, 862, 865, 868, 871 and 874 use STR in the dated table and DEX in the full dump. Each following ID uses CON in the dated table and STR in the full dump. Actual values depend on the database loaded and the pet's saved growth pair.
- `Database/Scripts/old scripts/2023-11-28 mob_petskill_map.sql:36-13670` matches full dump lines 33351–46985. The 13,635 distinct mob/skill pairs cover 982 templates. IDs 531, 538, 542 and 545 have no mapped skills. All mapped IDs resolve in `Enumerations.cs:821-877`.

## Pet attacks and spells

Under `Scripts/Skills`, the folders `PetSkills` and `PetSpells` contain 19 and 30 registered battle actions respectively. Each name in the tables below identifies the corresponding file. The [action table](skills.csv) lists MP charged to the owner and the lines for each XP write. Use [the action browser](index.html) for the full sequence of modifiers, expiry conditions, class checks and scaling calls.

In this section `I` is the pet's INT, `J` is the target's INT, `D` is pet damage and `H` is `CalculateSpellHitChances`. `E` is `CalculateEffectSpellSuccessChances`. The [combat report](combat.md) covers these helpers. Symbols `T` and `R` have the same meanings as above.

### Direct damage spells

In `PetSpells` the following rows use `damage = min(cap, T((base + I × rate) × (R(90,105) × 0.01)))` on a hit. This cap happens before elemental multiplication, attack effects, resistance, defense effects and the scaled helper. See lines 10–34 and 69–146 of the named files. Check the sign of the hit limiter. Some spells have a floor and others have a ceiling.

| Script | Base | INT rate | Hit chance | Initial cap |
|---|---:|---:|---|---:|
| AvalanchePet | 35 | 4 | `max(0.50,H)` | 2,000,000 |
| FireMissile | 40 | 4 | `max(0.50,H)` | 2,000,000 |
| FireballPet | 80 | 8 | `max(0.50,H)` | 3,500,000 |
| MeteorShower | 80 | 6.5 | `max(0.50,H)` | 2,000,000 |
| GoldenNeedleShoot | 5,000 | 75 | `max(0.50,H)` | 20,000,000 |
| IceBlade, HolyWordPet, Shaker, TimberStrikePet | 40 | 5.5 | `min(0.65,H)` | 2,000,000 |
| IceSlash, ForestStrike, HolyBlastPet, Slasher | 80 | 10.5 | `min(0.65,H)` | 3,500,000 |

Pet Fireball, for example, costs the owner 30 MP. The row loop checks hit against each participant but chooses the defender's element using the selected event target (`PetSpells/FireballPet.cs:73–90`).

### Healing, status and support spells

The values here precede any applicable scaling or target HP clamp. For the next table `a = min(0.96,0.8 + 0.002I)` and `b = min(0.96,0.8 + 0.001I)`. For CursePet, Weaken, Dancing Ripple and Dancing Fountain, when the preliminary multiplier `x > 2` and `I < J` the script first sets `x = max(2,x × I/J)`. See the corresponding files in `PetSpells`.

| Script | Calculation | Lines |
|---|---|---|
| RecoveryPet, RevivePet, FirstAid | Respectively `X = T(35 + 1.7I)`, `T(70 + 3.4I)` or `T(1000 + 120I)`. Heal `clamp(T(R(80X,100X) × 0.01),1,cap)` with caps 20,000, 40,000 and 400,000. | 10–28, 70–95 |
| RegenerationPet, GreaterRegeneration | Store `min(20000,30 + 1.25I)` or `min(40000,70 + 2.3I)` for 6–7 turns. | 12–27, 73–116 |
| PoisonPet, LethalPoison | Chances `max(0.72,E)` and `max(0.75,E)`. Start with `T(30 + 1.1I)` and `T(60 + 1.4I)`. Cap at 30,000 or 80,000 after any scaling and store for 4–6 turns. | 10–35, 95–138 |
| SilencePet, DeadlySilence | Initial chance `a` with durations 3 and 5 turns respectively. | 89–112 |
| CursePet, Weaken | Chance `b`. Hit decrease starts at `1.5 + I/125` or `1.7 + I/90`. Caps 8 and 10, duration 3–6. | 88–144 |
| DancingRipple, DancingFountain | Chance `a`. Dealt damage decrease starts at `1.5 + I/125` or `1.7 + I/90`. Caps 8 and 10, duration 3–6. | 109–150 |
| EnchantBladePet, GreaterEnchantBlade | Chance `a`. Hit increase starts at `1.4 + I/125` or `1.6 + I/95`. Caps 8 and 10, duration 3–6. | 90–130 |
| Liquefy, Molten | Chance `a`. Received damage increase starts at `1.5 + I/500` or `1.8 + I/400`. Caps 3 and 4, duration 3–6. | 105–142 |

### Pet battle skills

These scripts are in `PetSkills`. Let `P(x)` be the shared `CalculatePetPhysicalDamage` function with the action ID. A later hit, immunity or existing effect can change the outcome.

| Script | Calculation | Lines |
|---|---|---|
| Boost, SuperBoost, Berserk | Chance `min(0.96, 0.8 + STR × 0.1)`. Dealt damage increase uses `1.6 + STR/500`, `2.1 + STR/450` or `2.6 + STR/400`. Normal caps 12, 18, 25, lasting 4, 5, 6 turns respectively. | 12–37, 90–119 |
| LaLaDance | Dealt damage multiplier `min(3,1.4 + I/400 + LUK/480)` before any branch-specific changes, 5–7 turns. | 12–35, 88–110 |
| Mischief, Stupidity, FoolPet | Effect success helper. Spell attack decrease starts at `1.6 + I/650`, `1.7 + I/550` or `2 + I/480`. Caps 30, 30, 36 and durations 5, 6, 7. | 12–29, 87–130 |
| Frighten, Intimidate | Success 65% or 80%. Scared stores `clamp((base + 0.0006I) × I/J,0.15,0.95)` where base is 0.5 or 0.6. Duration 4–7. | 12–28, 97–108 |
| HidePet, InvisiblePet, PlayDeadPet | Success 70%, 75%, 65% respectively. Set Hiding, Invisible or PlayingDead with duration field zero. | 12–29, 88–91 |
| ComboPet | Each successful strike uses `P(T(1.7D))`. Hit threshold `clamp(1.6 × hit/(hit + dodge),0.05,0.95)`. | 73–108 |
| TripleComboStrike | Start at `X = T(200 + 4.5D)`. Consecutive landed strikes pass `X, 3X, 9X` through `P`. A miss can reroll. Maps 32004 and 32005 have a special opening check. | 75–195 |
| Infest | 78% chance subject to FullEvade. `P(T(D × R(120,130) × 0.01))`. Stores the pet slot in Infested. Other damage handlers perform the subsequent leech. | 64–113 |
| VampirismPet | 72% chance subject to FullEvade. `P(T(D × R(90,110) × 0.01))`. Heal up to `T(0.8 × min(damage,target HP))`, capped by missing HP. | 64–105 |
| SoulReave | Costs 1 MP, uses `H`, deals `P(T(30I × R(90,110) × 0.01))` and restores up to `max(1,10 + 2I)` owner MP. | 54–84 |
| DesperateStrike | Requires 80 intimacy. Chance `clamp(1.6 × hit/(2 × hit + dodge),0.70,0.98)` subject to FullEvade. Current pet HP is the damage before scaling. On a hit the pet drops to 1 HP and loses 10 intimacy. | 52–113 |
| TransferHP | Heal up to `max(1,T(pet HP × intimacy × 0.01))` limited by missing HP, reduce the pet to 1 HP and remove it from combat. | 56–79 |


