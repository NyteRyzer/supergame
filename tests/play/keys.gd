extends Node
## Plays with a pretend keyboard and mouse: every press goes in as the event a real one would send.

var main: Main
var h: Hero
var bad := 0


func _ready() -> void:
	get_tree().create_timer(110.0).timeout.connect(func() -> void: print("KEYS FAIL ran out of time"); get_tree().quit(1))
	# Nothing here is photographed, so frames are not drawn. Needs --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	seed(3); Game.quiet = true; Game.opts.erase("binds"); Game.opts["run_toggle"] = false; Game.bind_keys(); main = Main.new(); main.set_meta("bare", true); add_child(main)
	await main.assemble(func(_p: float) -> void: pass)
	Game.playing = true; Game.director.enabled = false; Game.paused_clock = true; Game.s.tut = 4
	var hud := Hud.new(); main.add_child(hud); main.move_child(hud, 0); main.remove_meta("bare"); await _secs(.5)
	h = main.hero; Game.traffic.process_mode = Node.PROCESS_MODE_DISABLED; await _home()
	# ---------------- on foot
	var p0 := h.global_position; key(KEY_W, true); await _secs(1.0); var walked := h.global_position.distance_to(p0); check("W walks (%.1f m)" % walked, walked > 4.0 and walked < 9.0)
	key(KEY_SHIFT, true); await _secs(.8); check("Shift is an ordinary run in plain clothes (%.0f m/s)" % h.velocity.length(), h.velocity.length() > 9.0 and h.velocity.length() < 12.0); check("and nobody is fined for it", int(Game.s.fines) == 0); key(KEY_SHIFT, false); key(KEY_W, false); await _secs(.6); check("letting go stops", h.velocity.length() < .5)
	h.suited = true; h.masked = true; await _home(); key(KEY_W, true); key(KEY_SHIFT, true); await _secs(1.2); check("and super speed in the suit (%.0f m/s)" % h.velocity.length(), h.velocity.length() > 15.0); key(KEY_SHIFT, false); key(KEY_W, false); await _secs(.6); h.suited = false; h.masked = false
	await _home(); var y0 := h.eye.yaw; await press(KEY_RIGHT, .05); await _secs(.3); var nudge := absf(wrapf(h.eye.yaw - y0, -PI, PI)); check("tapping an arrow nudges the view (%.1f degrees)" % rad_to_deg(nudge), nudge > .02 and nudge < .25)
	y0 = h.eye.yaw; await press(KEY_LEFT, .7); await _secs(.2); var swing := rad_to_deg(wrapf(h.eye.yaw - y0, -PI, PI)); check("holding one turns it the right way (%.0f degrees)" % swing, swing > 60.0)
	var t0 := h.eye.pitch; await press(KEY_UP, .3); await _secs(.2); check("Up looks up", h.eye.pitch > t0 + .1)
	await _home(); await press(KEY_RIGHT, .05); y0 = h.eye.yaw; key(KEY_D, true); key(KEY_W, true); await _secs(1.6); key(KEY_D, false); key(KEY_W, false); check("the view follows round when steering by keys (%.0f degrees)" % rad_to_deg(wrapf(h.eye.yaw - y0, -PI, PI)), wrapf(h.eye.yaw - y0, -PI, PI) < -.4)
	h.eye.mouse(Vector2(30, 0)); y0 = h.eye.yaw; key(KEY_D, true); await _secs(.8); key(KEY_D, false); check("but not while a mouse is in use", absf(wrapf(h.eye.yaw - y0, -PI, PI)) < .01)
	Game.opts["run_toggle"] = true; await _home(); key(KEY_W, true); await press(KEY_SHIFT); await _secs(.6); check("run can be one press", h.velocity.length() > 9.0); key(KEY_W, false); await _secs(.6); key(KEY_W, true); await _secs(.4); check("and ends when you stop", h.velocity.length() < 8.0); key(KEY_W, false); Game.opts["run_toggle"] = false; await _secs(.3)
	# ---------------- jumping and flying
	await _home(); await press(KEY_SPACE); await _secs(.2)
	for i in 90: await get_tree().physics_frame; if h.velocity.y < -2.0 and h.global_position.y < .75: break
	check("falling back from a hop", h.mode == Hero.AIR); await press(KEY_SPACE); await _secs(.12); check("a jump pressed just early is another jump, not a flight", h.mode == Hero.AIR and h.velocity.y > 0.0); await _secs(1.0)
	await press(KEY_T); await _secs(.6); check("T puts the suit on", h.suited); await _home()
	await press(KEY_SPACE); await _secs(.12); await press(KEY_SPACE); await _secs(.4); check("Space twice flies", h.mode == Hero.FLY); await press(KEY_C, 1.2); await _secs(.5); check("C sinks and lands", h.mode == Hero.WALK)
	await _sky(5.0); h.eye.pitch = -.16; key(KEY_W, true); await _secs(2.0); check("flying low with a slight downward look skims along (%.1f m up)" % h.global_position.y, h.mode == Hero.FLY and h.global_position.y < 6.0); key(KEY_W, false)
	await _sky(12.0); h.eye.pitch = -.8; key(KEY_W, true); await _secs(1.6); check("looking well down lands", h.mode == Hero.WALK); key(KEY_W, false)
	await _sky(80.0); key(KEY_W, true); key(KEY_SHIFT, true); await _secs(1.0); check("Shift flies fast, not supersonic (%.0f m/s)" % h.velocity.length(), h.boost_k < .01 and h.velocity.length() > 40.0)
	key(KEY_SHIFT, false); await _secs(.6); await press(KEY_SHIFT, .06); await _secs(.06); key(KEY_SHIFT, true); await _secs(.7); check("Shift twice breaks the sound barrier (%.0f m/s)" % h.velocity.length(), h.boost_k > .8); key(KEY_SHIFT, false); key(KEY_W, false); await _secs(.8)
	await _sky(80.0); key(KEY_W, true); await _secs(.1); key(KEY_Q, true); await _secs(.7); check("Q still does too", h.boost_k > .8); key(KEY_Q, false); key(KEY_W, false); await _secs(.8)
	await _sky(80.0); await press(KEY_Z); await _secs(1.0); check("Z keeps going with no key held (%.0f m/s)" % h.velocity.length(), h.cruise and h.velocity.length() > 15.0); var slow := h.velocity.length(); await press(KEY_SHIFT); await _secs(1.0); check("Shift speeds it up", h.velocity.length() > slow + 10.0); await press(KEY_S); await _secs(1.4); check("S stops it", not h.cruise and h.velocity.length() < 3.0)
	# ---------------- fighting
	await _home(); h._chain = 0; h._chain_t = 0.0; await press(KEY_J, .03); await _secs(.05); check("J punches", h.act == "jab"); await press(KEY_J, .03); await _secs(.3); check("a second press during the first is kept", h._chain == 2 or h.act == "cross"); await _secs(.8)
	await press(KEY_J, .03); await _secs(.04); await press(KEY_K, .03); await _secs(.3); check("K follows with a heavy hit", h.act == "heavy"); await _secs(1.0)
	var foe: Foe = Foe.spawn(main, "thug", h.global_position + h.eye.flat() * Vector3(0, 0, -1.6), 0.0); foe.hp = 9999.0; await _secs(.1); h._chain = 0; h._chain_t = 0.0; foe.set_physics_process(false); foe.set_process(false); key(KEY_J, true); await _secs(2.2); key(KEY_J, false); check("holding J keeps punching (%d hits)" % h._chain, h._chain >= 4); foe.queue_free(); await _secs(.8)
	h.charge = 100.0; h._cd.clear(); await press(KEY_L); await _secs(.05); check("L fires the chosen power", h._cd.get("wave", 0.0) > 0.0); await _secs(1.4); click(MOUSE_BUTTON_WHEEL_DOWN); await _secs(.1); check("the wheel changes it", h.pick == "slam")
	h._cd.clear(); key(KEY_Q, true); key(KEY_Q, false); await _secs(.05); check("Q dodges", h._dodge > 0.0); await _secs(.7); key(KEY_R, true); await _secs(.1); check("R guards", h.blocking); key(KEY_R, false)
	# ---------------- pages without a mouse
	await _home(); await press(KEY_TAB); await _secs(.4); check("Tab opens the phone", hud.modal and hud.screens.back() is Phone); var ph: Phone = hud.screens.back()
	await press(KEY_S); await _secs(.1); var f0 := focus(); check("S picks the first thing", f0 != null and ph.is_ancestor_of(f0)); await press(KEY_D); await _secs(.1); await press(KEY_S); await _secs(.1); check("and moves around", focus() != f0)
	(ph.find_children("*", "AppIcon", true, false).filter(func(b: AppIcon) -> bool: return b.id == "work")[0] as AppIcon).grab_focus(); await press(KEY_E); await _secs(.3); check("E opens it", ph.app == "work"); await press(KEY_ESCAPE); await _secs(.2); check("Esc goes back", ph.app == "" and hud.modal); await press(KEY_ESCAPE); await _secs(.4); check("Esc closes", not hud.modal)
	await press(KEY_TAB); await _secs(.3); await press(KEY_S); await _secs(.1); await press(KEY_TAB); await _secs(.4); check("Tab closes the phone too", not hud.modal)
	await press(KEY_ESCAPE); await _secs(.4); check("Esc pauses", hud.modal and hud.screens.back() is Options.Pause); await press(KEY_ESCAPE); await _secs(.4); check("and Esc carries on", not hud.modal)
	var a := Screen.Ask.new(); a.text = "Ready?"; a.options = ["Okay"]; hud.open(a); await _secs(.3); await press(KEY_E); await _secs(.4); check("E answers a one-button question", not hud.modal)
	# ---------------- changing a key
	await press(KEY_F1); await _secs(.4); check("F1 shows the keys", hud.modal and hud.screens.back() is Options.Keys); var ks: Options.Keys = hud.screens.back()
	(ks._btns["jump:0"] as Button).pressed.emit(); await press(KEY_B); await _secs(.1); check("a key can be changed", Game.bound("jump") == [KEY_B] and (ks._btns["jump:0"] as Button).text == "B"); check("the page did not close or react", hud.screens.back() == ks)
	(ks._btns["heavy:0"] as Button).pressed.emit(); await press(KEY_J); await _secs(.1); check("a taken key swaps", Game.bound("heavy")[0] == KEY_J and -MOUSE_BUTTON_RIGHT in Game.bound("light"))
	(ks._btns["map:0"] as Button).pressed.emit(); await press(KEY_ESCAPE); await _secs(.1); check("Esc leaves a key alone", Game.bound("map") == [KEY_M] and hud.screens.back() == ks)
	await press(KEY_ESCAPE); await _secs(.4); check("Esc closes the page", not hud.modal and not get_tree().paused); await _home(); await press(KEY_SPACE); await _secs(.1); check("the old key does nothing", h.mode == Hero.WALK); await press(KEY_B); await _secs(.1); check("the new one jumps", h.mode == Hero.AIR); check("prompts say so", Game.key("jump") == "B")
	Game.usual_keys(); await _secs(.8)
	# ---------------- the mouse, where there is a screen to put one on
	if DisplayServer.get_name() != "headless":
		Game.grab_mouse(); await _secs(.2); y0 = h.eye.yaw; var m := InputEventMouseMotion.new(); m.relative = Vector2(100, 0); m.screen_relative = Vector2(100, 0); Input.parse_input_event(m); await _secs(.1); check("the mouse turns the view", absf(wrapf(h.eye.yaw - y0, -PI, PI)) > .1)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await _secs(.3); check("losing the mouse pauses", hud.modal and hud.screens.back() is Options.Pause); if hud.modal: hud.screens.back().close(); await _secs(.4)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main._had_mouse = false; await _secs(.1); h.act = ""; click(MOUSE_BUTTON_LEFT); await _secs(.1); check("clicking back in is not a punch", h.act == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	print("KEYS done, %d failed" % bad); get_tree().quit(bad)


func _home() -> void: h.cruise = false; h.mode = Hero.WALK; h.act = ""; h.velocity = Vector3.ZERO; h.global_position = Vector3(110, .1, 44); h.yaw = 0.0; h.rotation.y = 0.0; h.eye.yaw = PI * .5; h.eye.pitch = -.14; h.eye.snap(); await _secs(.25)
func _sky(up: float) -> void: await _home(); h.charge = 100.0; h.global_position.y = up; h.mode = Hero.FLY; h.velocity = Vector3.ZERO; await get_tree().physics_frame
func focus() -> Control: return get_viewport().gui_get_focus_owner()
func check(what: String, ok: bool) -> void: print("KEYS %s %s" % ["ok  " if ok else "FAIL", what]); if not ok: bad += 1
func _secs(s: float) -> void: await get_tree().create_timer(s).timeout
func key(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func press(k: Key, secs := .06) -> void: await get_tree().process_frame; key(k, true); await _secs(secs); key(k, false); await _secs(.02)
func click(b: MouseButton) -> void: for on: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = on; e.position = Vector2(640, 360); Input.parse_input_event(e)
