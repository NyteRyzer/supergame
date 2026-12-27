class_name PhotoMode
extends Screen
## Freeze, frame, strike a pose, keep the picture.

const POSES := ["", "akimbo", "cheer", "point", "arms", "fly"]
var _yaw := 0.0
var _pitch := .1
var _d := 3.2
var _i := 1
var _flash := 0.0
var _say := ""


func build() -> void:
	dim = 0.0; _yaw = Game.hero.yaw + PI; Game.hero.emote = POSES[1]; Game.hero.frozen = true; done.connect(func(_r: Variant) -> void: Game.hero.emote = ""; Game.hero.frozen = false; Game.hero.eye.cine = [])


func _process(dt: float) -> void:
	super(dt); _flash = maxf(_flash - dt * 2.5, 0); var h := Game.hero
	var st := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if st.length() > .2: _yaw -= st.x * dt * 2; _pitch += st.y * dt * 1.5
	var ks := Input.get_vector("look_left", "look_right", "look_up", "look_down"); _yaw -= (ks.x + Input.get_axis("left", "right")) * dt * 1.8; _pitch -= ks.y * dt * 1.2
	_d = clampf(_d + (Input.get_action_strength("back") - Input.get_action_strength("fwd")) * dt * 4, 1.4, 14.0); _pitch = clampf(_pitch, -.5, 1.3)
	var c := h.global_position + Vector3(0, 1.2, 0); h.eye.cine = [c + Basis.from_euler(Vector3(-_pitch, _yaw, 0)).z * _d, c]


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask != 0: _yaw -= e.relative.x * .008; _pitch += e.relative.y * .006
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _d = clampf(_d * (.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 1.4, 14)
	elif e is InputEventMouseButton and e.pressed and e.position.y > size.y - 62:
		if e.position.x < size.x * .33: _pose()
		elif e.position.x < size.x * .66: _snap()
		else: close()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"): get_viewport().set_input_as_handled(); _snap()
	elif e.is_action_pressed("suit") or e.is_action_pressed("light"): _pose()
	else: super(e)


func _pose() -> void: _i = (_i + 1) % POSES.size(); Game.hero.emote = POSES[_i]


func _snap() -> void:
	if _flash > 0.0: return
	visible = false; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); visible = true; _flash = 1.0; Sfx.play("shutter"); DirAccess.make_dir_recursive_absolute("user://photos"); var f := "user://photos/metro_%d.png" % int(Time.get_unix_time_from_system())
	if im: im.save_png(f)
	_say = "Saved to " + ProjectSettings.globalize_path(f) if not OS.has_feature("web") else "Nice one."; if Game.hero.suited: Game.post("%s just posed at %s. I have SO many questions" % [Game.s.hero_name, Plan.corner(Game.hero.global_position)])


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, 46), Ink.LINE); draw_rect(Rect2(0, size.y - 62, size.x, 62), Ink.LINE); Ink.text(self, Vector2(24, 33), "CAMERA", 28, Ink.SUN, true); Ink.text(self, Vector2(150, 32), _say, 17, Color("fffaf0"))
	for i in 3: Ink.text(self, Vector2(size.x * (.165 + .33 * i), size.y - 22), [Game.key("suit") + "  Pose", ("Tap" if Game.touch else "Enter" if not Game.pad else "A") + "  Take the photo", ("Tap" if Game.touch else "Esc" if not Game.pad else "B") + "  Done"][i], 23, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	if _flash > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, .95, _flash))
