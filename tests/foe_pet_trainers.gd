extends SceneTree
## godot --headless --script res://tests/foe_pet_trainers.gd
## Compare the runtime catalog with the SQL and trainer exports, without
## opening a traveler slot or accessing a running game's interaction state.
const Actions = preload("res://scripts/foe_pet_actions.gd")
const Trainers = Actions.Trainers
const Enemies = preload("res://scripts/enemy_stats.gd")

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	_catalog()
	_permissions()
	_confirmation()
	print("Pet trainers: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _catalog() -> void:
	var rules := FileAccess.open("res://docs/foe-formulas/pets-teaching.csv",FileAccess.READ)
	rules.get_csv_line()
	var table := {}
	while not rules.eof_reached():
		var row := rules.get_csv_line()
		if row.size() < 5: break
		table[int(row[0])] = {"level":int(row[2]),"order":maxi(1,int(row[3])),"guid":row[4]}
	var seen := {}
	check(Trainers.names().size()==25,"All relevant teachers are registered")
	for npc in Trainers.names():
		check(not Trainers.location(npc).is_empty() and not Trainers.venue(npc).is_empty(),"Trainer directions for " + npc)
		check(Trainers.area(npc) == ("south_cottage" if npc=="Modrey" else "gion_13"),"Playable room for " + npc)
		var rank := 0
		for skill in Trainers.skills(npc):
			rank += 1
			check(skill not in seen and Trainers.teacher(skill)==npc,"Unique teacher for %d" % skill)
			seen[skill] = true
			check(table[skill].guid==Trainers.CATALOG[npc].guid,"Source trainer GUID for %d" % skill)
			check(table[skill].order==rank and Actions.row(skill).level==table[skill].level,"Order and level for %d" % skill)
	check(seen.size()==47 and seen.has_all(Actions.MOVES.keys()),"Every supported action has a teacher")
	check(Trainers.teacher(1121)=="Puzka" and Trainers.teacher(1091)=="Cato","Sacrifice and Transfer HP have distinct teachers")
	check(Trainers.teacher(1301)=="Ninja Little Peach" and Trainers.teacher(1111)=="Argen the Strong","Special teachers")
	check(Trainers.teacher(0)=="" and Trainers.skills("Unknown").is_empty() and Trainers.area("Unknown")=="","Unknown teacher and skill")

func _permissions() -> void:
	var species := {}
	for key in Enemies.TEMPLATES:
		species[Enemies.TEMPLATES[key].template_id] = key
	var data := FileAccess.open("res://docs/foe-formulas/pets-species.csv",FileAccess.READ)
	data.get_csv_line()
	var tested := 0
	var pairs := 0
	var unavailable := 0
	while not data.eof_reached():
		var row := data.get_csv_line()
		if row.size()<16: break
		if int(row[0]) not in species: continue
		var model: String = species[int(row[0])]
		tested += 1
		var pet := {"species":model,"level":200,"skills":[]}
		var p := {"pet_progress":{"selected":pet},"cart_pet":""}
		var allowed := row[15].split(" ",false)
		for code in allowed:
			var move:=int(code)
			if move in Actions.MOVES: continue
			# The Light families have two additional chains in the export.
			# Their five ranks are not yet part of the trainer catalog.
			check(move in [1241,1242,1243,1251,1252] and Trainers.teacher(move).is_empty(),"Unimplemented Light move "+code)
			unavailable+=1
		check(Actions.slots(model)==int(row[13]),"Slot count for " + model)
		for npc in Trainers.names():
			pet.skills.clear()
			for skill in Trainers.skills(npc):
				var label := "%s · %s · %d" % [model,npc,skill]
				if str(skill) not in allowed:
					check(Actions.teach(p,"selected",skill,npc)!="" and pet.skills.is_empty(),"Reject incompatible " + label)
					continue
				pairs += 1
				check(Trainers.next_skill(pet,npc)==skill,"Offer only the next rank for " + label)
				var before: Array = pet.skills.duplicate()
				pet.level = Actions.row(skill).level - 1
				check(Actions.teach(p,"selected",skill,npc)!="" and pet.skills==before,"Too young for " + label)
				pet.level += 1
				check(Actions.teach(p,"selected",skill,npc)=="" and pet.skills==[skill],"Exact level qualifies for " + label)
				check(Actions.valid(pet) and Trainers.current_skill(pet,npc)==skill,"Valid individual record for " + label)
				check(Actions.teach(p,"selected",skill,npc)!="" and pet.skills==[skill],"No duplicate rank for " + label)
			if not pet.skills.is_empty():
				check(Trainers.next_skill(pet,npc)==0,"No further upgrade for %s with %s" % [model,npc])
				check(Actions.erase(p,"selected",pet.skills[0],npc)=="" and pet.skills.is_empty(),"Erase the chain from %s with %s" % [model,npc])
	check(tested==27 and tested==Enemies.TEMPLATES.size(),"Trainer coverage for every species")
	check(pairs==305 and unavailable==25,"All 330 permissions across implemented and unimplemented ranks")

func _confirmation() -> void:
	var pet := {"species":"light_bull","level":75,"skills":[1021,1111]}
	var p := {"pet_progress":{"selected":pet,"other":pet.duplicate(true)},"cart_pet":"selected"}
	check(Actions.teach(p,"selected",1022,"Modrey")!="" and Actions.teach(p,"selected",1022,"")!="","Wrong and missing trainers")
	check(Actions.teach(p,"missing",1022,"Ravel")!="" and Actions.erase(p,"missing",1021,"Ravel")!="","Reject stale pet selection")
	check(Actions.teach(p,"selected",1023,"Ravel")!="" and pet.skills==[1021,1111],"Cannot skip Super Boost")
	check(Actions.teach(p,"selected",1031,"Lans")!="" and pet.skills==[1021,1111],"A new chain needs a free slot")
	check(Actions.teach(p,"selected",1022,"Ravel")=="" and pet.skills==[1022,1111],"An upgrade replaces the original slot")
	check(Actions.erase(p,"selected",1021,"Ravel")!="" and pet.skills==[1022,1111],"Stale erase cannot remove an upgraded skill")
	check(Actions.erase(p,"selected",1111,"Ravel")!="" and p.cart_pet=="selected","Wrong teacher cannot erase an active skill")
	check(Actions.erase(p,"selected",1111,"Argen the Strong")=="" and p.cart_pet=="","Erasing Cart Pulling disengages the cart")
	check(Actions.teach(p,"selected",1031,"Lans")=="" and pet.skills==[1022,1031],"Released slot can be reused")
	check(p.pet_progress.other.skills==[1021,1111],"Training leaves the other pet of the same species unchanged")
