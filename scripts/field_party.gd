extends Node
## Live travelers in the three slots of one local account. Only the owner of
## a save writes it. The leader handles encounters using the local ally AI.
const Actor = preload("res://scripts/actor.gd")
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Areas = preload("res://scripts/areas.gd")
const REACH := 58.
const PERIOD := .075
const TIMEOUT := 3.
const LOCAL := "127.0.0.1"

var profile: Data
var game
var world
var peers := {}
var selected := -1
var following := -1
var members: Array[int] = []
var _socket := PacketPeerUDP.new()
var _channel := ""
var _port := 0
var _session := ""
var _leader_session := ""
var _pending := -1
var _elapsed := 0.
var _waiting := 0.
var _leave: Button
var _heading: Label

static func occupancy(account: String, testing: bool) -> Array:
	var path := ("%s/%s/%s"%[Data.save_root,account.strip_edges().to_lower(),testing]).sha256_text()
	var count := 0
	var minutes := 480
	for i in 3:
		var file := Data.save_root.path_join("online_"+path+str(i))
		if not FileAccess.file_exists(file): continue
		var handle := FileAccess.open(file,FileAccess.READ)
		if handle and Time.get_unix_time_from_system()-handle.get_64()<4:
			count+=1
			minutes=handle.get_32()
	return [count,minutes]

# Same-profile trade. Reserve the physical copy in the seller's save
# before advertising it. A paid receipt survives a missed status packet.
const PRICE := 25
var _presence := 0.
func can_trade() -> bool:
	if selected not in peers or profile.life.has("sale"): return false
	var peer: Dictionary=peers[selected]
	return is_instance_valid(peer.actor) and peer.area==profile.area and not peer.busy and peer.age<.5 and world.hero.position.distance_to(peer.at)<=REACH and world.clear_segment(world.hero.position,peer.at) and peer.data.preferences.Trade

func offer(key: String) -> void:
	if not can_trade() or not profile.collectible(Data.base_id(key)) or profile.stack_count(key)<1: return
	var before:=profile._snapshot()
	var tag:=Crypto.new().generate_random_bytes(12).hex_encode()
	profile.life.sale={"tag":tag,"buyer":selected,"id":Data.base_id(key),"until":int(Time.get_unix_time_from_system())+30}
	profile._take_stack(key)
	if not profile._commit(before): return
	game.hud.panels.refresh_inventory()
	_broadcast("sale",selected,tag)
	game.log_line("Trade offered for 25 coins. Unclaimed items return after 30 seconds.")

func _other(slot: int) -> Data:
	var p:=Data.new(profile.testing_skills())
	p.local_profile=profile.local_profile
	return p if p.load_profile(slot) else null

func _buyer_path(slot: int) -> String:
	var p:=Data.new(profile.testing_skills())
	p.local_profile=profile.local_profile
	p.slot=slot
	return p.file_path()

func _check_sale() -> void:
	if not profile.life.has("sale") or world.blocked or game.arena: return
	var offer_data: Dictionary=profile.life.sale
	var buyer:=_other(offer_data.buyer)
	if not buyer and FileAccess.file_exists(_buyer_path(offer_data.buyer)): return
	var paid: bool=buyer!=null and offer_data.tag in buyer.life.get("receipts",[])
	if not paid and Time.get_unix_time_from_system()<offer_data.until+2: return
	var before:=profile._snapshot()
	if paid: profile.gion_coins+=PRICE
	elif profile.add_stack(offer_data.id)!=1: return
	profile.life.erase("sale")
	if profile._commit(before):
		game.hud.panels.refresh_inventory()
		game.log_line("Trade complete · +25 coins" if paid else "Your unclaimed collectible was returned.")

func _offered(id: int, tag: String) -> String:
	var seller:=_other(id)
	if not seller: return ""
	var sale: Dictionary=seller.life.get("sale",{})
	if sale.get("tag")!=tag or sale.buyer!=profile.slot or Time.get_unix_time_from_system()>=sale.until: return ""
	if tag in profile.life.get("receipts",[]): return ""
	return sale.id

func _purchase(id: int, tag: String) -> void:
	game.close_modal()
	var item:=_offered(id,tag)
	if item.is_empty() or profile.gion_coins<PRICE:
		game.log_line("This trade expired or you need 25 coins.")
		return
	var before:=profile._snapshot()
	if profile.add_stack(item)!=1: return
	profile.gion_coins-=PRICE
	if not profile.life.has("receipts"): profile.life.receipts=[]
	profile.life.receipts.append(tag)
	if profile._commit(before):
		game.hud.panels.refresh_inventory()
		game.log_line("Received "+profile.item_name(item))
	else: game.log_line(profile.error_message)
func _heartbeat(on: bool) -> void:
	if not _socket.is_bound(): return
	var file := Data.save_root.path_join("online_"+_channel+str(profile.slot))
	var handle := FileAccess.open(file,FileAccess.WRITE)
	if handle:
		handle.store_64(int(Time.get_unix_time_from_system()) if on else 0)
		handle.store_32(profile.minutes)
		handle.close()

func start(owner_game, traveler: Data) -> void:
	stop()
	game = owner_game
	profile = traveler
	members = game.party_slots
	_channel = ("%s/%s/%s" % [Data.save_root,profile.local_profile.strip_edges().to_lower(),profile.testing_skills()]).sha256_text()
	_port = 31000 + (_channel.hash() % 9000)*3
	_session = Crypto.new().generate_random_bytes(12).hex_encode()
	if _socket.bind(_port + profile.slot,LOCAL) != OK:
		push_warning("This local slot is already active. Playing solo.")

func attach() -> void:
	world = game.world
	world.party = self
	world.following = following >= 0
	selected = -1
	for peer in peers.values(): peer.actor = null
	var hud = game.hud
	hud.player_action.connect(request)
	hud.tools.post.deliver_live = _deliver_letter
	_leave = S.button(hud,Rect2(hud.size.x-121,98,113,26),"Leave party",leave)
	_leave.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_heading = S.label(hud,Rect2(hud.size.x-188,68,180,25),"",13,S.GOLD,true,true)
	_heading.add_theme_stylebox_override("normal",S.frame("glass"))
	_heading.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hud.move_child(_leave,hud.panels.get_index())
	hud.move_child(_heading,hud.panels.get_index())
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status()
	_broadcast()

func stop() -> void:
	if _socket.is_bound():
		_heartbeat(false)
		_broadcast("bye")
		_socket.close()
	for id in peers.keys(): _remove(id)
	members.clear()
	following = -1
	_pending = -1
	selected = -1
	world = null

func _exit_tree() -> void:
	stop()

func _deliver_letter(id: int, message: String, kind: String) -> Variant:
	if id not in peers: return null
	if (kind!="Whisper" and peers[id].busy) or peers[id].age > .5: return "This traveler is busy. Try again shortly."
	if message.length() > 300: return "Shorten the message to 300 characters."
	_broadcast(kind,id,message)
	return ""

func chat(channel: String, message: String) -> void:
	if channel in ["Local","Global","Market"]: _broadcast(channel,-1,message)

func _broadcast(command := "", recipient := -1, message := "") -> void:
	if not _socket.is_bound() or not is_instance_valid(world): return
	var packet := JSON.stringify({
		"channel":_channel,"session":_session,"command":command,"area":profile.area,"message":message,
		"x":world.hero.position.x,"y":world.hero.position.y,"busy":world.blocked,
		"leader":following,"pending":_pending,"target":_leader_session,
		"members":members,"accept":profile.preferences.Party,"trade":profile.preferences.Trade,
		"level":profile.level,"profession":profile.current_class(),"running":world.hero.running
	}).to_utf8_buffer()
	for id in 3:
		if id == profile.slot or (recipient != -1 and id != recipient): continue
		_socket.set_dest_address(LOCAL,_port+id)
		_socket.put_packet(packet)

func _process(delta: float) -> void:
	if not _socket.is_bound() or not is_instance_valid(world): return
	_presence-=delta
	if _presence<=0:
		_heartbeat(true)
		_check_sale()
		_presence=1.
	for i in mini(64,_socket.get_available_packet_count()):
		var raw := _socket.get_packet()
		var id := _socket.get_packet_port()-_port
		if id == profile.slot or id not in range(3) or raw.size()>2500: continue
		var packet = JSON.parse_string(raw.get_string_from_utf8())
		if packet is Dictionary and packet.get("channel") == _channel:
			_receive(id,packet)
	_elapsed += delta
	if _elapsed >= PERIOD:
		_tick(_elapsed)
		_elapsed = 0.
		_broadcast()
	for peer in peers.values():
		if not is_instance_valid(peer.actor): continue
		var actor: Actor = peer.actor
		var diff: Vector2 = peer.at-actor.position
		if diff.length() > 150.:
			# Arrival at a portal or a respawn should never animate through walls.
			actor.position = peer.at
			diff = Vector2.ZERO
		actor.running=peer.get("running",true)
		actor.walk = diff.length() > 1.
		if actor.walk: actor.step_direction(diff)
		actor.position = actor.position.move_toward(peer.at,(world.SPEED if actor.running else world.WALK_SPEED)*delta*1.3)
		actor.visible = not world._in_battle and peer.area == profile.area
		peer.label.visible = world._names or selected == peer.data.slot

func _receive(id: int, packet: Dictionary) -> void:
	if not packet.has_all(["session","command","area","x","y","busy","leader","pending","target","members","accept"]): return
	if not (packet.session is String and packet.members is Array and packet.area is String and packet.command is String): return
	if typeof(packet.x) != TYPE_FLOAT or typeof(packet.y) != TYPE_FLOAT: return
	if typeof(packet.leader) != TYPE_FLOAT or typeof(packet.pending) != TYPE_FLOAT: return
	if not (packet.busy is bool and packet.accept is bool and packet.target is String): return
	if packet.members.size() > 2 or packet.members.any(func(seat): return typeof(seat) != TYPE_FLOAT or seat not in [0.,1.,2.]): return
	var at := Vector2(packet.x,packet.y)
	if not at.is_finite(): return
	if packet.command == "bye":
		if id in peers and packet.session == peers[id].session: _remove(id)
		return
	if id in peers and packet.session != peers[id].session: _remove(id)
	if id not in peers:
		var other := Data.new(profile.testing_skills())
		other.local_profile = profile.local_profile
		if not other.load_profile(id): return
		peers[id] = {"data":other,"actor":null,"session":packet.session}
	var peer: Dictionary = peers[id]
	peer.at = at
	peer.area = packet.area
	peer.age = 0.
	peer.busy = packet.busy
	peer.accept = packet.accept
	peer.running=packet.get("running",true)!=false
	if packet.get("trade") is bool: peer.data.preferences.Trade=packet.trade
	var title=packet.get("profession")
	var level=packet.get("level")
	if title is String and (level is float or level is int) and is_instance_valid(peer.actor):
		if peer.get("rank")!=title or peer.get("level")!=level:
			peer.rank=title
			peer.level=level
			world.Badges.update(peer.label,title,clampi(int(level),1,200))
	peer.leader = int(packet.leader)
	peer.pending = int(packet.pending)
	peer.members = packet.members
	if profile.area == peer.area and not is_instance_valid(peer.actor):
		_spawn(peer)
	if following == id or _pending == id:
		if _leader_session != peer.session or peer.leader != -1:
			leave()
		elif float(profile.slot) in packet.members:
			following = id
			_pending = -1
			world.lock_follow(true)
			_status()
		elif following == id:
			leave()
	if following < 0:
		if id in members and (packet.target != _session or (peer.leader != profile.slot and peer.pending != profile.slot)):
			members.erase(id)
			_status()
		if peer.pending == profile.slot and packet.target == _session and id not in members:
			if profile.preferences.Party and _pending < 0 and peer.leader == -1 and _near(id):
				members.append(id)
				members.sort()
				_status()
				_broadcast()
	if packet.command=="sale" and not game.arena and not game.modal and _near(id) and profile.preferences.Trade and packet.get("message") is String:
		var item:=_offered(id,packet.message)
		if item!="":
			game.dialog("Trade","%s offers %s for 25 coins. The offer is valid for 30 seconds."%[peer.data.hero_name,profile.item_name(item)],"Buy · 25 coins",_purchase.bind(id,packet.message))
		return
	var invite: bool = packet.command in ["Trade","PvP"]
	if packet.command in ["Global","Market","Whisper","Local"]:
		var chat = packet.get("message","")
		if chat is String and chat.length()<=300 and not chat.strip_edges().is_empty():
			if packet.command!="Local" or peer.area==profile.area:
				game.log_line(peer.data.hero_name+" · "+chat,packet.command)
		return
	if invite or packet.command=="Mail":
		var sender: String = peer.data.hero_name
		var message = packet.get("message","")
		if invite: message = "%s sent a %s request." % [sender,packet.command]
		if not message is String or message.strip_edges().is_empty() or message.length() > 300: return
		if world.blocked or game.hud.reading_letter() or (invite and not _near(id)):
			_broadcast("declined",id)
			return
		if profile.receive_letter(sender,message,packet.command):
			game.hud.refresh_inbox()
			game.log_line(message if invite else "Pigeon mail from " + sender)
			_broadcast("received",id)
		else: _broadcast("declined",id)
	elif packet.command in ["received","declined"]:
		game.log_line("%s %s your message." % [peer.data.hero_name,packet.command])

func _spawn(peer: Dictionary) -> void:
	var actor := Actor.new()
	peer.actor = actor
	world.depth.add_child(actor)
	var other: Data = peer.data
	var model := other.race.to_lower()
	actor.setup(model,Actor.field_height(model),other.dye,other)
	actor.position = peer.at
	peer.label = S.label(actor,Rect2(-95,-actor.overhead_height()-22,190,20),other.hero_name,13,S.CREAM,true,true)
	peer.label.add_theme_constant_override("outline_size",4)
	world.Badges.place(peer.label,other)

func _remove(id: int) -> void:
	if is_instance_valid(peers[id].actor): peers[id].actor.queue_free()
	peers.erase(id)
	if selected == id: selected = -1
	if id in members: members.erase(id)
	if following == id or _pending == id:
		_reset()
	_status()

func _near(id: int) -> bool:
	if id not in peers or world.blocked: return false
	var peer: Dictionary = peers[id]
	return peer.area == profile.area and not peer.busy and peer.age < .5 and world.hero.position.distance_to(peer.at) <= REACH and world.clear_segment(world.hero.position,peer.at)

func select_at(point: Vector2) -> bool:
	selected = -1
	var best := INF
	for id in peers:
		var actor: Actor = peers[id].actor
		if not is_instance_valid(actor) or not actor.visible: continue
		var offset := point-actor.position
		if absf(offset.x)>23 or offset.y>9 or offset.y < -actor.overhead_height()-20: continue
		var dist := (offset+Vector2(0,26)).length()
		if dist < best:
			best = dist
			selected = id
	if selected != -1:
		game.hud.conversation.recipient.text = peers[selected].data.hero_name
		if not _near(selected): selected = -1
	_status()
	return selected != -1

func request(kind: String) -> void:
	if not _near(selected): return
	if kind in ["Trade","PvP"]:
		_broadcast(kind,selected)
		return
	if kind != "Party" or not members.is_empty() or following >= 0 or _pending >= 0: return
	var peer: Dictionary = peers[selected]
	if peer.leader != -1 or peer.pending != -1 or not peer.accept: return
	_leader_session = peer.session
	_pending = selected
	_waiting = 0.
	world.lock_follow(true)
	_broadcast()

func _reset() -> void:
	members.clear()
	following = -1
	_pending = -1
	_leader_session = ""
	if is_instance_valid(world): world.lock_follow(false)

func leave() -> void:
	_reset()
	_status()
	_broadcast()

func _status() -> void:
	if not is_instance_valid(_leave): return
	_leave.visible = following >= 0 or not members.is_empty()
	_leave.text = "Leave party" if following >= 0 else "Disband"
	_heading.visible = _leave.visible
	_heading.text = ""
	if following in peers: _heading.text = "Leader  ·  " + peers[following].data.hero_name
	elif not members.is_empty(): _heading.text = "Leading  ·  %d travelers" % (members.size()+1)
	for id in peers:
		var peer: Dictionary = peers[id]
		if is_instance_valid(peer.actor):
			# Offset nearby labels so short names remain readable in a line.
			var raised: bool = id == following or (members.size() == 2 and id == members[0])
			peer.label.position.y = -peer.actor.overhead_height() - (42 if raised else 22)
			peer.label.text = ("›  " if id == selected else "") + peer.data.hero_name + ("  ‹" if id == selected else "")
			peer.label.add_theme_color_override("font_color",S.GOLD if id == selected else S.CREAM)

func _tick(delta: float) -> void:
	for id in peers.keys():
		peers[id].age += delta
		if peers[id].age > TIMEOUT: _remove(id)
	if selected != -1 and not world.blocked and not _near(selected):
		selected = -1
		_status()
	if _pending >= 0:
		_waiting += delta
		if _waiting > 1. or not _near(_pending): leave()
	if following < 0 or world.blocked: return
	var leader: Dictionary = peers[following]
	if leader.area != profile.area:
		var key := Areas.route_to(profile.area,leader.area)
		if key in world.area.points and Areas.can_travel(profile,key):
			var door: Vector2 = world.area.approach_point(key)
			if world.hero.position.distance_to(door) < 12.: game._travel(key)
			else: world.follow_to(door,0.)
		return
	# Keep the two followers in file behind the same leader.
	var place: int = leader.members.find(float(profile.slot))
	if place > 0:
		var ahead: int = int(leader.members[place-1])
		if ahead in peers and peers[ahead].area == profile.area and peers[ahead].leader == following:
			var gap: Vector2 = peers[ahead].at - leader.at
			var own: Vector2 = world.hero.position - leader.at
			# A new member can join from the opposite side. Wait for the
			# leader to move before forming a line through their position.
			if gap.dot(own) < 0 and own.length() <= REACH:
				world.path.clear()
				return
			world.follow_to(peers[ahead].at,40.)
			return
	world.follow_to(leader.at,40.)
