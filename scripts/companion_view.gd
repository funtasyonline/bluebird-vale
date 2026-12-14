extends Control
## Read-only, full-size inspection of one discovered companion.
signal closed
const Actor=preload("res://scripts/actor.gd")
const S=preload("res://scripts/skin.gd")
const Data=preload("res://scripts/profile.gd")
const NOTES := {
	"wood_rat":["568034","Only the thorns give it away when it hides its tail among the flower buds."],
	"metal_slug":["955920","Its brass shell rings like a bell when it bumps into a sleeping friend."],
	"water_spider":["247fa2","Two black eyes peeking through the ice are often your only warning."],
	"fire_beetle":["c9552c","A flash of orange splits the rock just before its wing cases spring open."],
	"earth_slime":["a05a2a","Every scowl opens a new seam in its clay. Rain smooths them away."],
	"light_bull":["b2751b","The little cross on its collar shines brightest when it stands guard."],
	"dark_sheep":["5a4884","Lightning crawls along its horns. Red eyes watch from behind a cracked mask."]
}
var model:=Actor.new()
var color:Color
var walking:Button

func setup(id:String,level:int) -> void:
	var info:Dictionary=Data.PETS[id]
	color=Color(NOTES[id][0])
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	var stage:=Control.new()
	S.place(self,stage,Rect2(4,4,269,201))
	stage.mouse_default_cursor_shape=CURSOR_DRAG
	stage.gui_input.connect(_spin)
	stage.add_child(model)
	model.preview=true
	model.facing=0
	model.preview_yaw=.54
	model.position=Vector2(133,160)
	model.setup(id,133 if id in ["water_spider","metal_slug"] else 143)
	S.label(self,Rect2(286,13,204,32),info.name,22,S.INK,true,true)
	var natural:=S.label(self,Rect2(288,47,200,19),"%s    ·    Level %d"%[info.element,level],13,S.INK,true)
	natural.add_theme_color_override("font_color",color.darkened(.25))
	var story:=S.label(self,Rect2(291,73,194,78),"",14,S.INK,true)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story.text=NOTES[id][1]
	for i in 2:
		S.label(self,Rect2(294,157+22*i,44,21),"Spell" if i else "Skill",12,S.INK)
		S.label(self,Rect2(336,157+22*i,146,21),info.moves[i],13,S.INK,true,true)
	S.button(self,Rect2(287,207,202,28),"Back to list",closed.emit,true)
	for i in 2:
		var d:=i*2-1
		var turn:=S.button(self,Rect2(12+218*i,206,31,29),"<" if i==0 else ">",_turn.bind(d))
		turn.accessibility_name="Turn left" if i==0 else "Turn right"
	walking=S.button(self,Rect2(48,206,85,29),"Walk",_walk)
	S.button(self,Rect2(138,206,87,29),"Strike",model.strike)
	queue_redraw()

func _spin(event:InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		model.preview_yaw=wrapf(model.preview_yaw+event.relative.x*.021,-PI,PI)
		model._pose()

func _turn(direction:int) -> void:
	model.preview_yaw=wrapf(model.preview_yaw+direction*PI*.25,-PI,PI)
	model._pose()

func _walk() -> void:
	model.walk=not model.walk
	walking.text="Idle" if model.walk else "Walk"

func _draw() -> void:
	draw_style_box(S.box(Color("f8edcf"),Color("ceaa67"),8,2),Rect2(Vector2.ZERO,size))
	var center:=Vector2(137,104)
	var tint:=color.lerp(Color("fff6e5"),.81)
	draw_circle(center,94,tint,true,-1,true)
	draw_arc(center,91,0,TAU,128,Color("fff9e4"),2.,true)
	draw_arc(center,95,0,TAU,128,color.lightened(.34),1.,true)
	for x in [26,248]:
		var at:=Vector2(x,104)
		draw_colored_polygon(PackedVector2Array([at-Vector2(0,9),at+Vector2(5,0),at+Vector2(0,9),at-Vector2(5,0)]),color)
	draw_line(Vector2(274,17),Vector2(274,227),Color("caab72"),1.,true)
	for y in [70,154]:
		draw_line(Vector2(298,y),Vector2(479,y),Color("ccad76"),1.,true)
