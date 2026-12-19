extends Button
## The resting shelf uses small baked previews. Open a private 3D stage only
## for the enlarged doll or when the player turns one of the shelf toys.
const Model=preload("res://scripts/plush_model.gd")
var stage: SubViewport
var doll: Node3D
var sprite: TextureRect
var pet: String
var angles: Dictionary
var dragged := false
var travel := 0.
var caption_height := 0.

# The engraved number and name belong to the item above them. Keep
# the actual preview square for the rotation gesture and 3D viewport.
func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO,size+Vector2.DOWN*caption_height).has_point(point)

func display(id: String, image: TextureRect, orientation: Dictionary, detail: bool) -> void:
	pet=id
	sprite=image
	angles=orientation
	mouse_default_cursor_shape=Control.CURSOR_DRAG
	if detail or angles.has(id): _load_doll()

func _load_doll() -> void:
	stage=Model.stage(pet,576 if size.x>120 else 192)
	add_child(stage)
	doll=stage.get_node("Plush")
	doll.rotation.y=angles.get(pet,doll.rotation.y)
	sprite.texture=stage.get_texture()
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func _gui_input(event: InputEvent) -> void:
	if not sprite: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragged=false
			travel=0.
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		travel+=event.relative.x
		if not dragged and absf(travel)<4.: return
		dragged=true
		if not stage: _load_doll()
		doll.rotation.y=wrapf(doll.rotation.y+travel*PI/size.x,-PI,PI)
		angles[pet]=doll.rotation.y
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
		travel=0.
