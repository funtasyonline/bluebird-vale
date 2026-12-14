extends Control
## Independent field windows. Empty space belongs to the field, each panel
## and its children stop clicks before they can reach the walk controls.
signal changed(message: String)
signal pet_fed(id: String)
signal field_skill(id: String)
const Data = preload("res://scripts/profile.gd")
const SkillBook = preload("res://scripts/skill_book.gd")
const Combat = preload("res://scripts/combat.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const PetCare = preload("res://scripts/pet_care.gd")
const PetCompare = preload("res://scripts/pet_compare.gd")
const Closeup=preload("res://scripts/companion_view.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {"bag":"Inventory", "status":"Attributes", "work":"Class skills",
	"book":"Pet List", "collection":"Pet Collection"}
const PET_ROWS := 3
const PET_ROLE_ICONS = {"combat":"strike", "armor":"guard", "magic":"skill", "soul":"moon", "rest":"sun"}
const GEAR_ROLES = {"weapon":"arms","chest":"armor"}
const PET_EFFECTS = [
	"Strength raises physical attack and Arms damage.",
	"Dexterity raises skill power, Guard, accuracy, evasion and Arms hit rating.",
	"Intelligence raises spell power, MP, Magic, Soul and Arms technique bonuses.",
	"Charisma strengthens damage from Bond and Soul protection.",
	"Luck raises critical chance up to 25%, accuracy, evasion and Armor evasion.",
	"Constitution raises HP and Armor protection."
]
const Catalog = preload("res://scripts/item_catalog.gd")
const GEAR_ICONS = Catalog.GEAR_ICONS
const PAGE_SIZE = Data.BAG_PAGE_SIZE
const LOOT_ICONS = Catalog.LOOT_ICONS
const Site = preload("res://scripts/work_site.gd")
const BAG_ROW_HEIGHT = 44
const GEAR_COLUMNS = 4
const GEAR_HEIGHT = 46
const GEAR_LEFT = 74
var profile: Data
var windows := {}
var skill_book: SkillBook
var inspected_pet := ""
enum PetPage { STATS, FUNCTIONS, CARE }
var pet_page := PetPage.STATS
var showing_functions: bool:
	get: return pet_page == PetPage.FUNCTIONS
var _feed_item := ""
var _offer_food: Button
var item_key := ""
var bag_held := ""
var bag_page := 0
var _pages: Control
var _bag_caption: Label
var _balance: Label
var _search: LineEdit
var _query := ""
var _worn := false
var bag_grid: Control
var item_action: Button
var page_buttons: Array[Button] = []
var _gear_buttons := {}
var _preview_facing := 1
var increases: Array[Button] = []
var _item_name: Label
var _item_note: Label
var _cell := 48

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var old_width := size.x
	size = get_viewport_rect().size
	_cell = 48 if size.x < 940 else 50
	for key in windows:
		var f: Panel = windows[key]
		if key == "bag":
			f.position.x += size.x - old_width + f.size.x - _bag_size().x
			f.size = _bag_size()
			_render(key)
		elif key == "work":
			f.position.y = minf(f.position.y, size.y - f.size.y - 110)
		f.position = f.position.clamp(Vector2.ZERO, size - f.size)

func _bag_size() -> Vector2:
	return Vector2(5 * _cell + 26, 136 + _sheet_height() + 3 * BAG_ROW_HEIGHT)

func _sheet_height() -> int:
	return 57 + ceili(Data.GEAR.size()/float(GEAR_COLUMNS)) * GEAR_HEIGHT

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventMouseButton or not event.pressed:
		return
	for i in range(get_child_count() - 1, -1, -1):
		var f := get_child(i) as Panel
		if f.get_global_rect().has_point(event.position):
			f.move_to_front()
			return

func toggle(which: String) -> void:
	if which not in TITLES:
		return
	if windows.has(which):
		_close(which)
		return
	var bounds := Rect2(8, 212, 246, 246)
	if which == "bag":
		bounds.size = _bag_size()
		# Keep the quest banner and the hotbar visible at 800 × 600.
		bounds.position = Vector2(size.x - bounds.size.x - 8, 96)
		if profile.egg:
			item_key = "egg"
			bag_page = floori(profile.bag_slots.egg / float(PAGE_SIZE))
	else:
		for key in windows.keys():
			if key != "bag":
				bounds.position = windows[key].position
				# The taller book can cover the minimap in a short window.
				if key == "work": bounds.position.y = maxf(bounds.position.y,212)
				_close(key)
		if which == "work":
			bounds.size = SkillBook.WINDOW
			bounds.position.y = minf(bounds.position.y, size.y - bounds.size.y - 110)
		if which in ["book", "collection"]:
			inspected_pet = profile.pet
			pet_page = PetPage.STATS
			_feed_item = ""
	windows[which] = S.plate(self, bounds, "azure")
	_render(which)

func _close(which: String) -> void:
	if not windows.has(which):
		return
	var f: Panel = windows[which]
	windows.erase(which)
	f.hide()
	remove_child(f)
	f.queue_free()
	if which == "work": skill_book = null
	if which == "bag":
		bag_held = ""
		item_key = ""
		_query = ""
		_worn = false

func close_top() -> bool:
	if windows.is_empty():
		return false
	var top:=get_child(-1)
	if top.has_node("PetCloseup") or top.has_node("PetCompare"):
		_render(windows.find_key(top))
		return true
	_close(windows.find_key(top))
	return true

func close_all() -> void:
	for key in windows.keys():
		_close(key)

func refresh() -> void:
	for key in windows:
		_render(key)

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _tab(f: Control, r: Rect2, text: String, callback: Callable) -> Button:
	var b := S.button(f, r, text, callback)
	b.add_theme_stylebox_override("disabled", S.frame("amber"))
	b.add_theme_color_override("font_disabled_color", S.CREAM)
	return b

func _render(key: String) -> void:
	var f: Panel = windows[key]
	if key == "work" and skill_book:
		skill_book.refresh()
		return
	_clear(f)
	var caption: String = TITLES[key]
	if key == "bag":
		caption = ""
	elif key == "status":
		f.size.y = 278
	elif key in ["book", "collection"] and not profile.roster.is_empty():
		if inspected_pet not in profile.roster:
			inspected_pet = profile.pet if profile.pet in profile.roster else profile.roster[0]
		# Keep the roster beside the detail sheet, clear of Inventory at 800×600.
		f.size = Vector2(514,322)
		f.position.y = minf(f.position.y, size.y - f.size.y - 110)
	f.position = f.position.clamp(Vector2.ZERO, size - f.size)
	S.titlebar(f, caption, _close.bind(key))
	if key == "bag":
		_inventory(f)
		return
	var x := 8
	for tab in [["status","Status",53], ["work","Skills",48], ["book","Pets",45], ["collection","Collection",78]]:
		var b := _tab(f, Rect2(x,28,tab[2],24), tab[1], toggle.bind(tab[0]))
		b.disabled = key == tab[0]
		b.tooltip_text = TITLES[tab[0]]
		x += int(tab[2]) + 2
	match key:
		"status": _status(f)
		"work":
			skill_book = SkillBook.new()
			S.place(f,skill_book,Rect2(8,28,498,360))
			skill_book.setup(profile)
			skill_book.field_skill.connect(field_skill.emit)
			skill_book.promoted.connect(func(message: String):
				refresh()
				changed.emit(message)
			)
		"book", "collection":
			_pet_list(f, key)
			for button in f.find_children("*","Button",true,false):
				button.focus_mode = FOCUS_ALL

func _status(f: Panel) -> void:
	var above := S.plate(f, Rect2(8,56,230,84), "inset")
	S.label(above, Rect2(4,2,222,21), "%s   Lv. %d" % [profile.hero_name, profile.level], 15, S.GOLD, true, true).clip_text = true
	S.label(above, Rect2(4,23,222,20), profile.race + "  •  " + profile.current_class(), 13, S.CREAM, true)
	S.label(above, Rect2(6,42,218,19), "HP   %d/%d     MP   %d/%d" % [profile.hp, profile.max_hp(), profile.mp, profile.max_mp()], 13, S.CREAM, true)
	S.label(above, Rect2(6,61,218,19), "XP   %d / %d" % [profile.xp, profile.level * 24], 13, S.GOLD, true)
	var attrs := profile.stats()
	var points := profile.unspent_points()
	var balance := "1 point to assign" if points == 1 else "%d points to assign" % points
	S.label(f,Rect2(6,141,234,21),balance,13,S.GOLD,true,true)
	S.label(f,Rect2(8,252,230,20),"Per level   ·   3 random + 3 to assign",12,S.PALE,true)
	increases.clear()
	for i in range(6):
		var row := S.plate(f, Rect2(8 + i % 2 * 116,163 + floori(i / 2.0) * 30,114,29), "slot")
		S.label(row, Rect2(6,1,38,27), Data.ATTRIBUTES[i], 12, S.CREAM)
		S.label(row, Rect2(44,1,39,27), str(attrs[i]), 14, S.GOLD, true, true)
		var b := S.button(row, Rect2(84,3,26,24), "+", _increase.bind(i),true)
		var description: String = ["Strength · physical attack","Dexterity · defense and Feint","Intelligence · mana and Fire Bolt","Charisma · companion damage","Luck · run chance and rewards","Constitution · maximum HP"][i]
		row.tooltip_text = "%s\nLevel gains   +%d random   +%d assigned" % [description,profile.random_growth[i],profile.growth[i]]
		b.tooltip_text = row.tooltip_text
		b.accessibility_name = "Raise "+Data.ATTRIBUTES[i]
		b.disabled = points<=0
		increases.append(b)

func _increase(index: int) -> void:
	if not profile.raise_attribute(index):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("%s +1   ·   %d points remaining" % [Data.ATTRIBUTES[index],profile.unspent_points()])

func _empty(f: Panel, icon: String, headline: String, sub: String) -> void:
	var p := S.plate(f, Rect2(8,57,230,181), "inset")
	S.tex(p, Rect2(86,26,58,58), S.texture(icon))
	S.label(p, Rect2(5,90,220,24), headline, 15, S.GOLD, true, true)
	S.label(p, Rect2(5,116,220,22), sub, 12, S.CREAM, true)

func _portrait(parent: Node, p: Vector2, species: String, known: bool) -> void:
	var actor := Actor.new()
	parent.add_child(actor)
	actor.position = p + (Vector2(5,0) if species == "fox" else Vector2.ZERO)
	actor.preview = known
	actor.setup(species, {"slime":31,"fox":36,"hare":44,"water_spider":26,"fire_beetle":29,"metal_slug":30}.get(species,35))
	if not known:
		actor.modulate = Color("#050b1a")
		actor.set_process(false)

func _closeup(id:String,key:String) -> void:
	if id not in profile.roster or profile.pet_species(id) not in Data.PetStats.GION or not windows.has(key): return
	var f:Panel=windows[key]
	if f.has_node("PetCloseup"): return
	inspected_pet=id
	for row in f.get_children().slice(1): row.hide()
	var viewer:=Closeup.new()
	viewer.name="PetCloseup"
	S.place(f,viewer,Rect2(6,49,502,244))
	viewer.closed.connect(_render.bind(key))
	viewer.setup(profile.pet_species(id),profile.pet_stats(id).level,profile.pet_name(id))

func _compare(key: String) -> void:
	var f: Panel = windows[key]
	for row in f.get_children().slice(1): row.hide()
	var comparison := PetCompare.new()
	comparison.name = "PetCompare"
	S.place(f,comparison,Rect2(6,28,502,286))
	comparison.closed.connect(_render.bind(key))
	comparison.setup(profile,inspected_pet)

func _care(key: String) -> void:
	pet_page = PetPage.CARE
	_render(key)

func _from_bag() -> void:
	var food := item_key
	bag_held = ""
	if not windows.has("book"): toggle("book")
	_feed_item = food
	_care("book")
	windows.book.move_to_front()

func _select_food_recipient(id: String, key: String) -> void:
	inspected_pet = id
	_care(key)

func _care_updated(message: String, fed: bool) -> void:
	if fed:
		pet_fed.emit(inspected_pet)
		if item_key != "" and item_key not in profile.bag_slots: item_key = ""
		_feed_item = ""
	refresh()
	changed.emit(message)

func _inspect_pet(id: String, key: String, functions := false) -> void:
	inspected_pet = id
	pet_page = PetPage.FUNCTIONS if functions else PetPage.STATS
	_render(key)

func _pet_list(f: Panel, key: String) -> void:
	var collection := key == "collection"
	if profile.roster.is_empty() and not collection:
		_empty(f, "egg", "No companions yet", "Hatch a Beast Egg to meet one.")
		return
	var ids: Array = Data.PetStats.collection(profile) if collection else profile.roster
	var step := 61 if profile.roster.is_empty() else 71
	if inspected_pet in profile.roster:
		var stats := profile.pet_stats(inspected_pet)
		_pet_sheet(f, key, Data.PETS[profile.pet_species(inspected_pet)], stats)
		var care := S.button(f,Rect2(8,278,110,32),"Care",_care.bind(key),pet_page != PetPage.CARE)
		care.disabled = pet_page == PetPage.CARE
		care.tooltip_text = "Rename, mark a favorite or share food."
		var compare := S.button(f,Rect2(123,278,113,32),"Compare",_compare.bind(key))
		compare.disabled = profile.roster.size() < 2
		compare.tooltip_text = "Compare strength and growth." if not compare.disabled else "Needs two companions."
		var status := S.plate(f,Rect2(246,272,260,42),"jade")
		var latest: String = profile.pet_progress[inspected_pet].recent
		var title := Data.PetStats.relationship(stats.bond) + "  ·  %d/100" % stats.bond
		if latest != "": title += "  ·  " + latest
		var bond_line := S.label(status,Rect2(3,1,254,20),title,12,S.GOLD,true)
		bond_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		S.label(status,Rect2(3,21,254,18),Data.PetStats.next_role(stats.bond),12,S.CREAM,true)
		status.tooltip_text = title + "\nWin, train, walk or share food to grow closer."
	var rows: Control = f
	var origin := Vector2(8,57)
	if ids.size()>PET_ROWS:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		S.place(f,scroll,Rect2(origin,Vector2(242,step*PET_ROWS)))
		rows = Control.new()
		rows.custom_minimum_size = Vector2(228,ids.size()*step)
		scroll.add_child(rows)
		origin = Vector2.ZERO
		var start := clampi(ids.find(profile.pet_species(inspected_pet) if collection else inspected_pet)-1,0,ids.size()-PET_ROWS)
		scroll.set_deferred("scroll_vertical",start*step)
	for i in range(ids.size()):
		var species: String = ids[i] if collection else profile.pet_species(ids[i])
		var id: String = profile.first_pet(species) if collection else ids[i]
		var info: Dictionary = Data.PETS[species]
		var known := not id.is_empty()
		var selected := known and inspected_pet == id
		var title: String = info.name if collection else profile.pet_name(id)
		var row := S.plate(rows, Rect2(origin.x,origin.y+i*step,228,step-3), "jade" if selected else "slot")
		_portrait(row, Vector2(27,45 if known else 50), species, known)
		if known and species in Data.PetStats.GION:
			var view:=Button.new()
			S.place(row,view,Rect2(2,2,55,45))
			view.name="Inspect_"+id
			view.flat=true
			view.focus_mode=Control.FOCUS_NONE
			view.mouse_default_cursor_shape=CURSOR_POINTING_HAND
			view.accessibility_name="Inspect "+title
			view.tooltip_text="View "+title+" up close"
			view.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			for state in ["hover","pressed"]:
				view.add_theme_stylebox_override(state,S.box(Color("ffd88714"),S.GOLD,6,1))
			view.pressed.connect(_closeup.bind(id,key))
			S.label(row,Rect2(43,2,14,14),"+",13,S.GOLD,true,true)
		if collection:
			S.label(row, Rect2(150,5,74,23), "#%02d" % (i+1), 13, S.GOLD, true, true)
		if not known:
			S.label(row, Rect2(60,7,90,22), "Unknown", 14, S.CREAM, false, true)
			S.label(row, Rect2(60,29,158,20), "Undiscovered", 12, S.PALE)
			continue
		var stats := profile.pet_stats(id)
		var role := profile.pet_role(id)
		var reason := profile.pet_role_error(id,role)
		var status := role.capitalize() + ("*" if reason != "" else "")
		S.label(row, Rect2(2,46,55,20), status, 11, S.PALE if role=="rest" else S.GOLD, true)
		if reason != "": row.tooltip_text = "Paused. " + reason
		var name_tag := S.label(row,Rect2(58,4,90,21),title,12 if title.length()>9 else 14,S.GOLD,false,true)
		name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_tag.mouse_filter = MOUSE_FILTER_PASS
		name_tag.tooltip_text = title + "  ·  " + info.name + "\n" + info.description
		if profile.pet_progress[id].favorite:
			S.label(row,Rect2(2,0,15,18),"★",14,S.GOLD,true)
		S.label(row, Rect2(60,25,90,18), "%s · Lv. %d" % [info.element,stats.level], 12, S.CREAM)
		S.label(row, Rect2(60,44,90,18), "Bond %d" % stats.bond, 12, S.PALE)
		var picking := pet_page == PetPage.CARE and _feed_item != ""
		var b := S.button(row,Rect2(150,35,74,26),"Select" if picking else "Stats",_select_food_recipient.bind(id,key) if picking else _inspect_pet.bind(id,key))
		b.accessibility_name = b.text + " for " + title
		b.disabled = selected
		if not collection:
			var active := profile.pet == id
			S.button(row, Rect2(150,6,74,26), "Following" if active else "Call", choose_pet.bind(id), true).disabled = active
	if ids.size() < PET_ROWS:
		var hint := S.plate(f, Rect2(8,57+ids.size()*step,230,(PET_ROWS-ids.size())*step-3), "inset")
		var y := (hint.size.y-42)*.5
		var capture := profile.can_capture()
		S.tex(hint, Rect2(10,y,42,42), S.texture("stone" if capture else "book"))
		S.label(hint, Rect2(60,y,161,20), "Use a Seal Stone" if capture else "Train your pet", 13, S.GOLD, false, true)
		S.label(hint, Rect2(60,y+20,161,20), "Check the capture limit" if capture else "Win battles to gain Bond", 12, S.CREAM)

func _pet_meter(sheet: Panel, x: int, title: String, value: int, cap: int, color: String) -> ProgressBar:
	var meter := Art.meter(sheet, Rect2(x,29,121,17), color)
	meter.mouse_filter = Control.MOUSE_FILTER_STOP
	meter.max_value = maxi(cap, 1)
	meter.value = value if cap else 1
	var text := "%s   %d / %d" % [title,value,cap] if cap else "Max level"
	S.label(sheet, Rect2(x,27,121,21), text, 12, Color.WHITE, true).add_theme_constant_override("outline_size",3)
	return meter

func _pet_sheet(f: Panel, key: String, info: Dictionary, stats: Dictionary) -> void:
	var sheet := S.plate(f, Rect2(246,28,260,240), "inset")
	if pet_page == PetPage.CARE:
		var care := PetCare.new()
		S.place(sheet,care,Rect2(0,0,260,240))
		care.back.connect(_inspect_pet.bind(inspected_pet,key))
		care.food_chosen.connect(func(food: String): _feed_item = food)
		care.updated.connect(_care_updated)
		care.setup(profile,inspected_pet,_feed_item)
		return
	var caption := "Stats" if showing_functions else "Functions"
	var toggle_sheet := S.button(sheet, Rect2(174,4,80,22), caption, _inspect_pet.bind(inspected_pet,key,not showing_functions), true)
	toggle_sheet.accessibility_name = caption + " for " + profile.pet_name(inspected_pet)
	if showing_functions:
		_pet_functions(sheet, info, stats)
		return
	sheet.tooltip_text = "HP and MP refill each battle."
	var tag := S.label(sheet,Rect2(5,2,165,25),"%s  ·  Lv. %d" % [profile.pet_name(inspected_pet),stats.level],13,S.GOLD,true,true)
	tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var xp := _pet_meter(sheet, 7, "XP", stats.xp, stats.next_xp, "xp")
	xp.tooltip_text = "%d XP to the next level." % (stats.next_xp-stats.xp) if stats.next_xp else "Maximum level reached."
	var bond := _pet_meter(sheet, 132, "Bond", stats.bond, 100, "food")
	bond.tooltip_text = "Bond measures intimacy and unlocks pet functions.\nBond and pet Charisma add %d damage to attacks, skills and spells." % stats.bond_bonus
	S.label(sheet, Rect2(4,48,252,23), "HP  %d     MP  %d     Crit  %d%%" % [stats.max_hp,stats.max_mp,stats.crit], 13, S.CREAM, true)
	for i in Data.ATTRIBUTES.size():
		var stat: String = Data.ATTRIBUTES[i]
		var focus: bool = stat == stats.growth
		var cell := S.plate(sheet, Rect2(7+i%3*83,73+floori(i/3.0)*27,80,25), "jade" if focus else "slot")
		cell.tooltip_text = PET_EFFECTS[i] + "\nPotential +%d per six-level cycle." % stats.potential[i]
		S.label(cell, Rect2(7,0,37,25), stat, 12, S.CREAM)
		S.label(cell, Rect2(41,0,34,25), str(stats.attributes[i]), 14, S.GOLD, true, true)
	var moves := ["Attack", "Guard", stats.moves[0], stats.moves[1]]
	var values := [stats.attack, stats.guard, stats.skill, stats.magic]
	var cost := "Free" if profile.testing_skills() else "%d MP" % Combat.SKILL_COST
	var tips := [
		"Physical damage. Bond and your Charisma boost your pet’s attacks.",
		"Your pet takes damage for you, keeping at least 1 HP.",
		"Skill · %s. Skills and attacks can land critical hits." % cost,
		"Spell · %s. Spells can land critical hits." % cost
	]
	for i in moves.size():
		var line := S.plate(sheet, Rect2(7+i%2*125,132+floori(i/2.0)*27,121,25), "glass")
		line.tooltip_text = tips[i]
		S.label(line, Rect2(6,0,82,25), moves[i], 12, S.CREAM)
		S.label(line, Rect2(86,0,32,25), str(values[i]), 14, S.GOLD, true, true)
	var identity := S.label(sheet,Rect2(4,188,252,22),"%s  ·  %s  ·  %s" % [info.name,info.element,profile.pet_role(inspected_pet).capitalize()],12,S.GOLD,true)
	identity.mouse_filter = MOUSE_FILTER_PASS
	identity.tooltip_text = "%s spell   +%d%% vs %s" % [info.element,Data.PetStats.ELEMENT_BONUS,stats.strong_against]
	var a := Data.ATTRIBUTES.find(info.growth)
	var b := Data.ATTRIBUTES.find(info.secondary)
	S.label(sheet,Rect2(4,210,252,21),"Per 6 levels    %s +%d    %s +%d" % [info.growth,stats.potential[a],info.secondary,stats.potential[b]],12,S.PALE,true)

func _pet_functions(sheet: Panel, info: Dictionary, stats: Dictionary) -> void:
	S.label(sheet,Rect2(5,2,165,25),profile.pet_name(inspected_pet),13,S.GOLD,true,true).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var current := profile.pet_role(inspected_pet)
	var y := 30
	for role: String in Data.PET_ROLES:
		var required: int = Data.PET_ROLES[role]
		var reason := profile.pet_role_error(inspected_pet,role)
		var active := current == role
		var occupant := profile.pet_for_role(role)
		var effect := profile.pet_effect(inspected_pet,role)
		var summary := ""
		var detail := ""
		match role:
			"combat":
				summary = "Follow and fight"
				detail = "Walk with you and take a separate turn in battle."
			"arms":
				summary = "%s weapon · +%d dmg" % [info.element,effect]
				detail = "Your weapon takes the %s element.\nBasic hits gain %d damage. Most physical skills use the weapon element." % [info.element,effect]
			"armor":
				summary = "%s armor · +%d def" % [info.element,effect]
				detail = "Your chest gear takes the %s element.\nPhysical damage depends on the attacker's element." % info.element
			"magic":
				var spell: String = "Fire Bolt" if profile.job == "Diviner" else stats.moves[1]
				var cost := "Free" if profile.testing_skills() else "%d MP" % Combat.SKILL_COST
				summary = "%s orb · +%d magic" % [info.element,effect]
				detail = "%s floats in the %s orb.\n%s (%s) gains %d damage. Pet INT boosts class spells." % [info.name,info.element,spell,cost,effect]
			"soul":
				summary = "%s · −%d spell dmg" % [info.element,effect]
				detail = "Reduce incoming spell damage for the first %d rounds of each battle." % Data.PetStats.SOUL_ROUNDS
			"rest":
				summary = "Remove function"
				detail = "Your pet rests in your collection."
		if role in ["armor","soul"]:
			detail += "\n50%% more protection against %s." % info.element
		elif role == "magic":
			detail += "\nThe basic spell bonus gets +%d%% against %s." % [Data.PetStats.ELEMENT_BONUS,stats.strong_against]
		if role in ["arms","armor"]: detail += "\nRemoving the gear pauses this function."
		var state := "%d Bond" % required
		if active: state += "  ·  Active" if reason == "" else "  ·  Paused"
		elif reason != "": state += "  ·  Locked"
		elif occupant != "":
			state += "  ·  " + profile.pet_name(occupant)
			detail += "\n%s will rest." % profile.pet_name(occupant)
		else: state += "  ·  Available"
		if reason != "":
			detail = reason + "\n" + detail
			if stats.bond >= required: summary = reason
		var row := S.plate(sheet,Rect2(5,y,250,33),("jade" if reason.is_empty() else "ruby") if active else "slot")
		row.tooltip_text = detail
		S.tex(row,Rect2(3,4,25,25),item_icon("weapon") if role=="arms" else S.texture(PET_ROLE_ICONS[role]))
		var b := S.button(row,Rect2(29,3,65,27),role.capitalize(),_set_pet_role.bind(role))
		b.disabled = active or reason != ""
		b.tooltip_text = detail
		b.accessibility_name = role.capitalize() + " for " + profile.pet_name(inspected_pet)
		b.accessibility_description = state + ". " + detail
		if active: b.add_theme_color_override("font_disabled_color", S.GOLD)
		S.label(row,Rect2(100,0,149,16),state,11,Color("#ffb591") if reason!="" else S.GOLD).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var color := S.CREAM
		if role not in ["combat","rest"] and reason.is_empty(): color = Data.PetStats.TINTS[info.element].lightened(.47)
		S.label(row,Rect2(100,15,149,17),summary,12,color)
		y += 34

func _set_pet_role(role: String) -> void:
	if not profile.set_pet_role(inspected_pet,role):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("%s  ·  %s" % [profile.pet_name(inspected_pet), role.capitalize()])

func choose_pet(id: String) -> void:
	if not profile.choose_pet(id):
		changed.emit(profile.error_message)
		return
	inspected_pet = id
	refresh()
	changed.emit("%s is following you." % profile.pet_name(id))

func item_icon(key: String) -> Texture2D:
	var id := Data.base_id(key)
	if id in Data.CustomItems.items: return Data.CustomItems.icon(Data.CustomItems.items[id].icon)
	if id in LOOT_ICONS: return Catalog.icon(id)
	# A restricted item still needs its own icon in the inventory.
	var visual: String = Data.gear_item(id,profile.job).get("visual","")
	if visual in GEAR_ICONS: return GEAR_ICONS[visual]
	if id in ["egg","herb","stone"]: return S.texture(id)
	var where := Data.Work.find_item(id)
	if not where.is_empty():
		match where[0]:
			"cooking": return Art.texture("eat")
			"apothecary": return S.texture("herb")
			"brewing": return S.texture("stone")
			_: return Art.texture("work")
	return S.texture("bag")

func _inventory(f: Panel) -> void:
	var w := f.size.x
	_bag_caption = S.label(f,Rect2(11,2,w-105,22),"",13,S.CREAM,false,true)
	S.tex(f,Rect2(w-99,4,18,18),S.texture("money"))
	_balance = S.label(f,Rect2(w-79,2,50,22),"",12,S.GOLD)
	_balance.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pages = Control.new()
	S.place(f,_pages,Rect2(13,29,130,24))
	_search = Art.field(f,Rect2(148,28,w-161,26),"Find item…",64)
	_search.clear_button_enabled = true
	_search.accessibility_name = "Find in inventory"
	_search.tooltip_text = "Find an item on any page. Press Enter for the next match."
	_search.text = _query
	_search.text_changed.connect(_find_item)
	_search.text_submitted.connect(_find_item.bind(true))
	bag_page = clampi(bag_page,0,_page_count()-1)
	var sheet := S.plate(f, Rect2(10,58,w-20,_sheet_height()), "inset")
	var doll := Actor.new()
	sheet.add_child(doll)
	var height := 76 if profile.race == "Dwarf" else 86
	var magic := profile.active_pet("magic")
	if not magic.is_empty():
		# Leave room between the floating orb and the Rotate button.
		height = 65 if profile.race == "Dwarf" else 73
		if profile.equipment.has("head"): height = 57 if profile.race == "Dwarf" else 64
		doll.show_magic_orb = true
		sheet.tooltip_text = "%s orb  ·  %s\nPet INT boosts class spells." % [profile.pet_element("magic"),profile.pet_name(magic)]
	doll.position = Vector2(39,106 if magic.is_empty() else 111)
	doll.preview = true
	doll.facing = _preview_facing
	doll.setup(profile.race.to_lower(),height,profile.dye,profile)
	var turn := S.button(sheet, Rect2(7,118,65,25), "Rotate", func():
		_preview_facing = (_preview_facing + 1) % 8
		doll.facing = _preview_facing
	)
	turn.tooltip_text = "Inspect your outfit from another angle"
	var right := sheet.size.x-GEAR_LEFT-4
	S.label(sheet, Rect2(GEAR_LEFT,2,right,19), profile.hero_name, 14, S.GOLD, true, true).clip_text = true
	S.label(sheet, Rect2(GEAR_LEFT,20,right,17), "%s  Lv. %d" % [profile.current_class(), profile.level], 11, S.CREAM, true)
	S.label(sheet, Rect2(GEAR_LEFT,36,right,17), "HP %d/%d   MP %d/%d" % [profile.hp,profile.max_hp(),profile.mp,profile.max_mp()], 11, S.CREAM, true)
	_equipment_grid(sheet,right/GEAR_COLUMNS)
	bag_grid = Control.new()
	S.place(f, bag_grid, Rect2(13,sheet.size.y+63,5*_cell,3*BAG_ROW_HEIGHT))
	var details := S.plate(f, Rect2(10,f.size.y-68,w-20,58), "inset")
	_item_name = S.label(details, Rect2(8,5,w-112,24), "", 14, S.GOLD, false, true)
	_item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_item_note = S.label(details, Rect2(8,29,w-36,23), "", 12, S.CREAM)
	_item_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for label in [_item_name,_item_note]: label.mouse_filter = Control.MOUSE_FILTER_PASS
	item_action = S.button(details, Rect2(w-108,5,80,25), "", func(): use_item(item_key,_worn), true)
	_offer_food = S.button(details,Rect2(w-108,30,80,23),"Feed pet",_from_bag)
	_offer_food.tooltip_text = "Choose a companion and review the serving first."
	_offer_food.focus_mode = FOCUS_ALL
	refresh_inventory()

func _gear_element(slot: String) -> String:
	if slot not in GEAR_ROLES: return ""
	var element := profile.pet_element(GEAR_ROLES[slot])
	if element.is_empty(): return ""
	return element + (" weapon" if slot == "weapon" else " armor")

func _equipment_grid(sheet: Panel, step: float) -> void:
	_gear_buttons.clear()
	var defaults := profile.starter_equipment()
	for i in range(Data.GEAR.size()):
		var slot: String = Data.GEAR[i]
		var title := "Off-hand" if slot == "offhand" else slot.capitalize()
		var equipped := profile.equipment.has(slot)
		var id: String = profile.equipment.get(slot,defaults.get(slot,""))
		var x := GEAR_LEFT + i%GEAR_COLUMNS*step
		var y := 55 + floori(i/float(GEAR_COLUMNS))*GEAR_HEIGHT
		var b := S.button(sheet, Rect2(x,y,step-2,GEAR_HEIGHT-2), "", select_item.bind(id,true))
		b.add_theme_stylebox_override("normal", S.frame("slot"))
		var icon := item_icon(id) if id != "" else GEAR_ICONS.shield
		S.tex(b,Rect2((b.size.x-28)*.5,2,28,28),icon).modulate.a = 1.0 if equipped else .35
		var caption := S.label(b,Rect2(0,29,b.size.x,14),title,9,S.CREAM if equipped else S.PALE,true)
		if equipped:
			b.accessibility_name = "%s equipped" % profile.item_name(id)
			_gear_buttons[id] = b
			_bind_use(b,id,true)
			b.tooltip_text = title + "  ·  " + b.tooltip_text
		else:
			b.accessibility_name = "Empty %s slot" % title
			b.tooltip_text = b.accessibility_name
			if id.is_empty(): b.tooltip_text += "\nNo off-hand item for this class."
			b.mouse_default_cursor_shape = Control.CURSOR_ARROW
			b.disabled = true
		if slot not in GEAR_ROLES: continue
		var role: String = GEAR_ROLES[slot]
		var holder := profile.pet_for_role(role)
		if holder.is_empty(): continue
		var element := profile.pet_element(role)
		if element.is_empty():
			caption.text = "Paused"
			caption.add_theme_color_override("font_color",Color("#ffb591"))
			b.accessibility_description = "%s paused  ·  %s\n%s" % [role.capitalize(),profile.pet_name(holder),profile.pet_role_error(holder,role)]
		else:
			caption.text = element
			caption.add_theme_font_size_override("font_size",10)
			caption.add_theme_color_override("font_color",Data.PetStats.TINTS[element].lightened(.47))
			b.accessibility_description = "%s  ·  %s\nUnequipping pauses %s." % [_gear_element(slot),profile.pet_name(holder),role.capitalize()]
		b.tooltip_text += "\n" + b.accessibility_description

func _bind_use(b: Button, key: String, worn := false) -> void:
	var id := Data.base_id(key)
	var note := profile.item_note(id)
	b.tooltip_text = profile.item_name(id)
	if note != "": b.tooltip_text += "\n" + note
	if id in Data.CustomItems.items:
		var row: Dictionary = Data.CustomItems.items[id]
		if row.description != "" and row.description != note: b.tooltip_text += "\n" + row.description
		if not row.get("archived",false): b.tooltip_text += "\nGion Store  ·  Caravan goods"
	elif id in Data.Loot.GEAR:
		b.tooltip_text += "\n" + Data.Loot.GEAR[id].rarity + "  ·  " + Data.Loot.sources(id)
	elif id in profile.stacks:
		b.tooltip_text += "\n" + Data.Work.source(id)
		var sources := Data.Loot.sources(id)
		if not sources.is_empty(): b.tooltip_text += "  ·  " + sources
	if not worn and id in profile.stacks: b.tooltip_text += "\nSell to Mark in Gion or Sora in Bluebird Village."
	if not worn and Data.stack_limit(id) > 1:
		b.tooltip_text += "\nStack %d / %d  ·  %d in inventory" % [profile.stack_count(key),Data.STACK_SIZE,profile.bag_count(id)]
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			b.accept_event()
			use_item(key,worn)
	)

func _page_count() -> int:
	return ceili(profile.bag_capacity() / float(PAGE_SIZE))

func _update_pages() -> void:
	_clear(_pages)
	page_buttons.clear()
	var total := _page_count()
	if total <= 4:
		for i in total:
			var tab := _tab(_pages,Rect2(i*33,0,31,24),["I","II","III","IV"][i],change_page.bind(i))
			tab.disabled = i == bag_page
			page_buttons.append(tab)
	else:
		var back := S.button(_pages,Rect2(0,0,27,24),"‹",change_page.bind(bag_page-1))
		back.accessibility_name = "Previous inventory page"
		back.disabled = bag_page == 0
		var next := S.button(_pages,Rect2(103,0,27,24),"›",change_page.bind(bag_page+1))
		next.accessibility_name = "Next inventory page"
		next.disabled = bag_page == total-1
		var number := S.label(_pages,Rect2(28,0,74,24),"%d / %d" % [bag_page+1,total],12,S.GOLD,true)
		if total > 999: number.add_theme_font_size_override("font_size",10)
		page_buttons.assign([back,next])

func change_page(which: int) -> void:
	if not windows.has("bag") or which < 0 or which >= _page_count(): return
	bag_page = which
	_update_pages()
	_refresh_grid()

# Search jumps to real positions. Moving an item always targets its physical
# slot, even when a query matches only a few items across many pages.
func _find_item(text: String, advance := false) -> void:
	_query = text.strip_edges()
	bag_held = ""
	var first := -1
	var following := -1
	var current: int = profile.bag_slots.get(item_key,-1) if advance else -1
	if not _query.is_empty():
		for key in profile.bag_slots:
			if profile.stack_count(key) < 1 or not profile.item_name(key).containsn(_query): continue
			var pos: int = profile.bag_slots[key]
			if first < 0 or pos < first: first = pos
			if pos > current and (following < 0 or pos < following): following = pos
	var match_at := first if following < 0 else following
	if match_at >= 0:
		bag_page = floori(match_at / float(PAGE_SIZE))
		_update_pages()
		select_item(profile.bag_slots.find_key(match_at))
	else:
		select_item("")
		if not _query.is_empty():
			_item_name.text = "No matching items"
			_item_note.text = "Try another name or clear the search."

func refresh_inventory() -> void:
	if not windows.has("bag"): return
	if not bag_held.is_empty() and profile.stack_count(bag_held) == 0: bag_held = ""
	if not _worn and profile.stack_count(item_key) == 0: item_key = ""
	var occupied := profile.bag_slots.size()
	_bag_caption.text = "Inventory   ·   %d / %d" % [occupied,profile.bag_capacity()]
	_balance.text = str(profile.gion_coins)
	_balance.mouse_filter = Control.MOUSE_FILTER_PASS
	_balance.tooltip_text = "%d coins" % profile.gion_coins
	_update_pages()
	select_item(item_key,_worn)

func _slot_frame(id: String, selected: bool) -> StyleBoxFlat:
	if selected: return S.frame("amber")
	if id not in Data.Loot.GEAR: return S.frame("slot")
	# Style boxes from the skin cache are shared by every panel.
	var frame: StyleBoxFlat = S.frame("slot").duplicate()
	frame.border_color = Data.Loot.color(Data.Loot.GEAR[id].rarity)
	frame.bg_color = frame.bg_color.lerp(frame.border_color,.12)
	return frame

func _refresh_grid() -> void:
	_clear(bag_grid)
	var slots := {}
	var start := bag_page * PAGE_SIZE
	for key in profile.bag_slots:
		var pos: int = profile.bag_slots[key]
		if pos >= start and pos < start + PAGE_SIZE: slots[pos] = key
	for i in PAGE_SIZE:
		var index := start + i
		var key: String = slots.get(index,"")
		var count := profile.stack_count(key)
		if count == 0: key = ""
		var bounds := Rect2(i % 5 * _cell, floori(i / 5.0) * BAG_ROW_HEIGHT, _cell - 1, BAG_ROW_HEIGHT - 1)
		var b := S.button(bag_grid, bounds, "", bag_click.bind(index,key))
		var id := Data.base_id(key)
		b.accessibility_name = profile.item_name(id) if key != "" else "Empty slot %d" % (index + 1)
		b.add_theme_stylebox_override("normal", _slot_frame(id, key != "" and key == item_key and not _worn))
		if key.is_empty():
			if bag_held.is_empty():
				b.add_theme_stylebox_override("hover", S.frame("slot"))
			continue
		if not _query.is_empty() and not profile.item_name(id).containsn(_query): b.modulate.a = .45
		var where := Data.Work.find_item(id)
		if id not in LOOT_ICONS and not where.is_empty() and where[0] in Data.Work.GROUPS.Gathering:
			b.draw.connect(Site.badge.bind(b,Vector2(_cell*.5,BAG_ROW_HEIGHT*.5),where[0],.70))
		else:
			S.tex(b, Rect2(4,4,_cell-9,BAG_ROW_HEIGHT-9), item_icon(id))
		if count > 1:
			var number := S.label(b, Rect2(_cell-25,BAG_ROW_HEIGHT-20,21,17), str(count), 12, S.CREAM, true, true)
			number.add_theme_constant_override("outline_size",3)
			b.accessibility_name += " × %d" % count
		_bind_use(b,key)

func show_item(key: String) -> void:
	if not windows.has("bag"): toggle("bag")
	windows.bag.move_to_front()
	bag_held = ""
	_query = ""
	_search.text = ""
	if profile.bag_slots.has(key):
		change_page(floori(profile.bag_slots[key] / float(PAGE_SIZE)))
	select_item(key,not profile.bag_slots.has(key) and profile.is_equipped(key))

func bag_click(index: int, key: String) -> void:
	if bag_held.is_empty():
		if not key.is_empty():
			bag_held = key
			select_item(key)
		return
	if not profile.move_item(bag_held,index):
		changed.emit(profile.error_message)
	else:
		changed.emit("")
	bag_held = ""
	select_item(item_key)

func select_item(key: String, worn := false) -> void:
	if not windows.has("bag"): return
	item_key = key
	_worn = worn
	if worn: bag_held = ""
	var id := Data.base_id(key)
	for gear in _gear_buttons:
		_gear_buttons[gear].add_theme_stylebox_override("normal", _slot_frame(gear, worn and gear == id))
	_refresh_grid()
	_item_name.add_theme_color_override("font_color",S.GOLD)
	_item_name.tooltip_text = ""
	_item_name.size.x = _item_name.get_parent().size.x - 16
	_offer_food.hide()
	_item_note.size.x = _item_note.get_parent().size.x - 16
	item_action.hide()
	if id.is_empty():
		_item_name.text = "Select an item"
		_item_note.text = "Click to move  •  Right-click to use"
		return
	_item_name.text = profile.item_name(id)
	_item_name.tooltip_text = _item_name.text
	var note := profile.item_note(id)
	var gear := Data.gear_item(id,profile.job)
	var effect := Data.item_effect(id)
	if id in Data.Loot.GEAR:
		var rarity: String = Data.Loot.GEAR[id].rarity
		_item_name.add_theme_color_override("font_color",Data.Loot.color(rarity))
		note = rarity + "  ·  " + note
	elif note.is_empty() and id in profile.stacks:
		note = "%s  ·  %d in inventory" % [Data.Work.source(id),profile.bag_count(id)]
	if worn:
		var element := _gear_element(gear.get("slot",""))
		if not element.is_empty(): note = element + ("  ·  "+note if not note.is_empty() else "")
	if bag_held == key: note += "  •  Pick a slot"
	_item_note.text = note
	_item_note.tooltip_text = note
	item_action.disabled = false
	item_action.tooltip_text = ""
	if not worn and profile.stack_count(key) == 0:
		item_action.text = "None"
		item_action.disabled = true
	elif not gear.is_empty():
		if worn:
			item_action.text = "Unequip"
		elif profile.is_equipped(id):
			item_action.text = "Wearing"
			item_action.disabled = true
			item_action.tooltip_text = "A matching piece is already equipped."
		elif not profile.can_equip(id):
			item_action.text = "Restricted"
			item_action.disabled = true
			item_action.tooltip_text = "Requires %s" % gear.job
		elif profile.equipment.has(gear.slot):
			item_action.text = "Swap"
			item_action.tooltip_text = "Replace " + profile.item_name(profile.equipment[gear.slot])
		else:
			item_action.text = "Equip"
	elif id == "egg":
		item_action.text = "Hatch"
	elif id == "herb":
		item_action.text = "Use"
		item_action.disabled = profile.hp >= profile.max_hp()
	elif id == "stone":
		item_action.text = "In battle" if profile.can_capture() else "Restricted"
		item_action.tooltip_text = note
		item_action.disabled = true
	elif not effect.is_empty():
		item_action.text = "Eat" if effect.has("food") else "Use"
		if effect.get("food",0) > 0 and not profile.roster.is_empty():
			_offer_food.show()
			_item_note.size.x -= 87
	else:
		return
	_item_name.size.x -= 87
	item_action.show()

func use_item(key: String, worn := false) -> void:
	if not windows.has("bag"): return
	var id := Data.base_id(key)
	var ok := false
	var message := ""
	bag_held = ""
	if id == "egg":
		ok = profile.hatch()
		if ok:
			message = "%s hatched and is following you!" % Data.PETS[profile.hatched_species].name
			if not windows.has("book") and not windows.has("collection"): toggle("book")
	elif id == "herb":
		var before := profile.hp
		ok = profile.field_herb(key)
		message = "Recovered %d HP." % (profile.hp - before)
	elif not Data.item_effect(id).is_empty():
		ok = profile.consume_work_item(key)
		message = "Used %s." % profile.item_name(id)
	elif not Data.gear_item(id,profile.job).is_empty():
		if worn:
			var extra := profile.bag_count(id)
			ok = profile.unequip(id)
			if ok:
				key = id if extra == 0 else "%s#%d" % [id,extra]
				bag_page = floori(profile.bag_slots[key] / float(PAGE_SIZE))
			message = "Unequipped %s." % profile.item_name(id)
		elif profile.is_equipped(id):
			select_item(key)
			return
		else:
			ok = profile.equip(key)
			if ok: key = id
			message = "Equipped %s." % profile.item_name(id)
	else:
		select_item(key)
		return
	_worn = profile.is_equipped(id) and (ok or worn)
	item_key = key if _worn or profile.stack_count(key)>0 else ""
	refresh()
	changed.emit(message if ok else profile.error_message)
