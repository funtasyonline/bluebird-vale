extends RefCounted
## A complete first encounter. Only the decision clock is synthetic. Movement,
## impacts and button hit testing still go through the real scene and viewport.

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
	var stones := p.stones
	var mana := p.mp
	var herbs := p.herbs
	var boundary := Combat.new(p, "fox")
	boundary.enemy_hp = boundary.seal_limit() + 1
	t.check(not boundary.allowed("seal"), "Seal unavailable one HP over halfway")
	boundary.enemy_hp -= 1
	t.check(boundary.allowed("seal"), "Exactly half HP is sealable")
	a.use_clock(func(): return seconds)
	a.pace = 0.1 if t.shots.is_empty() else 0.5
	t.check(c.species == "fox" and a.actors.pet.model == "hare", "Formation uses the current enemy and actual hatch")
	t.check(a.time_left() == 25.0 and a.commands.size() == 8, "A full decision window and eight commands")
	for button in a.commands:
		t.check(button.focus_mode == Control.FOCUS_ALL and not button.accessibility_name.is_empty() and not button.tooltip_text.is_empty(), "Accessible battle command " + button.accessibility_name)
	t.check(not a.stage.seal_button.visible, "Healthy enemy offers no quick seal")
	await t.shot("18-battle")

	await t.click_control(a.commands[4])
	t.check(a.panel_key == "bag" and a.command_menu.choices[1].disabled, "Item list disables an early stone")
	await t.shot("19-items-before-damage")
	seconds += 3.0
	await t.click_control(a.commands[3])
	t.check(a.panel_key == "skills" and a.command_menu.choices.is_empty(), "Class Skills replaces Item with a Diviner empty state")
	await t.click_control(a.commands[7])
	t.check(a.panel_key == "log" and a.command_menu.log_view.text.contains("Cinder Fox"), "Log contains this encounter")
	await t.tap(KEY_ESCAPE)
	t.check(a.panel_key.is_empty() and not a.command_menu.visible, "Esc closes a list")
	await t.tap(KEY_F5)
	t.check(a.pending == "attack" and a.target_button.has_focus(), "Strike selects an accessible target")
	await t.tap(KEY_F9)
	t.check(a.pending.is_empty() and not a.target_button.visible, "Refused seal cannot leave a previous strike armed")
	await t.tap(KEY_F5)
	await t.tap(KEY_ESCAPE)
	t.check(a.pending.is_empty() and c.round_no == 1, "Esc cancels targeting without spending a turn")
	await t.tap(KEY_F12)
	t.check(a.chat.has_focus(), "F12 focuses local chat")
	a.chat.text = "Ready"
	seconds += 2.0
	await t.tap(KEY_F7)
	t.check(c.round_no == 1 and not a.busy and a.chat.text == "Ready", "Battle hotkeys ignore text editing")
	a.chat.clear()
	a.chat.release_focus()
	await t.click_control(a.commands[5])
	t.check(a.panel_key == "pets", "Pet List opens from the right strip")
	t.press(a.command_menu, "Guard")
	t.check(a.order == "Guard" and a.time_left() == 20.0 and c.round_no == 1, "Orders, lists, Esc and chat never reset or pause time")
	await t.shot("20-pet-order")
	await t.tap(KEY_F7)
	await t.until_acted()
	t.check(c.round_no == 2 and c.enemy_hp == c.enemy_max and p.hp < p.max_hp(), "Guard and companion hold preserve the catch")
	await t.click_control(a.commands[4])
	var stale_herb: Button = a.command_menu.choices[0]
	seconds += 26.0
	# No input. The ordinary scene tick must expire this window on its own.
	await t.process_frame
	await t.process_frame
	t.check(a.busy and a.current_action == "timeout" and c.round_no == 3, "An open item list cannot block automatic expiry")
	await t.until_acted()
	stale_herb.pressed.emit()
	t.check(not a.busy and a.order == "Guard" and p.herbs == herbs, "A stale menu callback cannot spend a resource next turn")
	await t.click_control(a.commands[4])
	t.press(a.command_menu, "Field herb")
	await t.until_acted()
	t.check(p.herbs == herbs - 1 and c.round_no == 4, "Field herb through Item consumes one charge")

	await t.click_control(a.commands[0])
	var turn := c.round_no
	var initial_hp := c.enemy_hp
	seconds += 24.75
	await t.click_control(a.target_button)
	t.check(a.busy and c.enemy_hp < initial_hp and a.stage.bars.enemy.value == initial_hp, "Melee waits for impact to show damage")
	seconds += 0.25
	a.tick_clock()
	a.dispatch("guard")
	t.check(not a.submit("attack", turn) and a.current_action == "attack", "Before-deadline strike beats expiry and repeated commands")
	await _shot_in_motion(t, "21-melee", 6)
	await t.until_acted()
	t.check(c.round_no == turn + 1 and a.time_left() == 25.0 and not a.submit("guard", turn), "Fresh window ignores previous round callbacks")
	await t.tap(KEY_F6)
	seconds += 9.0
	await t.process_frame
	t.check(a.panel_key == "magic" and a.time_left() == 16.0, "F6 opens Magical Skills and the clock keeps draining")
	await t.shot("22-magical-skills")
	t.check(a.command_menu.choices[0].text == "Fire Bolt" and a.command_menu.choices[0].has_focus(), "Fire Bolt receives keyboard focus")
	await t.tap(KEY_ENTER)
	t.check(a.pending == "skill" and p.mp == mana, "Choosing a spell spends no mana until confirmed")
	var start: Vector2 = a.actors.hero.position
	await t.click_control(a.target_button)
	t.check(a.busy and a.mana_bar.value == mana and p.mp == mana - 3, "Spell commits once and displays its cost on impact")
	await _shot_in_motion(t, "23-fire-bolt", 6)
	t.check(a.actors.hero.position == start, "Fire Bolt is cast from the formation ring")
	await t.until_acted()
	t.check(c.allowed("seal") and a.mana_bar.value == mana - 3, "Impact updates vitals and brings the fox within seal range")

	t.check(a.stage.seal_button.visible, "Offer a quick seal in capture range")
	await t.click_control(a.stage.seal_button)
	t.check(a.pending == "seal" and p.stones == stones, "Quick seal waits for explicit target confirmation")
	await t.tap(KEY_ESCAPE)
	t.check(a.pending.is_empty() and a.stage.seal_button.visible, "Cancel restores the available seal")
	await t.tap(KEY_F10)
	t.check(a.order == "Assist", "F10 toggles companion order")
	await t.click_control(a.commands[4])
	t.check(not a.command_menu.choices[1].disabled, "Item list enables a stone on a weakened fox")
	await t.shot("24-items-after-damage")
	t.press(a.command_menu, "Seal stone")
	seconds += 23.0
	a.tick_clock()
	t.check(a.pending == "seal" and a.time_left() == 2.0 and a.time_label.text.contains("2"), "Target remains pending during low-time warning")
	await t.shot("25-seal-target")
	var before_timeout := [p.mp, p.herbs, p.stones, c.enemy_hp]
	turn = c.round_no
	var hp := p.hp
	seconds += 2.0
	await t.click_control(a.target_button)
	a.tick_clock()
	a.commit_target()
	t.check(a.busy and a.current_action == "timeout" and a.pending.is_empty(), "At the deadline expiry beats target confirmation")
	t.check(before_timeout == [p.mp, p.herbs, p.stones, c.enemy_hp] and a.order == "Assist", "Timeout spends no supplies or mana and holds the assisting companion")
	t.check(p.hp < hp and c.round_no == turn + 1 and c.events.filter(func(e): return e.actor == "enemy").size() == 1, "Exactly one enemy hit at expiry")
	seconds += 60.0
	a.tick_clock()
	await t.until_acted()
	t.check(a.time_left() == 25.0 and c.round_no == turn + 1, "Time during movement cannot expire a new window")

	await t.tap(KEY_F9)
	await t.click_control(a.target_button)
	await _shot_in_motion(t, "26-seal-swirl", 19)
	await t.until_acted()
	t.check(c.outcome == "Sealed" and "fox" in p.roster and p.stones == stones - 1 and p.xp == xp + 12, "Capture records the fox, one stone and 12 XP")
	seconds += 100.0
	a.tick_clock()
	a.dispatch("guard")
	t.check(not a.submit("timeout", c.round_no) and a.time_left() == 0 and c.outcome == "Sealed" and p.xp == xp + 12, "Result stops input, callbacks and the clock")
	await t.shot("27-captured")
	t.press(a, "Return to field")
	await t.process_frame
	t.check(not is_instance_valid(t.game.arena) and t.game.hud.visible and t.game.world.ally.visible, "Return restores the field HUD and follower")
