extends Panel
## The painted silhouette is both the window and its hit area.
const S=preload("res://scripts/skin.gd")
const SHELF=preload("res://assets/keepsakes/shelf.png")
const BOOK=preload("res://assets/keepsakes/book.png")
const SIZE:=Vector2(736,460)
const DIAL:=Vector2(38,38)
var artwork: TextureRect
var handle: Control
var cabinet: bool
static var _studs: Dictionary={}
static var _outlines: Dictionary={}
var _outline: BitMap

func setup(dolls: bool, close: Callable) -> void:
	cabinet=dolls
	var title:="Doll cabinet" if dolls else "Card album"
	name="DollShelf" if dolls else "CardBook"
	accessibility_name=title
	add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var texture:=SHELF if dolls else BOOK
	if not _outlines.has(texture):
		var mask:=BitMap.new()
		mask.create_from_image_alpha(texture.get_image(),.4)
		_outlines[texture]=mask
	_outline=_outlines[texture]
	var shadow:=S.tex(self,Rect2(1,6,size.x,size.y),texture)
	shadow.self_modulate=Color("1c0a0a80")
	artwork=S.tex(self,Rect2(Vector2.ZERO,size),texture)
	artwork.name="Cabinet" if dolls else "Pages"
	handle=Control.new()
	handle.name="DragHandle"
	S.place(self,handle,Rect2(62,24,612,34 if dolls else 30))
	S.window_drag(self,handle,title)
	var x:=_dial(Vector2(702,45 if dolls else 40),"×",close,true)
	x.name="Close"
	x.accessibility_name="Close"
	x.tooltip_text="Close"

func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO,size).has_point(point) or not _outline: return false
	return _outline.get_bitv(Vector2i(point/size*Vector2(_outline.get_size())))

# Set gem buttons into the existing circular fittings on the cover and rails.
static func _stud(color: Color) -> StyleBoxTexture:
	if _studs.has(color): return _studs[color]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="38" height="38" viewBox="0 0 38 38"><defs>'
	svg+='<linearGradient id="metal" x1="0" y1="0" x2=".28" y2="1"><stop stop-color="#fff2a8"/><stop offset=".36" stop-color="#cc7520"/><stop offset=".62" stop-color="#87420e"/><stop offset=".92" stop-color="#ffd977"/><stop offset="1" stop-color="#b66419"/></linearGradient>'
	svg+='<radialGradient id="enamel" cx=".42" cy=".35" r=".62"><stop stop-color="#%s"/><stop offset=".69" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient></defs>'%[color.lightened(.21).to_html(false),color.to_html(false),color.darkened(.6).to_html(false)]
	svg+='<circle cx="19" cy="19" r="18" fill="url(#metal)" stroke="#54280f" stroke-width="1.6"/><circle cx="19" cy="19" r="14.5" fill="url(#enamel)" stroke="#ffdc82" stroke-width="1.3"/><path d="M8 14Q12 4 23 7" stroke="#fff4c1" opacity=".65" stroke-width="1.5" fill="none" stroke-linecap="round"/></svg>'
	var img:=Image.new()
	img.load_svg_from_string(svg,3.)
	img.generate_mipmaps()
	var style:=StyleBoxTexture.new()
	style.texture=ImageTexture.create_from_image(img)
	style.set_content_margin_all(0)
	_studs[color]=style
	return style

func _dial(at: Vector2, text: String, action: Callable, ruby:=false) -> Button:
	var b:=S.button(self,Rect2(at-DIAL*.5,DIAL),text,action)
	var color:=Color("ad2922") if ruby else Color("14746c")
	b.add_theme_stylebox_override("normal",_stud(color))
	b.add_theme_stylebox_override("hover",_stud(color.lightened(.25)))
	b.add_theme_stylebox_override("pressed",_stud(color.darkened(.24)))
	b.add_theme_stylebox_override("disabled",_stud(Color("65472c")))
	b.add_theme_font_size_override("font_size",21 if ruby else 26)
	b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return b

func arrow(direction: int, action: Callable, unit: String, unavailable: bool) -> void:
	var x:=33 if direction<0 else 703
	var b:=_dial(Vector2(x,424 if cabinet else 402),"‹" if direction<0 else "›",action)
	b.name="Previous" if direction<0 else "Next"
	b.accessibility_name=b.name+" "+unit
	b.disabled=unavailable
	if not unavailable: b.tooltip_text=b.accessibility_name

func inscription(left: bool, text: String) -> Label:
	var y:=31 if cabinet else 24
	var inset:=88 if cabinet else 69
	var l:=S.label(self,Rect2(inset if left else size.x-inset-144,y,144,28),text,15,S.CREAM,true,true)
	l.add_theme_constant_override("outline_size",3)
	l.add_theme_color_override("font_outline_color",Color("53230f"))
	return l

func back_button(action: Callable) -> void:
	var b:=S.button(self,Rect2(96 if cabinet else 77,30 if cabinet else 25,128,28),"Back to shelf" if cabinet else "Back to album",action)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.add_theme_font_override("font",S.DISPLAY_FACE)
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_constant_override("outline_size",3)
	b.add_theme_color_override("font_outline_color",Color("54240c"))
	b.add_theme_color_override("font_hover_color",Color("ffe176"))
