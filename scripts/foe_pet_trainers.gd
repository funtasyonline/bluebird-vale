extends RefCounted
## FOE trainer registrations for the chains offered to Vale and grassland companions.
## The GUIDs join the teaching table to npc.sql. Locations describe the
## original maps, including buildings identified by the Ironwolves index.

# PetSkillTeachingNPCs.cs:160–189,360–386 and LittleNinjaPeach.cs:13,481.
# The Sacrifice registration points to Puzka despite a duplicated Cato
# comment in the skill table. Each array is ordered by the teacher's ranks.
const CATALOG := {
	"Ravel":{"guid":"/d/20028/mob/100026.c","location":"Gion · Ravel's House","skills":[1021,1022,1023]},
	"Lans":{"guid":"/d/20220/mob/150044.c","location":"Greenville · Lans's House","skills":[1031,1032]},
	"Modrey":{"guid":"/d/20311/mob/160044.c","location":"Bluebird · Modrey's House","skills":[1041]},
	"Corea":{"guid":"/d/20123/mob/170029.c","location":"Rainbow City · Corina's House","skills":[1051,1052,1053]},
	"Audrey":{"guid":"/d/20525/mob/120052.c","location":"Goldburg · A House","skills":[1061,1062,1063]},
	"Fordo":{"guid":"/d/10053/mob/580109.c","location":"Pea Lake","skills":[1071]},
	"Kohei":{"guid":"/d/10002/mob/420092.c","location":"Frog Swamp","skills":[1081,1082]},
	"Cato":{"guid":"/d/40011/mob/150139.c","location":"Dwarf Hill","skills":[1091]},
	"Pefanny":{"guid":"/d/10055/mob/300035.c","location":"Snow White Forest","skills":[1101,1102]},
	"Argen the Strong":{"guid":"/d/10006/mob/350148.c","location":"Veggie","skills":[1111]},
	"Puzka":{"guid":"/d/20081/mob/90028.c","location":"The Secret Plains · Puzka's House","skills":[1121]},
	"Dakauf":{"guid":"/d/20602/mob/260050.c","location":"Moonglow · Temporary Abode","skills":[1131]},
	"Rocorn":{"guid":"/d/30005/mob/190041.c","location":"Goldburg Lake · Metal Temple","skills":[1141,1142]},
	"Encron":{"guid":"/d/30005/mob/190030.c","location":"Goldburg Lake · Metal Temple","skills":[1151,1152,1153]},
	"Wilf":{"guid":"/d/30006/mob/220027.c","location":"Smiling Forest · Wood Temple","skills":[1161,1162]},
	"Furvy":{"guid":"/d/30006/mob/270038.c","location":"Smiling Forest · Wood Temple","skills":[1171,1172]},
	"Weia":{"guid":"/d/30007/mob/240023.c","location":"Rosen Lake · Water Temple","skills":[1181,1182]},
	"Arvy":{"guid":"/d/30007/mob/290037.c","location":"Rosen Lake · Water Temple","skills":[1191,1192]},
	"Milaf":{"guid":"/d/30008/mob/290030.c","location":"Southern Grasslands · Fire Temple","skills":[1201,1202]},
	"Fulami":{"guid":"/d/30008/mob/230026.c","location":"Southern Grasslands · Fire Temple","skills":[1211,1212]},
	"Angelica":{"guid":"/d/30009/mob/130026.c","location":"Northern Grasslands · Earth Temple","skills":[1221,1222]},
	"Rica":{"guid":"/d/30009/mob/70029.c","location":"Northern Grasslands · Earth Temple","skills":[1231,1232]},
	"Tifan":{"guid":"/d/30011/mob/200047.c","location":"Genie Desert · Dark Temple","skills":[1261,1262]},
	"Carny":{"guid":"/d/30011/mob/220036.c","location":"Genie Desert · Dark Temple","skills":[1271,1272]},
	"Ninja Little Peach":{"guid":"/d/61204/mob/680170.c","location":"Oni Isle","skills":[1301]}
}

static func names() -> Array:
	return CATALOG.keys()

static func teacher(skill: int) -> String:
	for npc in CATALOG:
		if skill in CATALOG[npc].skills: return npc
	return ""

static func location(npc: String) -> String:
	return CATALOG[npc].location if npc in CATALOG else ""

# Vale has two of the original trainers' houses. Ravel hosts visiting
# teachers from places that are not yet part of the playable map.
static func area(npc: String) -> String:
	if npc not in CATALOG: return ""
	return "south_cottage" if npc == "Modrey" else "gion_13"

static func venue(npc: String) -> String:
	match area(npc):
		"south_cottage": return "Bluebird · Modrey's House"
		"gion_13": return "Gion #13 · Ravel's House"
	return ""

static func skills(npc: String) -> Array:
	return CATALOG[npc].skills if npc in CATALOG else []

static func current_skill(record: Dictionary, npc: String) -> int:
	for skill in skills(npc):
		if skill in record.get("skills",[]): return skill
	return 0

# DetermineNextSkillToLearn in PetSkillTeachingNPCs.cs:858–883.
static func next_skill(record: Dictionary, npc: String) -> int:
	var chain := skills(npc)
	var index := chain.find(current_skill(record,npc)) + 1
	return chain[index] if index < chain.size() else 0
