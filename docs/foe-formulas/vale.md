# FOE formulas in Bluebird Vale

The [skill list](vale-skills.csv) maps all **180 class entries** to their Vale modules, costs, targets and FOE sources. Look up the stable Vale ID, especially for shared spells such as Giant Mallet. File references in the FOE columns start at `E:\FOE_LATEST`. Vale runs entirely from the Godot project.

| Match in the skill list | Entries | How Vale uses it |
|---|---:|---|
| Registered | 152 | The corresponding player handler supplies the formula or action rules. |
| Borrowed | 2 | Mage Combustion and Tunneling use the matching Priest handlers. |
| Map only | 2 | Innocent and Magnet also work in battle in Vale. Both last 1,200 seconds of active field time. |
| Vale fallback | 4 | Whip, Light Regeneration, Party Regeneration and Praying Shield have no matching registered player handler. They retain local effects. The Priest's Earth Regeneration has its own FOE formula. |
| Passive | 20 | Weapon training, defense, magic schools, trading, collecting and capture affect the associated actions directly. |

There are 150 traveler battle actions and 19 field actions. Nine work in both places. Companion actions have their own rules. Borrowed pet magic, Fire Bolt and Feint keep their local costs and base formulas. The apprentice Fire Bolt costs 3 MP and the Mage Fireball costs 15 MP.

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
| Prayer | Constant MP per tick | Pay one quarter of INT in HP. Each tick rolls 88–100% of one third of INT, truncates and adds 4% per point of equipped Prayer. Vale keeps six five-second ticks and pauses recovery in battle. |
| Capture | A weakened target was guaranteed | Leave one non-boss opponent. The three capsule limits are level 20, 40 and 60. Any remaining HP is eligible. A resisted attempt spends a turn. The capsule is consumed on success. |

The [wild enemy formulas](enemies.md) supply each target’s level, HP, attributes and combat ratings. From level 61 to 90, ordinary enemy HP gradually approaches the FOE high-level formula. Some advanced techniques still defeat a pack in one action, while the fixed FOE level penalty above 50 can push a low-tier spell down to 1 damage.

## Learning a technique

The [class book](../../scripts/skill_book.gd) previews locked techniques on each available path. The battle and shortcut menus only offer learned actions. Class changes still require traveler levels 10 and 60. An entry marked **Rank** checks the [trained school](vale-progression.md#training-a-school) before applying equipment bonuses. Entries marked **Lv.** check traveler level. See [the class metadata](../../scripts/class_skills.gd), [unlock rules](../../scripts/profession.gd) and [FOE teacher requirements](spell-teachers.csv).

| School | First training action | Examples of later unlocks |
|---|---|---|
| Element Control | Timber Strike | Fireball 12, Blizzard 24, Archmage Blood Boil 50, Ice Spike 56, Rock Spike 65 |
| Divine Guardianship | Healing Spring | Priest Tunneling 24, Pontifex Ice Spike 47, Wooden Skin 55 |
| Light Magic | Recovery | Revive 15, Rainbow Bridge 40, Rain of Grace 65 |
| Dark Magic | Curse | Poison 5, Dark Ritual 40, Super Burst 61 |
| Coin Strike | Cash | Cash Flow 15, CashRain 30 |
| Disguise | Fool | Innocent 15, Magnet 30 |
| Shield | Block an attack | Shield Strike 30 |

The [FOE rank table](progression-xp.csv) takes 203 school XP from rank 1 to 12, and 1,092,419 XP from 1 to 65. At 5× training XP, fourteen Timber Strike casts credited on victory give 210 XP. The seven advanced trainer schools use three grades tied to promotion, level milestones and Vale trials. Primal uses its Expert Animal Training grade. Trial credit survives an upgrade from a pre-v14 save even when the school needs more training. A shortcut that became rank-locked is cleared on migration.

Vale keeps local trials where FOE uses NPC quest chains. For example, the Meteor Blast and Super Burst school gates apply, but the original NPC quest-count, spell-list, reborn and faith requirements are outside the local class progression. See [the source notes](skills.md).

## Equipment, elements and resistance

- The [equipment table](../../scripts/foe_equipment.gd) joins 808 recipes to FOE GIDs. There are 807 Normal rating rows and 501 bonus pools with 5,420 choices. Agate Whip has a bonus pool but no verified Normal rating. The table uses the first Normal row for duplicate GIDs and maps shop lines by unique subtype and level. The three named shop specialties use their corresponding recipes.
- New crafts roll weapon hit and damage or armor class and defense. Bonus draws use the source order, priority slots and duplicate-type retries. Unsupported bonuses still occupy a draw. Older equipment and shop stock use the minimum ratings. Old pool rolls remain intact, including empty rolls. Vale's existing flat attributes and wear requirements remain in effect. Equipment quality tiers above Normal, durability, and refinement are outside this table.
- Physical attack element comes from the Arms pet, then the weapon, then the strongest positive faith. Physical defense uses the Armor pet, then the chest piece, then faith. Equal faith totals use FOE's Metal through Dark order. Saved points affect spell power and physical damage. New profiles start at zero and the FOE faith quest chain is absent. See `UserInfo.cs:4393–4504` and `Battles/Battle.cs:8028–8037`.
- Incoming spell resistance adds Soul INT × 0.0005 on an element match or × 0.0002 otherwise before the 12% cap. Gear resistance is a separate flat deduction. FOE reads the feet slot twice in this calculation (`Skills/SkillUtils.cs:1268–1423,2152–2234`). Bumper Doll and Lonely Bumper Doll share a one-hour effect that halves physical damage after effects and before defense (`Battles/Battle.cs:7596–7601`).

## How the rules fit Vale

- [Shared calculations](../../scripts/foe_formulas.gd) use the species growth curve for enemy attributes. Beastmasters and Beastlords with Ensnare get the specialist Beast Lore formula. Vale caps the ordinary CHA term at 1% before the health adjustment, including when enemy CHA truncates to zero. Other travelers use `min(0.01, 0.005 × traveler CHA / enemy CHA) × (1 − min(0.5, remaining HP fraction))`. Entrap divides target CHA by ten, truncating. Tame grants a three-turn stun. Its source handler never sets the separate Tamed flag checked in `Battles/Battle.cs:8474`.
- [Physical attacks](../../scripts/foe_physical.gd) and [damage spells](../../scripts/foe_spells.gd) preserve intermediate truncation and branch-specific behavior. Missing school affixes, faith, equipment level and weapon hit default to zero. Weapon damage defaults to 5 to cancel the FOE base offset. Fighting gloves count as weapons while unarmed. Regular attacks use the apprentice base until level 10. The active Magic pet's INT and matching element apply where the spell handler uses them.
- [Healing and status effects](../../scripts/foe_effects.gd) store full multipliers and tick counts. The code uses calculated Poison Cloud damage in place of the source's numeric caster ID. Strengthen retains the source's 1× cap. Greater Healing Force uses the named handler among the duplicate registrations. Rolls use Vale's RNG with conventional 0% and 100% endpoints.
- [Battle resolution](../../scripts/combat.gd) uses Vale's two ranks, selected target first and the existing local party. Travelers face the front row. Companion targets one selected pet. Friendly healing and revival use the supported traveler seats. PvP, scaled encounter profiles and equipment durability remain outside these rules.
- [Field actions](../../scripts/profession.gd) use Vale's local towns and travel marks. The field clock advances once per second. Each traversed navigation cell in the wild counts as one Picking step. Encounter charms adjust Vale's distance budget by 50% in either direction. Equipped Collecting contributes to party selection, Picking, and herb rolls. Better Loot increases base battle coins. Sora's resale price is capped at the purchase price to prevent unlimited resale profit.
- [Costs](../../scripts/class_skills.gd) follow successful FOE actions while retaining Vale's class, quest and gear gates. Test All Skills waives player and pet payments. It keeps target requirements, hit rolls, resistance and status expiry. [Existing travelers](vale-progression.md#loading-earlier-saves) retain their former skill ranks up to 200.

## Verification

Run the [class and skill checks](../classes.md#verification) from the repository root. The [shared formula tests](../../tests/foe_formulas.gd) cover modifiers, probability limits, resource boundaries and combat effects. Separate tests cover [physical techniques](../../tests/foe_physical.gd), [damaging spells](../../tests/foe_spells.gd) and [support and control](../../tests/foe_effects.gd). For the example in [the source notes](skills.md#reading-the-spell-formulas), Fireball and Blizzard reach 181 and 413 before resistance with 100 INT, rank 24, a neutral target, no Magic pet and an empty weapon slot.
