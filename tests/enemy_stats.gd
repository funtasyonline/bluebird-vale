extends SceneTree
## godot --headless --script res://tests/enemy_stats.gd
const Enemies = preload("res://scripts/enemy_stats.gd")
const Pets = preload("res://scripts/pet_stats.gd")

# Independent level 17 calculations from the mob_data dump and Mobs/Mob.cs.
# MobDataID, six attributes, damage, hit, dodge, defense, unscaled HP.
const AT_17 := {
	"wisp":[11,[16,28,24,19,21,17],33,147,49,171,222],
	"dark_beetle":[13,[19,24,23,19,23,19],39,127,47,191,239],
	"light_mouse":[18,[19,23,23,23,19,21],39,122,42,211,256],
	"black_bull":[19,[24,21,19,21,21,23],49,112,42,231,273],
	"night_monkey":[22,[21,24,24,19,17,21],43,127,41,211,256],
	"angel_butterfly":[25,[19,24,21,24,17,19],39,127,41,191,239],
	"light_beetle":[53,[19,24,23,23,19,19],39,127,43,191,239],
	"evil_vulture":[55,[23,24,23,17,21,21],47,127,45,211,256],
	"light_sheep":[61,[23,21,21,24,19,19],47,112,40,191,239],
	"night_eagle":[66,[19,24,24,21,21,17],39,127,45,171,222],
	"metal_rat":[12,[19,24,23,19,23,19],39,127,47,191,239],
	"earth_hedgehog":[8,[28,23,14,14,21,26],57,122,44,261,298],
	"metal_spider":[15,[24,21,28,17,19,17],49,112,40,171,222],
	"earth_butterfly":[14,[21,26,17,21,21,19],43,137,47,191,239],
	"metal_wolf":[21,[23,23,23,21,17,23],47,122,40,231,273],
	"earth_lion":[20,[28,24,17,23,19,24],57,127,43,241,281],
	"fire_bull":[28,[29,17,17,21,19,23],59,92,36,231,273],
	"earth_poli":[32,[17,17,23,23,23,23],35,92,40,231,273],
	"fire_crab":[41,[23,19,19,21,21,24],47,102,40,241,281],
	"mud_eagle":[38,[23,24,23,17,17,23],47,127,41,231,273],
	"earth_slime":[1,[17,14,26,23,24,21],35,77,38,211,256],
	"wood_rat":[2,[16,26,24,19,19,21],33,137,45,211,256],
	"water_spider":[3,[21,23,26,19,19,21],43,122,42,211,256],
	"fire_beetle":[4,[21,26,19,21,21,17],43,137,47,171,222],
	"light_bull":[5,[31,14,17,24,17,24],63,77,31,241,281],
	"metal_slug":[6,[21,17,21,17,24,24],43,92,41,241,281],
	"dark_sheep":[7,[21,19,21,24,21,19],43,102,40,191,239]
}
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	check(Enemies.TEMPLATES.size() == AT_17.size() and Enemies.TEMPLATES.has_all(Pets.SPECIES.keys()),"Every mob template")
	for id in Pets.SPECIES:
		var s := Enemies.sheet(id,17)
		var actual := [s.template_id,s.attributes,s.damage,s.hit,s.dodge,s.defense,Enemies.base_hp(17,s.attributes[5])]
		check(actual == AT_17.get(id,[]),"%s level 17 stats %s" % [id,actual])
		check(s.maximum == int(AT_17[id][6] * 1.45),id + " Vale HP multiplier")
		check(s.element == Pets.SPECIES[id].element,id + " element")
		var casters:=["metal_rat","earth_butterfly","dark_beetle","angel_butterfly",
			"light_mouse","wisp","light_beetle","light_sheep","night_eagle"]
		check(s.magic_enabled == (id in casters),id + " magic eligibility")
		check(s.level == 17 and s.attributes == Enemies.attributes_at(id,17),id + " requested level")
	_gion()
	_high_levels()
	_inputs()
	print("Enemy stats: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _gion() -> void:
	# Map 10001 has a level 1, 2 and 3 template per species.
	for id in Pets.GION:
		var expected := [50,54,60]
		if id == "fire_beetle": expected = [49,53,58]
		if id in ["metal_slug","light_bull"]: expected = [50,54,62]
		for level in range(1,4):
			check(Enemies.sheet(id,level).maximum == expected[level-1],"%s HP at %d" % [id,level])
	check(Enemies.attributes_at("wood_rat",1) == [1,2,2,2,2,2],"Wild stats at level 1")
	check(Enemies.sheet("light_bull",8).maximum == 134,"Level 3 Cow with Dark Ritual")

func _high_levels() -> void:
	# Preserve the double product at the integer boundary. 1.1 * 50 rounds
	# to just above 55 before Math.Ceiling in the server.
	var rat := Enemies.sheet("wood_rat",50)
	check(rat.attributes == [45,75,70,56,56,60],"Original double precision")
	check(rat.dodge == 231 and rat.maximum == 2246,"Level 50 evasion and HP")
	check(Enemies.dodge(80,[0,49,0,0,49,0]) == 98,"Divide DEX and LUK separately")
	check(Enemies.dodge(80,[0,50,0,0,100,0]) == 390,"Dodge at multiples of 50")
	check(Enemies.sheet("wood_rat",80).maximum == 7387,"Level 80 transition HP")
	check(Enemies.sheet("wood_rat",81).maximum == 7849,"Level 81 transition HP")
	check(Enemies.max_hp(81,114) == 9762,"Transition uses mob CON")
	check(Enemies.sheet("wood_rat",90).maximum == 12151,"Return to FOE scaling at level 90")
	for id in Enemies.TEMPLATES:
		var previous := 0
		for level in range(1,Enemies.MAX_ENCOUNTER_LEVEL+1):
			var hp: int = Enemies.sheet(id,level).maximum
			check(hp > previous,"%s HP increases at level %d" % [id,level])
			if level == 81: check(hp < previous * 1.12,id + " smooth transition at 81")
			previous = hp
	var bull := Enemies.sheet("light_bull",200)
	check(bull.attributes == [360,160,200,280,200,280],"Level 200 Cow attributes")
	check(bull.maximum == 301449 and bull.dodge == 1760 and bull.defense == 2801,"Level 200 ratings")

func _inputs() -> void:
	check(Enemies.sheet("wood_rat",0) == Enemies.sheet("wood_rat",1),"Minimum level")
	var capped := Enemies.sheet("wood_rat",999)
	check(capped.level == 255 and capped.maximum == 1133880,"Maximum template level")
	var fallback := Enemies.sheet("unknown",3)
	check(fallback.template_id == 0 and fallback.element == "" and not fallback.magic_enabled,"No guessed identity")
	check(fallback.attributes == [4,4,4,4,4,4] and fallback.maximum == 60,"Default ratios")
	var one := Enemies.sheet("wood_rat",1)
	one.attributes[0] = 999
	check(Enemies.sheet("wood_rat",1).damage == 3,"Each sheet owns fresh attributes")
