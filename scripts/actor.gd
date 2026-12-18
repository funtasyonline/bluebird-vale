extends Node2D
## One orthographic, foot-anchored stage per visible miniature. The stage is
## allocated on first appearance and redrawn only when a pose changes.
const Figure = preload("res://scripts/figure.gd")
const WorkMotion = preload("res://scripts/work_motion.gd")
const PetStats = preload("res://scripts/pet_stats.gd")
const MagicOrb = preload("res://scripts/magic_orb.gd")
const SUITS = [Color("#31549d"), Color("#286653"), Color("#ad3942")]
const HAIR = {"human": Color("#74381f"), "elf": Color("#d9a350"), "dwarf": Color("#9a492b")}
const HEIGHTS = {"wood_rat":1.69,"metal_slug":1.35,"water_spider":1.46,"fire_beetle":1.79,"earth_slime":1.35,"light_bull":2.11,"dark_sheep":1.81,"human": 2.37, "elf": 2.37, "dwarf": 2.09, "fox": 1.75, "hare": 1.93, "slime": 0.955,
	"metal_rat":1.53,"earth_hedgehog":1.66,"metal_spider":1.46,"earth_butterfly":1.69,"metal_wolf":2.19,"earth_lion":1.94,"fire_bull":2.23,"earth_poli":1.52,"fire_crab":1.41,"mud_eagle":2.07}
# Match the Blender lineup. Ears and tails count towards the pet silhouette.
# HEIGHTS controls portrait framing independently of physical scale.
const METRES_PER_UNIT = {"wood_rat":.57,"metal_slug":.62,"water_spider":.576,"fire_beetle":.6,"earth_slime":.59,"light_bull":.63,"dark_sheep":.6,"human":.684, "elf":.684, "dwarf":.684, "fox":.485, "hare":.45, "slime":.62,
	"metal_rat":0.555,"earth_hedgehog":0.565,"metal_spider":0.571,"earth_butterfly":0.571,"metal_wolf":0.62,"earth_lion":0.61,"fire_bull":0.63,"earth_poli":0.563,"fire_crab":0.61,"mud_eagle":0.61}
const PIXELS_PER_METRE := 44.0

static func field_height(id: String) -> float:
	return HEIGHTS[id] * METRES_PER_UNIT[id] * PIXELS_PER_METRE

const FRUSTUM := 4.04
const ELEVATION := 0.42
const FOCUS := 1.15
const ACTION_SECONDS := 0.24
const WALK_BLEND_SECONDS := 0.15
const WALK_RATE := TAU * 1.64
const RUN_RATE := TAU * 2.42

var walk := false
# The mover owns the requested gait. The pose eases between the two
# cycles at the current foot phase, including on a mid-stride toggle.
var running := false
var _run_progress := 0.0
var down := 0.:
	set(value):
		down = clampf(value,0.,1.)
		_frame = -1
var trip := 0.:
	set(value):
		trip = value
		_frame = -1
var work_skill := ""
var work_recipe := 0
var work_time := 0.0
var work_motion: WorkMotion
var prayer_pose := 0.0
var cast_weight := 0.
var swing := 0.
var windup := 0.
var swing_side := 1.
var overhand := false
var cast_melee := false
var phase := 0.0
var facing := 1
var preview_yaw:=0.
var model := ""
var persona := ""
var preview := false
# Full-length actors have headroom for a companion. Cropped HUD portraits don't.
var show_magic_orb := false
var magic_orb: MagicOrb
var portrait: SubViewport
var _camera: Camera3D
var figure: Figure
var art: Sprite2D
var shadow: Sprite2D
var appearance: Array = []
var _height := 0.0
var _age := 0.0
var _stride := 0.0
var _walk_progress := 0.0
var _hit := 0.0
var _frame := -1
var _heading := -1
var _gesture := ""
var _gesture_time := 0.0
var _bubble: TextureRect
static var _outline: ShaderMaterial
static var _pet_outline: ShaderMaterial
static var _shade: ShaderMaterial
static var _contact: GradientTexture2D

# A soft, warm silhouette stroke makes the sprites readable over both dark
# carpet and pale stone.
static func _ink(source: String) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = "shader_type canvas_item; " + source
	return ink

func _stage() -> void:
	portrait = SubViewport.new()
	portrait.transparent_bg = true
	portrait.world_3d = World3D.new()
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	portrait.msaa_3d = Viewport.MSAA_2X
	add_child(portrait)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	portrait.world_3d.environment = env
	_camera = Camera3D.new()
	portrait.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = FRUSTUM
	_camera.current = true
	if not _outline:
		_outline = _ink("""
			varying vec4 tint;
			uniform float detail = 0.0;
			void vertex(){ tint = COLOR; }
			void fragment() {
				vec2 step_uv = fwidth(UV);
				vec2 d = max(TEXTURE_PIXEL_SIZE * .86, step_uv * .84);
				vec4 p = texture(TEXTURE, UV);
				vec4 neighbors = texture(TEXTURE, UV + vec2(d.x, 0.0)) + texture(TEXTURE, UV - vec2(d.x, 0.0))
					+ texture(TEXTURE, UV + vec2(0.0, d.y)) + texture(TEXTURE, UV - vec2(0.0, d.y));
				float rim = neighbors.a;
				// A small coverage filter keeps fine hair and ribbons from
				// flickering when a high-resolution portrait is reduced.
				vec2 tap = step_uv * .24;
				vec4 samples = texture(TEXTURE,UV + tap) + texture(TEXTURE,UV - tap)
					+ texture(TEXTURE,UV + vec2(tap.x,-tap.y)) + texture(TEXTURE,UV + vec2(-tap.x,tap.y));
				p = mix(p,samples*.25,.62);
				// Preserve the eye and fur detail of small companions at field
				// scale. Only sharpen inside the body, never across its outline.
				vec3 contrast = clamp(p.rgb-neighbors.rgb*.25,vec3(-.17),vec3(.17));
				p.rgb += detail * contrast * smoothstep(3.7,4.,rim);
				float a = p.a + (1.0-p.a) * min(0.96, rim * 0.57);
				vec3 border = vec3(.136,.074,.114);
				COLOR = vec4(mix(border,p.rgb,smoothstep(.13,.92,p.a)), a) * tint;
			}
		""")
		_pet_outline = _outline.duplicate()
		_pet_outline.set_shader_parameter("detail",.34)
		# Both gradients share a quad. A dense pool under the feet fades into
		# the broader shadow thrown away from the key light.
		_shade = _ink("""
			varying float opacity;
			void vertex() { opacity = COLOR.a; }
			float falloff(vec2 d) {
				return 1.0 - smoothstep(0.0, 1.0, dot(d, d));
			}
			void fragment() {
				vec2 ground = UV - vec2(0.375, 0.55);
				ground.y += 0.28 * ground.x;
				float contact = 0.38 * falloff((ground - vec2(0.0, 0.04)) / vec2(0.34, 0.37));
				float cast = 0.31 * falloff((ground - vec2(0.21, -0.05)) / vec2(0.40, 0.34));
				COLOR = vec4(0.135, 0.065, 0.042, opacity * (contact + cast * (1.0 - contact)));
			}
		""")
		_contact = GradientTexture2D.new()
		_contact.width = 96
		_contact.height = 96
		_contact.fill = GradientTexture2D.FILL_RADIAL
		_contact.fill_from = Vector2(0.5, 0.5)
		_contact.fill_to = Vector2(1, 0.5)
		_contact.gradient = Gradient.new()
		_contact.gradient.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	shadow = Sprite2D.new()
	art = Sprite2D.new()
	shadow.material = _shade
	art.material = _outline
	for layer in [shadow, art]:
		layer.centered = false
		layer.texture = portrait.get_texture()
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(layer)
	get_viewport().size_changed.connect(_resize_portrait)

func _resize_portrait() -> void:
	# Keep the world-space height independent of the supersampling factor.
	if not is_inside_tree():
		return
	var big := _height > 115 or get_viewport().get_window().size.y >= 1000
	# A fox at full extension needs another tail's width at headings 2/6.
	var width := 384 if work_skill != "" else 336 if model == "fox" or model in Figure.LocalPets.IDS else 256
	var samples := 1.5 if big else 1.
	var player := model in Figure.Models.LOOKS and persona.is_empty()
	var animal := model in Figure.PETS or model in Figure.LocalPets.IDS
	if player:
		var screen_height := get_viewport().get_window().size.y
		var target := maxf(_height/118.,screen_height/850.)
		samples = clampf(ceilf(target*2.)*.5,1.5,3.)
	elif animal:
		# Keep small species as sharp as the taller player on trading cards.
		# The shortest models use the least of the orthographic frame.
		var pet_size: float=HEIGHTS[model]
		var scale_factor:=maxf(1.,get_viewport().get_window().size.y/900.)
		samples=clampf(ceilf(_height*scale_factor*FRUSTUM*3.4/(288.*pet_size))*.5,1.5,3.)
	art.material = _pet_outline if animal else _outline
	portrait.msaa_3d = Viewport.MSAA_4X if player or (animal and samples>1.) else Viewport.MSAA_2X
	portrait.size = Vector2i(roundi(width*samples),roundi(288*samples))
	# Lift the crop for taller silhouettes, including a geared elf's plume.
	# Offset the sprite by the same projected amount so the soles stay put.
	var focus := 1.43 if model=="elf" else (1.29 if model=="human" else FOCUS)
	var aim := Vector3.UP * focus
	_camera.look_at_from_position(aim + Vector3(0, sin(ELEVATION), cos(ELEVATION)) * 8, aim, Vector3.UP)
	var origin := Vector2(0.5, 0.5 + focus * cos(ELEVATION) / FRUSTUM)
	art.offset = -origin * Vector2(portrait.size)
	var native: float = HEIGHTS.get(model, 2.30)
	var k := _height * FRUSTUM / (portrait.size.y * native)
	art.scale = Vector2.ONE * k
	var footprint := 1.16 if model in Figure.LocalPets.IDS else 1.8 if model == "slime" else 1.24 if model in ["fox", "hare"] else 1.0
	shadow.offset = -Vector2(0.375, 0.55) * Vector2(portrait.size)
	shadow.scale = Vector2(0.9, 0.36) * (_height * footprint) / Vector2(portrait.size)
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _draw() -> void:
	if not figure: return
	# Project the moving soles onto the same floor as the portrait camera.
	# Each mark disappears when its paw or boot leaves the floor.
	var pixels: float = _height / HEIGHTS.get(model, 2.30)
	if down>.65:
		for joint in [figure.chest,figure.head]:
			var floor_at: Vector3=joint.global_position
			floor_at.y=0.
			_contact_at(floor_at,Vector2(1.32,.53),pixels)
		return
	if figure.local_pet:
		var pet_rig:=figure.local_pet
		if pet_rig.soles.is_empty():
			_contact_at(pet_rig.body.global_position,Vector2(1.49,.54),pixels)
		else:
			var spread:=Vector2(.34,.15) if pet_rig.legs.size()>4 else Vector2(.5,.21)
			for i in pet_rig.soles.size():
				_contact_at(pet_rig.legs[i].global_transform*pet_rig.soles[i],spread,pixels)
		return
	if model == "slime":
		_contact_at(figure.body.global_position, Vector2(1.35, 0.41), pixels)
		return
	var pet := model in ["hare", "fox"]
	var sole := Vector3(0, -0.483, 0.08) if pet else Figure.BOOT_SOLE
	var size := Vector2(0.51, 0.22) if pet else Vector2(0.68, 0.30)
	for pivot in (figure.legs if pet else figure.feet):
		_contact_at(pivot.global_transform * sole, size, pixels)
	if work_motion and work_skill != "fishing":
		_contact_at(work_motion.site.global_position,Vector2(1.65,.72),pixels)

func _contact_at(sole: Vector3, span: Vector2, pixels: float) -> void:
	var weight := 1.0 - smoothstep(0.0, 0.17, sole.y)
	if weight <= 0.0: return
	var at := Vector2(sole.x, sole.z * sin(ELEVATION)) * pixels
	var size := span * pixels
	draw_texture_rect(_contact, Rect2(at - size * 0.5, size), false, Color(0.11, 0.048, 0.03, weight * 0.68))

func setup(key: String, height: float, dye: int = -1, p = null, calling := "") -> void:
	if not portrait:
		_stage()
	var suit: Color = SUITS[clampi(dye, 0, 2)]
	var hair: Color = HAIR.get(key, Color.BROWN)
	var skin := Color("#f2b98d")
	var look := 0
	var feminine := false
	var job := ""
	var equipment: Dictionary = {}
	var dyes := {}
	var magic := ""
	if persona=="witch":
		suit=Figure.EARTH_ROBE if key=="elf" else Figure.FIRE_ROBE if dye==0 else Figure.MOORE_ROBE
	if p != null:
		if p.suit_color.a > 0:
			suit = p.suit_color
		if p.hair_color.a > 0:
			hair = p.hair_color
		elif key in Figure.Models.LOOKS:
			hair = Figure.Models.default_hair(key,p.feminine,p.look)
		skin = p.skin_color
		look = p.look
		feminine = p.feminine
		job = p.job
		equipment = p.equipment.duplicate()
		if work_skill != "" or prayer_pose > 0.:
			equipment.erase("weapon")
			equipment.erase("offhand")
		for role in ["arms","armor"]:
			if role == "arms" and not equipment.has("weapon"): continue
			var id: String = p.active_pet(role)
			if id != "" and id != calling:
				dyes[role] = PetStats.TINTS[p.pet_element(role)]
		if show_magic_orb:
			var orb_id: String = p.active_pet("magic")
			if orb_id != "" and orb_id != calling: magic = p.pet_species(orb_id)
	_sync_orb(magic,height)
	if magic_orb:
		# Leave room for the plume and the tip of the mage's hat.
		var top := height
		if equipment.has("head"): top *= 1.15 if job == "Diviner" else 1.20
		magic_orb.anchor(top)
	# Include a snapshot of the gear because the profile is mutated in place.
	var signature := [key, height, suit, hair, skin, look, feminine, job, equipment, persona, work_skill, work_recipe, dyes]
	if signature == appearance:
		return
	appearance = signature
	if figure:
		portrait.remove_child(figure)
		figure.queue_free()
	model = key
	_height = height
	_resize_portrait()
	figure = Figure.new()
	portrait.add_child(figure)
	figure.using_tool = work_skill != ""
	figure.build(key, suit, hair, skin, look, feminine, persona, job, equipment, dyes)
	work_motion = WorkMotion.new(figure,work_skill,work_recipe) if figure.using_tool else null
	_pose()

func _sync_orb(id: String, height: float) -> void:
	if magic_orb:
		if magic_orb.species == id and _height == height: return
		magic_orb.hide()
		magic_orb.queue_free()
		magic_orb = null
	if id.is_empty(): return
	magic_orb = MagicOrb.new()
	add_child(magic_orb)
	magic_orb.setup(id,PetStats.TINTS[PetStats.SPECIES[id].element],HEIGHTS[id],height)

func overhead_height() -> float:
	return magic_orb.overhead_height() if magic_orb else _height

func step_direction(motion: Vector2) -> void:
	if motion.length_squared() > 0.001:
		facing = posmod(roundi(atan2(motion.x, motion.y / 0.64) / (PI / 4)), 8)

func face(delta_x: float) -> void:
	step_direction(Vector2(delta_x, absf(delta_x) * 0.35))

func channel(melee: bool, seconds: float) -> void:
	cast_melee=melee
	var t:=create_tween()
	t.tween_property(self,"cast_weight",1.,seconds*.8)
	t.tween_property(self,"cast_weight",0.,seconds*.54)
	t.tween_callback(_pose)

func strike() -> void:
	_hit = 1.0
	_pose()

func recoil() -> void:
	_hit = -1.0
	_pose()

const REACTIONS := ["Joy","Heart","Surprise","Sad","Laugh","Wink","Angry","Confused","Blush","Sleepy","Music","Lucky","Shock","Curious","Cool","Kiss"]
const MOTIONS := ["Wave","Bow","Cheer","Spin","Dance","Salute","Jump","Nod","Shake","Shrug","Stretch","Sway","Point","Think","Twirl","Victory"]

func perform(expression: String) -> void:
	if is_instance_valid(_bubble): _bubble.queue_free()
	if expression in REACTIONS:
		var icon := preload("res://scripts/emblems.gd").reaction(expression)
		_bubble = preload("res://scripts/skin.gd").tex(self,Rect2(-20,-overhead_height()-58,40,40),icon)
		_bubble.z_index = 6
		var fx := _bubble.create_tween()
		fx.tween_property(_bubble,"position:y",-overhead_height()-67,0.28)
		fx.tween_property(_bubble,"modulate:a",0.,.34).set_delay(.92)
		fx.tween_callback(_bubble.queue_free)
	else:
		_gesture = "" if _gesture==expression else expression
		_gesture_time = 0. if _gesture.is_empty() else 1.35

func _process(delta: float) -> void:
	if not figure or not is_visible_in_tree():
		return
	_age += delta
	var blending := _walk_progress != float(walk) or (walk and _run_progress != float(running))
	_run_progress = move_toward(_run_progress,float(running),delta/.18) if walk else float(running)
	var pet := figure.local_pet != null or model in Figure.PETS
	_walk_progress = move_toward(_walk_progress, float(walk), delta / WALK_BLEND_SECONDS) if figure.traveler or pet else float(walk)
	if _walk_progress > 0.0:
		var rate := lerpf(10.65,16.8,_run_progress)
		if figure.traveler:
			rate = lerpf(WALK_RATE,RUN_RATE,_run_progress) / figure.body.scale.z
		_stride = fmod(_stride + delta * rate * _walk_progress, TAU)
	var changing := (down>0. and down<1.) or _hit != 0.0 or _gesture_time>0.0 or prayer_pose > 0. or cast_weight>0.
	if walk or work_motion or prayer_pose>0 or cast_weight>0:
		_gesture=""
		_gesture_time=0.
	elif not _gesture.is_empty():
		_gesture_time=fposmod(_gesture_time-delta,1.35)
	_hit = move_toward(_hit, 0.0, delta / ACTION_SECONDS)
	var fps := 24.0 if walk or work_motion or changing else 12.0 if preview else 7.0
	if figure.local_pet and not walk and not changing: fps=24. if preview else 16.
	if figure.traveler and not work_motion:
		fps = 30.0 if walk or changing else 15.0
	# Running pets used to advance by up to a third of a step between
	# adjacent rendered frames. Keep their poses in sync with the player.
	if walk and (figure.traveler or pet): fps=60.
	var frame := floori((_age + phase) * fps)
	if frame == _frame and facing == _heading and not blending and not changing:
		return
	# Hidden villagers outside the camera should not render idle frames.
	var screen := get_global_transform_with_canvas().origin
	if not get_viewport_rect().grow(_height * 1.5).has_point(screen):
		return
	_frame = frame
	_pose()

func _pose() -> void:
	if not figure:
		return
	_heading = facing
	figure.rotation.y = facing * PI / 4 + preview_yaw
	var time := (_age + phase) * (1.35 if preview and not figure.traveler else 1.0)
	if figure.traveler: figure.body.rotation.x = 0.
	figure.pose(_stride, walk, 0. if down>0. else time, _hit*(1.-down), _walk_progress, _run_progress)
	if down>0. and figure.traveler:
		_on_back()
	elif work_motion:
		work_motion.pose(work_time)
	elif prayer_pose > 0.:
		_pray(prayer_pose)
	elif (swing > 0. or windup > 0.) and figure.traveler:
		var hand := figure.carry_hand
		var twist := (windup*.68-swing*.8)*swing_side
		figure.chest.rotation.y += twist
		figure.chest.rotation.x += .28*swing-.18*windup
		figure.head.rotation.y -= twist*.74
		figure.arms[hand].rotation.x -= windup*(2.47 if overhand else 1.24) + .31*swing
		figure.arms[hand].rotation.y -= twist*.64
		figure.arms[hand].rotation.z += swing_side*(.77*windup-.27*swing)
		figure.elbows[hand].rotation.x += .24*swing-.48*windup
		figure.arms[1-hand].rotation.x += .68*swing-.81*windup
	elif cast_weight>0. and figure.traveler:
		var amount:=cast_weight
		figure.chest.rotation.x-=.19*amount
		figure.chest.rotation.y+=amount*(.65 if cast_melee else .14)
		for i in 2:
			var arm:=figure.arms[i]
			var side:=i*2-1
			arm.rotation.x-=amount*(1.58 if i==figure.carry_hand else .92)
			arm.rotation.z+=amount*side*(.22 if cast_melee else .74)
			figure.elbows[i].rotation.x-=amount*.45
	elif trip>0. and figure.traveler:
		figure.body.rotation.x = trip*1.37
		figure.body.position.y += trip*.13
		figure.head.rotation.x -= trip*.24
		for i in 2: figure.arms[i].rotation.x -= trip*1.5
	elif _gesture_time>0:
		var t := 1.0-_gesture_time/1.35
		var amount := sin(t*PI)
		match _gesture:
			"Spin": figure.rotation.y += TAU*t
			"Nod": figure.head.rotation.x += amount*.43*sin(t*TAU*2.)
			"Shake": figure.head.rotation.y += amount*.68*sin(t*TAU*2.)
			"Jump","Twirl":
				var lift := maxf(0.,1.-pow((t-.5)/.34,2.))
				figure.body.position.y += lift*.39
				if _gesture == "Twirl": figure.rotation.y += TAU*smoothstep(.16,.84,t)
				for i in 2:
					figure.arms[i].rotation.z += (2*i-1)*1.22*amount
					figure.knees[i].rotation.x += lift*.65
			"Dance","Sway":
				var beat := amount*sin(t*TAU*2.)
				figure.chest.rotation.z += .34*beat
				figure.head.rotation.z -= .2*beat
				figure.body.position.y += .085*absf(beat)
				if _gesture=="Dance":
					for i in 2: figure.arms[i].rotation.z += (2*i-1)*1.55*amount+beat*.84
			"Point","Think","Salute","Victory":
				var i := 1-figure.carry_hand
				var side := i*2-1
				figure.head.rotation.z += side*.15*amount
				match _gesture:
					"Point": figure.arms[i].rotation.x -= 1.55*amount
					"Salute":
						figure.arms[i].rotation.z += side*1.72*amount
						figure.elbows[i].rotation.z += side*1.88*amount
						figure.arms[i].rotation.x -= .65*amount
					"Think":
						figure.head.rotation.x += .31*amount
						figure.arms[i].rotation.x -= .79*amount
						figure.elbows[i].rotation.x -= 1.68*amount
						figure.chest.rotation.y += .22*amount
					"Victory": figure.arms[i].rotation.z += side*2.58*amount
			"Stretch","Shrug":
				var stretch := _gesture=="Stretch"
				figure.chest.rotation.x -= .23*amount
				figure.head.rotation.x -= .16*amount
				for i in 2:
					figure.arms[i].rotation.z += (2*i-1)*(2.64 if stretch else .84)*amount
					if not stretch: figure.elbows[i].rotation.x -= 1.37*amount
			"Bow": figure.chest.rotation.x += amount*.84
			"Wave":
				var free_hand := 1 - figure.carry_hand
				var reach := amount if free_hand == 1 else -amount
				figure.arms[free_hand].rotation.z += 1.62 * reach
				figure.elbows[free_hand].rotation.z += (1.04 + .57 * sin(t*TAU*3)) * reach
			"Cheer":
				for i in 2: figure.arms[i].rotation.z += (2*i-1)*2.38*amount
				figure.body.position.y += absf(sin(t*TAU))*.18
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	shadow.self_modulate.a = 1.0 - 0.45 * smoothstep(0.0, 0.25, figure.body.position.y)
	queue_redraw()

# Lower the hips as the knees buckle. Rotate the rig around the hips so
# the shoulders settle behind the feet, with the face pointing upward.
func _on_back() -> void:
	var bend := sin(PI*down)
	var roll := smoothstep(.13,.96,down)
	var body := figure.body
	body.rotation.x = -PI*.5*roll
	body.position=Vector3(0.,.34*roll-.26*bend,1.16*sin(roll*PI*.5))*body.scale
	figure.rotation.y+=.35*roll
	figure.chest.rotation=Vector3(.42*bend,0.,0.)
	figure.head.rotation=Vector3(.16*roll+.18*bend,0.,.13*roll)
	for i in 2:
		var side := float(i*2-1)
		figure.legs[i].rotation=Vector3(-.91*bend-.07*roll,0.,side*.11*roll)
		figure.knees[i].rotation=Vector3(1.38*bend+.12*roll,0.,0.)
		figure.feet[i].rotation=Vector3(.08*roll,side*.22*roll,0.)
		figure.arms[i].rotation=Vector3(-.6*bend-.05*roll,0.,side*(.49*roll+.91*bend))
		figure.elbows[i].rotation=Vector3(-.19*roll,0.,0.)

func _pray(weight: float) -> void:
	# Fold the forearms toward the chest in shoulder space. The same local
	# targets work for each traveler, including the shorter dwarf rig.
	figure.chest.rotation.x += .24 * weight
	if figure.robe_hem: figure.robe_hem.rotation.x = -.88 * figure.chest.rotation.x
	figure.head.rotation.x += .32 * weight
	figure.head.rotation.y *= 1. - weight
	figure.eyes.scale.y = minf(figure.eyes.scale.y, 1. - .92 * weight)
	for i in 2:
		var side := i*2 - 1
		var arm := figure.arms[i]
		var elbow := figure.elbows[i]
		var bend := Basis.from_euler(Vector3(-.73,0.,-.05*side))
		var palm := Vector3(.065*side, .32, .41)
		var reach := bend.inverse() * (palm - arm.position) - elbow.position
		arm.quaternion = arm.quaternion.slerp(bend.get_rotation_quaternion(),weight)
		elbow.quaternion = elbow.quaternion.slerp(Quaternion(Vector3.DOWN,reach.normalized()),weight)
