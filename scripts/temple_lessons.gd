extends RefCounted
const S = preload("res://scripts/skin.gd")
const Icons = preload("res://scripts/skill_icons.gd")

static func open(game, teacher: String, note := "") -> void:
	var p=game.profile
	var element:String=p.Areas.Temples.TEACHERS[teacher]
	var name_of_witch:String=p.Areas.NPCS[teacher][0]
	var heading:=name_of_witch+"   ·   "+element+" Witch"
	var rows:Array[Dictionary]=p.Skills.temple_spells(element,p.specialization)
	if rows.is_empty():
		var pupils:="Acolytes of Light" if element=="Light" else "Mages and Priests"
		game.dialog(heading,"I teach "+element.to_lower()+" magic to "+pupils+". Diviner apprentices can choose their path in Bluebird at level 10.","Thanks",game.close_modal,teacher)
		return
	game._open_modal()
	var list_height:=mini(396,rows.size()*44)
	var size:=Vector2(412,128+list_height)
	var panel:=S.plate(game.modal,Rect2(((game.modal.size-size)*.5).round(),size),"paper")
	panel.name="TempleLessons"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	S.titlebar(panel,heading,game.close_modal)
	var school:String=rows[0].group
	S.label(panel,Rect2(17,32,378,23),"%s   ·   Rank %d"%[school,p.skill_rank(rows[0].id)],16,S.INK,true,true)
	var page:Control=panel
	var top:=59
	if rows.size()*44>list_height:
		var scroll:=ScrollContainer.new()
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		S.place(panel,scroll,Rect2(7,top,398,list_height))
		page=Control.new()
		page.custom_minimum_size=Vector2(379,rows.size()*44)
		scroll.add_child(page)
		top=0
	for i in rows.size():
		var row:Dictionary=rows[i]
		var y:=top+i*44
		var offer:Dictionary=p.temple_offer(teacher,row.id)
		var learned:bool=p.knows(row.id)
		var level:String=("Level " if row.rank_school=="" else "Rank ")+str(row.rank)
		var stripe:=Panel.new()
		S.place(page,stripe,Rect2(14 if page==panel else 0,y,379,43))
		stripe.add_theme_stylebox_override("panel",S.box(Color("#ffd89052") if i%2 else Color("#6d320d18"),Color("#b27e4c55"),4))
		stripe.tooltip_text=row.description
		S.tex(stripe,Rect2(7,2,39,39),Icons.texture(row.id))
		S.label(stripe,Rect2(55,1,203,22),row.name,15,S.INK,false,true)
		var path:String=row.job.trim_suffix(" of Light")
		S.label(stripe,Rect2(55,20,209,20),"%s   ·   %d MP   ·   %s"%[level,row.mp,path],12,S.INK)
		if offer.is_empty():
			var caption:String="Learned" if learned else level if row.job in [p.specialization,p.current_class()] else path
			S.label(stripe,Rect2(267,5,109,33),caption,13,S.INK,true)
		else:
			var button:=S.button(stripe,Rect2(268,6,108,31),"Learn" if offer.learn else "Practice",_study.bind(game,teacher,row.id),offer.learn)
			button.name=row.id
			button.tooltip_text="%s\n+%d %s XP"%[row.description,offer.xp,school]
	var advice:="A lesson can finish the last rank for a new spell.\nPractice a known spell once for bonus experience."
	if p.testing_skills(): advice="All spells are available on this test character."
	var footer:=S.label(panel,Rect2(20,size.y-62,372,48),note if not note.is_empty() else advice,13,S.INK,true)
	footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

static func _study(game, teacher: String, id: String) -> void:
	var p=game.profile
	var row:Dictionary=p.Skills.get_skill(id)
	var offer:Dictionary=p.temple_offer(teacher,id)
	if not p.study_spell(teacher,id):
		open(game,teacher,p.error_message)
		return
	var result:String=("Learned " if offer.learn else "Practiced ")+row.name+"   ·   +%d %s XP"%[offer.xp,row.group]
	game._changed(result)
	open(game,teacher,result)
