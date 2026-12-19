extends SceneTree
## godot --headless --script res://tests/pet_growth.gd
## Optionally write population statistics with -- --csv=<output>.
const Pets = preload("res://scripts/pet_stats.gd")
const SAMPLES := 256
const LEVELS := [1,10,25,50,75,99,200]
const METRICS := ["STR","DEX","INT","CHA","LUK","CON","HP"]
const TYPES := {
	"wood_rat":"INT","metal_slug":"CON","water_spider":"CON","fire_beetle":"DEX",
	"earth_slime":"LUK","light_bull":"CON","dark_sheep":"INT",
	"metal_rat":"INT","earth_hedgehog":"LUK","metal_spider":"CON","earth_butterfly":"DEX",
	"metal_wolf":"INT","earth_lion":"STR","fire_bull":"CON","earth_poli":"CON",
	"fire_crab":"CON","mud_eagle":"LUK"
}

var rows := PackedStringArray(["species,level,samples,stat,mean,min,max,population_sd"])

func _initialize() -> void:
	seed(4812)
	var expected := randi()
	seed(4812)
	if not _tables():
		push_error("One of the 35 growth profiles differs from PetLevelUp.cs")
		quit(1)
		return
	for species in TYPES:
		if not _simulate(species):
			quit(1)
			return
	if randi() != expected:
		push_error("Pet growth consumed global random numbers")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--csv="): continue
		var file := FileAccess.open(arg.trim_prefix("--csv="),FileAccess.WRITE)
		if file == null or not file.store_string("\n".join(rows) + "\n"):
			push_error("Cannot write growth results to " + arg)
			quit(1)
			return
		file.close()
	print("Growth passed for %d individuals at levels %s" % [SAMPLES * TYPES.size(),LEVELS])
	quit()


func _tables() -> bool:
	var table := FileAccess.open("res://docs/foe-formulas/pets-growth.csv",FileAccess.READ)
	table.get_csv_line()
	var profiles := 0
	while not table.eof_reached():
		var row := table.get_csv_line()
		if row.size() < 9: break
		var expected := [int(row[3]),int(row[5]),int(row[4]),int(row[7]),int(row[8]),int(row[6])]
		if Pets.Growth.chances(row[1],row[2].to_upper()) != expected: return false
		profiles += 1
	return profiles == 35

func _simulate(species: String) -> bool:
	var snapshots := {}
	for level in LEVELS: snapshots[level] = []
	var base := Pets.Growth.starting_stats(species,1,false)
	var potential := Pets.Growth.chances(Pets.SPECIES[species].element,TYPES[species])
	var total_xp := 0
	for level in range(1,200): total_xp += Pets.threshold(level)
	for sample in SAMPLES:
		var id := "%s-%03d" % [species,sample]
		var pet := Pets.individual(species,"Captured","gion","Robin",id,Pets.starter(false))
		var previous := base.duplicate()
		var hp: int = pet.max_hp
		for level in range(1,201):
			if level > 1: Pets.reward(pet,Pets.threshold(level - 1))
			var attrs: Array = pet.attributes
			if pet.level != level or pet.xp != 0 or (level == 1 and attrs != base):
				push_error("%s failed at level %d" % [id,level])
				return false
			var total := 0
			for i in 6:
				var gain: int = attrs[i] - previous[i]
				total += gain
				if gain < 0 or gain > 7:
					push_error("%s invalid %s gain at level %d" % [id,METRICS[i],level])
					return false
			var x: float = attrs[5] + 1.5 * (level - 1)
			if level > 1 and (total != 7 or pet.max_hp - hp < int(.5*x) or pet.max_hp - hp > int(x)):
				push_error("%s invalid growth budget or HP at %d" % [id,level])
				return false
			previous = attrs.duplicate()
			hp = pet.max_hp
			if level not in snapshots: continue
			var stats := Pets.sheet(species,pet)
			if stats.attributes != attrs or stats.potential != potential or stats.hp != hp or stats.max_hp != hp or not Pets.valid(pet):
				push_error("%s sheet disagrees with earned growth at %d" % [id,level])
				return false
			snapshots[level].append(attrs + [hp])
		var batch := Pets.individual(species,"Captured","gion","Robin",id,Pets.starter(false))
		Pets.reward(batch,total_xp + 50)
		if batch.level != 200 or batch.xp != 0 or batch.attributes != pet.attributes or batch.hp != hp:
			push_error("%s differs after a single reward to the cap" % id)
			return false
	return _summarize(species,snapshots,potential,base)

func _summarize(species: String, snapshots: Dictionary, potential: Array, base: Array) -> bool:
	for level in LEVELS:
		for i in METRICS.size():
			var values := PackedInt32Array()
			var sum := 0
			var squares := 0
			for sample in snapshots[level]:
				var n: int = sample[i]
				values.append(n)
				sum += n
				squares += n*n
			var mean := float(sum)/values.size()
			var sd := sqrt(maxf(0,float(squares)/values.size() - mean*mean))
			values.sort()
			rows.append("%s,%d,%d,%s,%.3f,%d,%d,%.3f" % [
				species,level,values.size(),METRICS[i],mean,values[0],values[-1],sd])
			if level > 1 and i < 6 and sd == 0:
				push_error("%s shows no variation in %s at level %d" % [species,METRICS[i],level])
				return false

			if level > 1 and i < 6:
				var draws: int = 7 * (level - 1)
				var chance: float = potential[i] / 100.0
				var tolerance := 5.0 * sqrt(draws * chance * (1 - chance) / SAMPLES)
				if absf(mean - base[i] - chance * draws) > tolerance:
					push_error("%s %s drifted beyond five standard errors at %d" % [species,METRICS[i],level])
					return false
	return true
