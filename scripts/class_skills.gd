extends RefCounted
## One entry per class and technique. IDs stay stable across display-name changes.
## Unlock ranks follow the Soldier, Journeyman and Diviner tables at
## https://wmomusic.org/fl1/fl1global/Skill_Pages/skills-{soldier,journeyman,diviner}.php
## Cast costs follow FOE's successful player actions. See docs/foe-formulas/vale.md.

const PATHS = {
	"Soldier": {
		"Axeman":"Berserker", "Bladesman":"Blade Master", "Swordsman":"Swordsage"
	},
	"Journeyman": {
		"Beastmaster":"Beastlord", "Martial Artist":"Kung Fu Master", "Trader":"Merchant Prince"
	},
	"Diviner": {
		"Acolyte of Light":"Architect of Light", "Acolyte of Dark":"Schemer of Darkness",
		"Mage":"Archmage", "Priest":"Pontifex"
	}
}

const TARGETS = {
	"self":"Self", "enemy":"One enemy", "row":"Enemy row", "all":"All enemies",
	"near":"Nearby enemies", "three":"Three enemies", "ally":"One ally", "party":"Party",
	"fallen":"Fallen ally", "fallen_party":"Fallen allies", "pet":"Your pet",
	"any_pet":"One pet", "pets":"Party pets", "any":"Ally or enemy"
}

static var _catalog := {}

# SkillContainer.cs:39–48. These grades advance through trainer milestones
# (Buliloya.cs:120–134, Yarex.cs:34–46 and the Goldburg trainers), never
# through the XP ranks of the underlying weapon and support schools.
const TRAINERS := {
	"Advanced Axe":["axe_rain","axe_flash","haymaker"],
	"Advanced Blade":["blade_wave","air_blade","phoenix"],
	"Advanced Sword":["quaker","air_sword","draco"],
	"Advanced Fist":["fist_bust","fist_wave","qi_fist"],
	"Advanced Qi":["qi_flow","qi_heal","morale"],
	"Expert Beast Lore":["","spur","merge"],
	"Expert Animal Training":["synchron","primal","unleash"]
}

static func trainer_rank(p, school: String) -> int:
	if p.testing_skills(): return 3
	var rank := 0
	for id in TRAINERS[school]:
		if id != "":
			var row := get_skill(id)
			if p.level < row.rank or (row.quest and id not in p.trials): break
		rank += 1
	return rank

static func all() -> Dictionary:
	if _catalog.is_empty():
		var book := new()
		book._soldier()
		book._journeyman()
		book._diviner()
		_catalog.make_read_only()
	return _catalog

# Resolve context-dependent FOE debits once, before any cast side effects.
static func mana(p, row: Dictionary, field := false) -> int:
	if p.testing_skills(): return 0
	if field and row.get("effect","") == "recovery": return 20
	if not field and row.get("effect","") == "whirlpool" and p.current_class() == "Mage" and p.mp >= 30:
		return 30
	return row.mp

static func health(p, row: Dictionary) -> int:
	if p.testing_skills(): return 0
	if row.get("effect","") == "god_of_beast_impact": return clampi(p.hp - 1,0,row.hp)
	return row.hp

static func get_skill(id: String) -> Dictionary:
	return all().get(id,{})

# Use the published Diviner lists (docs/fl1/index/skills.jsonl), including
# class-specific copies. Trial rewards still come from their original quests.
static func temple_spells(element: String, path: String) -> Array[Dictionary]:
	var spells:Array[Dictionary]=[]
	if element=="Light":
		if path!="Acolyte of Light": return spells
	elif element not in ["Earth","Fire"] or path not in ["Mage","Priest"]: return spells
	for row in all().values():
		if row.element!=element or row.kind!="spell" or row.quest: continue
		if row.job in [path,PATHS.Diviner[path]]: spells.append(row)
	return spells

# The builder keeps the printed order and shares spell definitions without
# giving a Priest access to Mage-only spells (or vice versa).
var _job: String
var _group: String
var _element: String

func _course(job: String, group: String, element := "") -> void:
	_job = job
	_group = group
	_element = element

func _add(id: String, title: String, rank: int, mp: int, target: String, description: String, options := {}) -> void:
	var use: String = options.get("use","battle")
	var kind := "skill" if _element.is_empty() else "spell"
	var row := {
		"id":id, "name":title, "job":_job, "group":_group, "rank":rank, "element":_element,
		"kind":"passive" if use == "passive" else kind, "use":use, "target":target,
		"mp":mp, "hp":options.get("hp",0),
		# Negative costs scale with the level of the selected enemy.
		"coins":options.get("coins",0), "quest":options.get("quest",false),
		"requires":options.get("requires",""), "captures":options.get("captures",0),
		"whip_rank":options.get("whip_rank",0), "description":description, "effect":options.get("effect",id)
	}
	_store(row)

func _passive(id: String, title: String, description: String, rank := 1) -> void:
	_add(id,title,rank,0,"self",description,{"use":"passive"})

func _shared(source: String, rank := 0) -> void:
	var row: Dictionary = _catalog[source].duplicate()
	row.id = _job.to_snake_case() + "_" + source
	row.job = _job
	row.group = _group
	if source == "whirlpool": row.description = "Try to wash one non-boss foe out of battle."
	if rank > 0: row.rank = rank
	_store(row)

func _store(row: Dictionary) -> void:
	assert(not _catalog.has(row.id), "Duplicate skill " + row.id)
	# SpellTeachers.cs:150–228 and the cast checks in Scripts/Skills/Spells
	# (e.g. Bloodboil:44, IceSpike:45, RockSpike:45). Shared variants use
	# the recipient class's school. Unmatched Vale spells keep level gates.
	row.rank_school = ""
	if row.kind == "spell" and row.id not in ["regeneration","party_regeneration","praying_shield","chaos_gate","tunneling"]:
		row.rank_school = row.group.to_snake_case()
	# ContainedSkills/CashFlow.cs:33, CashRain.cs:33, MapRelated/Magnet.cs
	# and Innocent.cs:27 read the base school. Advanced trainer levels are
	# separate from XP ranks (SkillContainer.cs:39–48).
	if row.id in ["shield_strike","cash_flow","cash_rain","innocent","magnet"]:
		row.rank_school = row.group.to_snake_case()
	row.trainer_rank = 0
	if row.group in TRAINERS:
		row.trainer_rank = maxi(1,1 + TRAINERS[row.group].find(row.id))
	row.make_read_only()
	_catalog[row.id] = row

func _soldier() -> void:
	_course("Soldier","Combo")
	_add("double_combo","Double Combo",1,10,"enemy","Strike one foe twice.")
	_add("triple_combo","Triple Combo",15,15,"enemy","Strike one foe three times.")
	_add("quadruple_combo","Quadruple Combo",30,20,"enemy","Strike one foe four times.")
	_course("Soldier","Impact")
	_add("impact","Impact",1,10,"enemy","Strike a foe and lower its evasion.")
	_add("rush","Rush",20,15,"enemy","Rush a foe and try to stun it.")
	_add("charge","Charge",40,20,"enemy","Charge a foe for a chance to stun it.")
	_course("Soldier","Shield")
	_passive("block","Block","A shield can stop an incoming hit.")
	_add("protection","Protection",15,5,"ally","Try to intercept a physical attack on another traveler.")
	_passive("shield_strike","Shield Strike","At Shield rank 30, a normal block hurts the attacker.",30)

	_course("Axeman","Axe")
	_passive("axe_skill","Axe Skill","Deal more damage with an axe.")
	_add("windy_axe","Windy Axe",15,10,"enemy","Hit hard and lower the target’s evasion.")
	_add("thunder_axe","Thunder Axe",30,15,"enemy","Smash through a foe’s guard and sharply reduce evasion.")
	_course("Berserker","Advanced Axe")
	_add("axe_rain","Axe Rain",60,40,"near","Strike a row and the foe opposite the target.")
	_add("axe_flash","Axe Flash",65,60,"enemy","Stun a foe even if the heavy strike misses.",{"quest":true})
	_add("haymaker","Haymaker",70,60,"enemy","Strike through defense and resistance.",{"quest":true})
	_course("Berserker","Special")
	_add("sure_hit","Sure Hit",60,25,"self","Guarantee eligible strikes for three turns including this one.")

	_course("Bladesman","Blade")
	_passive("blade_skill","Blade Skill","Deal more damage with a blade.")
	_add("lightning_blade","Lightning Blade",15,10,"row","Cut across one enemy row.")
	_add("slashing_blade","Slashing Blade",30,15,"row","Sweep a stronger cut across one enemy row.")
	_course("Blade Master","Advanced Blade")
	_add("blade_wave","BladeWave",60,25,"enemy","Focus a powerful slash on one foe.")
	_add("air_blade","AirBlade",65,35,"row","Cut a path through an entire row.",{"quest":true})
	_add("phoenix","Phoenix",70,40,"row","Strike a row with high power and accuracy.",{"quest":true})
	_course("Blade Master","Special")
	_add("crit_hit","Crit Hit",60,50,"self","Add 5,000 to each positive physical hit for three turns including this one.")

	_course("Swordsman","Sword")
	_passive("sword_skill","Sword Skill","Deal more damage with a sword.")
	_add("flying_sword","Flying Sword",15,10,"enemy","Double the initial power of a sword strike.")
	_add("windy_sword","Windy Sword",30,20,"enemy","Triple the initial power of a sword strike.")
	_course("Swordsage","Advanced Sword")
	_add("quaker","Quaker",60,25,"near","Strike up to three neighboring columns.")
	_add("air_sword","Air Sword",65,20,"near","Strike up to three foes in the same row.",{"quest":true})
	_add("draco","Draco",70,40,"near","Strike a foe and its neighbors. The main target cannot dodge.",{"quest":true})
	_course("Swordsage","Special")
	_add("counter","Counter",60,50,"self","Add 2,000 evasion and bypass physical defense for three turns.")

func _journeyman() -> void:
	_course("Journeyman","Speed")
	_add("acceleration","Acceleration",1,10,"self","Improve accuracy for 3 to 6 turns.")
	_add("illusion","Illusion",15,10,"self","Improve evasion for 3 to 6 turns.")
	_add("mirage","Mirage",30,20,"self","Evade physical attacks for this turn.")
	_course("Journeyman","Dodge")
	_add("play_dead","Play Dead",1,5,"self","Escape alone for free or try to hide while allies fight.")
	_add("hide","Hide",15,10,"self","Escape alone for free or try to hide until your next action.")
	_add("invisibility","Invisibility",30,15,"self","Escape alone for free or try to hide for 6 to 7 turns.")

	_course("Beastmaster","Fist")
	_passive("beastmaster_fist","Fist","Improve the power of unarmed attacks.")
	_course("Beastmaster","Whip")
	_passive("whip_skill","Whip","Deal more damage with a whip.")
	_course("Beastmaster","Beastlore")
	_passive("ensnare","Ensnare","Use Beast Lore and CHA for at least 30% catch odds on eligible beasts.")
	_add("observe","Observe",15,5,"all","Inspect enemy HP for ten turns.")
	_add("entrap","Entrap",30,10,"enemy","Reduce one foe’s CHA by 90% for capture rolls.")
	_course("Beastmaster","Animal Training")
	_add("whip","Whip",1,5,"pet","Sharpen your pet’s aim and evasion.")
	_add("strengthen","Strengthen",15,10,"pet","Set pet attack power to 1× for 4 to 7 turns.")
	_add("companion","Companion",30,5,"any_pet","Sharpen a party pet’s aim and evasion.")
	_course("Beastlord","Expert Animal Training")
	_add("tame","Tame",60,15,"enemy","Stun a beast for three turns to attempt captures safely.")
	_course("Beastlord","Expert Beast Lore")
	_add("spur","Spur",63,45,"any_pet","Boost one party pet’s attacks based on CHA and rank.")
	_add("merge","Merge",68,30,"all","Combine forces with your pet. Costs up to 500 pet HP, leaving 1 HP.",{"quest":true})
	_course("Beastlord","Expert Animal Training")
	_add("synchron","Synchron",60,40,"enemy","Coordinate a powerful, accurate strike with your pet.")
	_add("primal","Primal",65,5,"pets","Raise accuracy and evasion for every party pet.")
	_add("unleash","Unleash",70,60,"all","Call the party pets to strike random foes.",{"quest":true})
	_course("Beastlord","Expert Whip")
	_add("god_of_beast_impact","God of Beast Impact Skill",80,60,"all","Strike all foes for up to 250 HP. Keep 1 HP.",
		{"hp":250,"requires":"merge","whip_rank":50})

	_course("Martial Artist","Fist")
	_passive("fist","Fist","Improve the power of unarmed attacks.")
	_add("breaking_fist","Breaking Fist",15,20,"enemy","Land a stronger, more accurate unarmed blow.")
	_add("smashing_fist","Smashing Fist",30,15,"enemy","Punch one foe and strike a random second foe if present.")
	_course("Martial Artist","Force")
	_add("lesser_healing_force","Lesser Healing Force",1,5,"self","Recover a little HP.",{"use":"both"})
	_add("healing_force","Healing Force",15,10,"self","Recover a moderate amount of HP.",{"use":"both"})
	_add("greater_healing_force","Greater Healing Force",30,20,"self","Recover a large amount of HP in combat.")
	_course("Martial Artist","Fighting Will")
	_add("concentration","Concentration",1,5,"self","Improve your accuracy and evasion.")
	_add("rage","Rage",15,10,"self","Raise your attack and accuracy.")
	_add("fury","Fury",30,20,"self","Raise both attack and defense.")
	_course("Kung Fu Master","Advanced Fist")
	_add("fist_bust","FistBust",60,50,"enemy","Throw a powerful punch that cannot miss.")
	_add("fist_wave","FistWave",63,35,"enemy","Strike the target and up to six additional foes.")
	_add("qi_fist","Qi Fist",68,50,"enemy","Strike up to six foes with advanced fist techniques.",{"quest":true})
	_course("Kung Fu Master","Advanced Qi")
	_add("qi_flow","Qi Flow",60,15,"self","Turn mana into health during battle.")
	_add("qi_heal","Qi Heal",65,15,"self","Turn mana into health outside battle.",{"use":"field"})
	_add("morale","Morale",70,45,"party","Boost travelers’ attacks for four turns, including this one.",{"quest":true})

	_course("Trader","Fist")
	_passive("trader_fist","Fist","Improve the power of unarmed attacks.")
	_course("Trader","Advanced Accounting")
	_passive("abacus","Abacus","Improve abacus attacks and CashRain damage.")
	_course("Trader","Trading")
	_add("bribe","Bribe",1,5,"enemy","Pay 20 coins per enemy level. The foe avoids you for 6–8 turns if another target is visible.",{"coins":-20})
	_add("treachery","Treachery",15,10,"enemy","Pay 40 coins per enemy level. The foe has a 65% chance to strike an ally for 10–12 turns.",{"coins":-40})
	_passive("bargaining","Bargaining","Buy for less and sell for more.",30)
	_course("Trader","Collecting")
	_passive("fortuna","Fortuna","Gain 5% more battle coins plus 1% per rank, up to 50%.")
	_passive("looting","Looting","Roll for an Apple after battle based on luck and rank.",15)
	_passive("picking","Picking","Sometimes find supplies while traveling.",30)
	_course("Merchant Prince","Coin Strike")
	_add("cash","Cash",1,20,"enemy","Hurl 100 coins at one foe. Pay only on a hit.",{"coins":100})
	_add("cash_flow","Cash Flow",15,50,"row","Spend 500 coins to hit a row.",{"coins":500})
	_add("cash_rain","CashRain",30,100,"all","Spend 1,000 coins to hit every foe.",{"coins":1000})
	_course("Merchant Prince","Disguise")
	_add("fool","Fool",1,40,"enemy","Distract a foe for one turn.")
	_add("innocent","Innocent",15,50,"self","Reduce wild encounters for 20 minutes.",{"use":"both"})
	_add("magnet","Magnet",30,50,"self","Attract more wild encounters for 20 minutes.",{"use":"both"})

func _diviner() -> void:
	_course("Diviner","Diviner")
	_passive("magic_wand","Magic Wand","Increase physical damage with a wand.")
	_add("prayer","Prayer",1,0,"self","Spend a quarter of INT in HP. Restore MP over 30 seconds.",{"use":"field"})
	_course("Acolyte of Light","Light Magic")
	_passive("light_magic","Light Magic","Strengthen Light magic.",10)
	_course("Acolyte of Light","Light Magic","Light")
	_add("recovery","Recovery",1,10,"ally","Restore HP to one traveler. Costs 20 MP in the field.",{"use":"both"})
	_add("bless","Bless",5,8,"ally","Improve an ally’s combat abilities.")
	_add("bridge_of_light","Bridge of Light",10,10,"self","Return home.",{"use":"field"})
	_add("revive","Revive",15,30,"fallen","Revive a fallen ally and restore HP based on INT and rank.")
	_add("regeneration","Regeneration",15,40,"ally","Restore HP to one traveler each round.")
	_add("holy_word","Holy Word",20,20,"enemy","Strike one foe with light, especially effective against Dark.")
	_add("holy_light","Holy Light",25,50,"party","Raise the party’s evasion.")
	_add("guardianship","Guardianship",30,10,"ally","Remove harmful effects from one traveler.")
	_add("blade_in_faith","Blade in Faith",35,70,"party","Improve the party’s accuracy.")
	_add("rainbow_bridge","Rainbow Bridge",40,40,"self","Travel to one of three marked locations.",{"use":"field"})
	_add("holy_glow","Holy Glow",45,20,"ally","Restore more HP to one traveler.",{"use":"both"})
	_add("holy_blast","Holy Blast",45,25,"near","Hit a foe and its neighbors with divine energy.")
	_course("Architect of Light","Light Magic","Light")
	_add("miracle","Miracle",50,40,"ally","Restore a large amount of HP to one traveler.",{"use":"both"})
	_add("cherubic_chorus","Cherubic Chorus",55,150,"party","Heal every traveler in your party.",{"use":"both"})
	_add("holy_ghost","Holy Ghost",60,70,"party","Bless the entire party.")
	_add("holy_star","Holy Star",60,200,"fallen_party","Revive fallen travelers and restore HP.",{"quest":true})
	_add("angels_call","Angel’s Call",60,120,"fallen","Revive an ally at full HP.",{"quest":true})
	_add("rain_of_grace","Rain of Grace",65,175,"all","Smite all foes and restore HP to the party.")
	_add("praying_shield","Praying Shield",65,100,"party","Protect the party against spells.")
	_add("party_regeneration","Party Regeneration",70,100,"party","Restore HP to the party each round.")

	_course("Acolyte of Dark","Dark Magic")
	_passive("dark_magic","Dark Magic","Strengthen Dark magic.",10)
	_course("Acolyte of Dark","Dark Magic","Dark")
	_add("curse","Curse",1,10,"enemy","Weaken a foe’s attacks and accuracy.")
	_add("poison","Poison",5,10,"enemy","Drain HP from a foe each round.")
	_add("fear","Fear",10,35,"enemy","Try to scare a foe into skipping a turn or fleeing.")
	_add("nightmare","Nightmare",15,35,"enemy","Reduce one foe’s evasion.")
	_add("dimension_distortion","Dimension Distortion",20,25,"enemy","Warp space around a single foe.")
	_add("vampirism","Vampirism",30,50,"enemy","Drain a foe’s HP to restore your own.")
	_add("dark_ritual","Dark Ritual",40,10,"self","Summon a local wild encounter five levels stronger.",{"use":"field"})
	_add("life_altar","Life Altar",45,20,"enemy","Take half the target's remaining HP on a hit.")
	_add("chaos_gate","Chaos Gate",15,15,"self","Teleport to a random settlement.",{"use":"field","quest":true,"captures":10})
	_course("Schemer of Darkness","Dark Magic","Dark")
	_add("life_draw","Life Draw",49,25,"enemy","Steal more HP than Vampirism.")
	_add("paralyzing","Paralyzing",53,60,"enemy","Try to paralyze a non-boss foe for 4 to 7 turns.")
	_add("death_toll","Death Toll",57,40,"enemy","Mark a beast for death in three rounds.")
	_add("super_burst","Super Burst",61,60,"all","Blast the whole pack with Dark magic.")
	_add("poison_cloud","Poison Cloud",65,80,"all","Poison the whole pack.")
	_add("weakness","Weakness",65,120,"all","Reduce the attack power of the entire pack.",{"quest":true,"requires":"poison_cloud"})

	_course("Mage","Element Control")
	_passive("element_control","Element Control","Strengthen elemental spells.",10)
	_course("Mage","Element Control","Metal")
	_add("spiritual_blade","Spiritual Blade",5,10,"enemy","Strike one foe with a metal blade.")
	_add("golden_flash","Golden Flash",24,15,"enemy","Dazzle a foe to reduce its evasion.")
	_add("spiritual_lance","Spiritual Lance",36,35,"row","Pierce a row with metal lances.")
	_course("Mage","Element Control","Wood")
	_add("timber_strike","Timber Strike",1,8,"enemy","Drop a wooden hammer on one foe.")
	_add("silence","Silence",5,8,"enemy","Prevent a foe from casting spells.")
	_add("forest_strike","Forest Strike",36,35,"row","Hit a row with a barrage of timber.")
	_course("Mage","Element Control","Water")
	# TidalWave.cs is the spell the guide calls Dancing Ripple.
	_add("dancing_ripple","Dancing Ripple",5,8,"enemy","Weaken one foe’s attacks.")
	_add("whirlpool","Whirlpool",12,15,"enemy","Try to wash a foe away. A Mage with 30 MP or more spends 30.")
	_add("blizzard","Blizzard",24,35,"row","Blast one enemy row with ice.")
	_course("Mage","Element Control","Fire")
	_add("combustion","Combustion",1,5,"enemy","Burn away a foe’s defenses.")
	_add("fireball","Fireball",12,15,"row","Hurl fire across one enemy row.")
	_add("flame_hail","Flame Hail",24,35,"all","Rain fire on every enemy.")
	_add("inferno","Inferno",36,35,"row","Engulf one row in intense flames.")
	_course("Mage","Element Control","Earth")
	_add("home_portal","Home Portal",1,15,"self","Open a portal home.",{"use":"field"})
	_add("avalanche","Avalanche",12,20,"row","Bury one row under tumbling rocks.")
	_add("tunneling","Tunneling",24,15,"party","Try to escape. Guaranteed at 200 DEX.")
	_add("wrath_of_the_land","Wrath of the Land",36,40,"all","Shake the ground beneath every enemy.")
	_add("town_portal","Town Portal",40,40,"party","Choose a settlement to travel to.",{"use":"field"})

	_course("Archmage","Element Control","Metal")
	_add("metal_crush","Metal Crush",53,40,"enemy","Crush one foe with metal.")
	_add("ares","Ares",53,70,"enemy","Knock out one non-boss foe in a single blow.",{"quest":true})
	_course("Archmage","Element Control","Wood")
	_add("wooden_skin","Wooden Skin",59,30,"ally","Toughen a traveler’s physical defense.")
	_add("giant_mallet","Giant Mallet",62,70,"enemy","Pound a single foe with a massive wooden mallet.")
	_course("Archmage","Element Control","Water")
	_add("ice_spike","Ice Spike",56,60,"enemy","Pierce one foe with ice.")
	_add("ice_worm","Ice Worm",56,100,"row","Send a trail of ice through a row.",{"quest":true})
	_course("Archmage","Element Control","Fire")
	_add("blood_boil","Blood Boil",50,70,"enemy","Scorch one foe with intense fire.")
	_add("hephaestus","Hephaestus",50,110,"row","Blast one row with forge fire.",{"quest":true})
	_add("meteor_blast","Meteor Blast",65,250,"all","Call down meteors on the entire pack.")
	_course("Archmage","Element Control","Earth")
	_add("rock_spike","Rock Spike",65,80,"enemy","Raise a spike of stone under one enemy.")
	_add("atlas","Atlas",65,130,"row","Crush an enemy row beneath a wall of stone.",{"quest":true})

	_course("Priest","Divine Guardianship")
	_passive("divine_guardianship","Divine Guardianship","Increase the power of priest spells.",10)
	_course("Priest","Divine Guardianship","Metal")
	_add("enchant_blade","Enchant Blade",1,5,"ally","Improve a traveler’s accuracy.")
	_add("spiritual_shield","Spiritual Shield",12,5,"ally","Improve a traveler’s defense.")
	_shared("golden_flash")
	_course("Priest","Divine Guardianship","Wood")
	_shared("timber_strike")
	_shared("silence")
	_add("dryads_blessing","Dryad’s Blessing",12,12,"any","Clear effects from all combatants.")
	_add("pine_grove","Pine Grove",24,20,"all","Try to paralyze each foe for 3 to 5 turns.")
	_add("pine_forest","Pine Forest",45,40,"all","Try to paralyze non-boss foes for 4 to 7 turns.")
	_course("Priest","Divine Guardianship","Water")
	_add("healing_spring","Healing Spring",1,10,"ally","Heal a traveler with spring water.",{"use":"both"})
	_shared("dancing_ripple")
	_shared("whirlpool")
	_add("wave_armor","Wave Armor",36,10,"ally","Reduce spell damage to one traveler.")
	_course("Priest","Divine Guardianship","Fire")
	_shared("combustion")
	_add("burning_blade","Burning Blade",5,5,"ally","Add heat to a traveler’s attacks for extra damage.")
	_course("Priest","Divine Guardianship","Earth")
	_shared("home_portal")
	_add("priest_regeneration","Regeneration",5,40,"ally","Restore a little HP to one traveler each round.")
	_shared("tunneling")
	# TownPortalPriest.cs and FlameBlast.cs supplement the guide. Learning
	# ranks for both are in Scripts/NPC/SpellTeachers.cs.
	_shared("town_portal")

	_course("Pontifex","Divine Guardianship","Metal")
	_add("deadly_glimmer","Deadly Glimmer",49,50,"party","Improve the party’s accuracy.")
	_add("metallic_flash","Metallic Flash",51,60,"party","Improve the party’s evasion.")
	_course("Pontifex","Divine Guardianship","Wood")
	_shared("wooden_skin",55)
	_add("pontifex_giant_mallet","Giant Mallet",65,60,"all","Crush the enemy pack with a wooden mallet.",{"effect":"giant_mallet"})
	_add("force_of_nature","Force of Nature",65,50,"ally","Increase spell damage based on INT and skill level.",{"quest":true})
	_course("Pontifex","Divine Guardianship","Water")
	_shared("ice_spike",47)
	_add("spellsbane","Spellsbane",63,120,"party","Reduce incoming spell damage for the party.")
	_course("Pontifex","Divine Guardianship","Fire")
	_add("flame_shield","Flame Shield",57,80,"ally","Reflect physical attacks as Fire damage.")
	# The guide repeats Burning Blade here. FOE calls this upgrade Flame Blade.
	_add("pontifex_burning_blade","Burning Blade",59,60,"ally","Greatly increase a traveler’s attack damage with fire.")
	_add("flame_blast","Flame Blast",65,150,"row","Scorch an enemy row and lower its defenses.")
	_course("Pontifex","Divine Guardianship","Earth")
	_add("regeneratex","RegeneratEX",53,40,"ally","Rapidly restore a traveler’s HP each round.")
	_add("regen_party","RegenParty",61,100,"party","Rapidly restore the party’s HP each round.")
