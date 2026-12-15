extends RefCounted
## One-based answers match the order presented by the village head.
## The third saved number is the resolved outfit, never a reroll on chest open.
const HEADS = {"Human":"Jeff", "Elf":"Pra", "Dwarf":"Mulim"}
const RINGS = ["gion_int","gion_str","gion_dex","gion_con"]
const OUTFITS = ["gion_robe","gion_armor","gion_leather"]
const WEAPONS = ["gion_wand","gion_axe","gion_blade","gion_sword"]
const ITEMS = {
	"gion_int":{"slot":"ring","visual":"ring","name":"Scholar’s Ring","attribute":2,"bonus":2},
	"gion_str":{"slot":"ring","visual":"ring","name":"Guardian’s Ring","attribute":0,"bonus":2},
	"gion_dex":{"slot":"ring","visual":"ring","name":"Scout’s Ring","attribute":1,"bonus":2},
	"gion_con":{"slot":"ring","visual":"ring","name":"Oakheart Ring","attribute":5,"bonus":2},
	"gion_robe":{"slot":"chest","visual":"robe","name":"Apprentice Robe","note":"Village robes · All classes"},
	"gion_armor":{"slot":"chest","visual":"armour","name":"Village Armor","note":"Plate armor · All classes"},
	"gion_leather":{"slot":"chest","visual":"jerkin","name":"Leather Armor","note":"Leather armor · All classes"},
	"gion_wand":{"slot":"weapon","visual":"staff","weapon_type":"staff","name":"Willow Wand","attribute":2,"bonus":2},
	"gion_axe":{"slot":"weapon","visual":"axe","weapon_type":"axe","name":"Village Axe","attribute":0,"bonus":3},
	"gion_blade":{"slot":"weapon","visual":"blade","weapon_type":"blade","name":"Village Blade","attribute":1,"bonus":2},
	"gion_sword":{"slot":"weapon","visual":"sword","weapon_type":"sword","name":"Village Sword","attribute":0,"bonus":3}
}

static func choose(trait_answer: int, weapon_answer: int) -> Array:
	if trait_answer not in [1,2,3,4] or weapon_answer not in [1,2,3,4]: return []
	return [trait_answer,weapon_answer,trait_answer if trait_answer < 4 else randi_range(1,3)]

static func valid(choices: Array) -> bool:
	if choices.size() != 3: return false
	for answer in choices:
		if not answer is int or answer < 1 or answer > 4: return false
	return choices[2] <= 3 and (choices[0] == 4 or choices[2] == choices[0])

static func rewards(choices: Array, chest: String) -> Array:
	match chest:
		"armory": return [WEAPONS[choices[1]-1]]
		"storeroom": return [OUTFITS[choices[2]-1],RINGS[choices[0]-1]]
		"hatchery": return ["egg"]
	return []
