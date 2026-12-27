class_name Options
## Sliders and switches, shared by the title, the pause page and the phone.

static func fill(c: VBoxContainer) -> void:
	slide(c, "Music", "music", 0, 1); slide(c, "Sound", "sfx", 0, 1); slide(c, "Look speed", "sens", .3, 2.5)
	flip(c, "Invert look up and down", "invert"); flip(c, "Camera shake", "shake"); flip(c, "Controller and phone rumble", "rumble")
	var r := Ink.row(10); c.add_child(r); r.add_child(Ink.label("Graphics", 18)); var b := Ink.button(["Low", "Medium", "High"][Game.opts.quality], func() -> void: pass, 17); r.add_child(b)
	b.pressed.connect(func() -> void: Game.opts.quality = (int(Game.opts.quality) + 1) % 3; Game.opts.auto_q = false; b.text = ["Low", "Medium", "High"][Game.opts.quality]; apply(); Game.save_opts())
	c.add_child(Ink.label("TOUCH CONTROLS", 22, true, Ink.TEAL)); slide(c, "Button size", "t_size", .7, 1.6); slide(c, "Button visibility", "t_alpha", .15, 1); slide(c, "Touch look speed", "t_sens", .3, 2.5); flip(c, "Left-handed layout", "t_left")
	var t := Ink.row(10); c.add_child(t); t.add_child(Ink.label("Show touch buttons", 18)); var tb := Ink.button(["Automatic", "Always", "Never"][int(Game.opts.get("t_show", 0))], func() -> void: pass, 17); t.add_child(tb)
	tb.pressed.connect(func() -> void: Game.opts["t_show"] = (int(Game.opts.get("t_show", 0)) + 1) % 3; tb.text = ["Automatic", "Always", "Never"][Game.opts.t_show]; Game.save_opts())
	c.add_child(Ink.button("Move the touch buttons", func() -> void: Game.hud.open(TouchPad.Editor.new()), 17))
	c.add_child(Ink.label("CONTROLS", 22, true, Ink.TEAL))
	for q: Array in [["move", "Move"], ["look", "Look"], ["jump", "Jump, twice to fly, climb"], ["sink", "Descend"], ["fast", "Run, fly fast"], ["dodge", "Dodge, supersonic boost"], ["light", "Punch, throw, swing"], ["heavy", "Heavy hit"], ["block", "Guard, catch vehicles"], ["grab", "Lift, carry, put down"], ["use", "Use, talk, enter"], ["cast", "Use the chosen power"], ["sight", "Blueprint sight"], ["suit", "Change into the suit"], ["mask", "Mask on or off"], ["fly", "Take off or drop"], ["phone", "Phone"]]:
		var row := Ink.row(8); c.add_child(row); var a := Ink.label(Game.key(q[0]), 17, true, Ink.RED); a.custom_minimum_size.x = 130; row.add_child(a); row.add_child(Ink.label(q[1], 17))
	c.add_child(Ink.label("CREDITS", 22, true, Ink.TEAL)); var cr := Ink.label("Made with Godot. Base models by Quaternius (CC0), rebuilt for this game. Lettering: Bangers and Comic Neue, SIL Open Font License.", 16); cr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(cr)


static func slide(c: VBoxContainer, t: String, k: String, lo: float, hi: float) -> void:
	var r := Ink.row(12); c.add_child(r); var l := Ink.label(t, 18); l.custom_minimum_size.x = 160; r.add_child(l); var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = .05; s.value = float(Game.opts.get(k, 1.0)); s.custom_minimum_size = Vector2(200, 28); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(s)
	s.value_changed.connect(func(v: float) -> void: Game.opts[k] = v; apply(); Game.save_opts())


static func flip(c: VBoxContainer, t: String, k: String) -> void:
	var r := Ink.row(12); c.add_child(r); var l := Ink.label(t, 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var b := Ink.button("On" if Game.opts.get(k, false) else "Off", func() -> void: pass, 17); r.add_child(b); b.pressed.connect(func() -> void: Game.opts[k] = not Game.opts.get(k, false); b.text = "On" if Game.opts[k] else "Off"; Game.save_opts())


static func apply() -> void:
	Sfx.volumes(); var q := int(Game.opts.quality); var vp := Game.get_viewport()
	vp.scaling_3d_scale = [.62, .82, 1.0][q]; 
	# the ink outlines read the depth buffer, which some phones cannot share with multisampling
	vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)
	if Game.world: Game.world.sun.directional_shadow_max_distance = [70.0, 130.0, 200.0][q]; Game.world.sun.shadow_enabled = q > 0


## The pause page.
class Pause extends Screen:
	func build() -> void:
		var c := make_card(560, 600, "Paused", true); if not Net.online(): get_tree().paused = true
		c.add_child(Ink.button("Back to the city", close, 22, Ink.SUN, true)); c.add_child(Ink.button("Save and quit to the cover", func() -> void: Game.save(); close("quit"), 19)); Options.fill(c); done.connect(func(r: Variant) -> void: Game.get_tree().paused = false; if r is String and r == "quit": Game.main.to_title())
