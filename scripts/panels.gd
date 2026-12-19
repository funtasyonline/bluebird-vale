extends Control
## Independent field windows. Empty space belongs to the field, each panel
## and its children stop clicks before they can reach the walk controls.
signal changed(message: String)
signal drop_egg_requested
signal review_collectible(key: String)
signal field_skill(id: String)
const Data = preload("res://scripts/profile.gd")
const GearIcons = preload("res://scripts/gear_icons.gd")
const Vendor = preload("res://scripts/vendor.gd")
const SkillBook = preload("res://scripts/skill_book.gd")
const Combat = preload("res://scripts/combat.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")

const PetLessons = preload("res://scripts/pet_lessons.gd")
const Closeup=preload("res://scripts/companion_view.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {"bag":"Inventory", "status":"Attributes", "level":"Level Up", "work":"Class skills",
	"book":"Pet List", "collection":"Pet Collection"}
const PET_ROWS := 3
const PET_ROLE_ICONS = {"combat":"kitten", "arms":"strike", "armor":"guard", "magic":"magic", "soul":"spirit", "walk":"flee"}
const GEAR_ROLES = {"weapon":"arms","chest":"armor"}
const PET_EFFECTS = [
	"Strength raises physical attack and Arms damage.",
	"Dexterity raises accuracy, evasion and the Arms hit bonus.",
	"Intelligence boosts spells and the Magic and Soul bonuses.",
	"Charisma contributes to certain pet skills.",
	"Luck raises accuracy, evasion and the Armor dodge bonus.",
	"Constitution raises HP and Armor protection."
]
const Catalog = preload("res://scripts/item_catalog.gd")
const GEAR_ICONS = Catalog.GEAR_ICONS
const LOOT_ICONS = Catalog.LOOT_ICONS
const Site = preload("res://scripts/work_site.gd")
const BAG_ROW_HEIGHT = 35
const BAG_COLUMNS = 4
const SLOT_ART := {"head":"helm","necklace":"necklace","hands":"soldier_gloves","chest":"armour",
	"weapon":"sword","ring":"ring","feet":"soldier_boots","offhand":"shield"}
const SLOT_LAYOUT := [["necklace","hands","weapon","feet"],["head","chest","ring","offhand"]]
# Render item information on parchment beside the hovered slot. Keep the
# built-in tooltip delay, dismissal and viewport clamping.
class ItemSlot extends Button:
	func _make_custom_tooltip(text: String) -> Object:
		var paper := PanelContainer.new()
		var style: StyleBoxFlat = S.frame("paper").duplicate()
		style.set_content_margin_all(6)
		paper.add_theme_stylebox_override("panel",style)
		var lines := VBoxContainer.new()
		paper.add_child(lines)
		var i := 0
		for line in text.split("\n",false):
			var label := Label.new()
			label.text = line
			label.custom_minimum_size.x = 186
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_color_override("font_color",S.INK)
			label.add_theme_font_size_override("font_size",13 if i == 0 else 11)
			lines.add_child(label)
			i += 1
		return paper

var _bag_view: ScrollContainer
var _bag_offset := 0
var _spin_delta := 0.0
var _expanded := {}
var profile: Data
var windows := {}
var skill_book: SkillBook
var inspected_pet := ""
enum PetPage { STATS, FUNCTIONS, SKILLS, ACCESSORIES }
var pet_page := PetPage.STATS
var showing_functions: bool:
	get: return pet_page == PetPage.FUNCTIONS

var _drop_egg: Button
var item_key := ""
var _bag_caption: Label
var _balance: Label
var _worn := false
var bag_grid: Control
var item_action: Button
var _gear_buttons := {}
var _preview_facing := 1
var increases: Array[Button] = []
var _item_name: Label
var _item_price: Label
var _item_note: Label
var _cell := 55
var _row_height := BAG_ROW_HEIGHT

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	size = get_viewport_rect().size
	for key in windows:
		var f: Panel = windows[key]
		if key == "bag":
			f.size = _bag_size()
			_render(key)
			f.position = Vector2(size.x-f.size.x-8,66)
		S.fit_window(f,key in ["status","book"])

func _bag_size() -> Vector2:
	return Vector2(266 if size.x < 940 else 304, 460 if size.y < 670 else 524)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventMouseButton or not event.pressed:
		return
	# Recipe and material cards can extend beyond the Work Skills frame.
	var hit := get_viewport().gui_get_hovered_control()
	if hit and is_ancestor_of(hit):
		while hit.get_parent()!=self: hit = hit.get_parent()
		hit.move_to_front()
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
	if which == "status":
		_status_page = 0
		bounds = Rect2(194,84,320,394)
	if which == "level": bounds = Rect2(350,86,218,374)
	if which == "bag":
		bounds.size = _bag_size()
		# Keep the quest banner and the hotbar visible at 800 × 600.
		bounds.position = Vector2(size.x - bounds.size.x - 8, 66)
		if profile.egg:
			item_key = "egg"
			_bag_offset = maxi(0,floori(profile.bag_slots.egg / 4.0)-3)*_row_height
	else:
		if which == "work":
			bounds.size = SkillBook.WINDOW
			bounds.position.y = minf(bounds.position.y, size.y - bounds.size.y - 110)
		elif which in ["book", "collection"]:
			bounds.position = Vector2(16 if which == "book" else 58,88 if which == "book" else 116)
			_expanded[which] = false
			if which == "book":
				inspected_pet = profile.pet
				pet_page = PetPage.STATS

	windows[which] = S.plate(self, bounds, "vellum")
	windows[which].set_meta("layout_key",which)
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
		item_key = ""
		_worn = false

func close_top() -> bool:
	if get_child_count() == 0:
		return false
	var top:=get_child(-1)
	if top.has_meta("close_tool"):
		top.get_meta("close_tool").call()
		return true
	if top.has_node("PetLessons"):
		_inspect_pet(inspected_pet,windows.find_key(top))
		return true
	if top.has_node("PetCloseup"):
		_render(windows.find_key(top))
		return true
	_close(windows.find_key(top))
	return true

func close_all() -> void:
	for child in get_children():
		if child.has_meta("close_tool"): child.get_meta("close_tool").call()
	for key in windows.keys():
		_close(key)

var effect_clocks := {}

func refresh_timers(now: int) -> void:
	if not windows.has("status"): return
	for id in effect_clocks:
		var seconds := Data.Buffs.remaining(profile.buffs,id,now)
		effect_clocks[id].text = "%d:%02d" % [floori(seconds/60.0),seconds%60]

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
		caption = STATUS_LABELS[_status_page]
	elif key == "collection" or (key == "book" and not profile.roster.is_empty()):
		if key == "book" and inspected_pet not in profile.roster:
			inspected_pet = profile.pet if profile.pet in profile.roster else profile.roster[0]
		if key=="book" and pet_page in [PetPage.SKILLS,PetPage.ACCESSORIES]: caption = "Pet Skills" if pet_page==PetPage.SKILLS else "Accessories"
		var height := 322 if key == "collection" else 348
		if key=="book" and not _expanded[key]: height = 72+80*mini(PET_ROWS,profile.roster.size())
		f.size = Vector2(514 if _expanded[key] else 254,height)
		if key=="book" and pet_page in [PetPage.SKILLS,PetPage.ACCESSORIES]:
			# Leave room for Inventory beside a centered accessory well at 800 px.
			f.size=Vector2(242 if pet_page==PetPage.ACCESSORIES else 310,186)
	S.fit_window(f,key in ["book","status"])
	S.titlebar(f, caption, _close.bind(key))
	if key == "bag":
		_inventory(f)
		return
	match key:
		"status": _status(f)
		"level": _level(f)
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
			if key == "book" and not profile.roster.is_empty() and pet_page in [PetPage.STATS,PetPage.FUNCTIONS]:
				var xp := S.label(f,Rect2(8,f.size.y-31,f.size.x-16,24),"",12,S.GOLD.lightened(.15),true,true)
				xp.add_theme_stylebox_override("normal",S.frame("slot"))
				xp.name = "PetXP"
				xp.mouse_filter = Control.MOUSE_FILTER_PASS
				refresh_pet_upkeep()
			for button in f.find_children("*","Button",true,false):
				button.focus_mode = FOCUS_ALL

func refresh_pet_upkeep() -> void:
	if not windows.has("book"): return
	var xp: Label = windows.book.get_node_or_null("PetXP")
	if not xp: return
	var plan := profile.pet_upkeep()
	var share := roundi(100 * Combat.Rewards.hero_xp_share(plan.active.size()))
	xp.text = "Hero XP   %d%%" % share
	xp.tooltip_text = "You keep %d%% of enemy XP before bonuses. Only active pets earn battle XP." % share
	var sheet: Panel = windows.book.get_node_or_null("PetFunctions")
	if not sheet: return
	var recovery: Label = sheet.get_node("Recovery")
	var upkeep: Label = sheet.get_node("Upkeep")
	var cost: int = plan.active_mp + plan.reserve_mp
	recovery.text = "Recovery  +%d MP/h" % plan.mp_recovery
	recovery.tooltip_text = "Each field hour (60 seconds), recover up to %d MP before paying upkeep." % plan.mp_recovery
	upkeep.text = "Upkeep  %s%d MP/h" % ["−" if cost else "",cost]
	upkeep.add_theme_color_override("font_color",Color("#ffb591") if cost > plan.mp_recovery else S.GOLD)
	upkeep.tooltip_text = "Active pets use 1 MP per %d levels each (%d MP total).\n" % [Data.ACTIVE_LEVELS_PER_MP,plan.active_mp]
	upkeep.tooltip_text += "Resting pets share 1 MP per %d combined levels, up to %d MP (%d MP total)." % [Data.REST_LEVELS_PER_MP,Data.REST_MP_CAP,plan.reserve_mp]

const ATTR_ICONS := ["skills","bullseye","tome","paw","luck","vitality"]
const STATUS_LABELS := ["Character Status","Normal Skills","Magical Skills","Battle row"]
const SkillDrag = preload("res://scripts/skill_drag.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")
var _status_page := 0

func _turn_status(index: int) -> void:
	if index==3:
		if profile.swap_rows(): _render("status")
		return
	_status_page = index
	_render("status")

func _status(f: Panel) -> void:
	effect_clocks.clear()
	for i in 4:
		var b := Art.keycap(f,Rect2(47+i*59,345,44,40),["status","skills","magic",""][i],
			STATUS_LABELS[i],_turn_status.bind(i),"gold" if i==_status_page else "pearl")
		b.name = "StatusTab%d" % i
		b.accessibility_name = STATUS_LABELS[i]
		if i==3:
			var front := profile.front_row()
			S.tex(b,Rect2(4,3,24,25),S.Paint.icon("shield" if front else "paw"))
			S.tex(b,Rect2(20,18,19,19),S.Paint.icon("paw" if front else "shield"))
			b.tooltip_text = ("Front row" if front else "Back row")+" · Click to swap with pet\nFront hits harder and takes more physical damage."
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := Control.new()
	var top := 117 if _status_page==0 else 32
	var paper := S.plate(f,Rect2(9,top,302,339-top),"paper")
	S.place(paper,scroll,Rect2(4,4,294,paper.size.y-8))
	scroll.add_child(body)
	body.custom_minimum_size.x = 274
	if _status_page!=0:
		_skill_rows(body)
		return
	var summary := S.plate(f,Rect2(9,31,302,81),"inset")
	var job := profile.current_class()
	var insignia: String = "diploma" if job.begins_with("Apprentice ") else preload("res://scripts/badges.gd").MARKS.get(job,"leaf")
	var badge := S.plate(summary,Rect2(11,11,41,41),"slot")
	S.tex(badge,Rect2(3,3,35,35),S.Paint.icon(insignia))
	var title := S.label(summary,Rect2(62,5,180,25),"",18,S.GOLD,false,true)
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title.text=profile.hero_name
	var path := S.label(summary,Rect2(62,29,180,21),"",12,S.CREAM)
	path.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	path.text=profile.race+"  ·  "+job
	path.tooltip_text=path.text
	path.mouse_filter=MOUSE_FILTER_PASS
	S.label(summary,Rect2(12,53,76,20),"Lv. %d"%profile.level,13,S.GOLD,false,true)
	var gauge:=S.bar(summary,Rect2(63,60,226,8),profile.xp,profile.xp_needed(),Color("49be95"))
	gauge.mouse_filter=MOUSE_FILTER_PASS
	gauge.tooltip_text="%d/%d XP"%[profile.xp,profile.xp_needed()]
	var pts := profile.unspent_points()
	var raise := Art.keycap(summary,Rect2(249,11,40,40),"growth","Allocate attributes · %d available"%pts,toggle.bind("level"),"gold" if pts else "pearl")
	raise.name="Allocate"
	raise.accessibility_name="Level Up"
	var values := profile.stats()
	var extras := [["HP","%d/%d"%[profile.hp,profile.max_hp()]],["MP","%d/%d"%[profile.mp,profile.max_mp()]],
		["Food","%d/100"%profile.satiety],["Damage",Combat.Physical.rating(profile)],
		["Defense",Combat.EnemyCombat.defense_rating(profile)],["Next level",maxi(0,profile.xp_needed()-profile.xp)]]
	var divider:=ColorRect.new()
	divider.color=Color("a9683e42")
	S.place(body,divider,Rect2(109,7,1,162))
	for i in 6:
		var y := 4+i*28
		if i%2==0:
			var band := ColorRect.new()
			band.color=Color("97552610")
			band.mouse_filter=Control.MOUSE_FILTER_IGNORE
			S.place(body,band,Rect2(3,y,271,27))
		S.tex(body,Rect2(8,y+1,24,24),S.texture(ATTR_ICONS[i]))
		S.label(body,Rect2(38,y,35,26),Data.ATTRIBUTES[i],12,S.INK,false,true)
		_value(body,Rect2(66,y,33,26),str(values[i]),14)
		S.label(body,Rect2(121,y,72,26),extras[i][0],12,S.INK)
		_value(body,Rect2(185,y,83,26),str(extras[i][1]),13)
	var footer:=S.plate(body,Rect2(4,177,268,24),"slot")
	S.label(footer,Rect2(8,0,57,24),"%d AP"%pts,12,S.GOLD,false,true)
	S.label(footer,Rect2(67,0,84,24),"Front row" if profile.front_row() else "Back row",12,S.CREAM,true)
	var coins:=S.label(footer,Rect2(181,0,78,24),str(profile.gion_coins),12,S.GOLD)
	coins.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	S.tex(footer,Rect2(coins.get_rect().end.x-coins.get_minimum_size().x-22,3,18,18),S.Paint.icon("coin"))
	for id in profile.buffs:
		var y := 204 + 24*effect_clocks.size()
		var active := S.plate(body,Rect2(4,y,269,23),"slot")
		active.tooltip_text = id + "\n" + Data.Buffs.description(id)
		S.label(active,Rect2(6,0,204,22),id,12,S.CREAM)
		effect_clocks[id] = S.label(active,Rect2(211,0,54,22),"",12,S.GOLD,true)
	body.custom_minimum_size.y = 203+24*effect_clocks.size()
	refresh_timers(int(Time.get_unix_time_from_system()))

func _value(body: Control, rect: Rect2, text: String, px: int) -> void:
	var value:=S.label(body,rect,"",px,S.INK,false,true)
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if value.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x:
		value.add_theme_font_size_override("font_size",11)
	value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	value.text=text
	value.mouse_filter=MOUSE_FILTER_PASS
	value.tooltip_text=text

func _skill_rows(body: Control) -> void:
	var spells := _status_page==2
	var count := 0
	for row in profile.skill_book():
		if (row.kind=="spell")!=spells: continue
		var rank := profile.skill_rank(row.id)
		var y := 3+count*55
		var panel := S.plate(body,Rect2(3,y,268,52),"slot")
		panel.name = "Skill_"+row.id
		var name_label := S.label(panel,Rect2(10,2,204,21),row.name,14,S.GOLD,false,true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var note := "Lv. %d"%rank
		if spells:
			var mp:="MP  %d"%Data.Skills.mana(profile,row,false)
			note=mp if profile.apprentice else note+"          "+mp
		S.label(panel,Rect2(10,22,201,18),note,12,S.CREAM).name="Cost"
		if not spells:
			var school := Data.Mastery.school(row.id)
			var points: int = profile.mastery.get(school,{}).get("xp",0)
			var limit := Data.Progression.skill_cost(rank)
			if school.is_empty():
				points = profile.xp
				limit = profile.xp_needed()
			var progress:=S.bar(panel,Rect2(10,40,151,9),points,maxi(1,limit),Color("9cc84b"))
			progress.name="Progress"
			progress.mouse_filter=Control.MOUSE_FILTER_PASS
			progress.tooltip_text="Maximum level" if rank>=Data.Progression.MAX_LEVEL else "%d/%d XP"%[points,limit]
		var icon:=SkillIcons.place(panel,Rect2(220,5,42,42),row.id).get_parent() as Panel
		icon.name="SkillButton"
		icon.mouse_filter=Control.MOUSE_FILTER_PASS
		SkillDrag.attach(panel,profile,row)
		icon.tooltip_text = "%s  ·  Lv. %d\n%s"%[row.name,rank,SkillBook.description(row,profile.testing_skills())]
		if panel.tooltip_text: icon.tooltip_text+="\n"+panel.tooltip_text
		panel.tooltip_text=""
		if row.use=="field":
			panel.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT: field_skill.emit(row.id))
			icon.tooltip_text += "\nRight-click to use."
		count += 1
	if count==0: S.label(body,Rect2(4,116,266,44),"No spells learned" if spells else "No skills learned",16,S.INK,true,true)
	body.custom_minimum_size.y = maxi(270,4+count*55)

func _level(f: Panel) -> void:
	increases.clear()
	var attrs := profile.stats()
	var points := profile.unspent_points()
	var paper := S.plate(f,Rect2(8,31,202,276),"paper")
	for index in 6:
		var i: int = [0,1,2,3,5,4][index]
		var y := 10+index*43
		S.tex(paper,Rect2(12,y+1,32,32),S.texture(ATTR_ICONS[i]))
		S.label(paper,Rect2(56,y,48,34),Data.ATTRIBUTES[i],15,S.INK,false,true)
		S.label(paper,Rect2(104,y,47,34),str(attrs[i]),16,S.INK,true,true)
		var b := S.button(paper,Rect2(157,y+1,33,32),"+",_increase.bind(i),true)
		b.add_theme_font_size_override("font_size",20)
		b.disabled = points<=0
		b.tooltip_text = "Level gains   +%d random   +%d assigned"%[profile.random_growth[i],profile.growth[i]]
		b.accessibility_name = "Raise "+Data.ATTRIBUTES[i]
		increases.append(b)
	S.label(f,Rect2(9,314,200,22),"Available attribute points",13,S.CREAM,true)
	S.label(f,Rect2(9,336,200,31),str(points),22,S.GOLD,true,true)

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
	actor.position = p
	actor.preview = known
	actor.setup(species, {"water_spider":26,"fire_beetle":29,"metal_slug":30}.get(species,35))
	if not known:
		actor.modulate = Color("#050b1a")
		actor.set_process(false)

func _closeup(id:String,key:String) -> void:
	if id not in profile.roster or not windows.has(key): return
	var f:Panel=windows[key]
	if f.has_node("PetCloseup"): return
	if key == "book": inspected_pet=id
	f.size = Vector2(514,280)
	S.fit_window(f,key=="book")
	_clear(f)
	S.titlebar(f,TITLES[key],_close.bind(key))
	var viewer:=Closeup.new()
	viewer.name="PetCloseup"
	S.place(f,viewer,Rect2(6,28,502,244))
	viewer.closed.connect(_render.bind(key))
	viewer.setup(profile.pet_species(id),profile.pet_stats(id).level,profile.pet_name(id),profile.pet_progress[id].skills,profile)

func _rename_pet(value: String) -> void:
	if not profile.rename_pet(inspected_pet,value):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("Companion name saved.")

func _favorite_pet() -> void:
	if profile.favorite_pet(inspected_pet): refresh()
	else: changed.emit(profile.error_message)

func _quick_function(id: String, role: String) -> void:
	inspected_pet=id
	_set_pet_role(role)

func _function_details(id: String) -> void:
	if _expanded.book and showing_functions and inspected_pet==id:
		_expanded.book=false
		pet_page=PetPage.STATS
		_render("book")
	else:
		_inspect_pet(id,"book",true)

func _inspect_pet(id: String, key: String, functions := false) -> void:
	inspected_pet = id
	_expanded[key] = true
	pet_page = PetPage.FUNCTIONS if functions else PetPage.STATS
	_render(key)

func _lessons(key: String, gear: bool) -> void:
	_expanded[key] = true
	pet_page = PetPage.ACCESSORIES if gear else PetPage.SKILLS
	_render(key)

func _pet_list(f: Panel, key: String) -> void:
	if key == "book" and pet_page in [PetPage.SKILLS,PetPage.ACCESSORIES] and inspected_pet in profile.roster:
		var lessons := PetLessons.new()
		lessons.name = "PetLessons"
		S.place(f,lessons,Rect2(6,28,f.size.x-12,152))
		lessons.closed.connect(_inspect_pet.bind(inspected_pet,key))
		lessons.updated.connect(func(message: String):
			refresh()
			changed.emit(message))
		lessons.setup(profile,inspected_pet,pet_page == PetPage.ACCESSORIES)
		return
	var collection := key == "collection"
	if profile.roster.is_empty() and not collection:
		_empty(f, "egg", "No companions yet", "Hatch a Beast Egg to meet one.")
		return
	var ids: Array = Data.PetStats.collection(profile) if collection else profile.roster
	var step := 71 if collection else 80
	if collection:
		var seen: int = ids.filter(func(species): return profile.first_pet(species) != "").size()
		S.label(f,Rect2(9,28,226,25),"Discovered   %d / %d" % [seen,ids.size()],13,S.GOLD,true)
		S.label(f,Rect2(10,278,232,30),"Select a portrait to look closer.",12,S.PALE,true)
	elif inspected_pet in profile.roster:
		if _expanded[key]:
			_pet_sheet(f, key, Data.PETS[profile.pet_species(inspected_pet)], profile.pet_stats(inspected_pet))
		var actions_y := int(f.size.y)-67
		if _expanded[key]:
			S.button(f,Rect2(8,actions_y,228,29),"Back to list",func():
				_expanded[key] = false
				pet_page = PetPage.STATS
				_render(key))
	if inspected_pet in profile.roster and _expanded[key]:
		var stats := profile.pet_stats(inspected_pet)
		var status := S.plate(f,Rect2(246,272,260,42),"jade")
		var latest: String = profile.pet_progress[inspected_pet].recent
		var title := Data.PetStats.relationship(stats.bond) + "  ·  %d/100" % stats.bond
		if latest != "": title += "  ·  " + latest
		var bond_line := S.label(status,Rect2(3,1,254,20),title,12,S.GOLD,true)
		bond_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		S.label(status,Rect2(3,21,254,18),Data.PetStats.next_role(stats.bond),12,S.CREAM,true)
		status.tooltip_text = title + "\nWin, train or walk to grow closer."
	var rows: Control = f
	var origin := Vector2(8,57 if collection else 31)
	if ids.size()>PET_ROWS:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		S.place(f,scroll,Rect2(origin,Vector2(242,step*PET_ROWS)))
		rows = Control.new()
		rows.custom_minimum_size = Vector2(228,ids.size()*step)
		scroll.add_child(rows)
		origin = Vector2.ZERO
		var start := 0 if collection else clampi(ids.find(inspected_pet)-1,0,ids.size()-PET_ROWS)
		scroll.set_deferred("scroll_vertical",start*step)
	for i in range(ids.size()):
		var species: String = ids[i] if collection else profile.pet_species(ids[i])
		var id: String = profile.first_pet(species) if collection else ids[i]
		var info: Dictionary = Data.PETS[species]
		var known := not id.is_empty()
		var selected := not collection and known and inspected_pet == id
		var title: String = info.name if collection else profile.pet_name(id)
		var row := S.plate(rows, Rect2(origin.x,origin.y+i*step,228,step-3), "jade" if selected else "slot")
		_portrait(row, Vector2(27,45 if collection else 55), species, known)
		if known and collection:
			var view:=Button.new()
			S.place(row,view,Rect2(2,2,55,45 if collection else 71))
			view.name="Inspect_"+id
			view.flat=true
			view.focus_mode=Control.FOCUS_NONE
			view.mouse_default_cursor_shape=CURSOR_POINTING_HAND
			view.accessibility_name="Inspect "+title
			view.tooltip_text=("View "+title+" up close") if collection else ("View "+title+"’s stats and skills")
			view.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			for state in ["hover","pressed"]:
				view.add_theme_stylebox_override(state,S.box(Color("ffd88714"),S.GOLD,6,1))
			view.pressed.connect(_closeup.bind(id,key))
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
		if collection: S.label(row, Rect2(2,46,55,20), status, 11, S.PALE if role=="rest" else S.GOLD, true)
		if reason != "": row.tooltip_text = "Paused. " + reason
		var name_tag := S.label(row,Rect2(58,3,90 if collection else 83,20),title,12 if title.length()>9 else 14,S.GOLD,false,true)
		name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_tag.mouse_filter = MOUSE_FILTER_PASS
		name_tag.tooltip_text = title + "  ·  " + info.name + "\n" + info.description
		if profile.pet_progress[id].favorite:
			S.label(row,Rect2(2,0,15,18),"★",14,S.GOLD,true)
		if collection:
			S.label(row,Rect2(58,24,90,18),"%s · Lv. %d" % [info.element,stats.level],12,S.CREAM)
			S.label(row,Rect2(58,44,90,18),"Bond %d" % stats.bond,12,S.PALE)
			S.button(row,Rect2(150,34,74,24),"View",_closeup.bind(id,key))
			continue
		S.label(row,Rect2(58,21,79,17),"Lv. %d" % stats.level,11,S.CREAM)
		var plus := Art.keycap(row,Rect2(140,7,25,25),"status","Show "+title+"’s stats",_inspect_pet.bind(id,key))
		plus.name = "Inspect_"+id
		var zoom := Art.keycap(row,Rect2(168,7,25,25),"inspect","View "+title+" up close",_closeup.bind(id,key))
		zoom.name = "Closeup_"+id
		zoom.accessibility_name=zoom.tooltip_text
		var opened: bool=_expanded[key] and selected and showing_functions
		var more:=Art.keycap(row,Rect2(196,7,25,25),"","Functions",_function_details.bind(id),"gold" if opened else "pearl")
		more.draw.connect(func():
			var points:=PackedVector2Array([Vector2(10,6),Vector2(16,12.5),Vector2(10,19)])
			if opened: points=PackedVector2Array([Vector2(15,6),Vector2(9,12.5),Vector2(15,19)])
			more.draw_polyline(points,S.INK,4.2,true)
			more.draw_polyline(points,Color("fff1a2"),2.3,true))
		more.name="Functions_"+id
		more.tooltip_text=("Hide" if opened else "Show")+" function details for "+title
		more.accessibility_name=more.tooltip_text
		_role_icons(row,id)

func _role_icons(row: Panel, id: String) -> void:
	var x := 56
	for role: String in ["combat","arms","armor","magic","soul","walk"]:
		var active := profile.pet_role(id) == role
		var reason := profile.pet_role_error(id,role)
		var b := S.button(row,Rect2(x,42,27,27),"",_quick_function.bind(id,role))
		var icon := S.texture(PET_ROLE_ICONS[role])
		S.tex(b,Rect2(2,2,23,23),icon).modulate.a = .48 if reason != "" else 1.
		b.name = "Role_" + role
		b.accessibility_name = role.capitalize() + " for " + profile.pet_name(id)
		b.tooltip_text = b.accessibility_name + ("  ·  Click to turn off" if active else "")
		if role=="walk": b.tooltip_text += "\nRoam together to build Bond."
		if not active and role != "walk" and not profile.testing_skills(): b.tooltip_text += " · %d MP" % profile.pet_progress[id].level
		if reason != "": b.tooltip_text += "\n" + reason
		var holder := profile.pet_for_role(role)
		if holder != "" and not active: b.tooltip_text += "\n" + profile.pet_name(holder) + " will rest."
		b.add_theme_stylebox_override("normal", S.bevel("honey" if active else "well"))
		x += 28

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
	if showing_functions:
		_pet_functions(sheet, info, stats)
		return
	sheet.tooltip_text = "Pet HP carries over between battles. Skills use your MP."
	var record: Dictionary = profile.pet_progress[inspected_pet]
	var edit := Art.field(sheet,Rect2(6,3,185,23),info.name,Data.PetStats.NAME_LIMIT)
	edit.name = "PetNickname"
	edit.text = record.nickname
	edit.accessibility_name = "Companion nickname"
	edit.tooltip_text = "Owner · %s\n%s · %s\nClear to restore the species name." % [record.owner,record.origin,Data.Areas.TITLES.get(record.location,record.location)]
	edit.text_submitted.connect(func(value):
		edit.accept_event()
		edit.release_focus()
		_rename_pet.call_deferred(value))
	edit.tooltip_text += "\nPress Enter to save a name."
	S.button(sheet,Rect2(195,3,60,23),"★" if record.favorite else "Favorite",_favorite_pet,record.favorite).tooltip_text = "Toggle favorite"
	var xp := _pet_meter(sheet, 7, "XP", stats.xp, stats.next_xp, "xp")
	xp.tooltip_text = "%d XP to the next level." % (stats.next_xp-stats.xp) if stats.next_xp else "Maximum level reached."
	var bond := _pet_meter(sheet, 132, "Bond", stats.bond, 100, "food")
	bond.tooltip_text = "Bond unlocks functions and abilities. Win battles or walk to grow closer."
	S.label(sheet, Rect2(4,48,129,23), "HP  %d / %d" % [stats.hp,stats.max_hp], 13, S.CREAM, true)
	var cost := mini(profile.mp,int((stats.max_hp - stats.hp)/5.0))
	var heal := S.button(sheet,Rect2(134,48,117,23),"Heal · %d MP"%cost,_heal_pet)
	heal.disabled = stats.hp >= stats.max_hp or (cost == 0 and stats.max_hp - stats.hp >= 5)
	heal.tooltip_text = "Spend up to 1 of your MP per 5 missing HP."
	for i in Data.ATTRIBUTES.size():
		var stat: String = Data.ATTRIBUTES[i]
		var focus: bool = stat == stats.growth
		var cell := S.plate(sheet, Rect2(7+i%3*83,73+floori(i/3.0)*27,80,25), "jade" if focus else "slot")
		cell.tooltip_text = PET_EFFECTS[i] + "\n%d%% per roll, seven rolls per level." % stats.potential[i]
		S.label(cell, Rect2(7,0,37,25), stat, 12, S.CREAM)
		S.label(cell, Rect2(41,0,34,25), str(stats.attributes[i]), 14, S.GOLD, true, true)
	var moves := ["Damage", "Defense", "Hit", "Dodge", "Element", "Level"]
	var values := [stats.damage, stats.defense, stats.hit, stats.dodge, info.element, stats.level]
	var tips := [
		"Normal hits start at damage + 5 before elements, position and defense.",
		"Defend halves incoming physical damage before defense.",
		"Your pet’s hit rating competes with the enemy’s dodge.",
		"Helps your pet evade incoming attacks.",info.description,"Current companion level."
	]
	for i in moves.size():
		var line := S.plate(sheet, Rect2(7+i%2*125,128+floori(i/2.0)*26,121,25), "glass")
		line.tooltip_text = tips[i]
		S.label(line, Rect2(6,0,82,25), moves[i], 12, S.CREAM)
		S.label(line, Rect2(64,0,56,25), str(values[i]), 13, S.GOLD, true, true)
	S.button(sheet,Rect2(7,210,100,25),"Skills",_lessons.bind(key,false),true)
	S.button(sheet,Rect2(110,210,144,25),"Accessories",_lessons.bind(key,true)).tooltip_text=stats.accessory

func _heal_pet() -> void:
	var healed := profile.heal_pet(inspected_pet)
	refresh()
	changed.emit("%s recovered HP."%profile.pet_name(inspected_pet) if healed else profile.error_message)

func _pet_functions(sheet: Panel, info: Dictionary, stats: Dictionary) -> void:
	sheet.name = "PetFunctions"
	var recovery := S.label(sheet,Rect2(5,2,129,25),"",12,S.GOLD,true,true)
	recovery.name = "Recovery"
	recovery.mouse_filter = MOUSE_FILTER_PASS
	var divider := ColorRect.new()
	divider.color = Color("f0cd8059")
	divider.mouse_filter = MOUSE_FILTER_IGNORE
	S.place(sheet,divider,Rect2(134,8,1,14))
	var upkeep := S.label(sheet,Rect2(135,2,120,25),"",12,S.GOLD,true,true)
	upkeep.name = "Upkeep"
	upkeep.mouse_filter = MOUSE_FILTER_PASS
	var current := profile.pet_role(inspected_pet)
	var y := 30
	for role: String in Data.PET_ROLES:
		if role=="rest": continue
		var required: int = Data.PET_ROLES[role]
		var reason := profile.pet_role_error(inspected_pet,role)
		var active := current == role
		if not active and role != "walk" and not profile.testing_skills() and profile.mp < stats.level and reason.is_empty():
			reason = "Requires %d MP." % stats.level
		var occupant := profile.pet_for_role(role)
		var summary: String = {
			"combat":"Join battles","arms":info.element+" weapon","armor":info.element+" armor",
			"magic":info.element+" orb","soul":info.element+" protection","walk":"Roam for Bond"
		}[role]
		var detail := profile.pet_effect_note(inspected_pet,role)
		if role == "combat": detail = "Take a separate turn in battle. Abilities share your MP."
		elif role == "walk": detail = "Roam beside you and gain Bond as you travel."
		elif role == "soul" and active: summary = "%ds left" % profile.soul_seconds_left(inspected_pet)
		if role != "walk" and not active and not profile.testing_skills(): detail += "\nActivation costs %d MP." % stats.level
		if role in ["arms","armor"]: detail += "\nRemoving the gear pauses this function."
		var state := "%d Bond" % required
		if active: state += "  ·  Active" if reason == "" else "  ·  Paused"
		elif reason != "": state += "  ·  Locked"
		elif occupant != "":
			state += "  ·  " + profile.pet_name(occupant)
			detail += "\n%s will rest." % profile.pet_name(occupant)
		else: state += "  ·  %d MP"%stats.level if role!="walk" and not profile.testing_skills() else "  ·  Available"
		if reason != "":
			detail = reason + "\n" + detail
			if stats.bond >= required: summary = reason
		var row := S.plate(sheet,Rect2(5,y,250,33),("jade" if reason.is_empty() else "ruby") if active else "slot")
		row.tooltip_text = detail
		S.tex(row,Rect2(3,4,25,25),S.texture(PET_ROLE_ICONS[role]))
		var b := S.button(row,Rect2(29,3,65,27),role.capitalize(),_set_pet_role.bind(role),active)
		b.disabled = not active and reason != ""
		if active: detail = "Click again to turn off.\n"+detail
		b.tooltip_text = detail
		b.accessibility_name = role.capitalize() + " for " + profile.pet_name(inspected_pet)
		b.accessibility_description = state + ". " + detail
		if active: b.add_theme_color_override("font_disabled_color", S.GOLD)
		S.label(row,Rect2(100,0,149,16),state,11,Color("#ffb591") if reason!="" else S.GOLD).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var color := S.CREAM
		if role not in ["combat","walk"] and reason.is_empty(): color = Data.PetStats.TINTS[info.element].lightened(.47)
		S.label(row,Rect2(100,15,149,17),summary,12,color).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		y += 34

func _set_pet_role(role: String) -> void:
	if profile.pet_role(inspected_pet)==role: role = "rest"
	if not profile.set_pet_role(inspected_pet,role):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("%s  ·  %s" % [profile.pet_name(inspected_pet), ("Off" if role=="rest" else role.capitalize())])

func choose_pet(id: String) -> void:
	if not profile.choose_pet(id):
		changed.emit(profile.error_message)
		return
	inspected_pet = id
	refresh()
	changed.emit("%s is ready for battle." % profile.pet_name(id))

func item_icon(key: String) -> Texture2D:
	var id := Data.base_id(key)
	if id in Data.ShopGear.ITEMS: return GearIcons.icon(id)
	if id in Data.CustomItems.items: return Data.CustomItems.icon(Data.CustomItems.items[id].icon)
	if Data.collectible(id): return preload("res://scripts/keepsakes.gd").icon(id)
	var design:=Catalog.Goods.design(id)
	if not design.is_empty(): return S.Paint.icon(design)
	var visual: String = Data.gear_item(id,profile.job).get("visual","")
	if visual in GEAR_ICONS: return Catalog.icon(visual)
	return S.texture("bag")

# Faint compass rose under the rotating equipment model.
func _compass(sheet: Panel) -> void:
	var center := sheet.size*Vector2(.5,.50)
	var radius := sheet.size.y*.385
	var gold:=Color("a16c2b35")
	for r in [radius,radius-4.,radius*.57]:
		sheet.draw_arc(center,r,0.,TAU,80,gold,1.,true)
	for i in 16:
		var dir:=Vector2.from_angle(i*TAU/16.)
		var tip:=center+dir*radius*(1.09 if i%4==0 else .88 if i%2==0 else .68)
		for side in [-1,1]:
			var foot:=center+dir.rotated(side*PI/16.)*radius*.47
			sheet.draw_colored_polygon(PackedVector2Array([center,foot,tip]),gold if side==1 else Color("fffce377"))

func _inventory(f: Panel) -> void:
	var w := f.size.x
	var lifted := 24 if f.size.y > 460 else 0
	_row_height = BAG_ROW_HEIGHT + (10 if lifted else 0)
	var header:=f.get_child(0)
	_bag_caption = S.label(header,Rect2(9,0,w-105,22),"",13,S.CREAM,false,true)
	S.tex(header,Rect2(w-102,2,18,18),S.texture("money"))
	_balance = S.label(header,Rect2(w-82,0,50,22),"",12,S.CREAM)
	_balance.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var sheet := S.plate(f, Rect2(9,28,w-18,152+lifted), "paper")
	sheet.draw.connect(_compass.bind(sheet))
	var doll := Actor.new()
	sheet.add_child(doll)
	var height := (94 if profile.race == "Dwarf" else 110) + roundi(lifted*.74)
	var magic := profile.active_pet("magic")
	if not magic.is_empty():
		# Leave room for the floating Magic pet above the helmet.
		height = 65 if profile.race == "Dwarf" else 73
		if profile.equipment.has("head"): height = 57 if profile.race == "Dwarf" else 64
		doll.show_magic_orb = true
		sheet.tooltip_text = "%s orb  ·  %s\nPet INT boosts class spells." % [profile.pet_element("magic"),profile.pet_name(magic)]
	doll.position = Vector2(sheet.size.x*.5,(133 if magic.is_empty() else 138)+lifted)
	doll.preview = true
	doll.facing = _preview_facing
	doll.setup(profile.race.to_lower(),height,profile.dye,profile)
	var turn := Control.new()
	S.place(sheet,turn,Rect2(78,3,sheet.size.x-156,sheet.size.y-6))
	turn.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	turn.tooltip_text = "Drag left or right to turn"
	turn.gui_input.connect(func(e):
		if e is InputEventMouseButton: _spin_delta = 0
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_spin_delta += e.relative.x
			var steps := int(_spin_delta / 16.0)
			_spin_delta -= steps*16
			_preview_facing = posmod(_preview_facing+steps,8)
			doll.facing = _preview_facing
	)
	_equipment_grid(sheet)
	var stats := S.plate(f,Rect2(9,183+lifted,w-18,66),"paper")
	var attrs := profile.stats()
	var attack := profile.pet_element("arms")
	var defense := profile.pet_element("armor")
	var facts := [["ATK type",attack if attack else "Neutral"],["DEF type",defense if defense else "Neutral"],
		["Damage",Combat.Physical.rating(profile)],["HP","%d / %d" % [profile.hp,profile.max_hp()]],
		["MP","%d / %d" % [profile.mp,profile.max_mp()]],["Defense",Combat.EnemyCombat.defense_rating(profile)]]
	for i in facts.size():
		var x := 7 + (i/3)*int(stats.size.x*.5)
		var y := 4 + (i%3)*19
		S.label(stats,Rect2(x,y,61,19),facts[i][0],12,S.INK)
		var value:=S.label(stats,Rect2(x+57,y,stats.size.x*.5-66,19),str(facts[i][1]),12,S.INK,false,true)
		value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	stats.tooltip_text = "%s  ·  Lv. %d %s\nSTR %d   DEX %d   INT %d\nCHA %d   LUK %d   CON %d" % ([profile.hero_name,profile.level,profile.current_class()] + attrs)
	_bag_view = ScrollContainer.new()
	_bag_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bag_view.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	S.place(f,_bag_view,Rect2(11,253+lifted,w-22,4*_row_height))
	_bag_view.get_v_scroll_bar().value_changed.connect(func(value): _bag_offset = int(value))
	_cell = floori((w-40)/BAG_COLUMNS)
	bag_grid = Control.new()
	_bag_view.add_child(bag_grid)
	_bag_view.set_deferred("scroll_vertical",_bag_offset)
	var details := S.plate(f, Rect2(10,f.size.y-60,w-20,54), "inset")
	_item_name = S.label(details, Rect2(8,1,w-112,17), "", 14, S.GOLD, false, true)
	_item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_item_price = S.label(details, Rect2(8,18,w-123,17), "", 12, S.GOLD)
	_item_note = S.label(details, Rect2(8,35,w-36,17), "", 12, S.CREAM)
	_item_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for label in [_item_name,_item_price,_item_note]: label.mouse_filter = Control.MOUSE_FILTER_PASS
	item_action = S.button(details, Rect2(w-108,2,80,25), "", func(): use_item(item_key,_worn), true)

	_drop_egg = S.button(details,Rect2(w-108,27,80,23),"Drop",drop_egg_requested.emit)
	_drop_egg.tooltip_text = "Destroy this egg after confirmation."
	_drop_egg.add_theme_stylebox_override("normal",S.frame("ruby"))
	refresh_inventory()

func _gear_element(slot: String) -> String:
	if slot not in GEAR_ROLES: return ""
	var element := profile.pet_element(GEAR_ROLES[slot])
	if element.is_empty(): return ""
	return element + (" weapon" if slot == "weapon" else " armor")

func _equipment_grid(sheet: Panel) -> void:
	_gear_buttons.clear()
	for i in range(Data.GEAR.size()):
		var slot: String = Data.GEAR[i]
		var title := "Off-hand" if slot == "offhand" else slot.capitalize()
		var equipped := profile.equipment.has(slot)
		var id: String = profile.equipment.get(slot,"")
		var right := slot in SLOT_LAYOUT[1]
		var row: int = SLOT_LAYOUT[int(right)].find(slot)
		var side := floorf((sheet.size.y-8)/4)
		var inset: float = [side+8,side+3,6,side*.62][row]
		var pos := Vector2(sheet.size.x-inset-side if right else inset,4+row*side)
		var b := S.button(sheet,Rect2(pos,Vector2.ONE*(side-1)),"",select_item.bind(id,true),false,ItemSlot.new())
		b.add_theme_stylebox_override("normal",S.frame("slot"))
		b.add_theme_stylebox_override("disabled",S.frame("slot"))
		var art := S.tex(b,Rect2(Vector2(3,3),Vector2.ONE*(side-7)),item_icon(id) if equipped else Catalog.icon(SLOT_ART[slot]))
		if not equipped:
			art.modulate = Color(.85,.88,.94,.70)
			art.material = preload("res://assets/vale/empty_gear.tres")
		var caption := S.label(b,Rect2(-4,side-15,side+8,14),"",10,S.CREAM,true)
		caption.add_theme_constant_override("outline_size",3)
		if equipped:
			b.accessibility_name = "%s equipped" % profile.item_name(id)
			_gear_buttons[id] = b
			_bind_use(b,id,true)
			b.tooltip_text += "\nRight-click to unequip."
		else:
			b.accessibility_name = "Empty %s slot" % title
			b.tooltip_text = b.accessibility_name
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

func _sale_hint(key: String, worn: bool) -> String:
	if Vendor.is_bound(key): return "Bound · Cannot sell"
	if worn: return "Unequip to sell."
	var id := Data.base_id(key)
	var shops := "Sell at the Gion Store, to Mark in Gion or to Sora in Bluebird Village."
	if id in Data.HEALER_RESERVE:
		var count := Vendor.sellable_count(profile,key)
		if count == 0: return "Keep %d in reserve. No extras to sell." % Data.HEALER_RESERVE[id]
		return "Keep %d in reserve. You can sell %d from this stack.\n%s" % [Data.HEALER_RESERVE[id],count,shops]
	return shops

func _bind_use(b: Button, key: String, worn := false) -> void:
	var id := Data.base_id(key)
	var note := profile.item_note(key,worn)
	b.tooltip_text = profile.item_name(id)
	var gear := Data.gear_item(id,profile.job)
	if not gear.is_empty():
		b.tooltip_text += "\n" + str(gear.slot).capitalize() + ("  ·  Equipped" if worn else "")
		if gear.has("job") and (gear.job == profile.job or id in Data.ShopGear.ITEMS): b.tooltip_text += "\nClass   " + gear.job
		if gear.has("damage"): b.tooltip_text += "\nDamage   %d" % gear.damage
		if gear.has("hit_rate"): b.tooltip_text += "\nHit rating   %d" % gear.hit_rate
	if note != "": b.tooltip_text += "\n" + note
	if id in Data.CAPSULES:
		b.tooltip_text += "\nGion Store\nUsed only on a successful catch."
	elif id in Data.PetStats.ACCESSORIES:
		b.tooltip_text += "\nDrag to your pet’s Accessories slot."
	elif id in Data.Buffs.ITEMS:
		var reason := Data.Buffs.error(profile.buffs,id,int(Time.get_unix_time_from_system()))
		if reason: b.tooltip_text += "\n" + reason
	elif id in Data.CustomItems.items:
		var row: Dictionary = Data.CustomItems.items[id]
		if row.description != "" and row.description != note: b.tooltip_text += "\n" + row.description
	elif id in Data.Loot.GEAR:
		b.tooltip_text += "\n" + Data.Loot.GEAR[id].rarity + "  ·  " + Data.Loot.sources(id)
	elif id in Data.ShopGear.ITEMS:
		b.tooltip_text += "\nGion  ·  " + Data.Areas.TITLES[gear.merchant]
	elif id in profile.stacks and not Data.collectible(id) and not Data.Work.is_work_tool(id):
		b.tooltip_text += "\n" + Data.Work.source(id)
		var sources := Data.Loot.sources(id)
		if not sources.is_empty(): b.tooltip_text += "  ·  " + sources
	if not Data.collectible(id) and not Data.Work.is_work_tool(id): b.tooltip_text += "\n" + Vendor.base_price_label(key)
	var stackable := Data.stack_limit(id) > 1
	if stackable: b.tooltip_text += " each"
	if not Data.collectible(id) and not Data.Work.is_work_tool(id): b.tooltip_text += "\n" + _sale_hint(key,worn)
	if not worn and stackable:
		b.tooltip_text += "\nStack %d / %d  ·  %d in inventory" % [profile.stack_count(key),Data.STACK_SIZE,profile.bag_count(id)]
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			b.accept_event()
			use_item(key,worn)
	)

func refresh_inventory() -> void:
	if not windows.has("bag"): return
	if not _worn and profile.stack_count(item_key) == 0: item_key = ""
	var occupied := profile.bag_slots.size()
	_bag_caption.text = "Inventory   ·   %d / %d" % [occupied,profile.bag_capacity()]
	_balance.text = str(profile.gion_coins)
	_balance.mouse_filter = Control.MOUSE_FILTER_PASS
	_balance.tooltip_text = "%d coins" % profile.gion_coins
	select_item(item_key,_worn)

func _slot_frame(id: String, selected: bool) -> StyleBoxFlat:
	if selected: return S.frame("amber")
	if id not in Data.Loot.GEAR: return S.frame("ivory")
	# Style boxes from the skin cache are shared by every panel.
	var frame: StyleBoxFlat = S.frame("slot").duplicate()
	frame.border_color = Data.Loot.color(Data.Loot.GEAR[id].rarity)
	frame.bg_color = frame.bg_color.lerp(frame.border_color,.12)
	return frame

func _process(delta: float) -> void:
	if not windows.has("bag") or not get_viewport().gui_is_dragging(): return
	var data = get_viewport().gui_get_drag_data()
	if not _can_move(Vector2.ZERO,data): return
	var point := _bag_view.get_local_mouse_position()
	if not Rect2(Vector2.ZERO,_bag_view.size).has_point(point): return
	var edge := 1 if point.y>_bag_view.size.y-12 else -1 if point.y<12 else 0
	if edge: _bag_view.scroll_vertical += edge*maxi(1,roundi(240*delta))

func _grab_item(_at: Vector2, button: Button, key: String) -> Variant:
	if key.is_empty() or profile.stack_count(key)<1: return null
	var preview := TextureRect.new()
	preview.texture = item_icon(Data.base_id(key))
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(40,40)
	preview.modulate.a = .86
	button.set_drag_preview(preview)
	return {"bag":self,"key":key,"slot":profile.bag_slots[key]}

func _can_move(_at: Vector2, data: Variant, index := -1) -> bool:
	if not data is Dictionary: return false
	if data.get("bag")==self: return profile.bag_slots.get(data.key)==data.slot
	var source = data.get("pet_slot")
	if not is_instance_valid(source) or not source is PetLessons or not is_ancestor_of(source): return false
	if profile.pet_progress.get(source.pet,{}).get("accessory")!=data.key: return false
	var target = profile.bag_slots.find_key(index)
	return target==null or Data.base_id(target) in Data.PetStats.ACCESSORIES

func _move(at: Vector2, data: Variant, index: int) -> void:
	if not _can_move(at,data,index): return
	if data.has("pet_slot"):
		var target = profile.bag_slots.find_key(index)
		data.pet_slot.exchange(target if target!=null else "",index)
		return
	if not profile.move_item(data.key,index):
		changed.emit(profile.error_message)
		return
	select_item(profile.bag_slots.find_key(index))
	changed.emit("")

func _refresh_grid() -> void:
	_clear(bag_grid)
	var slots := {}
	for key in profile.bag_slots: slots[profile.bag_slots[key]] = key
	bag_grid.custom_minimum_size = Vector2(BAG_COLUMNS*_cell,ceili(profile.bag_capacity()/4.0)*_row_height)
	for i in profile.bag_capacity():
		var index := i
		var key: String = slots.get(index,"")
		var count := profile.stack_count(key)
		if count == 0: key = ""
		var bounds := Rect2(i % BAG_COLUMNS * _cell, floori(i / float(BAG_COLUMNS)) * _row_height, _cell - 1, _row_height - 1)
		var b := S.button(bag_grid, bounds, "", select_item.bind(key),false,ItemSlot.new())
		b.set_drag_forwarding(_grab_item.bind(b,key),_can_move.bind(index),_move.bind(index))
		var id := Data.base_id(key)
		b.accessibility_name = profile.item_name(id) if key != "" else "Empty slot %d" % (index + 1)
		b.add_theme_stylebox_override("normal", _slot_frame(id, key != "" and key == item_key and not _worn))
		if key.is_empty():
			b.add_theme_stylebox_override("hover", S.frame("slot"))
			continue
		S.tex(b, Rect2((_cell-_row_height+5)*.5,2,_row_height-5,_row_height-5), item_icon(id))
		if count > 1:
			var number := S.label(b, Rect2(_cell-25,_row_height-20,21,17), str(count), 12, S.CREAM, true, true)
			number.add_theme_constant_override("outline_size",3)
			b.accessibility_name += " × %d" % count
		_bind_use(b,key)

func show_item(key: String) -> void:
	key=Data.bag_key(key)
	if not windows.has("bag"): toggle("bag")
	windows.bag.move_to_front()
	if profile.bag_slots.has(key):
		_bag_view.scroll_vertical = floori(profile.bag_slots[key]/4.0)*_row_height
	select_item(key,not profile.bag_slots.has(key) and profile.is_equipped(key))

func select_item(key: String, worn := false) -> void:
	if not windows.has("bag"): return
	item_key = key
	_worn = worn
	var id := Data.base_id(key)
	for gear in _gear_buttons:
		_gear_buttons[gear].add_theme_stylebox_override("normal", S.frame("amber" if worn and gear == id else "slot"))
	_refresh_grid()
	_item_name.add_theme_color_override("font_color",S.GOLD)
	_item_name.tooltip_text = ""
	_item_name.size.x = _item_name.get_parent().size.x - 16
	_item_price.visible = not id.is_empty()
	_item_note.tooltip_text = ""

	_drop_egg.hide()
	_item_note.size.x = _item_note.get_parent().size.x - 16
	item_action.hide()
	if id.is_empty():
		_item_name.text = "Select an item"
		_item_note.text = "Drag to move or stack  ·  Right-click to use"
		return
	_item_name.text = profile.item_name(id)
	_item_name.tooltip_text = _item_name.text
	_item_price.text = Vendor.base_price_label(key)
	_item_price.tooltip_text = _sale_hint(key,worn)
	var note := profile.item_note(key,worn)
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
		elif profile.is_equipped(id) and not profile.can_swap_copy(key):
			item_action.text = "Wearing"
			item_action.disabled = true
			item_action.tooltip_text = "A matching piece is already equipped."
		elif not profile.can_equip(id):
			item_action.text = "Restricted"
			item_action.disabled = true
			item_action.tooltip_text = profile.gear_requirement(gear)
		elif profile.equipment.has(gear.slot):
			item_action.text = "Swap"
			item_action.tooltip_text = "Replace " + profile.item_name(profile.equipment[gear.slot])
		else:
			item_action.text = "Equip"
	elif id == "egg":
		item_action.text = "Hatch"
		if profile.quest == "active":
			_drop_egg.show()
			_item_note.text = "Bound · Cannot trade"
			_item_note.size.x -= 87
	elif id in Data.CAPSULES:
		item_action.text = "In battle"
		item_action.tooltip_text = note
		item_action.disabled = true
	elif Data.collectible(id): item_action.text="Review"
	elif not effect.is_empty():
		item_action.text = "Eat" if effect.has("food") else "Use"
		if effect.has("buff"):
			item_action.tooltip_text = Data.Buffs.error(profile.buffs,id,int(Time.get_unix_time_from_system()))
			item_action.disabled = not item_action.tooltip_text.is_empty()
	else:
		return
	_item_name.size.x -= 87
	item_action.show()

func use_item(key: String, worn := false) -> void:
	if not windows.has("bag"): return
	var id := Data.base_id(key)
	var ok := false
	var message := ""
	if Data.collectible(id):
		review_collectible.emit(key)
		return
	if id == "egg":
		ok = profile.hatch()
		if ok:
			message = "%s hatched and is ready for battle!" % Data.PETS[profile.hatched_species].name
			if not windows.has("book") and not windows.has("collection"): toggle("book")
	elif not Data.item_effect(id).is_empty():
		ok = profile.consume_work_item(key)
		message = "Used %s." % profile.item_name(id)
		if id in Data.Buffs.ITEMS: message = profile.item_name(id) + "  ·  " + Data.Buffs.description(id)
	elif not Data.gear_item(id,profile.job).is_empty():
		if worn:
			var extra := profile.bag_count(id)
			ok = profile.unequip(id)
			if ok:
				key = id if extra == 0 else "%s#%d" % [id,extra]
				_bag_offset = floori(profile.bag_slots[key]/4.0)*_row_height
			message = "Unequipped %s." % profile.item_name(id)
		elif profile.is_equipped(id) and not profile.can_swap_copy(key):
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
