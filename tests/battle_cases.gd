extends RefCounted
## A complete first encounter with real viewport clicks and a simulated clock.
const Arena = preload("res://scripts/arena.gd")
const Combat = preload("res://scripts/combat.gd")
var seconds := 0.0

func _shot_in_motion(t, name_of_shot: String, frames: int) -> void:
	if not t.shots.is_empty():
		for i in frames:
			await t.process_frame
		await t.shot(name_of_shot)

func run(t) -> void:
	var a: Arena = t.game.arena
	var c := a.fight
	var p := c.profile
	var xp := p.xp
	p.stones=5 # Supply capsules for this targeting test.
	var stones := p.stones
	var mana := p.mp
	var herbs := p.herbs
	c.rng.seed=8 # First enemy attack lands despite both defenders guarding.
	a.use_clock(func(): return seconds)
	a.pace=.1 if t.shots.is_empty() else .5
	t.check(c.species=="fire_beetle" and a.actors.pet.model=="wood_rat","Formation uses the current enemy and actual hatch")
	t.check(a.time_left()==25. and a.commands.size()==7,"A full decision window and seven commands")
	for button in a.commands:
		t.check(button.focus_mode==Control.FOCUS_ALL and not button.accessibility_name.is_empty() and not button.tooltip_text.is_empty(),"Accessible command "+button.accessibility_name)
	t.check(a.target_button.visible and a.pending.is_empty(),"Direct attack is available on entry")
	await t.shot("18-battle")
	await t.click_control(a.commands[4])
	t.check(a.panel_key=="bag" and a.command_menu.choices.size()==2 and a.command_menu.choices.any(func(b):return b.text=="Apple"),"Diviner can see capsules and food")
	await t.shot("19-items-before-damage")
	seconds+=3.
	await t.click_control(a.commands[3])
	t.check(a.panel_key=="skills" and a.command_menu.choices.is_empty(),"Diviner must use Spell")
	await t.tap(KEY_ESCAPE)
	t.check(a.panel_key.is_empty() and not a.command_menu.visible,"Esc closes a list")
	await t.tap(KEY_F5)
	t.check(a.pending=="attack" and not a.target_button.has_focus(),"Attack waits for a target")
	await t.tap(KEY_F9)
	t.check(a.pending=="seal" and a.target_button.visible,"A lone healthy foe may be targeted for capture")
	await t.tap(KEY_F5)
	await t.tap(KEY_ESCAPE)
	t.check(a.pending.is_empty() and c.round_no==1,"Esc cancels targeting")
	await t.tap(KEY_F12)
	t.check(a.chat.has_focus(),"F12 focuses shared chat")
	a.chat.text="Ready"
	seconds+=2.
	c.rng.seed=8
	await t.tap(KEY_F7)
	t.check(c.round_no==1 and not a.busy and a.chat.text=="Ready","Hotkeys ignore text editing")
	a.chat.clear()
	a.chat.release_focus()
	await t.click_control(a.commands[5])
	t.check(a.panel_key=="pets" and a.command_menu.choices[0].disabled,"Cannot call active companion")
	await t.tap(KEY_F7)
	t.check(a.companion==p.pet and a.time_left()==20. and c.round_no==1,"Pet gets a separate order on the same clock")
	await t.shot("20-pet-order")
	await t.tap(KEY_F7)
	await t.until_acted()
	t.check(c.round_no==2 and c.enemy_hp==c.enemy_max and p.hp<p.max_hp(),"Both defenders hold back")
	await t.click_control(a.commands[4])
	var stale_capsule: Button=a.command_menu.choices[0]
	seconds+=26.
	await t.process_frame
	await t.process_frame
	t.check(a.busy and a.current_action=="timeout" and c.round_no==3,"Expiry while item list open")
	await t.until_acted()
	stale_capsule.pressed.emit()
	t.check(not a.busy and a.hero_order=="" and p.herbs==herbs,"Stale callback cannot spend supplies")
	await t.click_control(a.commands[4])
	t.check(a.command_menu.choices.any(func(b): return b.text=="Capsule 1") and a.command_menu.choices.any(func(b):return b.text=="Apple"),"Show capsules and food")
	await t.tap(KEY_ESCAPE)
	await t.tap(KEY_F7)
	await t.tap(KEY_F7)
	await t.until_acted()
	t.check(p.herbs==herbs and c.round_no==4,"Battle cannot spend food")
	var turn := c.round_no
	var initial_hp := c.enemy_hp
	seconds+=24.75
	await t.click_control(a.target_button)
	t.check(a.hero_order=="attack" and not a.busy and c.enemy_hp==initial_hp,"Direct attack waits for companion")
	# The Wood Rat rolls its own hit and damage against the Fire Beetle.
	await t.click_control(a.target_button)
	t.check(a.busy and c.enemy_hp<initial_hp and a.stage.bars.foe0.value==initial_hp,"Melee waits for impact to show damage")
	seconds+=.25
	a.tick_clock()
	a.dispatch("guard")
	t.check(a.current_action=="attack","Before-deadline strike beats expiry")
	await _shot_in_motion(t,"21-melee",6)
	await t.until_acted()
	t.check(c.round_no==turn+1 and a.time_left()==25.,"Fresh round after playback")
	await t.tap(KEY_F6)
	seconds+=9.
	await t.process_frame
	t.check(a.panel_key=="magic" and a.time_left()==16.,"F6 opens Spell for a Diviner")
	await t.shot("22-magical-skills")
	t.check(a.command_menu.choices[0].text=="Timber Strike" and a.command_menu.choices[0].has_focus(),"Timber Strike receives keyboard focus")
	await t.tap(KEY_ENTER)
	t.check(a.pending=="cast:timber_strike" and p.mp==mana,"Choosing a spell spends no mana yet")
	var start: Vector2=a.actors.hero.position
	c.rng.seed=14 # Timber Strike misses, leaving the pet to weaken the foe.
	await t.click_control(a.target_button)
	await t.click_control(a.target_button)
	t.check(a.busy and a.mana_bar.value==mana and p.mp==mana-8,"Spell commits once and displays its cost on impact")
	await _shot_in_motion(t,"23-timber-strike",6)
	t.check(a.actors.hero.position==start,"Timber Strike is cast from the formation ring")
	await t.until_acted()
	t.check(c.events[0].effect=="miss" and c.enemy_hp==26 and a.mana_bar.value==mana-8,"Timber Strike still costs mana on a miss and the Wood Rat leaves the Fire Beetle at 26 HP")
	t.check(c.allowed("seal"),"A Diviner can use a capsule on a weakened foe")
	await t.tap(KEY_F9)
	t.check(a.pending=="seal" and p.stones==stones and c.captured_ids.is_empty(),"F9 selects a capsule without spending it")
	await t.click_control(a.commands[4])
	t.check(a.command_menu.choices.any(func(b):return b.text=="Capsule 1"),"Diviner sees a capsule")
	await t.tap(KEY_ESCAPE)
	await t.tap(KEY_F6)
	t.press(a.command_menu,"Timber Strike")
	c.rng.seed=13 # The second cast lands.
	await t.click_control(a.target_button)
	await t.click_control(a.target_button)
	await t.until_acted()
	t.check(c.outcome=="Victory" and c.player_xp==221 and p.level==2 and p.xp==xp+141 and c.free_awarded==3
		and c.pet_xp.get(p.pet)==221 and p.stones==stones and p.roster==[p.pet] and p.pet_species(p.pet)=="wood_rat",
		"Diviner wins, levels once and trains the Wood Rat without a capture")
	await t.until_revealed()
	await t.shot("24-diviner-victory")
	t.press(t.game.receipt,"Continue")

func capture(t) -> void:
	var a: Arena = t.game.arena
	var c := a.fight
	var p := c.profile
	var xp := p.xp
	var stones := p.stones
	t.check(p.can_capture() and p.knows("ensnare"),"A promoted Beastmaster knows Ensnare")
	var boundary := Combat.new(p,"fire_beetle")
	var full_chance := boundary.capture_chance(0)
	t.check(boundary.allowed("seal") and full_chance > 0,"A single healthy opponent is eligible")
	# Odd maximum HP needs the first whole HP at or above half.
	boundary.enemy_hp = ceili(boundary.enemy_max/2.0)
	t.check(is_equal_approx(boundary.capture_chance(0),full_chance),"HP term caps at half")
	boundary.enemy_hp -= 1
	t.check(boundary.capture_chance(0)>full_chance,"One HP under half improves capture chance")
	boundary.enemy_hp = 1
	t.check(boundary.allowed("seal") and boundary.capture_chance(0)>full_chance,"Weakening improves the roll")
	a.use_clock(func(): return seconds)
	a.pace=.1 if t.shots.is_empty() else .5
	await t.click_control(a.commands[4])
	t.check(a.panel_key=="bag" and not a.command_menu.choices[0].disabled,"Beastmaster can try to seal a healthy Fire Beetle")
	await t.tap(KEY_ESCAPE)
	# Keep the level-one Wood Rat alive for the timeout and seal checks.
	for i in 2:
		c.rng.seed=8
		await t.tap(KEY_F6)
		t.press(a.command_menu,"Feint")
		await t.click_control(a.target_button)
		await t.tap(KEY_F7)
		await t.until_acted()
		t.check(c.allowed("seal"),"Feint keeps the Fire Beetle eligible")
	t.check(c.enemy_hp==c.enemy_max-52,"Two 26-damage Feints reduce HP")
	await t.tap(KEY_F9)
	t.check(a.pending=="seal" and p.stones==stones,"Seal waits for confirmation")
	await t.tap(KEY_ESCAPE)
	t.check(a.pending.is_empty(),"Cancel without consuming a stone")
	await t.tap(KEY_F10)
	t.check(a.panel_key=="pets","F10 opens roster")
	await t.click_control(a.commands[4])
	t.check(not a.command_menu.choices[0].disabled,"Stone enabled on weakened Fire Beetle")
	await t.shot("24-items-after-damage")
	t.press(a.command_menu,"Capsule 1")
	seconds+=23.
	a.tick_clock()
	t.check(a.pending=="seal" and a.time_left()==2. and a.time_label.text.contains("2"),"Target pending during time warning")
	await t.shot("25-seal-target")
	var before_timeout := [p.mp,p.herbs,p.stones,c.enemy_hp]
	var turn := c.round_no
	await t.click_control(a.target_button)
	t.check(a.companion!="" and p.stones==stones,"Capture waits for a pet action too")
	seconds+=2.
	c.rng.seed=8
	await t.tap(KEY_F7)
	a.tick_clock()
	a.commit_target(0)
	t.check(a.busy and a.current_action=="timeout" and a.pending=="","Expiry wins over late pet action")
	t.check(before_timeout==[p.mp,p.herbs,p.stones,c.enemy_hp],"Timeout spends no supplies or mana")
	t.check(c.round_no==turn+1 and c.events.filter(func(e): return e.actor=="foe0").size()==1,"Exactly one enemy action at expiry")
	seconds+=60.
	a.tick_clock()
	await t.until_acted()
	t.check(a.time_left()==25. and c.round_no==turn+1,"No timeout during playback")
	await t.tap(KEY_F9)
	await t.click_control(a.target_button)
	c.rng.seed=13 # First capture roll 0.062.
	await t.tap(KEY_F7)
	await _shot_in_motion(t,"26-seal-swirl",19)
	await t.until_acted()
	t.check(c.outcome=="Sealed" and "fire_beetle" in p.owned_species() and p.stones==stones-1
		and c.player_xp==5 and p.xp==xp+5 and c.coins_awarded==0 and c.pet_xp.get(p.pet)==5,
		"Capture pays the battle bonus and trains the active pet without paying a kill reward")
	seconds+=100.
	a.tick_clock()
	a.dispatch("guard")
	t.check(a.time_left()==0 and c.outcome=="Sealed" and p.xp==xp+5,"Results lock input and rewards")
	await t.until_revealed()
	await t.shot("27-captured")
	t.press(t.game.receipt,"Continue")
	t.check(not is_instance_valid(t.game.arena) and t.game.hud.visible and t.game.world.hero.visible and not t.game.world.hero.magic_orb,"Return restores field HUD and traveler")
