# Combat formulas in FOE

Paths and line numbers refer to `E:\FOE_LATEST`. These are server source findings. The profile table below comes from a local SQL dump and two C# fallbacks. I did not query a running server. I tested the random-number helpers in isolation.

## Critical hits

**The Critical Hit skill grants +5,000 damage. A separate luck roll applies to scaled damage.** I found no general luck-based crit roll in the ordinary melee or ordinary spell paths. A handler can use both mechanisms if it processes outgoing effects and then scales the damage.

| Mechanic | Implemented behavior | Source |
|---|---|---|
| Critical Hit, action 2027 | Requires advanced occupation and skill 31. Validates as a spell and takes 50 MP before checking for a duplicate. Applies `CriticalHit` to the event target for three after-turn ticks. A duplicate spends MP without refreshing the effect. | `Enumerations.cs:447,475` · `Scripts/Skills/ContainedSkills/CriticalHit.cs:10–108` |
| Outgoing bonus | If the input damage is positive, add the effect value, then apply outgoing decrease or increase. A self-cast can count its casting turn as the first tick because after-turn callbacks run after the source acts. | `Skills/SkillUtils.cs:275–317` · `Battles/BattleEffect.cs:30–41` · `Battles/Battle.cs:6465–6505` |
| Scaled melee or spell | For a player or pet, `p = min(max_crit_hit_chance, base_crit_hit_chance + currentLUK / luck_crit_hit_divider)`. On success use `T(min(cap, D × crit_hit_multiplier))`. The roll comes after division and before range variation and elemental resistance. | `Battles/ScaledBattleUtils.cs:234–327,441–573` |

For example, the local `NewbieBosses` row gives 1% at 0 LUK, 4% at 3 LUK and 6% from 5 LUK onward. A pre-crit scaled hit of 3 becomes 8 on success, because the 4× multiplier hits the cap. Its final roll is 6–8 before any profile elemental modifier. These examples use the source calculation.

### Random rolls and integer arithmetic

`T(x)` means a C# cast to `int`, truncating toward zero. `R(a,b)` means `Utils.RandomRange`, uniform over both integer endpoints, with reversed bounds swapped. `clamp(x,lo,hi)` means `min(hi,max(lo,x))`. Formulas use actual fractions, so 0.05 means 5%. Calculations below assume valid nonzero divisors unless stated otherwise. The source uses floating-point arithmetic and repeated integer casts, so rounding only at the end can change the result.

`RandomChance(double p)` converts the input to a fraction with a 10-pass helper and accuracy parameter `0.000001`. It tests `R(1, denominator) <= numerator`. The overload receiving a fraction uses its numerator and denominator directly. See `Utils.cs:426–458,632–656,747–843`.

**An exact double input of zero produces a 50% chance.** The helper returns `Fraction.Zero = 0/0` and `R(1,0)` rolls either 0 or 1. This also affects scaled damage when the source is neither a player nor a pet, because the local crit chance starts at zero. For example, shield retaliation against a scaled mob passes the original mob as the source to the scaled helper (`Battles/Battle.cs:3972–3984,4067–4079`). A fraction explicitly supplied as `0/1` instead always fails. Inputs above 1 can produce reciprocals rather than saturating.

I compiled only the range and chance methods plus the fraction struct from `Utils.cs:426–458,632–845` in memory with a seeded `Random(12345)`. The first 10,000 rolls at `0.0` yielded 4,953 successes. Conversion returned `3/50` for 0.06, `3/40` for 0.075, `1/1` for 1.0 and `5/6` for 1.2.

## Player combat ratings

Use current attributes, including active stat bonuses. `WC` supplies hit rate and `AC` supplies dodge. `UserInfo.cs:3585–3735` builds the ratings. `Battles/Battle.cs:528–598` maps them to battle stats.

| Rating | Starting amount |
|---|---|
| Damage | `15 + T(STR × min(9, 0.1 + STR/25))` |
| Hit | `5 × DEX + 7` |
| Defense | `2 × CON` |
| Evasion | `max(2, T((2 × DEX + LUK − 2) × (1 + 0.02 × dodgeLevel)))` |

With Dodge learned, `dodgeLevel` includes the body's `Dodge_Skill` attribute. Otherwise it is zero. The Dodge helper itself has no durability test (`Skills/SkillUtils.cs:1224–1266`).

1. Reserve two arms-pet bonuses using starting ratings, `T(damage × petSTR × 0.0028)` and `T(hit × petDEX × 0.002)`. An armor pet adds `T(defense × petCON × 0.005)` and `T(evasion × petLUK × 0.002)` immediately.
2. Scan slots 0–7. Items here require positive durability. Armor adds its defense bonus and armor class. A weapon adds `weapon.Damage − 5 + skillDamage` and `weapon.HitRate + skillHit`.
3. Scan the same slots for flat increases to AC, defense, hit or damage. Add the reserved arms-pet bonuses last.

### Weapon skill bonuses

Use `b = min(255, matching skill level + matching weapon extra)`. An absent skill contributes zero. At `b = 0` the function returns zero before pet modifiers. Matching extras are listed in `Skills/SkillUtils.cs:1011–1070,1137–1196`.

| Subtype | Axe | Blade | Sword | Wand | Whip | Fighting gloves | Abacus |
|---|---:|---:|---:|---:|---:|---:|---:|
| Damage factor when trained | 0.165 | 0.18 | 0.108 | 0.02 | 0.04 | 0.10 | 0.085 |

- `skillDamage = T(weapon.Damage × (b × factor))`. The default factor without a matched skill is 0.02. An arms pet changes the result to `T(skillDamage + skillDamage × min(3, petINT / 400))`.
- `skillHit = T(weapon.HitRate × (b × 0.02))`. An arms pet changes it to `T(skillHit + min(2, 1 + petDEX × 0.001))`. This is an addition. Damage uses `WhipSkill` (34), while hit looks up `Whip` (2131).

Sources are `Skills/SkillUtils.cs:961–1222` and `Enumerations.cs:442,511`.

## Physical accuracy and damage

### Accuracy

`H` starts at the attacker's hit rating. Return 1 immediately for an input below 1. Otherwise multiply by `HitDecrease` if present, then multiply by `HitIncrease` and truncate if present. For `E`, start with the target's evasion plus `Counter`'s value. An original evasion below 1 returns 1 even with Counter. Otherwise divide by `EvasionDecrease` if present, then multiply by `EvasionIncrease` and truncate if present. See `Skills/SkillUtils.cs:366–443`.

| Attack | Hit probability | Overrides |
|---|---|---|
| Ordinary melee, action 1 | `clamp(1.38 × H / (H + E), 0.05, 0.95)` | `SureHit` wins even against `FullEvade`. Otherwise `FullEvade` forces a miss. |
| Pet melee, action 5 | `clamp(1.6 × H / (H + E), 0.05, 0.95)` | `FullEvade` forces a miss. |
| Skill examples | Charge uses 1.6 with SureHit, Cash Rain uses 1.5, Fist Bust computes a 1.6 ratio but only checks FullEvade. | See each handler for repeat rolls and target selection. |

Sources are `Battles/Battle.cs:3753–3785,4816–4838` and `Scripts/Skills/ContainedSkills/Charge.cs:65–71`, `CashRain.cs:91–99`, `FistBust.cs:72–81`.

### Element and row multipliers

The standard player attack element takes the first available of arms pet, weapon damage type, then strongest positive faith. Defense uses armor pet, body armor defense attribute, then strongest positive faith. Faith ties keep the first maximum encountered. No positive faith gives 0. The attack method also sets `Stats.Attribute` to the faith result before any override. Some spells and pet attacks read this field directly. See `UserInfo.cs:4393–4504`.

Read arrows as attacker → defender. All omitted pairs, including same-element pairs, use 1.0. See `Battles/Elements.cs:9–54`.

| Multiplier | Pairs |
|---:|---|
| 1.5 | Fire → Metal → Wood → Earth → Water → Fire, and both Light ↔ Dark directions |
| 0.5 | Reverse of the five-element 1.5 cycle |
| 1.2 | Fire → Wood → Water → Metal → Earth → Fire |
| 0.8 | Reverse of the 1.2 cycle |

For standard physical damage, let `s,t` be source and target slot. Apply 1.2 when `s ∈ 6..10 and t ∈ 11..15` or `s ∈ 10..15 and t ∈ 6..10`. Otherwise apply 0.8 when `s ≤ 5 and t ≥ 15` or `s ≥ 15 and t ≤ 5`. Otherwise use 1.0. These exact boundaries include slots 10 and 15. The broader test used by pet and non-element damage gives 1.2 whenever `(s ≥ 6 and t ≤ 15) or (s ≤ 15 and t ≥ 6)`. Its later 0.8 branch is shadowed for opposite sides. See `Battles/Battle.cs:7550–7561,7881–7889,7955–7964`.

### Standard melee sequence

The normal action starts with `D = 5 + damage rating`. For a mob attacker above level 50, let `L = level − 10` above 100 and `L = level` otherwise. Add `T((D × (L × 0.0004))²)`. Skills can supply their own starting damage. Then `CalculatePhysicalDamage` operates in this order (`Battles/Battle.cs:3783–3810,7490–7638,8028–8037`).

1. Immediately return 1 against a mob named Evil Puppet King. Otherwise multiply by the element factor and truncate, then the row factor and truncate.
2. Against an unscaled mob, multiply by 0.8 at levels 51–100 or 0.6 above 100 and truncate. Skip that reduction for a Dead Gion mob in new-client mode on map 30014 when the player or pet owner has an active `DeadGionDispelling` timer (`Maps/DeadGionRules.cs:11–12,30–33,43–50`).
3. Apply the outgoing effects, then incoming effects described below. A player target with Bumper Doll then takes `T(D/2)`.
4. For a player attacking with nonzero element, set `D = T(D + D × (faith[attackElement] / 6,500,000))`.
5. Unless scaled or the attacker has Counter, set `D = T(D − (5 + targetDefense) × (R(1000,2000) × 0.0001))`. This subtracts 10–20% of defense plus its 5-point offset.
6. For a scaled target call the scaled melee helper. Return at least 1. The ordinary player attack doubles the returned damage with Power Doll before shield checks.

Outgoing effects return 0 when input is below 1. Otherwise add Critical Hit, then divide by `DealtDamageDecrease` or, if absent, multiply by `DealtDamageIncrease`. Incoming effects return 1 for input below 1. Otherwise divide by `ReceivedDamageDecrease`, multiply by `Defend` (0.5), then multiply by `ReceivedDamageIncrease`, each only if present. Truncate after each operation. See `Skills/SkillUtils.cs:275–364` and `Battles/Battle.cs:5082,8353`.

| Other helper | Differences from standard damage | Example calls under `Scripts/Skills/` |
|---|---|---|
| `CalculateResistancelessDamage`, `Battles/Battle.cs:7640–7757` | No level resistance or Bumper Doll. Subtract defense before effects, unless scaled or Counter. | `ContainedSkills/QiFist.cs:87,177` |
| `CalculateDefenselessAndResistancelessDamage`, `Battles/Battle.cs:7759–7850` | No level resistance, defense subtraction or Bumper Doll. Retains element and standard row. | `SpecialSkills/QiFist2500.cs:46` |
| `CalculateNonElementDefenseDamage`, `Battles/Battle.cs:7852–7920` | Omits element multiplier, level resistance, defense and Bumper Doll. Uses broader row test. Keeps outgoing and incoming effects, physical faith and scaling. | `ContainedSkills/Draco.cs:77,161`, `AirSword.cs:87`, `Haymaker.cs:86` |
| `CalculatePetPhysicalDamage`, `Battles/Battle.cs:7922–8026` | Non-pet source returns 0. Uses pet element, player target's `Stats.Attribute`, broader row test, 0.6 for eligible unscaled mobs above 50. Keeps Bumper Doll, skips faith, subtracts defense whenever unscaled. No Evil Puppet King early return. | `PetSkills/ComboPet.cs:85,104`, `TripleComboStrike.cs:94,133,168` |

### Blocking and retaliation

These checks belong to ordinary melee and pet melee. A skill invoking a damage helper by itself does not automatically invoke the shield logic. See `Battles/Battle.cs:3834–4092,4849–5005`.

- For a shield-equipped player with the skill and no CannotBlock, let `S` be Shield level and `A` the attacker's level. Pet attacks leave `A = 1`. Require `A − S ≤ 40`. Roll `min(0.9, S / (S + A))` once. Below 30 Shield this blocks. At 30 or higher it counterattacks.
- Counterattacks use `20 + 2 × shield.Attributes[4] + 3 × S`, times 8 against action 1, times 1 against action 5. Against a scaled attacking mob, action 1 rescales the counter as Shield Strike. Action 1 explicitly sets the counter's `skipAttackDamage` flag only for Normal or Boss fights. Other modes can continue to target damage with the altered value.
- A Protected target rolls interception with `min(0.4, 0.22 + 0.009 × protectorShieldLevel)`. A successful interception then blocks with `min(0.6, 0.5 + 0.003 × protectorShieldLevel)`, otherwise the protector takes `max(1,T(D/2))`. In action 1 the normal damage branch is the outer `else`, so failed interception also skips that branch. Action 5 tests the target's own shield separately and only sends ordinary damage if unprotected.
- When action 1 reaches damage application, `FlameShielded` instead returns `T(max(1,effectValue))` to the attacker, with the same scaled-mob adjustment. An ordinary successful hit against an Infested target heals its linked pet for up to `T(min(D, target HP after hit)/3)`, limited to missing pet HP (`Battles/Battle.cs:4116–4148`).

## Spells

### Hit, resistance and equipment

| Check | Calculation |
|---|---|
| Damaging spell hit | `clamp(0.7 × (casterINT / miss) × food, 0.05, upper)`. Against players or pets, `miss = 0.25 × targetINT + 0.75 × targetLUK`. Against mobs use 0.50 for the LUK coefficient. Player casters have `food = 1 + 0.0011 × Satiate`, others use 1. The upper limit is 0.95, or 1 for a player caster on map 32004 or 32005. |
| Effect spell success | Same side returns 0.98. Otherwise use `clamp(hit / (hit + miss), 0.25, 0.98)`. Player `hit = 0.2 × casterINT + 0.05 × schoolLevel`, using the **first** owned school in order Element Control, Dark Magic, Light Magic, Divine Guardianship. Absent schools contribute zero. Pet or mob `hit = 0.25 × casterINT`. For all defenders `miss = 0.14 × targetINT + 0.05 × targetLUK`. |
| Basic magic resistance | `(targetINT + 0.15 × targetLUK) / (targetINT + casterINT) / 4 + soulBonus`. For a player defender with a soul pet, add its INT times 0.0005 if the pet matches the incoming element, otherwise times 0.0002. The damage argument is unused. Individual handlers apply the cap, commonly 0.12. |
| Wand bonus | With an equipped weapon, `baseDamage × (0.05 + (equipLevel / 200) × 0.15)`. The helper checks the weapon slot without testing subtype or durability. An empty slot returns **1**. Fireball and Blizzard add the truncated return value. |

Sources are `Skills/SkillUtils.cs:16–17,652–896,904–924,2152–2235` and `Battles/Battle.cs:7476–7488`. The commented school bonus at `Skills/SkillUtils.cs:679–711` is inactive in the damage hit check.

**Equipment resistance is a flat subtraction** in handlers such as Fireball. Sum the incoming element's resistance attributes for neck, ring, head, body, hands and **feet twice**. The variable labeled shield also reads the feet slot. The helper skips no item based on durability. For an unsupported element, return zero. For a valid sum `r`, player level `L` and current stats, evaluate the following with real division (`Skills/SkillUtils.cs:1268–1424`).

```text
G = 0.4 × r
if r > 50
    q = r − 50
    G += q / 5 × 0.4 + min(20, q / 2 × (L / 2 + INT / 25 + LUK / 25) / 45)
if r > 90
    z = r − 90
    G += min(15, z / R(T(z / 2 × 1000 / 10), T(z / 2) × 1000) / 1000)
```

The final term follows the source's unusual `whatever/ + (double) Utils.RandomRange(...) / 1000` expression. At `r = 91` the bounds are 50 and 0. A zero draw makes the floating-point quotient infinite and the `min` returns 15.

### Worked spell paths

Fireball and Blizzard target a row and roll hit per participant. Let `S` equal Element Control level plus the matching weapon and shield extras, `P` equal the magic pet's INT or zero, and `F` be faith points in the spell's element. Use `M = 1 + P × 0.0025 × (1 + (matching element ? P × 0.000625 : 0))`. For players truncate the following base, then add the truncated wand bonus. Mob bases omit the pet, faith and wand components.

| Spell | MP | Player base | Mob base |
|---|---:|---|---|
| Fireball | 15 | `T(((45 + INT) × 0.85 + 1.7 × S) × M × (1 + F / 1,000,000))` | `T((40 + 0.8 × INT) × 0.8)` |
| Blizzard | 35 | `T(((70 + INT) × 1.9 + 2.2 × S) × M × (1 + F / 1,000,000))` | `T(70 + 1.5 × INT)` |

On a miss deal 0. On a hit, truncate base times the element multiplier, using a player defender's `Stats.Attribute`. Add `T(D × 0.1)`. Then multiply by SpellAttackIncrease or divide by SpellAttackDecrease if present, truncating.

- **Fireball** applies `D = T(D − D × min(0.12, basicResistance))`, then `D = T(D − G)`, then subtracts `200 + (level − 50) × 5` for mobs above 50. The gear accumulator starts once before the row loop and is updated only on a hit against a player. A subsequent pet in the row can inherit its value.
- **Blizzard** subtracts the level-based mob penalty first, then applies the same percentage resistance. Its local `gearResist` stays zero.
- Both then divide by SpellDefenseIncrease or multiply by SpellDefenseDecrease if present and truncate. Apply scaled spell damage when the target mob has the Scaled attribute. Both enforce a minimum of 1 for a hit. Fireball also caps damage at 10,000,000.

Sources are `Scripts/Skills/Spells/Fireball.cs:14–207`, `Scripts/Skills/Spells/Blizzard.cs:14–194` and `Skills/SkillUtils.cs:1609–1642`.

**The apparent ±10% variation is fixed at +10% before truncation in 25 spell scripts.** Both bounds evaluate to positive 0.1 because the code negates a negative minimum. In `Scripts/Skills/Spells/` these are Atlas, Avalanche, Blizzard, Bloodboil, DimensionDistortion, Fireball, FlameBlast, FlameHail, GiantMallet, GiantMalletArchmage, Hephaestus, HolyBlast, HolyWord, IceSpike, IceSpikePontifex, IceWorm, MetalCrush, MeteorBlast, RainOfGrace, RockSpike, SpiritualBlade, SpiritualLance, SuperBurst, TimberStrike and Vampirism. Compare `Fireball.cs:30,139–140` with `Inferno.cs:30,136` (true ±12%) and `LifeDraw.cs:26,131` (0 to +15%). Other handlers have different paths. For example, in Normal battles Ares tests spell hit and can use the target's current HP directly (`Ares.cs:93–108`).

## Scaled battles

`Core.cs:573` initializes profiles. `Battles/ScaledBattles.cs:13–47,105–149,221–230,449–475` loads `scaled_battle_mob` and adds PwarField and PwarBoss only if missing. **Live profile values are unknown.** The table below records all 19 rows in `Database/Scripts/foe_ruben-WIPES-DATA.sql:94520–94538`. The schema is at lines 94473–94513. The C# fallback row is shown separately.

Every dump row uses a 1% base and LUK divisor 100. The two fallback profiles use a 1% base and LUK divisor 200. The table shows defaults before per-skill overrides. The range column is the fractional downward variation.

| Line | Profile | Damage divisor | Cap | Range | Max crit | Crit factor |
|---:|---|---:|---:|---:|---:|---:|
| 94520 | BiorobotJrSummon | 1,400,000 | 20 | 20% | 6% | 4× |
| 94521 | BiorobotSummon | 600,000 | 20 | 20% | 6% | 4× |
| 94522 | CellarMobs | 220,000 | 25 | 10% | 7.5% | 4× |
| 94523 | EccentricDoctorX | 1,400,000 | 20 | 20% | 6% | 5× |
| 94524 | EccentricFinalPhase | 1,150,000 | 30 | 20% | 6% | 4× |
| 94525 | EccentricPhase2 | 1,150,000 | 30 | 20% | 6% | 5× |
| 94526 | NewbieBosses | 700,000 | 8 | 20% | 6% | 4× |
| 94527 | Platypus2Summons | 600,000 | 8 | 20% | 6% | 4× |
| 94528 | PlatypusAncientRuins2 | 600,000 | 8 | 20% | 6% | 4× |
| 94529 | PlatypusMain | 650,000 | 8 | 20% | 6% | 4× |
| 94530 | PlatypusMainSummons | 1,000,000 | 8 | 20% | 6% | 4× |
| 94531 | SkySlug | 650,000 | 150 | 20% | 7% | 8× |
| 94532 | Succubus | 2,000,000 | 30 | 20% | 6% | 2× |
| 94533 | Succubus2And3 | 2,500,000 | 30 | 20% | 6% | 2× |
| 94534 | Succubus4 | 75,000 | 30 | 20% | 6% | 4× |
| 94535 | Succubus5 | 30,000 | 30 | 20% | 6% | 4× |
| 94536 | SuccubusShitBomb | 75,000 | 30 | 20% | 6% | 4× |
| 94537 | TekkenGiorpicy | 300,000 | 4 | 20% | 6% | 4× |
| 94538 | TekkenGiorpicySummons | 500,000 | 4 | 20% | 6% | 5× |
| C# | PwarField, PwarBoss | 50,000,000 | 2 | 20% | 3% | 2× |

### Damage, buffs and curses

If a profile cannot be found, the scaled helpers return the input damage or multiplier unchanged. A `Scaled` marker can still have caused the caller to skip the standard defense and mob resistance steps.

1. Resolve the skill-specific divider, cap and range independently, using each profile default where no override is present. For example, line 94526 overrides Fist Wave (2005) to 340,000 and Haymaker (2036) to 280,000. Dump columns 12–14 store the three override lists in alternating skill ID and value pairs. The loader for custom damage caps uses the cap list's length but reads both ID and value from the **divider** list (`Battles/ScaledBattles.cs:149–218`). The 19 dump rows have null custom damage caps.
2. **Melee** starts at `T(max(1, min(cap, input / divider)))`. **Spell** starts at `1 + T(min(cap, T(input / divider)))`. A non-critical spell can start at cap + 1.
3. Apply the critical roll and cap described above. Then roll `R(D, T(D × (1 − range)))`. Melee enforces a minimum of 1 at this step. Spells rely on later checks. For a matching profile resistance against a mob, use `T(max(1,D × elementMultiplier))`. The element key comes from the spell, player's attack element or pet attribute. See `Battles/ScaledBattleUtils.cs:234–327,441–573`.
4. For buff and curse helpers, independently resolve their own skill-specific or default values, then `x = min(cap, input × multiplier)`. Return `R(T(x) × 100, T(x × (1 − range) × 100)) / 100.0`. The first bound truncates **before** multiplying by 100. See `Battles/ScaledBattles.cs:234–389` and `Battles/ScaledBattleUtils.cs:330–439`.

### Per-skill overrides in the dump

These custom damage divisors are given in **thousands**. For example, 135 means divide by 135,000. Column headers include the action IDs from `Enumerations.cs:458–543`.

| Profile | Haymaker 2036 | Qi Fist 2006 | Draco 2016 | Phoenix 2026 | Cash 2211 |
|---|---:|---:|---:|---:|---:|
| BiorobotJrSummon and BiorobotSummon | 135 | 150 | 190 | 225 | 245 |
| EccentricFinalPhase and EccentricPhase2 | 150 | 170 | 190 | 225 | 245 |
| SkySlug | 250 | 250 | 290 | 425 | 445 |
| Succubus and Succubus2And3 | 750 | 750 | 790 | 825 | 945 |
| Succubus4 and SuccubusShitBomb | 50 | 50 | 59 | 62 | 65 |
| Succubus5 | 22 | 22 | 24 | 24 | 24 |

The remaining exceptions use full values here. NewbieBosses has the two divisor overrides above and overrides the buff caps for Fury (2273) to 3.7 and Morale (2086) to 3. TekkenGiorpicy uses divisors 400,000, 600,000 and 800,000 respectively for Double, Triple and Quadruple Combo (2251–2253), and 1,000,000 for actions 2004–2006, 2014–2016, 2024–2026, 2034–2036, 2134, 2136, 2146, 2151, 2211–2213 and 2261–2263. See the profile rows above, especially lines 94526 and 94537. The loader skips skill IDs absent from its three enums.

### Scaled mob HP and reborn interaction

An absent profile gives 100 HP. A static profile returns base HP once (3 for the PwarField fallback and 100 for PwarBoss). Otherwise sum each participant's contribution. The separate heal helper returns 25 with no profile, otherwise 1 plus the sum of the same contributions, including for static profiles. See `Battles/ScaledBattleUtils.cs:20–150,191–229`.

```text
h = T(baseHP × max(1, T(playerLevel / 200) × level200Multiplier)
             × (1 + reborns × rebornMultiplier))
h *= T(1 + (maxCombo − 1) × comboMultiplier)
h += T(petCombo × baseHP × petMultiplier)
```

The level division is integer division. The combo factor is truncated before multiplying. `maxCombo` starts at 1. For Swordsman, Sword Sage, Axeman, Berserker, Blademan or Blade Master with Combo, use `clamp(2 + T(ComboLevel / 15), 2, 4)`. For a Beast Lord with Beast Lore ≥ 3 and a party, the code uses `min(1, partyPetCount)`, which can be zero. An equipped combat pet contributes 3 for Triple Combo Strike, 2 for Combo or 1 otherwise. Without a combat pet, `petCombo = 0`.

## Mob stats, turn order and status effects

- **Mob attributes** come from `ceil(level × statRatio)` for each of the six stats. The `mob_data` loader starts all six ratios at 1.2 and reads replacements if all six fields are populated. Damage is `2 × STR + 1`, hit is `5 × DEX + 7`, defense is `10 × CON + 1` and dodge is `DEX + LUK + level × (T(DEX/50) + T(LUK/50))`. See `Mobs/MobData.cs:22–95` and `Mobs/Mob.cs:79–120,136–176,220–251`.
- **Ordinary mob HP** starts at `T(CON × 1.25 × (level/2.75) + CON/1.5 + 2 × level + 46)`. Above level 80 the standard encounter method overwrites HP with `T(HP × (CON / (100 − 0.35 × level) + level/90.0))`. The six-ratio overload used directly instead ends at `T(HP × CON / (100 − 0.4 × level) + level/90.0)`. Scaled generation replaces HP separately. See `Mobs/Mob.cs:79–120,161–176,237–251,500–555`.
- **Mob action selection** gives a designated turn skill probability 1, or uses a valid integer SkillsChance from 1 to 100 divided by 100, defaulting to 0.5 for the special-skill branch. The ordinary magic-enabled branch chooses basic melee 80% of the time and otherwise selects eligible magic by element and level, with separate lists from level 51. See `Battles/Battle.cs:6323–6404` and `Skills/SkillUtils.cs:1715–2008`.
- **Initiative** snapshots current DEX (mob DEX) and normally inserts larger values first. Equal values retain insertion order. `firstSkill` inserts at the front. `USE_BATTLE_SKILL_SPEED_MODIFIERS` defaults to false. If enabled and both actions have entries, compare `DEX × (10.0 / penalty)`. If either lacks an entry the two temporary values both stay at 1. Examples are Charge 1, Critical Hit 12, Fireball 13 and Blizzard 14. See the [action speed table](action-speed.csv), `Core/Settings.cs:240`, `Skills/BattleActionSkills.cs:20–190` and `Battles/Battle.cs:617–643,1432–1483`.
- **Flee** uses `x = DEX / T(average living opponent DEX)` and `p = min(0.98, 0.05 + x/2)`. If that exceeds 0.75, replace it with `min(0.98, 0.75 + x/10)`. SureFlee gives 1. Eligible mobs at or below half HP can first attempt to run with probability `(maxHP − HP)/maxHP − 0.499`, then roll the DEX check. See `Battles/Battle.cs:3680–3729,4192–4223,5261–5289`.
- **Paralysis** is checked in `RunEvent` before ordinary action dispatch. ParalyzedCannotBreak blocks outright. Paralyzed rolls `value / 100`. ParalyzedSure3Turns requires a successful `min(0.5,value / 100)` roll and either active turns > 3 or PK. Fooled also suppresses this action path. Handlers calling the separate validators encounter different rules. There Paralyzed uses `min(0.5,value)`, the three-turn variant rolls at > 3 turns or in PK, and ParalyzeEccentric ends after > 2 turns. See `Battles/Battle.cs:3509,3552–3603,4403,5100` and `Skills/SkillUtils.cs:445–645`.
- **Silence** in spell validation rolls `min(0.5, 0.2 + 0.12 × casterINT)` to remove the effect and allow the action. At INT 3 it has reached the cap. This validator is also used by some non-spell actions, including Critical Hit. See `Skills/SkillUtils.cs:527–566` and `Scripts/Skills/ContainedSkills/CriticalHit.cs:37–54`.
