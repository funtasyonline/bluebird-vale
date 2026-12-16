extends RefCounted
## Timed inventory effects in UserInfo.RecalculateStats. Callers pass Unix
## seconds and fresh, unbuffed stats or permanent maxima on each calculation.

# Core/Settings.cs:145–163 and UserInfo.cs:4174–4267. Prices are template
# prices, not the rates of special vendors. Uses are the starting durability
# of a tool or one consumable. Database/Scripts/foe.sql, item_templates
# 3100–3102,3154–3159,3192–3197,3722–3723,3872–3878.
const ATTRIBUTES := ["STR","DEX","INT","CHA","LUK","CON"]
const ITEMS := {
	# Vale's Strength Booster is FOE's Strength Boost (20319).
	"Strength Booster":{"seconds":600,"price":225,"uses":1,"stats":{0:10}},
	"Accelerator":{"seconds":600,"price":323,"uses":1,"stats":{1:10}},
	"Enhanced Accelerator":{"seconds":900,"price":14684,"uses":1,"stats":{1:60}},
	"Enhanced Strength Boost":{"seconds":900,"price":16160,"uses":1,"stats":{0:60}},
	"Millennium Elixir":{"seconds":900,"price":18000,"uses":1,"stats":{5:70}},
	"Potion of Hero":{"seconds":900,"price":20000,"uses":1,"stats":{0:75,1:75}},
	"Factor of Ocean":{"seconds":900,"price":23000,"uses":1,"stats":{2:75,0:75}},
	"Witch Essence":{"seconds":900,"price":26000,"uses":1,"stats":{1:90,4:90}},
	# These cooking products are type 0 items. Their handlers only add a timer.
	"Enchantress Ration":{"seconds":900,"price":14000,"uses":1,"stats":{2:70}},
	"John's Stamina Drink":{"seconds":900,"price":16000,"uses":1,"stats":{4:70}},
	"Spicy Hot Pot":{"seconds":900,"price":18000,"uses":1,"stats":{2:75,4:75}},
	"Witch Herb Drink":{"seconds":900,"price":20000,"uses":1,"stats":{2:90,4:90}},
	"Life Doll":{"seconds":3600,"price":3000,"uses":10,"pool":"HP","percent":10},
	"Magic Doll":{"seconds":3600,"price":3000,"uses":10,"pool":"MP","percent":10},
	"Advanced Life Doll":{"seconds":3600,"price":8000,"uses":10,"pool":"HP","percent":25},
	"Advanced Magic Doll":{"seconds":3600,"price":8000,"uses":10,"pool":"MP","percent":25},
	"Lonely Life Doll":{"seconds":3600,"price":4,"uses":1,"pool":"HP","percent":25},
	"Lonely Magic Doll":{"seconds":3600,"price":4,"uses":1,"pool":"MP","percent":25},
	# foe.sql:3725,3875 and Scripts/Items/BumperDoll.cs:12–60.
	"Bumper Doll":{"seconds":3600,"price":3000,"uses":6},
	"Lonely Bumper Doll":{"seconds":3600,"price":4,"uses":1}
}

# Scripts/Items/*_OnUse checks, lines 30–42 of each stat item. The exclusions
# are explicit. For instance Factor of Ocean can stack with Potion of Hero
# even though both raise STR. LonelyDolls.cs:11–13 shares the advanced timers.
const EXCLUSIVE := [
	["Strength Booster","Enhanced Strength Boost","Potion of Hero"],
	["Accelerator","Enhanced Accelerator","Potion of Hero","Witch Essence"],
	["Factor of Ocean","Enchantress Ration","Spicy Hot Pot","Witch Herb Drink"],
	["Witch Essence","John's Stamina Drink","Spicy Hot Pot","Witch Herb Drink"],
	["Advanced Life Doll","Lonely Life Doll"],
	["Advanced Magic Doll","Lonely Magic Doll"],
	["Bumper Doll","Lonely Bumper Doll"]
]

static func valid(active: Variant) -> bool:
	if not active is Dictionary: return false
	for id in active:
		if not (id is String or id is StringName) or id not in ITEMS: return false
		if not active[id] is int or active[id] <= 0: return false
	for group in EXCLUSIVE:
		var found := false
		for id in group:
			if not active.has(id): continue
			if found: return false
			found = true
	return true

static func remaining(active: Dictionary, id: String, now: int) -> int:
	return maxi(0,active.get(id,0) - now)

# The caravan uses template prices for full tools. Vale sells the single-use
# token prizes for one equivalent use of the corresponding tool.
static func bundle_price(id: String) -> int:
	if id.begins_with("Lonely "):
		var tool: Dictionary = ITEMS["Bumper Doll" if id == "Lonely Bumper Doll" else id.replace("Lonely ","Advanced ")]
		return int(tool.price / float(tool.uses))
	return ITEMS[id].price

static func error(active: Dictionary, id: String, now: int) -> String:
	if id not in ITEMS: return "Unknown item."
	if remaining(active,id,now) > 0: return "%s is already active." % id
	for group in EXCLUSIVE:
		if id not in group: continue
		for other in group:
			if remaining(active,other,now) > 0: return "%s is already active." % other
	# LifeDoll.cs:33–34 and MagicDoll.cs:33–34 check a display name instead
	# of the advanced timer key. FOE allows the regular doll second only.
	if ITEMS[id].get("percent",0) == 25:
		var regular := "Life Doll" if ITEMS[id].pool == "HP" else "Magic Doll"
		if remaining(active,regular,now) > 0: return "%s is already active." % regular
	return ""

static func activate(active: Dictionary, id: String, now: int) -> bool:
	if not error(active,id,now).is_empty(): return false
	prune(active,now)
	active[id] = now + ITEMS[id].seconds
	return true

static func prune(active: Dictionary, now: int) -> bool:
	var changed := false
	for id in active.keys():
		if active[id] <= now:
			active.erase(id)
			changed = true
	return changed

static func apply_stats(stats: Array, active: Dictionary, now: int) -> void:
	for id in active:
		if active[id] <= now: continue
		var changes: Dictionary = ITEMS[id].get("stats",{})
		for attribute in changes: stats[attribute] += changes[attribute]

# UserInfo.cs:4249–4267 always applies the regular multiplier first,
# truncating each intermediate result regardless of activation order.
static func _maximum(base: int, active: Dictionary, now: int, regular: String) -> int:
	if remaining(active,regular,now) > 0: base = int(base * 1.1)
	if remaining(active,"Advanced " + regular,now) > 0 or remaining(active,"Lonely " + regular,now) > 0:
		base = int(base * 1.25)
	return base

static func max_hp(base: int, active: Dictionary, now: int) -> int:
	return _maximum(base,active,now,"Life Doll")

static func max_mp(base: int, active: Dictionary, now: int) -> int:
	return _maximum(base,active,now,"Magic Doll")

# Battle.cs:7596–7601 and LonelyDolls.cs:134–157. Both items use one timer.
static func bumper_damage(power: int, active: Dictionary, now: int) -> int:
	if remaining(active,"Bumper Doll",now) > 0 or remaining(active,"Lonely Bumper Doll",now) > 0:
		return int(power / 2.0)
	return power

static func description(id: String) -> String:
	if id not in ITEMS: return ""
	var item: Dictionary = ITEMS[id]
	var parts := PackedStringArray()
	if id.ends_with("Bumper Doll"):
		parts.append("Physical damage −50%")
	elif item.has("pool"):
		parts.append("Max %s +%d%%" % [item.pool,item.percent])
	else:
		for attribute in item.stats:
			parts.append("%s +%d" % [ATTRIBUTES[attribute],item.stats[attribute]])
	return "%s · %d min" % [", ".join(parts),item.seconds / 60]
