class_name BigMap
extends Screen
## The whole map: Metro City, the long road, and Tamarack. Pick a place to be guided, flown or taken there.

var _side: VBoxContainer
var _area: Control
var _pick := {}
var _t := 0.0


func build() -> void:
	var c := make_card(1180, 640, "Metro City and Tamarack"); var r := Ink.row(14); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r); _area = Control.new(); _area.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _area.clip_contents = true; _area.mouse_filter = Control.MOUSE_FILTER_STOP; r.add_child(_area); _area.draw.connect(_paint); _area.gui_input.connect(_tap)
	var sc := ScrollContainer.new(); sc.custom_minimum_size.x = 270; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r.add_child(sc); _side = Ink.col(7); _side.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(_side)
	if Game.s.way.has("x"): _side.add_child(Ink.button("Clear waypoint", func() -> void: Game.s.way = {}; close(), 16, Ink.ORANGE))
	for id: String in Plan.PLACES: _add(Plan.PLACES[id].name, Plan.PLACES[id].pos, "Home" if id == Game.s.home else "")
	for n: String in Plan.SIGHTS: _add(n if n in Game.s.cards else "? " + n, Plan.SIGHTS[n], "")


func _add(n: String, p: Vector3, tag: String) -> void:
	var b := Ink.button(n + (" (" + tag + ")" if tag != "" else ""), _chosen.bind(n.trim_prefix("? "), p, not n.begins_with("? ")), 16); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; _side.add_child(b); var on := func() -> void: _pick = {"p": p}
	b.mouse_entered.connect(on); b.focus_entered.connect(on)


## A place was picked: guide, autopilot, or straight there if you have been before.
func _chosen(n: String, p: Vector3, known: bool) -> void:
	Sfx.play("card"); var h := Game.hero; var out := not h.indoors; var opts := ["Show the way"]
	if out: opts.append("Autopilot")
	if out and known: opts.append("Fast travel" if h.suited else "Take a cab, $%d" % int(Rules.bal().bus.fare))
	opts.append("Back"); var r: int = await Screen.ask(n, "%s away.%s" % ["%d m" % int(h.center_dist(p)) if h.center_dist(p) < 1000.0 else "%.1f km" % (h.center_dist(p) / 1000.0), "" if known else " Find it once and you can travel straight there."], opts) if out else 0
	if r < 0 or opts[r] == "Back": return
	Game.s.way = {"name": n, "x": p.x, "z": p.z}; close()
	if opts[r] == "Autopilot": h.autopilot(n, p)
	elif r == 2: Game.s.way = {}; Game.places.jump_to(n, p + (Vector3(0, 0, 1.5) if not n in Plan.SIGHTS else Vector3.ZERO))


func _process(dt: float) -> void: super(dt); _t += dt; _area.queue_redraw()


## World to map. The countryside is squeezed so both ends fit.
func at(p: Vector3) -> Vector2:
	var s := _area.size; var cw := s.x * .66; var x := s.x - cw + (p.x + 925.0) / (1900.0) * (cw - 14) if p.x > -925.0 else (p.x + 6100.0) / 5175.0 * (s.x - cw)
	return Vector2(x, s.y * .46 + p.z / 1500.0 * s.y * .52)


func _tap(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var best := 26.0; var hit := {}
		for q: Array in _all(): var d: float = at(q[1]).distance_to(e.position); if d < best: best = d; hit = {"n": q[0], "p": q[1]}
		if not hit.is_empty(): _chosen(hit.n, hit.p, not hit.n in Plan.SIGHTS or hit.n in Game.s.cards)


func _all() -> Array:
	var a := []; for id: String in Plan.PLACES: a.append([Plan.PLACES[id].name, Plan.PLACES[id].pos])
	for n: String in Plan.SIGHTS: a.append([n, Plan.SIGHTS[n]])
	return a


func _paint() -> void:
	var A := _area; var s := A.size; A.draw_rect(Rect2(Vector2.ZERO, s), Color("5fb4c4")); var x0 := at(Vector3(-925, 0, 0)).x; A.draw_rect(Rect2(0, 0, x0, s.y), Color("a9c878"))
	for i in 26: A.draw_circle(Vector2(fmod(i * 97.0, x0 - 10) + 5, fmod(i * 61.0, s.y)), 5, Color("7fae5f"))
	A.draw_line(at(Vector3(-6100, 0, 44)), at(Vector3(-925, 0, 44)), Ink.LINE, 9); A.draw_line(at(Vector3(-6100, 0, 44)), at(Vector3(-925, 0, 44)), Ink.SUN, 3)
	var u := (at(Vector3(88, 0, 0)) - at(Vector3.ZERO)).x; var v := (at(Vector3(0, 0, 88)) - at(Vector3.ZERO)).y
	A.draw_rect(Rect2(at(Vector3(-925, 0, -748)), at(Vector3(925, 0, 748)) - at(Vector3(-925, 0, -748))), Color("4a4364"))
	for i in range(-Plan.NX, Plan.NX + 1):
		for j in range(-Plan.NZ, Plan.NZ + 1):
			var k := Plan.district(Vector2i(i, j)); var c := at(Plan.block_center(Vector2i(i, j))); var g := .5 if k == "river" else .40
			A.draw_rect(Rect2(c - Vector2(u, v) * g, Vector2(u, v) * g * 2), Color({"river": "5fb4c4", "park": "8fc06a", "memorial": "8fc06a", "quad": "8fc06a", "downtown": "f0c070", "homes": "d99a7c", "terraces": "e0b48c", "neon": "c88ad0", "harborview": "8fc8d0", "eastbank": "b8b0d8", "docks": "a8a0a0", "midtown": "e8d0a0"}.get(k, "f6dc9a")))
	for z: float in Plan.BRIDGES: A.draw_line(at(Vector3(396, 0, z)), at(Vector3(484, 0, z)), Color("f2703a"), 4)
	for i: Array in Plan.ISLES: A.draw_circle(at(Vector3(i[0], 0, i[1])), i[2] / 1500.0 * s.y * .52, Color("8fc06a"))
	for n: String in Plan.SIGHTS: var q := at(Plan.SIGHTS[n]); A.draw_circle(q, 8, Ink.LINE); A.draw_circle(q, 5.5, Color("8fdbe0") if n in Game.s.cards else Color("fffaf0"))
	for id: String in Plan.PLACES: var q := at(Plan.PLACES[id].pos); A.draw_circle(q, 9, Ink.LINE); A.draw_circle(q, 6.5, Ink.TEAL if id == Game.s.home else Ink.SUN)
	for t: Array in [["DOWNTOWN", Vector3(0, 0, -20)], ["HARBORVIEW", Vector3(700, 0, -230)], ["UNIVERSITY HILL", Vector3(-560, 0, -420)], ["LANTERN ROW", Vector3(-250, 0, 300)], ["THE DOCKS", Vector3(640, 0, 500)], ["TAMARACK", Vector3(-5500, 0, -190)], ["ROUTE 44", Vector3(-3300, 0, -40)]]: Ink.text(A, at(t[1]), t[0], 17, Color("fffaf0"), true, 8, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	if Game.director.now: Ink.burst(A, at(Game.director.now.pos), 15 + sin(_t * 6) * 3, Ink.RED, 9, _t); Ink.text(A, at(Game.director.now.pos) + Vector2(0, 7), "!", 20, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	if _pick.has("p"): A.draw_arc(at(_pick.p), 15 + sin(_t * 8) * 2, 0, TAU, 24, Ink.RED, 5, true)
	var hp: Vector3 = Game.hero.global_position if not Game.hero.indoors else Plan.PLACES[Game.places.room.place].pos; var me := at(hp); var f := Vector2(0, -1).rotated(-Game.hero.yaw); A.draw_colored_polygon(PackedVector2Array([me + f * 18, me + f.rotated(2.4) * 15, me - f * 5, me + f.rotated(-2.4) * 15]), Ink.LINE); A.draw_colored_polygon(PackedVector2Array([me + f * 13, me + f.rotated(2.4) * 10, me - f * 3, me + f.rotated(-2.4) * 10]), Ink.ORANGE)
