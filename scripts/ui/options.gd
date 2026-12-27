class_name Options
## Sliders and switches, shared by the title, the pause page and the phone.

static func fill(c: VBoxContainer) -> void:
	slide(c, "Music", "music", 0, 1); slide(c, "Sound", "sfx", 0, 1); slide(c, "Look speed", "sens", .3, 2.5)
	flip(c, "Invert look up and down", "invert"); flip(c, "Camera shake", "shake"); flip(c, "Flash the page on big hits and lightning", "flash"); flip(c, "Controller and phone rumble", "rumble"); flip(c, "Slow motion on finishing blows and close calls", "slowmo")
	var dr := Ink.row(10); c.add_child(dr); dr.add_child(Ink.label("Difficulty", 18)); var db := Ink.button(Rules.bal().difficulty[Game.opts.get("hard", "normal")].name, func() -> void: pass, 17); dr.add_child(db); var dl := Ink.label(Rules.bal().difficulty[Game.opts.get("hard", "normal")].line, 16, false, Ink.LINE, 360); c.add_child(dl)
	db.pressed.connect(func() -> void: var ks: Array = Rules.bal().difficulty.keys(); var nx: String = ks[(ks.find(Game.opts.get("hard", "normal")) + 1) % ks.size()]; Game.opts["hard"] = nx; db.text = Rules.bal().difficulty[nx].name; dl.text = Rules.bal().difficulty[nx].line; Game.save_opts())
	var r := Ink.row(10); c.add_child(r); r.add_child(Ink.label("Graphics", 18)); var b := Ink.button(["Low", "Medium", "High"][Game.opts.quality], func() -> void: pass, 17); r.add_child(b)
	b.pressed.connect(func() -> void: Game.opts.quality = (int(Game.opts.quality) + 1) % 3; Game.opts.auto_q = false; b.text = ["Low", "Medium", "High"][Game.opts.quality]; Pacer.reset(); apply(); Game.save_opts())
	flip(c, "Soften the picture when things get busy, to stay smooth", "dyn")
	var fr := Ink.row(10); c.add_child(fr); fr.add_child(Ink.label("Frame rate", 18)); var names := {0: "As fast as the screen", 60: "60, cooler and longer battery", 30: "30, saves the most battery"}; var fb := Ink.button(names[int(Game.opts.get("fps", 0))], func() -> void: pass, 17); fr.add_child(fb)
	fb.pressed.connect(func() -> void: Game.opts["fps"] = {0: 60, 60: 30, 30: 0}[int(Game.opts.get("fps", 0))]; fb.text = names[Game.opts.fps]; Pacer.reset(); apply(); Game.save_opts())
	c.add_child(Ink.label("TOUCH CONTROLS", 22, true, Ink.TEAL)); slide(c, "Button size", "t_size", .7, 1.6); slide(c, "Button visibility", "t_alpha", .15, 1); slide(c, "Touch look speed", "t_sens", .3, 2.5); flip(c, "Left-handed layout", "t_left")
	var t := Ink.row(10); c.add_child(t); t.add_child(Ink.label("Show touch buttons", 18)); var tb := Ink.button(["Automatic", "Always", "Never"][int(Game.opts.get("t_show", 0))], func() -> void: pass, 17); t.add_child(tb)
	tb.pressed.connect(func() -> void: Game.opts["t_show"] = (int(Game.opts.get("t_show", 0)) + 1) % 3; tb.text = ["Automatic", "Always", "Never"][Game.opts.t_show]; Game.save_opts())
	c.add_child(Ink.button("Move the touch buttons", func() -> void: Game.hud.open(TouchPad.Editor.new()), 17))
	c.add_child(Ink.label("CONTROLS", 22, true, Ink.TEAL))
	if not Game.touch: c.add_child(Ink.button("Change the keys", func() -> void: Game.hud.open(Keys.new()), 18, Ink.SUN))
	if Game.touch or Game.pad:
		for q: Array in [["move", "Move"], ["look", "Look"], ["jump", "Jump, twice to fly, climb"], ["sink", "Descend"], ["fast", "Run, fly fast"], ["dodge", "Dodge, supersonic boost"], ["light", "Punch, throw, swing"], ["heavy", "Heavy hit"], ["block", "Guard, catch vehicles"], ["grab", "Lift, carry, put down"], ["use", "Use, talk, enter"], ["cast", "Use the chosen power"], ["sight", "Blueprint sight"], ["suit", "Change into the suit"], ["mask", "Mask on or off"], ["fly", "Take off or drop"], ["phone", "Phone"]]:
			var row := Ink.row(8); c.add_child(row); var a := Ink.label(Game.key(q[0]), 17, true, Ink.RED); a.custom_minimum_size.x = 130; row.add_child(a); row.add_child(Ink.label(q[1], 17))
	c.add_child(Ink.label("CREDITS", 22, true, Ink.TEAL)); var cr := Ink.label("Made with Godot. Base models by Quaternius (CC0), rebuilt for this game. Lettering: Bangers and Comic Neue, SIL Open Font License.", 16); cr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(cr)


static func slide(c: VBoxContainer, t: String, k: String, lo: float, hi: float) -> void:
	var r := Ink.row(12); c.add_child(r); var l := Ink.label(t, 18); l.custom_minimum_size.x = 160; r.add_child(l); var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = .05; s.value = float(Game.opts.get(k, 1.0)); s.custom_minimum_size = Vector2(200, 28); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(s)
	s.value_changed.connect(func(v: float) -> void: Game.opts[k] = v; apply(); Game.save_opts())


static func flip(c: VBoxContainer, t: String, k: String) -> void:
	var r := Ink.row(12); c.add_child(r); var l := Ink.label(t, 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var b := Ink.button("On" if Game.opts.get(k, false) else "Off", func() -> void: pass, 17); r.add_child(b); b.pressed.connect(func() -> void: Game.opts[k] = not Game.opts.get(k, false); b.text = "On" if Game.opts[k] else "Off"; Game.save_opts())


static func apply_scale() -> void:
	var vp := Game.get_viewport(); var w := DisplayServer.window_get_size(); vp.scaling_3d_scale = Pacer.sharpness(int(Game.opts.quality), minf(w.x, w.y), OS.has_feature("mobile"))


static func apply() -> void:
	Sfx.volumes(); var q := int(Game.opts.quality); var vp := Game.get_viewport()
	apply_scale(); Engine.max_fps = Pacer.rate(Pacer.screen(), int(Game.opts.get("fps", 0)))
	# the ink outlines read the depth buffer, which some phones cannot share with multisampling
	vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)
	if Game.world: Game.world.sun.directional_shadow_max_distance = [70.0, 130.0, 200.0][q]; Game.world.sun.shadow_enabled = q > 0


## The pause page.
class Pause extends Screen:
	func build() -> void:
		var c := make_card(560, 600, "Paused", true); if not Net.online(): get_tree().paused = true
		c.add_child(Ink.button("Back to the city", close, 22, Ink.SUN, true)); c.add_child(Ink.button("Save and quit to the cover", func() -> void: Game.save(); close("quit"), 19))
		if not Game.touch and not Game.pad: c.add_child(Ink.button("Keyboard and mouse", func() -> void: Game.hud.open(Keys.new()), 19))
		Options.fill(c); done.connect(func(r: Variant) -> void: Game.get_tree().paused = false; if r is String and r == "quit": Game.main.to_title())


## Every key and mouse button, each one changeable. Also the card you get by pressing F1.
class Keys extends Screen:
	const GROUPS := [
		["MOVE", [["fwd", "Forward"], ["back", "Back"], ["left", "Left"], ["right", "Right"], ["jump", "Jump, twice to fly"], ["sink", "Sink and land"], ["fast", "Run, fly fast"], ["cruise", "Keep going by itself"], ["dodge", "Dodge, hold to boost"], ["fly", "Fly or drop"]]],
		["FIGHT", [["light", "Punch, throw"], ["heavy", "Heavy hit"], ["block", "Guard, catch cars"], ["grab", "Lift, put down"]]],
		["POWERS", [["cast", "Chosen power"], ["wave", "Shockfront"], ["slam", "Cornerstone"], ["heat", "Heat eyes"], ["frost", "Frost breath"], ["whirl", "Whirlwind"], ["flare", "Sunflare"], ["sight", "Blueprint sight"], ["next_power", "Next power"], ["prev_power", "Last power"]]],
		["LOOK", [["look_left", "Look left"], ["look_right", "Look right"], ["look_up", "Look up"], ["look_down", "Look down"]]],
		["CITY", [["use", "Use, talk, enter"], ["suit", "Suit on or off"], ["mask", "Mask on or off"], ["phone", "Phone"], ["map", "Map"], ["track", "Track the call"], ["keys", "This page"]]]]
	var _btns := {}          # "action:slot" -> button
	var _wait := []          # [action, slot] while listening for a key
	var _say: Label
	var _arrows: Button

	func build() -> void:
		var c := make_card(960, 650, "Keyboard and mouse", true)
		if not Net.online(): get_tree().paused = true; done.connect(func(_r: Variant) -> void: Game.get_tree().paused = Game.hud.screens.any(func(s: Control) -> bool: return s is Pause))
		_say = Ink.label("", 18, false, Ink.LINE, 860); c.add_child(_say); _tell()
		for g: Array in GROUPS:
			c.add_child(Ink.label(g[0], 24, true, Ink.TEAL)); var grid := GridContainer.new(); grid.columns = 2; grid.add_theme_constant_override("h_separation", 34); grid.add_theme_constant_override("v_separation", 9); c.add_child(grid)
			for q: Array in g[1]:
				var r := Ink.row(8); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; grid.add_child(r); var l := Ink.label(q[1], 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l)
				for i in 2:
					var b := Ink.button("", _listen.bind(q[0], i), 16); b.custom_minimum_size = Vector2(112, 38); b.clip_text = true; r.add_child(b); _btns["%s:%d" % [q[0], i]] = b
		c.add_child(Ink.label("FEEL", 24, true, Ink.TEAL)); Options.slide(c, "Mouse look speed", "sens", .3, 2.5); Options.slide(c, "Arrow look speed", "k_sens", .3, 2.5)
		var ar := Ink.row(12); c.add_child(ar); var al := Ink.label("Arrow keys", 18); al.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ar.add_child(al)
		_arrows = Ink.button("", func() -> void: Game.set_arrows(not Game.arrows_walk()); _tell(); _paint(), 17); ar.add_child(_arrows)
		Options.flip(c, "Press the run key once instead of holding it", "run_toggle"); Options.flip(c, "View swings behind you when you steer with keys only", "k_follow"); Options.flip(c, "Invert look up and down", "invert")
		c.add_child(Ink.button("Put every key back to normal", func() -> void: Game.usual_keys(); _tell("Every key is back to normal."); _paint(), 18, Ink.ORANGE)); _paint()

	func _tell(t := "") -> void: _say.text = t if t != "" else "Click a key to change it, then press the new key or mouse button."

	func _paint() -> void:
		for id: String in _btns:
			var a := id.get_slice(":", 0); var i := int(id.get_slice(":", 1)); var k := Game.bound(a); var b: Button = _btns[id]; var on := _wait == [a, i]
			b.text = "Press a key" if on else Game.code_name(k[i]) if i < k.size() else ("None" if i == 0 else "-")
			b.add_theme_stylebox_override("normal", Ink.box(Ink.SUN if on else Color("ffb0a0") if i == 0 and k.is_empty() else Ink.PAPER, 3, 6, 3))
		_arrows.text = "Walk" if Game.arrows_walk() else "Turn the view"

	func _listen(a: String, i: int) -> void: _wait = [a, i]; _tell("Press the new key. Esc leaves it as it was, Delete clears it."); _paint()

	func _input(e: InputEvent) -> void:
		if _wait.is_empty() or not e.is_pressed() or e.is_echo(): return
		var code := 0
		if e is InputEventKey: code = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		elif e is InputEventMouseButton: code = -e.button_index
		else: return
		get_viewport().set_input_as_handled(); var a: String = _wait[0]; var i: int = _wait[1]; _wait = []
		if code == KEY_ESCAPE: _tell()
		elif code == KEY_DELETE: Game.unbind(a, i); _tell()
		elif code != 0:
			var from := Game.rebind(a, i, code); Sfx.play("card"); var had := _name_of(from)
			_tell("%s is now on %s." % [_name_of(a), Game.code_name(code)] + ("" if from == "" else " %s has no key now." % had if Game.bound(from).is_empty() else " %s moved to %s." % [had, Game.key_text(from)]))
		_paint()

	func _name_of(a: String) -> String:
		for g: Array in GROUPS: for q: Array in g[1]: if q[0] == a: return q[1]
		return a
