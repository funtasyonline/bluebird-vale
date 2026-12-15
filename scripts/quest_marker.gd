extends TextureRect
## Local to a nameplate so fading, visibility and camera movement stay in sync.
const GLYPHS := {
	"!": ["M22 10Q22 4 32 4Q42 4 42 10L37 40Q32 43 27 40Z","M26 11L31 8L29 31Z","fff5a0","ffcf17","e7790a"],
	"?": ["M11 20C10 0 54 -3 53 20C52 34 39 31 38 41H26C23 28 40 27 40 20C40 12 25 13 24 22Z","M15 18Q16 8 32 8Q21 10 19 19Z","effff4","56ffd4","0dbda4"]
}
static var art:Dictionary={}
var state:=""
var age:=0.

static func glyph(key:String) -> Texture2D:
	if art.has(key): return art[key]
	var a:Array=GLYPHS[key]
	var path:String=a[0]+" M25 53A7 7 0 1 0 39 53A7 7 0 1 0 25 53Z"
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><defs><linearGradient id="gloss" x2="25%" y2="100%">'
	svg+='<stop offset="0" stop-color="#%s"/><stop offset=".5" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>' % [a[2],a[3],a[4]]
	svg+='<g stroke-linejoin="round"><path d="'+path+'" stroke="#311426" stroke-width="7"/>'
	svg+='<path d="'+path+'" fill="url(#gloss)" stroke="#ffedae" stroke-width="1.5"/>'
	svg+='<path d="'+a[1]+'" fill="#ffffee"/><circle cx="30" cy="51" r="2" fill="#ffffff"/></g></svg>'
	var im:=Image.new()
	if im.load_svg_from_string(svg,3.)!=OK: return null
	im.generate_mipmaps()
	art[key]=ImageTexture.create_from_image(im)
	return art[key]

func _init() -> void:
	name="QuestMark"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	size=Vector2(38,38)
	z_index=1

func set_state(value:String) -> void:
	if value==state: return
	state=value
	visible=not state.is_empty()
	if visible:
		texture=glyph(state)
		position=Vector2((get_parent().size.x-size.x)*.5,-40)
		accessibility_name="Quest ready to turn in" if state=="?" else "Quest available"

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	age+=delta
	position.y=-40.+sin(age*2.9)*2.
