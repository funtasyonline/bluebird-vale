extends SceneTree
## godot --headless --script res://tests/pet_growth.gd -- --csv=res://docs/pet-phase1/growth.csv

const Pets = preload("res://scripts/pet_stats.gd")
const SAMPLES := 256
const LEVELS := [1,10,25,50,75,99]
const METRICS := ["STR","DEX","INT","CHA","LUK","CON","HP","MP"]
const TENDENCIES := {
	"wood_rat":["DEX","LUK"], "metal_slug":["CON","STR"], "water_spider":["INT","DEX"],
	"fire_beetle":["STR","INT"], "earth_slime":["CON","INT"], "light_bull":["STR","CON"],
	"dark_sheep":["CHA","INT"], "slime":["INT","CON"], "fox":["STR","CHA"], "hare":["DEX","LUK"]
}

var rows := PackedStringArray(["species,level,samples,stat,mean,min,max,population_sd"])

func _initialize() -> void:
	seed(4812)
	var expected := randi()
	seed(4812)
	for species in TENDENCIES:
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
	print("Growth passed for %d individuals at levels %s" % [SAMPLES * TENDENCIES.size(),LEVELS])
	quit()

func _simulate(species: String) -> bool:
	var snapshots := {}
	for level in LEVELS: snapshots[level] = []
	var primary := METRICS.find(TENDENCIES[species][0])
	var secondary := METRICS.find(TENDENCIES[species][1])
	var base: Array = Pets.SPECIES[species].base
	for sample in SAMPLES:
		var id := "%s-%03d" % [species,sample]
		var pet := Pets.individual(species,"Captured","gion","Robin",id,Pets.starter(false))
		var potential := Pets.potential(pet)
		var previous := base.duplicate()
		var start := base.duplicate()
		for level in range(1,100):
			if level > 1: Pets.reward(pet,24 * (level - 1))
			var attrs: Array = pet.attributes
			if pet.level != level or pet.xp != 0 or (level == 1 and attrs != base):
				push_error("%s failed at level %d" % [id,level])
				return false
			var total := 0
			for i in 6:
				total += attrs[i]
				var gain: int = attrs[i] - previous[i]
				if gain < 0 or gain > 5 or (i == primary and level > 1 and gain == 0):
					push_error("%s invalid %s gain at level %d" % [id,METRICS[i],level])
					return false
				if (level-1) % 6 == 0 and level > 1:
					var target := 12 if i == primary else (6 if i == secondary else 3)
					if absi(potential[i] - target) > 1 or attrs[i] - start[i] != potential[i]:
						push_error("%s exceeded %s growth limits at level %d" % [id,METRICS[i],level])
						return false
			if total != 42 + 5 * (level-1):
				push_error("%s has %d points at level %d" % [id,total,level])
				return false
			previous = attrs.duplicate()
			if (level-1) % 6 == 0: start = previous
			if level not in snapshots: continue
			var stats := Pets.sheet(species,pet,0)
			var hp: int = 12 + 2 * attrs[5] + 2 * (level-1)
			var mp := 9 + 3 * floori((level-1 + attrs[2] - base[2])/3.0)
			if stats.attributes != attrs or stats.potential != potential or stats.max_hp != hp or stats.max_mp != mp:
				push_error("%s sheet disagrees with earned growth at level %d" % [id,level])
				return false
			snapshots[level].append(attrs + [hp,mp])
		var batch := Pets.individual(species,"Captured","gion","Robin",id,Pets.starter(false))
		Pets.reward(batch,24 * 98 * 99 / 2 + 50)
		if batch.level != 99 or batch.xp != 0 or batch.attributes != pet.attributes:
			push_error("%s differs after a single reward to the cap" % id)
			return false
	return _summarize(species,snapshots,primary,secondary,base)

func _summarize(species: String, snapshots: Dictionary, primary: int, secondary: int, base: Array) -> bool:
	for level in LEVELS:
		var gains := []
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
			if i < 6: gains.append(mean-base[i])
			if level > 1 and i < 6 and sd == 0:
				push_error("%s shows no variation in %s at level %d" % [species,METRICS[i],level])
				return false
		if level == 1: continue
		var ranked := gains.duplicate()
		ranked.sort()
		if gains[primary] != ranked[-1] or gains[secondary] != ranked[-2]:
			push_error("%s lost its growth tendencies at level %d" % [species,level])
			return false
	return true
