extends RefCounted
## Ordinary wild mobs. Mobs/Mob.cs:500–520 takes the level from the encounter
## and the element and six growth ratios from mob_data. A captured pet has
## separate growth rules. Scripted bosses and Scaled encounters supply HP.
const MAX_LEVEL := 255 # Mobs/MobTemplate.cs reads Level as a byte.
# Highest ordinary mob_template in the snapshot. Reserve five levels
# for Dark Ritual, even for travelers past FOE's level 200 ceiling.
const MAX_WILD_LEVEL := 195
const MAX_ENCOUNTER_LEVEL := 200

# Database/Scripts/New modified table dumps/2025-02-09 mob_data.sql:47–53.
# Ratios are reordered to Vale's STR, DEX, INT, CHA, LUK, CON.
# The first seven are Gion encounters (foe_ruben-WIPES-DATA.sql:28867–28950).
# Grassland ratios follow docs/foe-formulas/pets-species.csv. Ranges come
# from the field guides. Only families with elemental casts use wild magic.
const TEMPLATES := {
	"earth_slime":{"template_id":1, "name":"Mud Slime", "element":"Earth", "magic_enabled":false,
		"ratios":[1.0,0.8,1.5,1.3,1.4,1.2]},
	"wood_rat":{"template_id":2, "name":"Wood Rat", "element":"Wood", "magic_enabled":false,
		"ratios":[0.9,1.5,1.4,1.1,1.1,1.2]},
	"water_spider":{"template_id":3, "name":"Water Spider", "element":"Water", "magic_enabled":false,
		"ratios":[1.2,1.3,1.5,1.1,1.1,1.2]},
	"fire_beetle":{"template_id":4, "name":"Red Beetle", "element":"Fire", "magic_enabled":false,
		"ratios":[1.2,1.5,1.1,1.2,1.2,1.0]},
	"light_bull":{"template_id":5, "name":"Cow", "element":"Light", "magic_enabled":false,
		"ratios":[1.8,0.8,1.0,1.4,1.0,1.4]},
	"metal_slug":{"template_id":6, "name":"Slug", "element":"Metal", "magic_enabled":false,
		"ratios":[1.2,1.0,1.2,1.0,1.4,1.4]},
	"dark_sheep":{"template_id":7, "name":"Black Sheep", "element":"Dark", "magic_enabled":false,
		"ratios":[1.2,1.1,1.2,1.4,1.2,1.1]},
	"metal_rat":{"template_id":12, "name":"Golden Hamster", "element":"Metal", "magic_enabled":true,
		"levels":Vector2i(4,5), "ratios":[1.1,1.4,1.3,1.1,1.3,1.1]},
	"earth_hedgehog":{"template_id":8, "name":"Hedgehog", "element":"Earth", "magic_enabled":false,
		"levels":Vector2i(4,5), "ratios":[1.6,1.3,0.8,0.8,1.2,1.5]},
	"metal_spider":{"template_id":15, "name":"Golden Spider", "element":"Metal", "magic_enabled":false,
		"levels":Vector2i(6,7), "ratios":[1.4,1.2,1.6,1.0,1.1,1.0]},
	"earth_butterfly":{"template_id":14, "name":"Yellow Butterfly", "element":"Earth", "magic_enabled":true,
		"levels":Vector2i(6,7), "ratios":[1.2,1.5,1.0,1.2,1.2,1.1]},
	"metal_wolf":{"template_id":21, "name":"Werewolf", "element":"Metal", "magic_enabled":false,
		"levels":Vector2i(8,9), "ratios":[1.3,1.3,1.3,1.2,1.0,1.3]},
	"earth_lion":{"template_id":20, "name":"Earth Lion", "element":"Earth", "magic_enabled":false,
		"levels":Vector2i(8,9), "ratios":[1.6,1.4,1.0,1.3,1.1,1.4]},
	"fire_bull":{"template_id":28, "name":"Red Bull", "element":"Fire", "magic_enabled":false,
		"levels":Vector2i(10,12), "ratios":[1.7,1.0,1.0,1.2,1.1,1.3]},
	"earth_poli":{"template_id":32, "name":"Earth Poli", "element":"Earth", "magic_enabled":false,
		"levels":Vector2i(11,12), "ratios":[1.0,1.0,1.3,1.3,1.3,1.3]},
	"fire_crab":{"template_id":41, "name":"Fire Crab", "element":"Fire", "magic_enabled":false,
		"levels":Vector2i(13,15), "ratios":[1.3,1.1,1.1,1.2,1.2,1.4]},
	"mud_eagle":{"template_id":38, "name":"Earth Vulture", "element":"Earth", "magic_enabled":false,
		"levels":Vector2i(13,15), "ratios":[1.3,1.4,1.3,1.0,1.0,1.3]},
	"dark_beetle":{"template_id":13, "name":"Dark Beetle", "element":"Dark", "magic_enabled":true,
		"levels":Vector2i(4,5), "ratios":[1.1,1.4,1.3,1.1,1.3,1.1]},
	"angel_butterfly":{"template_id":25, "name":"Angel Butterfly", "element":"Light", "magic_enabled":true,
		"levels":Vector2i(9,10), "ratios":[1.1,1.4,1.2,1.4,1.0,1.1]},
	"light_mouse":{"template_id":18, "name":"Light Mouse", "element":"Light", "magic_enabled":true,
		"levels":Vector2i(6,8), "ratios":[1.1,1.3,1.3,1.3,1.1,1.2]},
	"black_bull":{"template_id":19, "name":"Black Bull", "element":"Dark", "magic_enabled":false,
		"levels":Vector2i(6,8), "ratios":[1.4,1.2,1.1,1.2,1.2,1.3]},
	"night_monkey":{"template_id":22, "name":"Night Monkey", "element":"Dark", "magic_enabled":false,
		"levels":Vector2i(9,10), "ratios":[1.2,1.4,1.4,1.1,1.0,1.2]},
	"wisp":{"template_id":11, "name":"Wisp", "element":"Light", "magic_enabled":true,
		"levels":Vector2i(4,5), "ratios":[0.9,1.6,1.4,1.1,1.2,1.0]},
	"evil_vulture":{"template_id":55, "name":"Evil Vulture", "element":"Dark", "magic_enabled":false,
		"levels":Vector2i(16,18), "ratios":[1.3,1.4,1.3,1.0,1.2,1.2]},
	"light_beetle":{"template_id":53, "name":"Light Beetle", "element":"Light", "magic_enabled":true,
		"levels":Vector2i(16,18), "ratios":[1.1,1.4,1.3,1.3,1.1,1.1]},
	"light_sheep":{"template_id":61, "name":"Light Sheep", "element":"Light", "magic_enabled":true,
		"levels":Vector2i(19,20), "ratios":[1.3,1.2,1.2,1.4,1.1,1.1]},
	"night_eagle":{"template_id":66, "name":"Night Eagle", "element":"Dark", "magic_enabled":true,
		"levels":Vector2i(19,20), "ratios":[1.1,1.4,1.4,1.2,1.2,1.0]}
}
# Mobs/MobData.cs:42–92 defaults to unaligned, with 1.2 in every stat.
const DEFAULT_RATIOS := [1.2,1.2,1.2,1.2,1.2,1.2]

static func attributes_at(id: String, level: int) -> Array:
	level = clampi(level,1,MAX_LEVEL)
	var ratios: Array = TEMPLATES.get(id,{}).get("ratios",DEFAULT_RATIOS)
	var attrs := []
	# Match Math.Ceiling(double * level) at Mobs/Mob.cs:220–225.
	for ratio in ratios:
		attrs.append(ceili(ratio * level))
	return attrs

static func base_hp(level: int, con: int) -> int:
	level = clampi(level,1,MAX_LEVEL)
	con = maxi(0,con)
	# Mobs/Mob.cs:105–120 truncates before applying a multiplier.
	return int((con * 1.25) * (level / 2.75) + con / 1.5 + 2 * level + 46)

static func max_hp(level: int, con: int) -> int:
	level = clampi(level,1,MAX_LEVEL)
	con = maxi(0,con)
	var hp := base_hp(level,con)
	# Keep the tutorial and first three wild levels intact. Increase the
	# time enemies survive as the traveler learns to use stronger attacks.
	var scale := 1.0 + 0.45 * clampf((level - 3) / 12.0,0.0,1.0)
	if level > 60:
		# Ease into FOE's late-game multiplier instead of doubling HP at 81.
		var late := con / (100 - level * 0.35) + level / 90.0
		scale = lerpf(scale,late,clampf((level - 60) / 30.0,0.0,1.0))
	return int(hp * scale)

static func dodge(level: int, attrs: Array) -> int:
	level = clampi(level,1,MAX_LEVEL)
	var dex := maxi(0,attrs[1]) if attrs.size() > 1 else 0
	var luck := maxi(0,attrs[4]) if attrs.size() > 4 else 0
	return dex + luck + level * (int(dex / 50.0) + int(luck / 50.0))

static func defense(attrs: Array) -> int:
	return 10 * maxi(0,attrs[5]) + 1 if attrs.size() > 5 else 1

static func sheet(id: String, level: int) -> Dictionary:
	level = clampi(level,1,MAX_LEVEL)
	var row: Dictionary = TEMPLATES.get(id,{})
	var attrs := attributes_at(id,level)
	# Mobs/Mob.cs:93–99 gives ratings before battle effects or attack rolls.
	return {
		"template_id":row.get("template_id",0), "element":row.get("element",""),
		"magic_enabled":row.get("magic_enabled",false), "level":level, "attributes":attrs,
		"damage":2 * attrs[0] + 1, "hit":5 * attrs[1] + 7,
		"dodge":dodge(level,attrs), "defense":defense(attrs), "maximum":max_hp(level,attrs[5])
	}
