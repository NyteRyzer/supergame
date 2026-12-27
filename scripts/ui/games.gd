class_name Games
## The desk work: framing a photo, writing a headline, sitting a quiz. Each resolves to a score from 0 to 1.

static func run(s: Screen) -> float:
	Game.hud.open(s); var r: Variant = await s.done
	return float(r) if r is float or r is int else 0.0


## Three shots. Press when the ring closes on the subject.
class Photo extends Screen:
	var what := ""
	var shots: Array = []
	var _t := 0.0
	var _p := Vector2.ZERO
	var _flash := 0.0
	var _end := -1.0

	func build() -> void: dim = 0.0; closable = false

	func _process(dt: float) -> void:
		super(dt); _t += dt; _flash = maxf(_flash - dt * 3.0, 0.0)
		_p = Vector2(size.x * (.5 + .27 * sin(_t * 1.1 + shots.size() * 2)), size.y * (.48 + .16 * sin(_t * 1.7 + 1)))
		if _end > 0.0:
			_end -= dt
			if _end <= 0.0: close(float(shots.max()))

	func ring() -> float: return .5 + .5 * sin(_t * 3.1)

	func snap() -> void:
		if _flash > .3 or shots.size() >= 3: return
		var s := clampf(1.08 - ring() * 1.25, 0.05, 1.0); shots.append(s); _flash = 1.0; Sfx.play("shutter")
		if shots.size() == 3 or s >= .97: _end = 1.0

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed: snap()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_accept") or e.is_action_pressed("light"): snap(); get_viewport().set_input_as_handled()

	func _draw() -> void:
		var b := 70.0; for r: Rect2 in [Rect2(0, 0, size.x, b), Rect2(0, size.y - b, size.x, b), Rect2(0, b, b, size.y - b * 2), Rect2(size.x - b, b, b, size.y - b * 2)]: draw_rect(r, Color(Ink.LINE, .9))
		for q: Array in [[Vector2(110, 110), 1, 1], [Vector2(size.x - 110, 110), -1, 1], [Vector2(110, size.y - 110), 1, -1], [Vector2(size.x - 110, size.y - 110), -1, -1]]: draw_line(q[0], q[0] + Vector2(50 * q[1], 0), Color("fffaf0"), 6); draw_line(q[0], q[0] + Vector2(0, 50 * q[2]), Color("fffaf0"), 6)
		var r := 34.0 + ring() * 110.0; var good := ring() < .15
		draw_arc(_p, 34, 0, TAU, 40, Ink.LINE, 9, true); draw_arc(_p, 34, 0, TAU, 40, Ink.SUN, 5, true); draw_arc(_p, r, 0, TAU, 48, Ink.LINE, 9, true); draw_arc(_p, r, 0, TAU, 48, Color("a6e06a") if good else Color("fffaf0"), 5, true)
		Ink.text(self, Vector2(size.x * .5, 48), "PHOTO: " + what.to_upper(), 30, Ink.SUN, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		Ink.text(self, Vector2(size.x * .5, size.y - 26), "Shoot when the rings meet.  Shot %d of 3" % mini(shots.size() + 1, 3) if _end < 0.0 else "Got it!", 22, Color("fffaf0"), false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		for i in shots.size(): Ink.burst(self, Vector2(120 + i * 74, size.y - 130), 30, Ink.SUN if shots[i] > .8 else Color("fffaf0"), 10); Ink.text(self, Vector2(120 + i * 74, size.y - 122), "%d" % int(shots[i] * 100), 22, Ink.RED, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		if _flash > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, .95, _flash))


## Pick one tile from each column so the headline tells the true story.
class Headline extends Screen:
	var kind := "sight"
	var place := ""
	var lead := ""
	var tiles: Array = []
	var right: Array = []
	var pick := [-1, -1, -1]
	var left := 25.0
	var _btn: Array = []
	var _show: Label
	var _clock: Label

	func build() -> void:
		closable = false; var p := Headlines.puzzle(kind, place); tiles = p[0]; right = p[1]
		var c := make_card(820, 470, "Tomorrow's front page")
		c.add_child(Ink.label(lead, 19, false, Ink.LINE, 780)); _show = Ink.label("...", 38, true); _show.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(_show)
		var r := Ink.row(14); r.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(r)
		for i in 3:
			var col := Ink.col(9); r.add_child(col); _btn.append([])
			for j in 3: var b := Ink.button(tiles[i][j], choose.bind(i, j), 20, Ink.PAPER, true); b.custom_minimum_size = Vector2(245, 0); col.add_child(b); _btn[i].append(b)
		var f := Ink.row(16); f.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(f); _clock = Ink.label("", 22, true, Ink.RED); f.add_child(_clock); f.add_child(Ink.button("Send it to print", send, 22, Ink.SUN, true))

	func choose(i: int, j: int) -> void:
		pick[i] = j
		for k in 3: (_btn[i][k] as Button).add_theme_stylebox_override("normal", Ink.box(Ink.SUN if k == j else Ink.PAPER))
		_show.text = " ".join(range(3).map(func(q: int) -> String: return tiles[q][pick[q]] if pick[q] >= 0 else "..."))

	func send() -> void:
		var n := 0; for i in 3: if pick[i] == right[i]: n += 1
		close([.15, .45, .7, 1.0][n] - (.12 if left <= 0.0 else 0.0))

	func _process(dt: float) -> void:
		super(dt); left -= dt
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
