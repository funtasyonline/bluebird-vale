# Class paths and skills

## Testing all skills

**Test all skills** starts **Off**. To try every class, sign in to a local account, turn it **On** at server selection, then choose **SnowWhite** and create or continue a traveler. All 180 entries across 23 classes are available at level one, including quest techniques. Browsing leaves your class unchanged. Passives apply automatically.

1. Press **Ctrl+X** in the field. Select **Diviner → Mage** and drag **Fireball** or **Blizzard** to a traveler slot at the bottom right. You can also drag from the normal skills and spells tabs in Attributes.
2. In Gion or Bluebird Village, select **Diviner → Acolyte of Dark → Dark Ritual → Use in field** to start a battle. Use keys **1–8** or search the **Skill** and **Spell** menus. Choose a target and give your pet an order. There is no turn timer in test mode.
3. Try **Diviner → Prayer** outside battle. You can replay the blessing at full MP. All test casts are free, including pet commands. Equipment and progression checks are waived. Target rules still apply, so Revive needs a fallen ally and pet techniques need a pet.

The first test session for a slot starts from the regular traveler if one exists. Test travelers who haven't completed the opening errand start in Gion with their starter pet and chest rewards. Changes, hotbar assignments and mail use separate `skill_test_` save files. Later test sessions resume that copy. To return to your normal saves, switch **Test all skills** to **Off** before choosing SnowWhite. The selection lasts for that session. The launch default is `testing/all_class_skills` in [project.godot](../project.godot).

## Normal progression

Regular characters begin untrained. After the village quest, [Mae outside Gion Town Center](funtasy/training/mentor.webp) teaches **Impact** to a Warrior, **Fire Bolt** to a Diviner or **Feint** to a Journeyman. The save and skill tables use the key `Soldier` for Warrior. Apprentices retain their one technique until they qualify with [Orin in Bluebird](funtasy/training/guild.webp) at level 10 or later.

Open **Ctrl+X** in the field. Select a class on the left to see its skills on the right. Select a skill to see its cost, targets and next requirement. At level 10, use **Choose this class** and **Confirm**. The choice is permanent for that traveler. Return at level 60 to confirm the matching advanced class. Both promotions keep the skills you already learned.

| Start | Level 10 | Level 60 | What to try |
| --- | --- | --- | --- |
| Warrior | Axeman | Berserker | Break evasion with Windy Axe, then hit neighboring enemies with Axe Rain. |
| Warrior | Bladesman | Blade Master | Sweep a row with Lightning Blade. Prepare Crit Hit before a stronger attack. |
| Warrior | Swordsman | Swordsage | Use Flying Sword on one target or take a counter stance against a pack. |
| Journeyman | Beastmaster | Beastlord | Observe the pack, improve capture odds and coordinate attacks with your pet. |
| Journeyman | Martial Artist | Kung Fu Master | Unequip your weapon to use fist techniques. Heal with Force or Qi. |
| Journeyman | Trader | Merchant Prince | Earn more coins, bribe a foe, or spend coins to attack a row or pack. |
| Diviner | Acolyte of Light | Architect of Light | Heal a traveler, revive fallen allies and store destinations with Rainbow Bridge. |
| Diviner | Acolyte of Dark | Schemer of Darkness | Poison, paralyze, drain HP or call a stronger pack with Dark Ritual. |
| Diviner | Mage | Archmage | Choose an element and aim at a foe, a row or the entire pack. |
| Diviner | Priest | Pontifex | Protect the party, dispel effects on either side and regenerate HP. |

### Earth and Fire Temple lessons

Walk through the northwest exit of Gion to reach **Northern Grassland** or take the southern exit to **Southern Grassland**. The whole mouth of each road lets you cross in either direction. On the expanded map, select **Earth Temple** in the north or **Fire Temple** in the south to walk inside. Walk across the bottom doorway to return to the grassland.

Angelica teaches Earth magic and Fulami teaches Fire magic. The Mage and Archmage classes train Element Control. The Priest and Pontifex classes train Divine Guardianship. Each witch lists spells for your class path, including the ranks and promotions needed for later spells. Quest rewards still require their original quests.

The [Diviner spell list](fl1/index/skills.jsonl) and [temple guide](fl1/data/general.jsonl) provide the class, element and rank requirements. The following bonuses are specific to this project.

- **Learn** grants the remaining school experience for a spell when you are one rank short. For example, a Mage with Element Control 11 can study Fireball to reach rank 12. The normal rank unlocks still work, including other spells at the same rank.
- **Practice** grants 10% of the current rank’s experience cost for an already learned spell, rounded to the nearest whole point with a minimum of one.
- Each spell allows one lesson per traveler, either Learn or Practice. The lesson is saved along with the school experience. All-skills test characters already know every spell and skip training.

### Wild capture

Every class can use an inventory capsule after hatching the starter egg. [Capsule levels](https://wmomusic.org/fl1/Ironwolves2020/Guides/oldbeastmasterguide.php) set the highest eligible pet level at 20, 40 and 60. Any class can call and train pets. Beastmaster and Beastlord retain their taming skills and optional quest.

Leave one eligible creature alive. Select **F9** and hover over the target for a preview. At equal CHA and half HP, a Beastmaster with the minimum Beast Lore factor has a 30% chance, compared with 0.25% for an ordinary traveler. Ensnare is the Beastmaster passive that activates the Beast Lore formula. Beastlords retain it. Entrap reduces the target’s CHA by 90% for the capture roll. Tame stuns the target for three turns. Ordinary classes stay at or below 0.5% at half or full HP and below 1% even at 1 HP, including after Entrap. Choose Defend for the pet to avoid an attack if the attempt fails. A successful catch consumes one capsule and keeps the wild level. Use **P → Skills** to find the [pet teacher](foe-formulas/vale-pets.md#pet-teachers) and the level your pet needs for each lesson.

## Using a technique

[Watch Fireball and Blizzard in battle](funtasy/mage-spells.mp4) or see the [Mage icons and spell costs](mage-spells.md).

- **In battle** press **F6** or select **Skill** or **Spell**. Scroll or use the arrow keys. Point at an enemy to preview a row or nearby targets. For single-target support, select a traveler or pet from the list. **Esc** cancels a choice. The traveler and Combat pet must both commit before costs are deducted.
- **In the field** select **Use in field**. Town Portal offers Town Center, Gion and Bluebird Village. Rainbow Bridge stores three positions with **Set here**. Marking is free. Dark Ritual starts an encounter in Gion or Bluebird with enemies five levels stronger.
- **Shortcuts** use the traveler bar at the bottom right. [Drag a learned skill or spell](funtasy/skill-drag.png) from its row or detail card onto a slot. Dropping replaces the assignment without casting. Right-click a filled slot to clear it. Press **1–8** to use it. Assignments made in battle save when you return to the field. Passive skills apply automatically.
- **[Prayer](funtasy/prayer.mp4)** is a Diviner skill for use outside battle only. When MP is missing, use the field button or saved shortcut to bow as two angels descend. Prayer spends one quarter of INT in HP once. Each of up to six ticks restores 88–100% of one third of INT, rounded down. The shortcut dims and recovery pauses during combat. Recovery resumes in the field.
- **Equipment** comes from the Armory or crafting. The starter weapon serves as the appropriate class weapon after promotion and keeps its existing model. Crafted weapons must match the technique. Equip a shield to block. Leave the weapon slot empty for fist techniques.
- **Trading** uses the same coins as Gion errands. Visit Sora in Bluebird Village to buy herbs or sell extras beyond the healer’s reserve. Bargaining improves both prices. Innocent and Magnet change wild encounter frequency for 20 minutes of active field time.

See the [skill and spell icon style guide](skill-icons.md) for artwork references and import settings.

## Rank and quest rules

The book shows the required traveler level for each ability. [School ranks](foe-formulas/vale-progression.md#training-a-school) rise separately through battle use. Whip requirements check the trained Whip rank. Each entry also requires its listed class. A level 53 Archmage spell therefore requires the level 60 promotion. For a skill marked **Quest**, check its lock text in the book. Win a battle using **Nightmare** as a level 15 or higher Acolyte of Dark or Schemer of Darkness to unlock **Chaos Gate**. Travelers who earned it under the previous ten-seal rule keep it. For other quest techniques, win a fight using the indicated move after reaching the required class and level. For example, a Schemer of Darkness learns Weakness by winning with Poison Cloud at level 65 or higher.

The [Soldier](https://wmomusic.org/fl1/fl1global/Skill_Pages/skills-soldier.php), [Journeyman](https://wmomusic.org/fl1/fl1global/Skill_Pages/skills-journeyman.php) and [Diviner](https://wmomusic.org/fl1/fl1global/Skill_Pages/skills-diviner.php) tables supply 178 class entries, including separate versions of shared spells. The local C# spell handlers and teacher tables also supply Priest Town Portal and Pontifex Flame Blast. Guide ranks control unlocking. Successful FOE cast costs apply where a corresponding action exists. The [catalog](../scripts/class_skills.gd) distinguishes the two Burning Blade entries by class and cost.

[Warrior playback](../scripts/warrior_cast.gd) moves the fighter into contact and alternates the swing direction for each combo. The animation completes even if the resolver ends a combo on a knockout. The final damage result appears with the last swing and the extra motion deals no further damage.

[Spell art](../scripts/spell_art.gd) uses the same impact timings as the combat events. Light spells use crosses, wings and halos. Dark spells draw chains, eyes, horns and draining wisps. The five elemental schools use different shapes and motion. Higher ranks add local light and detail. Fireball, Blizzard and Prayer retain their own choreography.

The [FOE implementation notes](foe-formulas/vale.md) explain damage, healing, status effects and the remaining Vale mechanics. The [skill list](foe-formulas/vale-skills.csv) links each class entry to its source. The game uses the maps, species and local party snapshots available here. Field heals affect the active traveler. Party effects in combat apply to the current encounter and leave other save slots unchanged. Enemies that flee pay no rewards. Online and PvP rules are outside this build.

## Verification

Run the following from the repository root with Godot 4.8 available as `godot`. Tests create disposable travelers.

```powershell
godot --headless --import
foreach ($test in 'training_and_effects','foe_formulas','foe_physical','foe_spells','foe_effects','skill_testing','skill_testing_battle','skill_testing_field','skill_testing_ui','skill_catalog','skill_execution','class_rules','skill_book','skill_menu','skill_field','skill_icons','skill_drag','prayer_preview','mage_playback') {
    godot --headless --fixed-fps 60 --script "res://tests/$test.gd"
    if ($LASTEXITCODE) { throw "$test failed" }
}
```
