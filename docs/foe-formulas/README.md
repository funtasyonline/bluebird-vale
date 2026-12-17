# FOE formula reference

[Open the offline action browser and calculator](index.html). Search by name, ID, effect or formula, choose a category and select an action. **Include conditions** reveals branch checks around the calculations. **Show field values** switches between declared values and source identifiers. The Calculator tab covers XP, HP and MP growth, reborn, scaled critical hits and skill XP. It runs locally without a server.

This is a source review of `E:\FOE_LATEST`. File and line references in the reports and exports are relative to that directory. The server, client and database were not started. Local SQL snapshots were read as text. The review left the FOE source unchanged.

See [the Vale implementation](vale.md), [progression and XP settings](vale-progression.md) and [the 180-entry skill list](vale-skills.csv) for the cost, target and matching source of each class ability.

## Main findings

| Question | Finding | Where to look |
|---|---|---|
| How are enemies generated? | Each species has six growth rates. Vale increases ordinary HP after level 3 and smooths FOE’s level 81 jump. | [Enemy stats, levels and Vale balance](enemies.md) |
| How much MP does an action spend? | Fireball 15, Blizzard 35. Breaking Fist lists 10 and spends 20 on success. Map Recovery checks for 10 but deducts 20 or 30. | [MP, skill XP and conditions](skills.md) · [Action table](skills.csv) |
| What is the spell formula? | Each handler sets its own base expression, then applies further modifiers. Fireball and Blizzard both add a fixed 10% at the apparent random variation step. | [76 player battle spells](spell-formulas.csv) · [Shared combat calculations](combat.md) |
| How do critical hits work? | Critical Hit spends 50 MP and adds 5,000 to positive damage passing through the outgoing-effect helper. Scaled attacks separately roll `min(cap, base + LUK / divisor)`. | [Combat](combat.md) · [19 saved profiles and two fallbacks](crit-profiles.csv) |
| What does a level grant? | Three weighted random points and three spendable points by default. Permanent HP and MP growth uses the old level and current CON and INT after the random rolls. | [Player progression](progression.md) · [All 200 levels](progression-xp.csv) |
| What does reborn require? | With `r` prior reborns, the minimum level is `min(200,71 + 5r)` and the cost is `1,000,000 + 3,000,000r`. Reset values use the pre-reset stats and prior count. | [Reborn and reset formulas](progression.md) · [All 50 rituals](progression-reborn.csv) |
| What about pets and production? | Pets receive seven stat rolls per level. Work success begins at 30% plus three percentage points per level above the recipe, capped at 81% before guild, doll, title and blessing adjustments. | [Pets](pets.md) · [Vale companions](vale-pets.md) · [Work](work.md) |

## What's covered

The source project excludes ordinary script files from the core compile and copies them as content. The script compiler recursively enumerates the runtime Scripts directory (`FOE.csproj` and `ScriptCompiler.cs:228–237,910–946,1028–1044`). This review uses the top-level C# source tree and the **333 files under Scripts/Skills**. Generated copies under `bin`, `obj`, test outputs and old project backups were excluded from the action count.

| Source inspection | Result |
|---|---|
| 348 primary registration calls | 138 battle, 18 map, 49 pet battle, 5 pet map, 114 special and 24 turn-based calls. Five duplicate registry keys leave 343 distinct registry/key pairs. |
| 354 entries in the action table | The 348 calls plus one shared helper and five files without active handlers. One Pwar file registers 22 actions. Battle and map versions can share IDs. |
| Mana audit | 206 entries have a base MP value, including the literal 10 for Dark Ritual and the 25 MP balance check for Cart Pulling. `mp_on_use` records the local cost on the paying path. Early exits, extra costs and alternate targets matter. |
| XP verification | Character and skill recurrences exactly reproduce all 400 values across three local SQL dumps. Work costs have an exact fit through 200 and a lookup through 255. |
| Formula checks | 62 player spell expressions were checked at four sets of inputs against arithmetic extracted from the C# syntax trees. Other branches and control effects were inspected statically. The RNG helper was tested separately as documented in Combat. |

The browser extracts field initializers, expressions, branch checks and line numbers using Roslyn. It omits comments, messages, some bookkeeping, and code outside the selected files. Displayed substitutions are reading aids. C# types, order of operations and conditional execution remain authoritative. Multiple XP writes or MP lines can be alternatives. A blank cost means no value was identified, and zero means the inspected action has no local MP subtraction. The turn-order divisor is optional and disabled by default.

## Data and limits

- **Player and skill data** include the [75 spell teacher rows](spell-teachers.csv), [25 faith bonus bands](faith-bonuses.csv), [damage-to-XP thresholds](damage-xp.csv), [143 speed divisors](action-speed.csv) and [68 quest or object XP locations](progression-quest-xp.csv).
- **Pet data** include [growth weights](pets-growth.csv), [986 templates](pets-species.csv), [54 skill requirements](pets-teaching.csv) and [rare encounters](pets-rare.csv).
- **Work data** include [255 XP rows](work-xp.csv), [1,185 jobs](work-jobs.csv), [49 special rewards](work-rare.csv) and [4,860 equipment quality rows](work-quality.csv).
- **Unresolved cases** include five duplicate registration keys and [23 enum names without a matching registration](unmatched-actions.csv). Some are passive or handled elsewhere. The [skill report](skills.md) identifies the collisions, including two different implementations of Greater Healing Force. The exact handler loaded on a deployed server depends on initialization order.
- **Runtime settings** can differ from the snapshots. For example, one dump sets skill XP to 7× and another to 1.6×. The reports distinguish settings, table fits and executable logic. No live rates or observed cast outcomes are claimed. The review covers the requested gameplay systems and closely related mechanics. It does not certify every expression in unrelated quests, events, economy code or client binaries.

