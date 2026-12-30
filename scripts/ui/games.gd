class_name Games
## The desk work: framing a photo, writing a headline, sitting a quiz. Each resolves to a score from 0 to 1.

static func run(s: Screen) -> float:
	Game.hud.open(s); var r: Variant = await s.done
	return float(r) if r is float or r is int else 0.0


## A real viewfinder: turn, zoom, wait for the focus, shoot. Three frames, and the best one is filed with its picture.
class Photo extends Screen:
	var what := ""
	var c := Vector3.ZERO          # the middle of the subject
	var r := 4.0                   # and how far it reaches
	var shots: Array = []
	var prints: Array = []         # small copies of what you took
	var best: Image
	var _t := 0.0
	var _yaw := 0.0
	var _pitch := 0.0
	var _lens := 58.0
	var _flash := 0.0
	var _end := -1.0
	var _from := Vector3.ZERO
	var _now: Array = [0.0, "", [0.0, 0.0, 0.0, 0.0]]
	var _look := 0.0
	var _clear := 1.0
	var _finger := {}

	func build() -> void:
		dim = 0.0; var h := Game.hero; _from = h.global_position + Vector3(0, 1.62, 0); h.frozen = true; h.tilt.visible = false; var d := c - _from
		_yaw = atan2(-d.x, -d.z) + (.42 if fmod(absf(_from.x), 2.0) > 1.0 else -.42); _pitch = atan2(d.y, Vector2(d.x, d.z).length()) * .5; _aim()
		done.connect(func(_r: Variant) -> void: h.eye.cine = []; h.tilt.visible = true; h.frozen = false; h.eye.yaw = _yaw; h.yaw = _yaw; h.rotation.y = _yaw; h.eye.snap())

	func _aim() -> void: _pitch = clampf(_pitch, -.7, 1.2); _lens = clampf(_lens, 14.0, 74.0); Game.hero.eye.cine = [_from, _from + Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3(0, 0, -10.0), _lens]
	func turn(v: Vector2) -> void: _yaw -= v.x * _lens * .00006; _pitch -= v.y * _lens * .00006

	## Points straight at it, for anybody who only wants to see it work.
	func frame_up() -> void: var d := c - _from; _yaw = atan2(-d.x, -d.z); _pitch = atan2(d.y, Vector2(d.x, d.z).length()); _lens = rad_to_deg(2.0 * atan(r / d.length() / .62)); _aim()

	func _process(dt: float) -> void:
		super(dt); _t += dt; _flash = maxf(_flash - dt * 3.0, 0.0)
		if _t > .05 and _t - dt <= .05 and not Game.touch and not Game.pad: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if _end < 0.0:
			var v := Input.get_vector("left", "right", "fwd", "back") + Input.get_vector("look_left", "look_right", "look_up", "look_down") + Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)) * float(Game.pad)
			if v.length() > .2: turn(v.limit_length(1.0) * dt * 420.0)
			var z := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) if Game.pad else float(Input.is_action_pressed("block")) * -1.0 + float(Input.is_action_pressed("grab"))
			for f: String in _finger.values(): z += {"in": -1.0, "out": 1.0}.get(f, 0.0)
			_lens *= 1.0 + z * dt * 1.3; _aim()
		_look -= dt
		if _look < 0.0: _look = .12; _clear = Scoop.seen(_from, c, r, Game.hero.eye.global_basis.x)
		_now = judge()
		if _end > 0.0:
			_end -= dt
			if _end <= 0.0: file()

	func file() -> void: Scoop.keep(best); close(float(shots.max()) if not shots.is_empty() else -1.0)
	func ring() -> float: return .5 + .5 * sin(_t * 3.1)
	func window() -> Rect2: var hh := size.y - 150.0; var w := minf(hh * 1.5, size.x - 300.0); hh = w / 1.5; return Rect2((size.x - w) * .5, (size.y - hh) * .5 - 6.0, w, hh)

	## [score, advice, how it scores on size, framing, view and focus]
	func judge() -> Array:
		var cam := Game.hero.eye; var f := window(); var d := cam.global_position.distance_to(c); var focus := clampf(1.08 - ring() * 1.25, 0.0, 1.0)
		if cam.is_position_behind(c): return [.03, "It's behind you. Turn round", [0.0, 0.0, 0.0, focus]]
		var p := (cam.unproject_position(c) - global_position - f.get_center()) / (f.size * .5); var k := 2.0 * (r / d / tan(deg_to_rad(cam.fov * .5)) * size.y * .5) / f.size.y; var off := maxf(absf(p.x), absf(p.y))
		var big := smoothstep(.10, .52, k) * (1.0 - smoothstep(1.15, 2.1, k)); var mid := 1.0 - smoothstep(.34, 1.02, off); var got := big * mid * _clear
		var total := (.27 * big + .27 * mid + .22 * _clear + .24 * focus) * smoothstep(-.12, .55, got); var say := "Now!" if focus > .85 else "Hold still... wait for the focus"
		if off > .95: say = "Find %s" % what
		elif mid < .7: say = "Nearly. Put it in the middle"
		elif _clear < .7: say = "Something is in the way"
		elif big < .8: say = "Zoom in" if k < .6 else "Zoom out"
		return [clampf(total, .03, 1.0), say, [big, mid, _clear, focus]]

	func snap() -> void:
		if _flash > .3 or shots.size() >= 3 or _end > 0.0: return
		var s: float = judge()[0]; shots.append(s); _flash = 1.0; Sfx.play("shutter"); if shots.size() == 3 or s >= .95: _end = 1.3
		if DisplayServer.get_name() == "headless": prints.append(null); return
		var f := window(); visible = false; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); visible = true
		if im == null: prints.append(null); return
		var q := Vector2(im.get_size()) / get_viewport().get_visible_rect().size; f.position += global_position; im = im.get_region(Rect2i(Vector2i(f.position * q), Vector2i(f.size * q))); im.resize(512, 341, Image.INTERPOLATE_BILINEAR); im.convert(Image.FORMAT_RGB8); prints.append(ImageTexture.create_from_image(im))
		if s >= float(shots.max()): best = im

	func _touch_button(p: Vector2) -> String:
		for q: Array in _buttons(): if p.distance_to(q[1]) < q[2] * 1.15: return q[0]
		return ""

	func _buttons() -> Array: return [["shoot", Vector2(size.x - 84, size.y * .5), 54.0], ["in", Vector2(size.x - 84, size.y * .5 - 130), 34.0], ["out", Vector2(size.x - 84, size.y * .5 + 130), 34.0], ["done", Vector2(84, 60), 34.0]] if Game.touch else []

	func _input(e: InputEvent) -> void:
		if not visible or Game.hud.screens.back() != self: return
		if e is InputEventScreenTouch:
			if e.pressed:
				var b := _touch_button(e.position - global_position); _finger[e.index] = b
				if b == "shoot": snap()
				elif b == "done": file()
			else: _finger.erase(e.index)
			get_viewport().set_input_as_handled()
		elif e is InputEventScreenDrag and _finger.get(e.index, "") == "": turn(e.relative * 2.6); get_viewport().set_input_as_handled()
		elif e is InputEventMouseMotion and not Game.touch: turn(e.relative.limit_length(300.0) * 1.5); get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.pressed and not Game.touch:
			if e.button_index == MOUSE_BUTTON_LEFT: snap()
			elif e.button_index == MOUSE_BUTTON_WHEEL_UP: _lens *= .92
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _lens *= 1.09
			get_viewport().set_input_as_handled()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel") or e.is_action_pressed("menu"): get_viewport().set_input_as_handled(); file()
		elif e.is_action_pressed("ui_accept") or e.is_action_pressed("light") or e.is_action_pressed("use"): get_viewport().set_input_as_handled(); snap()

	func _draw() -> void:
		var f := window(); var dark := Color(Ink.LINE, .86); draw_rect(Rect2(0, 0, size.x, f.position.y), dark); draw_rect(Rect2(0, f.end.y, size.x, size.y - f.end.y), dark); draw_rect(Rect2(0, f.position.y, f.position.x, f.size.y), dark); draw_rect(Rect2(f.end.x, f.position.y, size.x - f.end.x, f.size.y), dark)
		draw_rect(f, Color("fffaf0"), false, 3)
		for i in [1, 2]: draw_line(f.position + Vector2(f.size.x * i / 3.0, 0), f.position + Vector2(f.size.x * i / 3.0, f.size.y), Color(1, 1, .95, .16), 1.5); draw_line(f.position + Vector2(0, f.size.y * i / 3.0), f.position + Vector2(f.size.x, f.size.y * i / 3.0), Color(1, 1, .95, .16), 1.5)
		var cam := Game.hero.eye; var parts: Array = _now[2]
		if _end < 0.0 and not cam.is_position_behind(c):
			var p := cam.unproject_position(c) - global_position
			if f.has_point(p):      # brackets round it, and the ring that closes as it comes into focus
				var w := clampf(r / cam.global_position.distance_to(c) / tan(deg_to_rad(cam.fov * .5)) * size.y * .5, 26.0, f.size.y * .48); var good: bool = _now[0] > .82; var k := Color("a6e06a") if good else Ink.SUN
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					var a := p + q * w; a = a.clamp(f.position + Vector2(8, 8), f.end - Vector2(8, 8))
					for z: Array in [[Ink.LINE, 9.0], [k, 5.0]]: draw_line(a, a - Vector2(q.x * 30, 0), z[0], z[1]); draw_line(a, a - Vector2(0, q.y * 30), z[0], z[1])
				var rr := 26.0 + ring() * 90.0; draw_arc(p, 26, 0, TAU, 32, Ink.LINE, 7, true); draw_arc(p, 26, 0, TAU, 32, k, 3.5, true); draw_arc(p, rr, 0, TAU, 40, Ink.LINE, 7, true); draw_arc(p, rr, 0, TAU, 40, k if ring() < .18 else Color("fffaf0"), 3.5, true)
		Ink.text(self, Vector2(size.x * .5, f.position.y - 20), what.to_upper(), 30, Ink.SUN, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		var say: String = _now[1] if _end < 0.0 else ["Odette will hang that one.", "That'll print.", "It's a photo. Technically."][0 if shots.max() > .85 else 1 if shots.max() > .5 else 2]
		var tw := Ink.width(say, 24) + 36.0; Ink.panel(self, Rect2(size.x * .5 - tw * .5, f.end.y - 58, tw, 40), Color("a6e06a") if say == "Now!" else Ink.PAPER, 4, 3, 4); Ink.text(self, Vector2(size.x * .5, f.end.y - 30), say, 24, Ink.LINE, false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		for i in 4: var y := f.position.y + (62.0 if Game.touch else 30.0) + i * 52; Ink.text(self, Vector2(18, y), ["SIZE", "FRAMING", "CLEAR VIEW", "FOCUS"][i], 17, Color("fffaf0"), true); Ink.bar(self, Rect2(18, y + 7, f.position.x - 44, 12), parts[i], Color("a6e06a") if parts[i] > .75 else Ink.SUN if parts[i] > .4 else Ink.RED)
		for i in 3:
			var q := Rect2(18, f.end.y - 40 - (2 - i) * 98 - 50, 118, 84); draw_rect(q, Color("f6efdc") if i < shots.size() else Color(1, 1, 1, .10))
			if i < shots.size():
				if i < prints.size() and prints[i]: draw_texture_rect(prints[i], Rect2(q.position + Vector2(6, 6), Vector2(106, 71)), false)
				Ink.burst(self, q.end - Vector2(4, 10), 23, Ink.SUN if shots[i] > .8 else Color("fffaf0"), 10); Ink.text(self, q.end - Vector2(4, 3), "%d" % int(shots[i] * 100), 19, Ink.RED, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		for b: Array in _buttons(): draw_circle(b[1], b[2], Ink.LINE); draw_circle(b[1], b[2] - 4, Ink.RED if b[0] == "shoot" else Ink.PAPER); Ink.text(self, b[1] + Vector2(0, 8), {"shoot": "SNAP", "in": "+", "out": "-", "done": "DONE"}[b[0]], 24 if b[0] != "done" else 17, Color("fffaf0") if b[0] == "shoot" else Ink.LINE, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		var keys: String = "Drag to aim" if Game.touch else "Right stick aim    LT / RT zoom    A shoot    B done" if Game.pad else "Mouse aim    Wheel zoom    Click shoot    Esc done"
		Ink.text(self, Vector2(size.x * .5, size.y - 20), keys, 19, Color("fffaf0"), false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		if _flash > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, .95, _flash))


## Tomorrow's front page on the light table. Pick a word from each row so the headline tells the true story.
class Headline extends Screen:
	var kind := "sight"
	var place := ""
	var lead := ""
	var tiles: Array = []
	var right: Array = []
	var pick := [-1, -1, -1]
	var left := 25.0
	var page: Paper
	var _btn: Array = []
	var _clock: Label

	func build() -> void:
		closable = false; dim = .7; var p := Headlines.puzzle(kind, place); tiles = p[0]; right = p[1]
		page = Paper.new(); page.day = Game.s.day + 1; page.slots = ["", "", ""]; page.caption = "Photo by %s." % Game.s.name; page.with_photo(Scoop.texture()); add_child(page)
		var c := Ink.col(9); c.custom_minimum_size.x = 470; add_child(c); c.name = "Desk"
		c.add_child(Ink.label(lead, 19, false, Color("fffaf0"), 470))
		for i in 3:
			_btn.append([]); c.add_child(Ink.label(["Who?", "Did what?", "To what?"][i], 20, true, Ink.SUN)); var r := HFlowContainer.new(); r.add_theme_constant_override("h_separation", 8); r.add_theme_constant_override("v_separation", 8); c.add_child(r)
			for j in 3: var b := Ink.button(tiles[i][j], choose.bind(i, j), 21, Ink.PAPER, true); r.add_child(b); _btn[i].append(b)
		var gap := Control.new(); gap.custom_minimum_size.y = 4; c.add_child(gap); var f := Ink.row(16); c.add_child(f); f.add_child(Ink.button("Print it!", send, 28, Ink.SUN, true)); _clock = Ink.label("", 21, true, Color("ffb0a0")); f.add_child(_clock)

	func choose(i: int, j: int) -> void:
		pick[i] = j; page.slots[i] = tiles[i][j]; Sfx.play("tick")
		for k in 3: (_btn[i][k] as Button).add_theme_stylebox_override("normal", Ink.box(Ink.SUN if k == j else Ink.PAPER))

	func words() -> String: return " ".join(range(3).map(func(q: int) -> String: return tiles[q][pick[q]] if pick[q] >= 0 else tiles[q][(right[q] + 1) % 3]))

	func send() -> void:
		var n := 0; for i in 3: if pick[i] == right[i]: n += 1
		close([.15, .45, .7, 1.0][n] - (.12 if left <= 0.0 else 0.0))

	func _process(dt: float) -> void:
		super(dt); left -= dt; var desk: Control = get_node("Desk"); var k := (size.y - 34.0) / Paper.H; page.scale = Vector2(k, k) * (.96 + .04 * _in); var w := Paper.W * k; var x := maxf((size.x - w - 34.0 - 470.0) * .5, 14.0); page.position = Vector2(x, 14); page.rotation = -.012; desk.position = Vector2(x + w + 34.0, (size.y - desk.size.y) * .5)
		if _clock: _clock.text = "Press rolls in %d" % ceili(left) if left > 0.0 else "The press is waiting on you!"


class Quiz extends Screen:
	var questions: Array = []
	var name_ := "Quiz"
	var at := 0
	var good := 0
	var left := 20.0
	var secs := 20.0
	var _q: Label
	var _opts: GridContainer
	var _info: Label
	var _hold := 0.0

	func build() -> void:
		closable = false; var c := make_card(760, 420, name_); _info = Ink.label("", 19, true, Ink.TEAL); c.add_child(_info); _q = Ink.label("", 26, false, Ink.LINE, 720); _q.custom_minimum_size.y = 100; c.add_child(_q)
		_opts = GridContainer.new(); _opts.columns = 2; _opts.add_theme_constant_override("h_separation", 14); _opts.add_theme_constant_override("v_separation", 14); c.add_child(_opts); _next()

	func _next() -> void:
		if at >= questions.size(): close(float(good) / questions.size()); return
		var q: Dictionary = questions[at]; _q.text = q.q; left = secs
		for b in _opts.get_children(): b.queue_free()
		for i in q.options.size(): var b := Ink.button(q.options[i], answer.bind(i), 21); b.custom_minimum_size = Vector2(355, 62); _opts.add_child(b)
		if Game.pad: Game.hud.focus_first.call_deferred(_opts)

	func answer(i: int) -> void:
		if _hold > 0.0: return
		var q: Dictionary = questions[at]; var ok: bool = i == q.right; if ok: good += 1
		Sfx.play("good" if ok else "bad"); var bs := _opts.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
		for k in bs.size(): (bs[k] as Button).add_theme_stylebox_override("normal", Ink.box(Color("a6d86a") if k == q.right else Color("f0a090") if k == i else Ink.PAPER)); (bs[k] as Button).add_theme_stylebox_override("hover", Ink.box(Color("a6d86a") if k == q.right else Color("f0a090") if k == i else Ink.PAPER)); (bs[k] as Button).add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_hold = .9

	func _process(dt: float) -> void:
		super(dt)
		if _hold > 0.0:
			_hold -= dt
			if _hold <= 0.0: at += 1; _next()
			return
		left -= dt
		if _info: _info.text = "Question %d of %d     %d right     %ds" % [mini(at + 1, questions.size()), questions.size(), good, maxi(ceili(left), 0)]
		if left <= 0.0 and at < questions.size(): answer(-1)
