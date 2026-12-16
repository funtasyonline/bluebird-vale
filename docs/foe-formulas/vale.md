# FOE formulas in Bluebird Vale

The [skill list](vale-skills.csv) maps all **180 class entries** to their Vale modules, costs, targets and FOE sources. Look up the stable Vale ID, especially for shared spells such as Giant Mallet. File references in the FOE columns start at `E:\FOE_LATEST`. Vale runs entirely from the Godot project.

| Match in the skill list | Entries | How Vale uses it |
|---|---:|---|
| Registered | 152 | The corresponding player handler supplies the formula or action rules. |
| Borrowed | 2 | Mage Combustion and Tunneling use the matching Priest handlers. |
| Map only | 2 | Innocent and Magnet also work in battle in Vale. Both last 1,200 seconds of active field time. |
| Vale fallback | 4 | Whip, Light Regeneration, Party Regeneration and Praying Shield have no matching registered player handler. They retain local effects. The Priest's Earth Regeneration has its own FOE formula. |
| Passive | 20 | Weapon training, defense, magic schools, trading, collecting and capture affect the associated actions directly. |

There are 150 battle actions and 19 field actions. Nine work in both places. The 20 named moves of Vale's ten companion species, borrowed pet magic, Fire Bolt and Feint have no direct match in the FOE player catalog. They keep their local costs and base formulas. The 3 MP apprentice Fire Bolt is distinct from the 15 MP Mage Fireball.

## What changes in play

| Action | Previous Vale behavior | Current behavior |
|---|---|---|
| Fireball and Blizzard | Generic spell power × 1.3 or × 1.65 | Each has its own INT and Element Control expression. Each target gets a hit check, elemental adjustment and resistance. The apparent variation in both source handlers always adds a truncated 10%. |
| Crit Hit | Doubled damage for the next attack | Pay 50 MP for a flat 5,000 added to positive physical damage before other outgoing effects. Three ticks include the casting turn. The scaled-battle LUK roll is separate and does not apply to ordinary Vale battles. |
| Recovery | 10 MP in both contexts | 10 MP in battle, 20 MP in the field. Field healing uses the active traveler. |
| Acceleration, Breaking Fist, Fist Bust | 5, 10, 25 MP | 10, 20, 50 MP. Vale checks the full cost before deducting it once. Rejected orders keep all resources. |
| Whirlpool | 15 MP | A Mage with at least 30 MP spends 30. Otherwise the cost is 15, including the Priest and promoted paths. |
| Cash, Cash Flow, CashRain | 500, 1,000, 2,000 coins | 100 on a successful Cash hit, 500 for a row and 1,000 for the whole pack. Cash still spends MP on a miss. |
| God of Beast Impact and Merge | Fixed 500 traveler HP for Impact, no pet charge for Merge | Impact takes up to 250 traveler HP. Merge takes up to 500 combat pet HP. Both leave at least 1 HP at payment. |
| Prayer | Constant MP per tick | Pay one quarter of INT in HP. Each tick rolls 88–100% of one third of INT, truncated. Vale keeps six five-second ticks and pauses recovery in battle. |
| Capture | A weakened target was guaranteed | The HP threshold still gates the attempt. Hover shows the chance for eligible targets. CHA, Beast Lore, current HP, Entrap and Tame affect the roll. A resisted attempt uses a stone and a turn. |

The [wild enemy formulas](enemies.md) supply each target’s level, HP, attributes and combat ratings. HP jumps at level 81. Some advanced techniques still defeat a pack in one action, while the fixed FOE level penalty above 50 can push a low-tier spell down to 1 damage.

## How the rules fit Vale

- [Shared calculations](../../scripts/foe_formulas.gd) use the [trained school rank](vale-progression.md#training-a-school) for leveled abilities. A catalog row's level requirement still applies to the traveler. Enemy INT, CHA, DEX, LUK and CON use the species growth curve at the wild creature's level. Each spell uses the active Magic pet's INT and matching element where applicable.
- [Physical attacks](../../scripts/foe_physical.gd) and [damage spells](../../scripts/foe_spells.gd) preserve intermediate truncation and branch-specific behavior. Equipment already grants flat attributes. Missing school affixes, faith, equipment level and weapon hit default to zero. Weapon damage defaults to 5 to cancel the FOE base offset. Unarmed training uses the glove coefficients. Travelers use the apprentice attack curve until level 10. From 10 they use FOE’s ordinary attack and defense calculations, with the existing Vale Arms bonus.
- [Healing and status effects](../../scripts/foe_effects.gd) store full multipliers and tick counts. The code uses calculated Poison Cloud damage in place of the source's numeric caster ID. Strengthen retains the source's 1× cap. Greater Healing Force uses the named handler among the duplicate registrations. Rolls use Vale's RNG with conventional 0% and 100% endpoints.
- [Battle resolution](../../scripts/combat.gd) uses Vale's two ranks, selected target first and the existing local party. Travelers face the front row. Companion targets one selected pet. Friendly healing and revival use the supported traveler seats. PvP, scaled encounter profiles and equipment durability remain outside these rules.
- [Field actions](../../scripts/profession.gd) use Vale's local towns and travel marks. The field clock advances once per second. Each traversed navigation cell in the wild counts as one Picking step. Encounter charms adjust Vale's distance budget by 50% in either direction. Collecting uses the existing local coin and herb rewards. Sora's resale price is capped at the purchase price to prevent unlimited resale profit.
- [Costs](../../scripts/class_skills.gd) follow successful FOE actions while retaining Vale's class, quest and gear gates. Test All Skills waives player and pet payments. It keeps target requirements, hit rolls, resistance and status expiry. [Existing travelers](vale-progression.md#loading-earlier-saves) retain their former skill ranks up to 200.

## Verification

Run the [class and skill checks](../classes.md#verification) from the repository root. The [shared formula tests](../../tests/foe_formulas.gd) cover modifiers, probability limits, resource boundaries and combat effects. Separate tests cover [physical techniques](../../tests/foe_physical.gd), [damaging spells](../../tests/foe_spells.gd) and [support and control](../../tests/foe_effects.gd). For the example in [the source notes](skills.md#reading-the-spell-formulas), Fireball and Blizzard reach 181 and 413 before resistance with 100 INT, rank 24, a neutral target, no Magic pet and an empty weapon slot.
