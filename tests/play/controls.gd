extends Node
## Works the game with fake fingers and a fake controller: every event goes in the way a device would send it.

var main: Main
var bad := 0
var _off := Vector2.ZERO        # buttons start here on a phone with a camera hole


func _ready() -> void:
	var args := OS.get_cmdline_user_args(); get_window().size = Vector2i(int(args[0]), int(args[1])) if args.size() > 1 else Vector2i(1280, 720); get_tree().create_timer(75.0).timeout.connect(func() -> void: print("CONTROLS FAIL ran out of time"); get_tree().quit(9))
	seed(3); Game.quiet = true; Game.opts.erase("t_pos"); Game.opts["t_size"] = 1.0; main = Main.new(); main.set_meta("bare", true); add_child(main)
	await main.assemble(func(_p: float) -> void: pass)
	Game.playing = true; Game.director.enabled = false; Game.paused_clock = true; Game.s.tut = 4
	var hud := Hud.new(); main.add_child(hud); main.move_child(hud, 0); main.remove_meta("bare"); await _secs(.5)
	var h := main.hero; h.global_position = Vector3(88, .3, 44); Game.touch = true; await _secs(.4)
	hud.fit(Rect2(Vector2(110, 0), Vector2(get_window().size) - Vector2(150, 0)) if args.size() > 2 else Rect2()); await _secs(.1)
	var tp: TouchPad = hud.touch; var sz := tp.size; _off = tp.global_position; print("CONTROLS screen ", sz, " from ", _off)
	# ---------------- fingers
	check("buttons show on a phone", tp.visible)
	for q: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1280, 800)]:
		var ids := TouchPad.BTNS.keys(); var clash := ""
		for i in ids.size():
			var a := TouchPad.place(ids[i], q); var r := TouchPad.radius(ids[i])
			if a.x < r or a.y < r or a.x > q.x - r or a.y > q.y - r: clash += " %s off the edge" % ids[i]
			for j in range(i + 1, ids.size()): if a.distance_to(TouchPad.place(ids[j], q)) < r + TouchPad.radius(ids[j]) - 2.0: clash += " %s/%s" % [ids[i], ids[j]]
		check("no buttons overlap at %s%s" % [q, clash], clash == "")
	var p0 := h.global_position; finger(0, Vector2(150, sz.y - 150), true); drag(0, Vector2(150, sz.y - 230), Vector2(0, -80)); await _secs(1.0)
	check("stick walks", h.global_position.distance_to(p0) > 3.0); finger(0, Vector2(150, sz.y - 230), false); await _secs(.4); check("stick lets go", h.velocity.length() < .5)
	var y0 := h.eye.yaw; finger(1, Vector2(sz.x * .6, 200), true); check("a tap is not a punch", not Input.is_action_pressed("light")); drag(1, Vector2(sz.x * .6 + 120, 200), Vector2(120, 0)); await _secs(.1); check("drag looks around", absf(h.eye.yaw - y0) > .05); finger(1, Vector2(sz.x * .6, 200), false)
	await push("suit"); await _secs(.6); check("SUIT changes clothes", h.suited)
	await push("jump"); await _secs(.12); await push("jump"); await _secs(.5); check("UP twice flies", h.mode == Hero.FLY)
	await push("sink", 1.2); await _secs(.6); check("DOWN lands", h.mode == Hero.WALK)
	h.act = ""; await push("light"); check("HIT punches", h.act != ""); await _secs(.8)
	await push("cast"); check("POWER fires", h._cd.get("wave", 0.0) > 0.0 or h.act == "clap"); await _secs(.8)
	await push("next"); check("NEXT changes the power", h.pick == "slam"); await _secs(.2)
	await push("mask"); await _secs(.1); check("MASK comes off", not h.masked); await push("mask"); await _secs(.2)
	await push("phone"); await _secs(.4); check("PHONE opens", hud.modal and hud.screens.back() is Phone); check("buttons hide under menus", not tp.visible)
	var ph: Phone = hud.screens.back(); var icon: AppIcon = ph.find_children("*", "AppIcon", true, false).filter(func(b: AppIcon) -> bool: return b.id == "powers")[0]
	await tap(icon.get_global_rect().get_center()); await _secs(.3); check("tapping an app opens it", ph.app == "powers"); Game.s.money = 500
	ph.show_app("powers"); await _secs(.2); var buy: Button = ph.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("$") and not b.disabled)[0]; var m0: int = Game.s.money
	await tap(buy.get_global_rect().get_center()); await _secs(.3); check("tapping a price buys it", Game.s.money < m0)
	while hud.modal: hud.screens.back().close(); await _secs(.2)
	# ---------------- a controller
	h.global_position = Vector3(88, .3, 44); pad_axis(JOY_AXIS_LEFT_Y, -1.0); await _secs(.2); check("controller hides the touch buttons", Game.pad and not tp.visible); p0 = h.global_position; await _secs(.8); check("left stick walks", h.global_position.distance_to(p0) > 2.5); pad_axis(JOY_AXIS_LEFT_Y, 0.0); await _secs(.4)
	y0 = h.eye.yaw; pad_axis(JOY_AXIS_RIGHT_X, 1.0); await _secs(.4); pad_axis(JOY_AXIS_RIGHT_X, 0.0); check("right stick looks", absf(h.eye.yaw - y0) > .2)
	check("prompts name the pad", Game.key("jump") == "A")
	await btn(JOY_BUTTON_A); await _secs(.12); await btn(JOY_BUTTON_A); await _secs(.5); check("A twice flies", h.mode == Hero.FLY)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); await _secs(.05); check("right trigger goes fast", Input.is_action_pressed("fast")); pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0); pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await _secs(1.4); pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0); await _secs(.4); check("left trigger lands", h.mode == Hero.WALK)
	h.act = ""; await btn(JOY_BUTTON_X); check("X punches", h.act != ""); await _secs(.8); h.act = ""; await btn(JOY_BUTTON_Y); check("Y hits hard", h.act == "heavy"); await _secs(.9)
	await btn(JOY_BUTTON_DPAD_RIGHT); check("D-pad changes the power", h.pick != "slam"); await btn(JOY_BUTTON_DPAD_UP); await _secs(.6); check("D-pad up changes clothes", not h.suited)
	await btn(JOY_BUTTON_BACK); await _secs(.5); check("Back opens the phone", hud.screens.back() is Phone if hud.modal else false); ph = hud.screens.back(); var f0 := get_viewport().gui_get_focus_owner(); check("something is selected", f0 != null)
	await btn(JOY_BUTTON_DPAD_DOWN); await _secs(.1); var f1 := get_viewport().gui_get_focus_owner(); check("D-pad moves the selection", f1 != null and f1 != f0); await btn(JOY_BUTTON_DPAD_RIGHT); await _secs(.1)
	check("D-pad moves sideways", get_viewport().gui_get_focus_owner() != f1); (ph.find_children("*", "AppIcon", true, false).filter(func(b: AppIcon) -> bool: return b.id == "work")[0] as AppIcon).grab_focus(); await btn(JOY_BUTTON_A); await _secs(.4); check("A opens an app", ph.app == "work"); check("the page has a selection", get_viewport().gui_get_focus_owner() != null)
	await btn(JOY_BUTTON_B); await _secs(.4); check("B goes back", hud.screens.size() == 1 and hud.screens[0] == ph and ph.app == ""); await btn(JOY_BUTTON_B); await _secs(.5); check("B closes the phone", not hud.modal); check("B did not also grab", h.held == null)
	for kind in ["pause", "map", "shop", "quiz", "headline", "ask"]:
		var s: Screen = {"pause": Options.Pause, "map": BigMap, "shop": SuitShop, "quiz": Games.Quiz, "headline": Games.Headline, "ask": Screen.Ask}[kind].new()
		if s is Games.Quiz: s.questions = Lessons.set_of(2)
		if s is Screen.Ask: s.options = ["Yes", "No"]
		hud.open(s); await _secs(.4); var a := get_viewport().gui_get_focus_owner(); var seen := {a: 1}
		for b in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]: await btn(b); await _secs(.05); seen[get_viewport().gui_get_focus_owner()] = 1
		check("%s works from a controller (%d reached)" % [kind, seen.size()], a != null and s.is_ancestor_of(a) and seen.size() >= 2); s.close(); await _secs(.25)
	get_tree().paused = false; finger(0, Vector2(600, 300), true); finger(0, Vector2(600, 300), false); await _secs(.3); check("touching the screen brings the buttons back", not Game.pad and tp.visible)
	print("CONTROLS done, %d failed" % bad); get_tree().quit(bad)


func check(what: String, ok: bool) -> void: print("CONTROLS %s %s" % ["ok  " if ok else "FAIL", what]); if not ok: bad += 1
func _secs(s: float) -> void: await get_tree().create_timer(s).timeout
func finger(i: int, p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_final_transform() * (p + _off); e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func drag(i: int, p: Vector2, r: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = get_viewport().get_final_transform() * (p + _off); e.relative = get_viewport().get_final_transform().basis_xform(r); Input.parse_input_event(e); Input.flush_buffered_events()
func tap(p: Vector2) -> void: p -= _off; finger(0, p, true); await _secs(.06); finger(0, p, false); await _secs(.06)
func push(id: String, secs := .07) -> void: var p := TouchPad.place(id, (Game.hud.touch as TouchPad).size); await get_tree().process_frame; finger(3, p, true); await _secs(secs); finger(3, p, false); await _secs(.02)
func btn(b: int) -> void: await get_tree().process_frame; var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = true; Input.parse_input_event(e); await _secs(.07); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await _secs(.03)
func pad_axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
