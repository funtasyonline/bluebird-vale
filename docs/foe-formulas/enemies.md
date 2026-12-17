# Wild enemies in Bluebird Vale

All ten wild species use the ordinary FOE encounter calculation in [enemy_stats.gd](../../scripts/enemy_stats.gd). A captured companion uses [pet_stats.gd](../../scripts/pet_stats.gd) and its saved training progress. Nothing in a save needs conversion. The game has no runtime dependency on the FOE folder.

## Level and pack selection

FOE chooses enabled templates from the map area and adds bonus levels before generating stats. Gion map 10001 rolls one or two creatures. Each of its four areas has seven species with templates at levels 1, 2 and 3. The original map stays at those levels regardless of the traveler.

[Vale encounters](../../scripts/combat.gd) use these rules for repeat visits.

- Gion starts at levels 1–3. After traveler level 3 the window follows the traveler, ending at levels 193–195. At traveler level 81, for example, each enemy independently rolls 79, 80 or 81. The field supplies the first species. The second can be any of the seven, including a repeat.
- Bluebird uses the traveler’s level up to 195 and keeps its party-sized packs. A fixed encounter size selects a group at the traveler’s level up to 200.
- Dark Ritual adds five to each rolled level. Encounter levels stop at 200 even for Vale travelers above that. This keeps 195, the highest ordinary template level in the snapshot, available as a normal encounter and leaves room for the ritual. The pure stat helper supports the original unsigned byte range of 1–255.
- Each creature starts with full HP. Sprite variation has no effect on combat. The hover panel shows level, element and current and maximum HP. Capture thresholds, level-based costs, XP and coins read the spawned enemy.

Source paths are relative to `E:\FOE_LATEST`. See `Network/GameHandler.cs:1213–1217,1260–1278,1319–1354`, `Scripts/Skills/Spells/MapRelated/DarkRitual.cs:149–154`, `Mobs/MobTemplate.cs` and `Database/Scripts/foe_ruben-WIPES-DATA.sql:26223–26241,27454–27457,28867–28950,48629`.

## Growth rates

Multiply each column by the final level, then round each product up. The table follows Vale’s attribute order. Keep the double precision multiplication, including the original boundary where `ceil(1.1 × 50)` yields 56.

| Vale | FOE mob_data ID and name | STR | DEX | INT | CHA | LUK | CON |
|---|---|---:|---:|---:|---:|---:|---:|
| Earth Slime | 1 Mud Slime | 1.0 | 0.8 | 1.5 | 1.3 | 1.4 | 1.2 |
| Wood Rat | 2 Wood Rat | 0.9 | 1.5 | 1.4 | 1.1 | 1.1 | 1.2 |
| Water Spider | 3 Water Spider | 1.2 | 1.3 | 1.5 | 1.1 | 1.1 | 1.2 |
| Fire Beetle | 4 Red Beetle | 1.2 | 1.5 | 1.1 | 1.2 | 1.2 | 1.0 |
| Light Bull | 5 Cow | 1.8 | 0.8 | 1.0 | 1.4 | 1.0 | 1.4 |
| Metal Slug | 6 Slug | 1.2 | 1.0 | 1.2 | 1.0 | 1.4 | 1.4 |
| Dark Sheep | 7 Black Sheep | 1.2 | 1.1 | 1.2 | 1.4 | 1.2 | 1.1 |
| Dew Slime | 78 Slime | 1.1 | 1.0 | 1.4 | 1.3 | 1.2 | 1.3 |
| Clover Hare | 296 Wood Bunny | 1.3 | 1.4 | 1.3 | 1.0 | 1.1 | 1.3 |
| Cinder Fox | 828 Fox Ninja | 1.8 | 1.7 | 1.7 | 1.3 | 1.5 | 1.2 |

The first seven are the Gion rows. The last three are same-element matches for Vale’s older species. See `Database/Scripts/New modified table dumps/2025-02-09 mob_data.sql:47–53,124,342,874` and the matching `foe_ruben-WIPES-DATA.sql:27861–27867,27938,28156,28688`.

## HP and combat ratings

The following equations describe FOE. Let `L` be the rolled level. `T` truncates toward zero and `//` means integer division.

```text
HP      = T(1.25 × CON × (L / 2.75) + CON / 1.5 + 2 × L + 46)
if L > 80:
    HP  = T(HP × (CON / (100 − 0.35 × L) + L / 90))
damage  = 2 × STR + 1
hit     = 5 × DEX + 7
defense = 10 × CON + 1
dodge   = DEX + LUK + L × (DEX // 50 + LUK // 50)
```

The ordinary constructor calls `GenRandStats()`, which overwrites the earlier HP result from its six-ratio overload. Apply the level 81 multiplier **once**, to the truncated HP. Scripted bosses and FOE’s separate `Scaled` profiles have different rules. See `Mobs/Mob.cs:79–120,220–251,500–555` and `Mobs/MobData.cs:43–95`.

[Vale](../../scripts/enemy_stats.gd) uses the truncated base HP and applies one scale factor. It stays at 1 through level 3, increases linearly to 1.45 at 15 and stays there through 60. From 61 to 89 the weight of the FOE late multiplier is `(L − 60) / 30`, with the remaining weight on 1.45. At 90 and above the full late multiplier applies. Truncate the result once. These adjustments leave enemy offense, defense, and captured pets unchanged. The following HP values are for Vale.

| Level | Wood Rat HP | Light Bull HP | Wood Rat melee power | Light Bull melee power |
|---:|---:|---:|---:|---:|
| 1 | 50 | 50 | 8 | 10 |
| 24 | 622 | 706 | 50 | 94 |
| 50 | 2,246 | 2,585 | 96 | 186 |
| 80 | 7,387 | 9,197 | 173 | 382 |
| 81 | 7,849 | 9,762 | 176 | 391 |
| 100 | 17,092 | 21,881 | 241 | 580 |
| 195 | 203,437 | 267,135 | 1,059 | 3,452 |
| 200 | 229,223 | 301,449 | 1,139 | 3,770 |

## Damage in Vale

[Enemy melee power](../../scripts/enemy_combat.gd) starts at `D = 5 + damage`. Above level 50 add `T((D × A × 0.0004)²)`, using `A = L` through 100 and `A = L − 10` thereafter. Hit chance is `1.38 × hit / (hit + evasion)`, bounded to 5–95%. Element, position, status multipliers and a roll of 10–20% of the defender’s defense plus five determine the hit before local adjustments. See `Battles/Battle.cs:3753–3810,7490–7638` and `UserInfo.cs:3594–3652`.

Travelers now receive [permanent HP gains](vale-progression.md#character-growth) based on level and CON. Landed melee hits above level 50 use their full damage after defense. A pack larger than the party shares its damage budget. Guard, Armor, Soul and companion interception then apply. The seven Gion species use physical attacks. Only the three older species alternate with their local magic moves, using `6 + 2 × INT` before spell modifiers and resistance. FOE instead rolls for eligible spells on magic-enabled mobs (`Battles/Battle.cs:6368–6422`).

[Player abilities](vale.md) use the wild attributes for accuracy, spell resistance, defense, control and capture. Basic traveler attacks switch from apprentice damage to FOE physical damage at traveler level 10, retaining Vale’s flat Arms bonus. Ordinary swings use dodge from enemy level 10, or earlier when an accuracy modifier applies. Feint, Fire Bolt, borrowed magic and companion moves retain their own formulas.

### Damage checks against FOE

- **Accuracy.** Apply the minimum input rating before hit and dodge effects. Preserve fractional values until a modifier calls for truncation. Sure Hit overrides Mirage. Stun prevents acting and leaves evasion intact.
- **Physical effects.** Crit Hit adds 5,000 to positive physical damage before attack modifiers. Ordinary traveler swings and ordinary spells have no random luck-based critical. Vale retains the separate trained pet crit roll. FOE’s special scaled profiles have their own rules and are absent from these encounters.
- **Defense.** Defense, Defend and Sunder apply in sequence with integer truncation between steps. Counter skips the armor subtraction. An Armor pet adds a truncated CON bonus to twice the owner’s CON.
- **Shields.** On a normal block at Shield rank 30 or above, Shield Strike returns `8 × (20 + 2 × shield item level + 3 × Shield rank)`. A successful Protection intercept uses the original target’s damage. The protector can block it or take half, with no Shield Strike. See `Battles/Battle.cs:3857–3972`.
- **Spells.** Outgoing spell modifiers precede resistance. Incoming modifiers use the recipient’s status. Holy Blast checks the selected target’s defense status for the splash as well, using a neutral multiplier for a neighbor missing the effect. See `Skills/SkillUtils.cs` and `HolyBlast.cs:165–173`.

## Reproducing the balance checks

```powershell
& $godot --headless --script res://tests/enemy_stats.gd
& $godot --headless --script res://tests/enemy_combat.gd
& $godot --headless --script res://tests/enemy_balance.gd
```

The [balance test](../../tests/enemy_balance.gd) plays 16 seeds per opening species for three class paths across 14 traveler levels. Each traveler uses starter gear, a Metal Slug using basic attacks, two points per level in STR or INT and one in DEX. Eligible class trials are complete. These fixtures set school ranks to the traveler level up to rank 200. The level 999 case exercises an older save above the current cap. The script spends actual MP, selects the strongest living target and uses no healing items. It checks for stalled fights, opening defeats and paths losing more than half their fights at a sampled level.

| Traveler level | Soldier → Swordsman | Diviner → Mage | Journeyman → Martial Artist |
|---:|---:|---:|---:|
| 1 | 112/112 | 112/112 | 111/112 |
| 9 | 112/112 | 112/112 | 112/112 |
| 10 | 112/112 | 112/112 | 111/112 |
| 81 | 112/112 | 112/112 | 112/112 |
| 195 | 112/112 | 112/112 | 112/112 |
| 200 | 112/112 | 112/112 | 112/112 |

The seeded run produced 4,703 victories in 4,704 fights and zero first-turn defeats. The single defeat was a level 1 Journeyman. The promoted paths can still clear packs quickly with stronger techniques. These results depend on the selected skills, allocated points and companion. They do not establish a win rate for every build.
