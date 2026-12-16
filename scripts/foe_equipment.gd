extends RefCounted
## Flat equipment bonuses, distinct from CON/INT growth (UserInfo.cs:4024–4125).
## Shop stock and old pieces retain guaranteed minimums. Newly crafted pieces
## roll the source table once and store the resulting subset, including {}.
##
## Each comment gives the FOE GID and pool row numbers in equipment_bonuses
## from Database/Scripts/foe_ruben-WIPES-DATA.sql. Scripts/NPC/MastersOfEquipment.cs:
## 482,2089,2212,2496,2605 confirms the names that differ from Vale recipes.
##
## Equipment/EquipmentBonuses.cs:31–88 takes MAX(slots) and keeps enum-defined
## types. All 1,612 rows for these GIDs have unique, valid types within their
## own item. Store their count and the zero-based index of any priority type.
## Only HP (23) and MP (24) need values here. Vale supplies other attributes.
const TABLE := {
	"Salome Helm":{"slots":3,"types":9,"max_hp":[75,150]}, # 30128 / 5267
	"Cameron Helm":{"slots":3,"types":9,"max_hp":[75,175]}, # 30129 / 5270
	"Gaia Helm":{"slots":3,"types":9,"max_hp":[100,200]}, # 30130 / 5273
	"Auryn Helm":{"slots":3,"types":9,"max_hp":[125,250]}, # 30131 / 5276
	"Odin Helm":{"slots":3,"types":9,"max_hp":[175,350]}, # 30132 / 5279
	"Titan Helm":{"slots":3,"types":9,"max_hp":[225,450]}, # 30133 / 5282
	"Elf Guardian Mask":{"slots":4,"types":9,"max_hp":[275,550]}, # 30134 / 5291
	"Constin Helm":{"slots":4,"types":9,"max_hp":[325,650]}, # 30135 / 5300
	"Aris Helm":{"slots":4,"types":9,"max_hp":[375,750]}, # 30136 / 5309
	"Phyrole Helm":{"slots":4,"types":9,"max_hp":[425,850]}, # 30137 / 5318
	"Lucas Helm":{"slots":4,"types":9,"max_hp":[475,950]}, # 30138 / 5327
	"Croft Helm":{"slots":4,"types":9,"max_hp":[525,1050]}, # 30139 / 5336
	"Dragon God Helm":{"slots":4,"types":9,"max_hp":[725,1250]}, # 30140 / 5345
	"Evil Laurel":{"slots":3,"types":9,"max_mp":[75,150]}, # 30232 / 5186
	"Element Laurel":{"slots":3,"types":9,"max_mp":[75,175]}, # 30233 / 5189
	"Soul Laurel":{"slots":3,"types":9,"max_mp":[100,200]}, # 30234 / 5192
	"Lunar Crown":{"slots":3,"types":9,"max_mp":[125,250]}, # 30235 / 5195
	"Dimis Crown":{"slots":3,"types":9,"max_mp":[150,300]}, # 30236 / 5198
	"Joshra Crown":{"slots":3,"types":9,"max_mp":[175,350]}, # 30237 / 5201
	"Elf Crown":{"slots":4,"types":9,"max_mp":[200,400]}, # 30238 / 5210
	"Circlet of Nobility":{"slots":4,"types":9,"max_mp":[225,450]}, # 30239 / 5219
	"Hat of All Gods":{"slots":4,"types":9,"max_mp":[250,500]}, # 30240 / 5228
	"Phyrole Coronet":{"slots":4,"types":9,"max_mp":[275,550]}, # 30241 / 5237
	"Lucas Coronet":{"slots":4,"types":9,"max_mp":[300,600]}, # 30242 / 5246
	"Croft Coronet":{"slots":4,"types":9,"max_mp":[300,600]}, # 30243 / 5255
	"Dragon God Feather Hat":{"slots":4,"types":9,"max_mp":[350,700]}, # 30244 / 5264
	"Amethyst Necklace":{"slots":1,"types":8,"max_hp":[20,40]}, # 30801 / 1004
	"Pearl Necklace":{"slots":1,"types":8,"max_mp":[75,150]}, # 30802 / 1160
	"Green Jade Necklace":{"slots":2,"types":8,"priority":1,"max_hp":[280,560]}, # 30803 / 1240
	"Golden Charm":{"slots":1,"types":8,"max_mp":[40,80]}, # 30805 / 1112
	"Blue Jade Necklace":{"slots":2,"types":8,"priority":2,"max_hp":[250,500]}, # 30807 / 1200
	"Star Charm":{"slots":3,"types":8,"max_hp":[380,760],"max_mp":[160,320]}, # 30808 / 1272,1273
	"Coral Necklace":{"slots":1,"types":8,"max_mp":[10,20]}, # 30810 / 1020
	"Emerald Necklace":{"slots":1,"types":7,"max_hp":[35,70]}, # 30812 / 1051
	"Malachite Necklace":{"slots":1,"types":7,"max_mp":[25,50]}, # 30813 / 1065
	"Celestin Necklace":{"slots":1,"types":8,"max_hp":[70,150]}, # 30815 / 1096
	"Agate Necklace":{"slots":1,"types":8,"max_hp":[160,320]}, # 30816 / 1144
	"Yellow Jade Necklace":{"slots":2,"types":8,"priority":5,"max_mp":[100,200]}, # 30817 / 1208
	"Moon Charm":{"slots":3,"types":8,"max_mp":[160,320]}, # 30819 / 1280
	"Sun Charm":{"slots":3,"types":8,"max_hp":[380,760]}, # 30820 / 1264
	"Lunar Necklace":{"slots":3,"types":13,"max_hp":[500,1000],"max_mp":[250,500]}, # 30830 / 1354,1355
	"Dimis Necklace":{"slots":3,"types":13,"max_hp":[550,1100],"max_mp":[275,550]}, # 30831 / 1379,1380
	"Joshra Necklace":{"slots":3,"types":13,"max_hp":[600,1200],"max_mp":[300,600]}, # 30832 / 1404,1405
	"Blood Guardian":{"slots":4,"types":13,"max_hp":[650,1300],"max_mp":[325,650]}, # 30833 / 4714,4715
	"Necklace of Nobility":{"slots":4,"types":13,"max_hp":[700,1400],"max_mp":[350,700]}, # 30834 / 4739,4740
	"Necklace of All Gods":{"slots":4,"types":13,"max_hp":[750,1500],"max_mp":[375,750]}, # 30835 / 4764,4765
	"Elf Guardian Necklace":{"slots":4,"types":13,"max_hp":[800,1600],"max_mp":[400,800]}, # 30836 / 4789,4790
	"Human Guardian Necklace":{"slots":4,"types":13,"max_hp":[850,1700],"max_mp":[425,850]}, # 30837 / 4814,4815
	"Dwarf Guardian Necklace":{"slots":4,"types":13,"max_hp":[900,1800],"max_mp":[450,900]}, # 30838 / 4839,4840
	"Chain of Dragon":{"slots":4,"types":13,"max_hp":[1000,2000],"max_mp":[500,1000]}, # 30839 / 4864,4865
	"Evil Gem Robe":{"slots":3,"types":8,"max_mp":[150,300]}, # 30930 / 1473
	"Element Crystal Robe":{"slots":3,"types":8,"max_mp":[175,350]}, # 30931 / 1481
	"Soul Gem Robe":{"slots":3,"types":8,"max_mp":[200,400]}, # 30932 / 1489
	"Phoenix Feather Robe":{"slots":3,"types":15,"max_mp":[250,500]}, # 30933 / 1497
	"Undead Robe":{"slots":3,"types":15,"max_mp":[300,600]}, # 30934 / 1512
	"Silk Priest Robe":{"slots":3,"types":15,"max_mp":[350,700]}, # 30935 / 1527
	"Elf Mage Robe":{"slots":4,"types":15,"max_mp":[400,800]}, # 30936 / 4877
	"Wiser Golden Clothes":{"slots":4,"types":15,"max_mp":[450,900]}, # 30937 / 4892
	"God Mage Robe":{"slots":4,"types":15,"max_mp":[500,1000]}, # 30938 / 4907
	"Phyrole Robe":{"slots":4,"types":15,"max_mp":[550,1100]}, # 30939 / 4922
	"Lucas Robe":{"slots":4,"types":15,"max_mp":[600,1200]}, # 30940 / 4937
	"Croft Robe":{"slots":4,"types":15,"max_mp":[650,1300]}, # 30941 / 4952
	"Dragon Robe":{"slots":4,"types":15,"max_mp":[750,1500]}, # 30942 / 4967
	"Dragon Teeth Armor":{"slots":3,"types":10,"max_hp":[50,200]}, # 31031 / 1598
	"Dragon Horn Armor":{"slots":3,"types":10,"max_hp":[100,250]}, # 31032 / 1608
	"Dragon Bone Armor":{"slots":3,"types":10,"max_hp":[150,300]}, # 31033 / 1618
	"Silver Steed Leather Armor":{"slots":3,"types":15,"max_hp":[250,500]}, # 31034 / 1628
	"Red Fire Leather Armor":{"slots":3,"types":15,"max_hp":[350,700]}, # 31035 / 1643
	"Rune Leather Armor":{"slots":3,"types":15,"max_hp":[450,900]}, # 31036 / 1658
	"Elf Battle Armor":{"slots":4,"types":15,"max_hp":[550,1100]}, # 31037 / 4982
	"Overlord Battle Armor":{"slots":4,"types":15,"max_hp":[650,1300]}, # 31038 / 4997
	"Holy Chain Mail":{"slots":4,"types":15,"max_hp":[750,1500]}, # 31039 / 5012
	"Phyrole Armor":{"slots":4,"types":15,"max_hp":[850,1700]}, # 31040 / 5027
	"Lucas Armor":{"slots":4,"types":15,"max_hp":[950,1900]}, # 31041 / 5042
	"Croft Armor":{"slots":4,"types":15,"max_hp":[1050,2100]}, # 31042 / 5057
	"Dragon God Armor":{"slots":4,"types":15,"max_hp":[1250,2500]}, # 31043 / 5072
	"Salome Armor":{"slots":3,"types":10,"max_hp":[150,300]}, # 31131 / 1729
	"Cameron Armor":{"slots":3,"types":10,"max_hp":[175,350]}, # 31132 / 1739
	"Gaia Armor":{"slots":3,"types":10,"max_hp":[200,400]}, # 31133 / 1749
	"Auryn Plate Mail":{"slots":3,"types":15,"max_hp":[250,500]}, # 31134 / 1759
	"Odin Plate Mail":{"slots":3,"types":15,"max_mp":[350,700]}, # 31135 / 1774
	"Titan Plate Mail":{"slots":3,"types":15,"max_mp":[450,900]}, # 31136 / 1789
	"Dragon Blood Armor":{"slots":4,"types":15,"max_hp":[550,1100]}, # 31137 / 5087
	"Overlord Armor":{"slots":4,"types":15,"max_hp":[650,1300]}, # 31138 / 5102
	"Armor of Spirits":{"slots":4,"types":15,"max_hp":[750,1500]}, # 31139 / 5117
	"Phyrole Plate Mail":{"slots":4,"types":15,"max_hp":[850,1700]}, # 31140 / 5132
	"Lucas Plate Mail":{"slots":4,"types":15,"max_hp":[950,1900]}, # 31141 / 5147
	"Croft Plate Mail":{"slots":4,"types":15,"max_hp":[1050,2100]}, # 31142 / 5162
	"Dragon God Plate Mail":{"slots":4,"types":15,"max_hp":[1250,2500]}, # 31143 / 5177
	"Notebook":{"slots":1,"types":20,"max_mp":[10,20]}, # 32001 / 2239
	"Soft Leather Cover Book":{"slots":1,"types":20,"max_mp":[15,30]}, # 32002 / 2259
	"Iron Cover Book":{"slots":1,"types":20,"max_mp":[25,50]}, # 32003 / 2279
	"Friar Introduction":{"slots":1,"types":20,"max_mp":[40,80]}, # 32004 / 2299
	"Magic Reference Book":{"slots":1,"types":20,"max_mp":[60,120]}, # 32005 / 2335
	"Book of Wanderer":{"slots":3,"types":8,"max_hp":[200,400],"max_mp":[200,400]}, # 32008 / 2469,2470
	"Magic Dictionary":{"slots":3,"types":20,"max_mp":[275,550]}, # 32011 / 2536
	"Magic Encyclopedia":{"slots":3,"types":20,"max_mp":[300,600]}, # 32012 / 2556
	"Friar Code":{"slots":2,"types":20,"max_mp":[150,300]}, # 32021 / 2442
	"Book of Truth":{"slots":3,"types":20,"max_mp":[200,400]}, # 32022 / 2484
	"Book of Prophecy":{"slots":3,"types":20,"max_mp":[250,500]}, # 32023 / 2516
	"Sorcery Scroll":{"slots":3,"types":20,"max_mp":[325,650]}, # 32024 / 5572
	"Book of Seal":{"slots":4,"types":20,"max_mp":[350,700]}, # 32025 / 5592
	"Book of Wise Man":{"slots":4,"types":20,"max_mp":[375,750]}, # 32026 / 5612
	"Secret Code":{"slots":4,"types":20,"max_mp":[400,800]}, # 32028 / 5644
	"Seal Scroll":{"slots":4,"types":20,"max_mp":[425,850]}, # 32029 / 5664
	"Divine Tome":{"slots":4,"types":20,"max_mp":[425,875]}, # 32030 / 5684
	"Book of Curse":{"slots":4,"types":20,"max_mp":[450,900]}, # 32031 / 5704
	"Book without Words":{"slots":4,"types":20,"max_mp":[475,950]}, # 32032 / 5724
	"Book of Angel":{"slots":4,"types":20,"max_mp":[475,975]}, # 32033 / 5744
	"Fairy Tale Collection":{"slots":4,"types":20,"max_mp":[500,1000]}, # 32034 / 5764
	"Black Iron Staff":{"slots":3,"types":14,"max_mp":[50,250]}, # 40444 / 3874
	"Aurora Staff":{"slots":3,"types":14,"max_mp":[100,300]}, # 40445 / 3888
	"Phantom Staff":{"slots":3,"types":14,"max_mp":[150,350]}, # 40446 / 3902
	"Gotterdammerung Staff":{"slots":3,"types":14,"max_mp":[200,400]}, # 40447 / 3916
	"Lunar Wand":{"slots":3,"types":14,"max_mp":[250,500]}, # 40448 / 3930
	"Dimis Wand":{"slots":3,"types":14,"max_mp":[300,600]}, # 40449 / 3944
	"Joshra Wand":{"slots":3,"types":14,"max_mp":[350,700]}, # 40450 / 3958
	"Bloodstone Wand":{"slots":4,"types":14,"max_mp":[400,800]}, # 40451 / 6098
	"Mage Wand":{"slots":4,"types":14,"max_mp":[450,900]}, # 40452 / 6112
	"Scepter Wand":{"slots":4,"types":14,"max_mp":[500,1000]}, # 40453 / 6126
	"Phyrole Wand":{"slots":4,"types":14,"max_mp":[550,1100]}, # 40454 / 6140
	"Lucas Wand":{"slots":4,"types":14,"max_mp":[600,1200]}, # 40455 / 6154
	"Croft Wand":{"slots":4,"types":14,"max_mp":[650,1300]}, # 40456 / 6168
	"Dragon God Wand":{"slots":4,"types":14,"max_mp":[750,1500]}, # 40457 / 6182
}

# Derive the fixed defaults from the same ranges as crafted items.
static var BONUSES := {}

static func _static_init() -> void:
	for id in TABLE:
		var defaults := {}
		for key in ["max_hp","max_mp"]:
			if TABLE[id].has(key): defaults[key] = TABLE[id][key][0]
		defaults.make_read_only()
		BONUSES[id] = defaults
	BONUSES.make_read_only()

# EquipmentBonuses.MakeBonusSet(drop=false), lines 92–211. Draw from the
# full list, retry duplicate types, and roll values only on distinct picks.
static func roll(id: String, rng: RandomNumberGenerator) -> Dictionary:
	if id not in TABLE: return {}
	var row: Dictionary = TABLE[id]
	var selected := {}
	var result := {}
	if row.has("priority"):
		# Green, Blue and Yellow Jade reserve CON, DEX and LUK respectively.
		selected[row.priority] = true
		rng.randi_range(5,10)
	for slot in row.slots - selected.size():
		for attempt in 10000:
			var index := rng.randi_range(0,row.types-1)
			if selected.has(index): continue
			selected[index] = true
			# The six base attributes precede HP and MP in dump order.
			# A 20-type book also has a leading MP recovery rate bonus.
			if index == 6 and row.has("max_hp"):
				result["max_hp"] = rng.randi_range(row.max_hp[0],row.max_hp[1])
			elif index == (7 if row.has("max_hp") or row.types==20 else 6) and row.has("max_mp"):
				result["max_mp"] = rng.randi_range(row.max_mp[0],row.max_mp[1])
			elif not (id=="Celestin Necklace" and index==7):
				# Keep the draw for a discarded value. Only Celestin's final
				# type is fixed at 1, which consumes no random value in FOE.
				rng.randi()
			break
	return result

static func valid(id: String, rolls: Variant) -> bool:
	if id not in TABLE or not rolls is Dictionary: return false
	var row: Dictionary = TABLE[id]
	# Every priority is a non-pool stat. Empty rolls are possible wherever
	# enough distinct non-pool choices exist to fill every available slot.
	var other_slots: int = row.slots - rolls.size()
	if other_slots < int(row.has("priority")) or other_slots > row.types - BONUSES[id].size(): return false
	for key in rolls:
		if not (key is String or key is StringName) or not BONUSES[id].has(key): return false
		var amount = rolls[key]
		if not amount is int or amount < row[key][0] or amount > row[key][1]: return false
	return true
