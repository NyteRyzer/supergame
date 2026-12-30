class_name BigMap
extends Screen
## The whole map: Metro City, the long road, and Tamarack. Drag it about, zoom in for street names, and pick a place to be
## guided, flown or taken there.

const KIND := {"star": ["Work", "f2b632"], "book": ["Work", "f2b632"], "suit": ["Shops and services", "c8407a"], "home": ["Homes", "2f8f8a"], "bank": ["Shops and services", "8a7ac8"], "med": ["Shops and services", "d9483b"], "badge": ["Shops and services", "3a6fb0"], "bus": ["Travel", "6a9a4a"]}
const GROUND := {"river": "5fb4c4", "park": "8fc06a", "memorial": "8fc06a", "quad": "8fc06a", "downtown": "f0c070", "homes": "d99a7c", "terraces": "e0b48c", "neon": "c88ad0", "harborview": "8fc8d0", "eastbank": "b8b0d8", "docks": "a8a0a0", "midtown": "e8d0a0"}

var _side: VBoxContainer
var _area: Control
var _pick := {}
var _t := 0.0
var _zoom := 1.9
var _want := 1.9
var _mid := Vector2.INF        # the spot on the unzoomed map in the middle of the view
var _to := Vector2.INF
var _held := false
var _moved := 0.0
var _mouse := Vector2(-99, -99)


func build() -> void:
	var c := make_card(1220, 676, "Metro City and Tamarack"); var r := Ink.row(14); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r); _area = Control.new(); _area.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _area.clip_contents = true; _area.mouse_filter = Control.MOUSE_FILTER_STOP; r.add_child(_area); _area.draw.connect(_paint); _area.gui_input.connect(_tap)
	var z := Ink.col(8); z.position = Vector2(12, 12); _area.add_child(z)
	for q: Array in [["+", 1.5], ["-", 1.0 / 1.5]]: var b := Ink.button(q[0], func() -> void: _want = clampf(_want * q[1], 1.0, 6.0), 24, Ink.PAPER, true); b.custom_minimum_size = Vector2(46, 42); b.focus_mode = Control.FOCUS_NONE; z.add_child(b)
	var sc := ScrollContainer.new(); sc.custom_minimum_size.x = 262; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r.add_child(sc); _side = Ink.col(7); _side.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(_side)
	if Game.s.way.has("x"): _side.add_child(Ink.button("Clear waypoint", func() -> void: Game.s.way = {}; close(), 16, Ink.ORANGE))
	for g: String in ["Work", "Homes", "Shops and services", "Travel"]:
		_side.add_child(Ink.label(g, 20, true, Ink.TEAL))
		for id: String in Plan.PLACES: if KIND[Plan.PLACES[id].icon][0] == g: _add(Plan.PLACES[id].name, Plan.PLACES[id].pos, "yours" if id == Game.s.home else "")
	_side.add_child(Ink.label("Sights: %d of %d found" % [Game.s.cards.size(), Plan.SIGHTS.size()], 20, true, Ink.TEAL))
	for n: String in Plan.SIGHTS: _add(n if n in Game.s.cards else "? " + n, Plan.SIGHTS[n], "")


func _add(n: String, p: Vector3, tag: String) -> void:
	var b := Ink.button(n + (" (" + tag + ")" if tag != "" else ""), _chosen.bind(n.trim_prefix("? "), p, not n.begins_with("? ")), 16); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; _side.add_child(b); var on := func() -> void: _pick = {"p": p, "n": n.trim_prefix("? ")}; _to = flat(p)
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


func _here() -> Vector3: return Game.hero.global_position if not Game.hero.indoors else Plan.PLACES[Game.places.room.place].pos


func _process(dt: float) -> void:
	super(dt); _t += dt
	if _area.size.x > 10.0:
		if _mid == Vector2.INF: _mid = flat(_here())
		if Game.pad:
			var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if v.length() > .2: _mid += v * dt * 420.0 / _zoom; _to = Vector2.INF
			var k := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT); if absf(k) > .15: _want = clampf(_want * (1.0 + k * dt * 1.8), 1.0, 6.0)
		if _to != Vector2.INF: _mid = _mid.lerp(_to, 1.0 - exp(-7.0 * dt))
		_zoom = lerpf(_zoom, _want, 1.0 - exp(-12.0 * dt)); var half := _area.size * .5 / _zoom; _mid = _mid.clamp(half, _area.size - half)
	_area.queue_redraw()


## World to the unzoomed map. The countryside is squeezed so both ends fit.
func flat(p: Vector3) -> Vector2:
	var s := _area.size; var cw := s.x * .66; var x := s.x - cw + (p.x + 925.0) / (1900.0) * (cw - 14) if p.x > -925.0 else (p.x + 6100.0) / 5175.0 * (s.x - cw)
	return Vector2(x, s.y * .46 + p.z / 1500.0 * s.y * .52)


func at(p: Vector3) -> Vector2: return (flat(p) - _mid) * _zoom + _area.size * .5


func _tap(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		if _held: _moved += e.relative.length(); _mid -= e.relative / _zoom; _to = Vector2.INF
	elif e is InputEventMagnifyGesture: _want = clampf(_want * e.factor, 1.0, 6.0)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: _want = minf(_want * 1.2, 6.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: _want = maxf(_want / 1.2, 1.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed: _held = true; _moved = 0.0
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_held = false; if _moved > 12.0: return
			var hit := _under(e.position, 28.0); if not hit.is_empty(): _chosen(hit[0], hit[1], not hit[0] in Plan.SIGHTS or hit[0] in Game.s.cards)


func _under(p: Vector2, r: float) -> Array:
	var best := r; var hit := []
	for q: Array in _all(): var d: float = at(q[1]).distance_to(p); if d < best: best = d; hit = q
	return hit


func _all() -> Array:
	var a := []; for id: String in Plan.PLACES: a.append([Plan.PLACES[id].name, Plan.PLACES[id].pos])
	for n: String in Plan.SIGHTS: a.append([n, Plan.SIGHTS[n]])
	return a


func _box(a: Vector3, b: Vector3) -> Rect2: var p := at(a); return Rect2(p, at(b) - p)


func _paint() -> void:
	var A := _area; var s := A.size; if _mid == Vector2.INF: return
	var sea := Color("5fb4c4"); A.draw_rect(Rect2(Vector2.ZERO, s), sea); var z := _zoom; var u := (at(Vector3(88, 0, 0)) - at(Vector3.ZERO)).x; var v := (at(Vector3(0, 0, 88)) - at(Vector3.ZERO)).y; var seen := Rect2(Vector2.ZERO, s).grow(40)
	for i in 70:      # little waves
		var w := Vector3(-900 + fmod(i * 337.0, 1900.0), 0, -1500 + fmod(i * 571.0, 3200.0)); var q := at(w); if seen.has_point(q): A.draw_polyline(PackedVector2Array([q + Vector2(-9, 0), q + Vector2(-4, -4), q, q + Vector2(5, -4), q + Vector2(10, 0)]), Color("a6dde4"), 2.0, true)
	# the country: hills, woods and the road
	var land := at(Vector3(-925, 0, 0)).x; var left := at(Vector3(-6100, 0, 0)).x; A.draw_rect(Rect2(0, 0, land + 5, s.y), Ink.LINE); A.draw_rect(Rect2(0, 0, land, s.y), Color("a9c878"))
	for i in 34:
		var q := (Vector2(8 + fmod(i * 97.0, s.x * .34 - 24.0), fmod(i * 61.0 + 13.0, s.y)) - _mid) * z + s * .5; if not seen.has_point(q): continue
		if i % 5 == 0: A.draw_colored_polygon(PackedVector2Array([q + Vector2(-17, 8), q + Vector2(-2, -14), q + Vector2(6, -5), q + Vector2(16, 8)]), Color("8fae62")); A.draw_polyline(PackedVector2Array([q + Vector2(-17, 8), q + Vector2(-2, -14), q + Vector2(6, -5), q + Vector2(16, 8)]), Color("5f7f46"), 2.5, true)
		else: _tree(q, 6.0 + i % 3)
	A.draw_line(at(Vector3(-6100, 0, 44)), at(Vector3(-925, 0, 44)), Ink.LINE, 11); A.draw_line(at(Vector3(-6100, 0, 44)), at(Vector3(-925, 0, 44)), Color("4a4364"), 7); A.draw_dashed_line(at(Vector3(-6100, 0, 44)), at(Vector3(-925, 0, 44)), Ink.SUN, 2, 9)
	for i: Array in Plan.ISLES: var q := at(Vector3(i[0], 0, i[1])); var r: float = i[2] / 1500.0 * s.y * .52 * z; A.draw_circle(q, r + 7, Color("a6dde4")); A.draw_circle(q, r + 3, Ink.LINE); A.draw_circle(q, r, Color("8fc06a")); _tree(q - Vector2(r * .3, 0), 6)
	# the city, a coloured tile for every block
	var town := _box(Vector3(-925, 0, -748), Vector3(925, 0, 748)); A.draw_rect(town.grow(9), Color("a6dde4")); A.draw_rect(town.grow(5), Ink.LINE); A.draw_rect(town, Color("4a4364"))
	for i in range(-Plan.NX, Plan.NX + 1):
		for j in range(-Plan.NZ, Plan.NZ + 1):
			var b := Vector2i(i, j); var c := at(Plan.block_center(b)); if not seen.grow(u).has_point(c): continue
			var k := Plan.district(b); var g := .5 if k == "river" else .41; var r := Rect2(c - Vector2(u, v) * g, Vector2(u, v) * g * 2); var col := Color(GROUND.get(k, "f6dc9a"))
			A.draw_rect(r, col)
			if k == "river": continue
			if k in ["park", "memorial", "quad"]: for t in 5: _tree(r.position + Vector2(fmod(t * 37.0 + i * 11, 80.0) / 80.0, fmod(t * 53.0 + j * 17, 80.0) / 80.0) * r.size * .8 + r.size * .1, 1.6 + z * 1.1)
			else: A.draw_rect(Rect2(r.position + Vector2(0, r.size.y * .72), Vector2(r.size.x, r.size.y * .28)), col.darkened(.13)); if (i * 7 + j * 13) % 4 == 0: A.draw_rect(Rect2(r.position + r.size * Vector2(.16, .14), r.size * Vector2(.30, .40)), col.lightened(.28))
	for zz: float in Plan.BRIDGES: A.draw_line(at(Vector3(392, 0, zz)), at(Vector3(488, 0, zz)), Ink.LINE, 4 + z * 2.2); A.draw_line(at(Vector3(394, 0, zz)), at(Vector3(486, 0, zz)), Color("f2703a"), 1 + z * 2.0)
	if z > 2.6:      # near enough to read the street signs
		for i in range(-Plan.NX - 1, Plan.NX + 1): var x := at(Vector3(44 + 88 * i, 0, 0)).x; if x > 70 and x < s.x - 20: Ink.text(A, Vector2(x, 24), Plan.AVENUES[clampi(i + Plan.NX + 1, 0, 21)], 14, Color("fffaf0"), false, 6, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		for j in range(-Plan.NZ - 1, Plan.NZ + 1): var y := at(Vector3(0, 0, 44 + 88 * j)).y; if y > 110 and y < s.y - 60: Ink.text(A, Vector2(8, y + 5), Plan.STREETS[clampi(j + Plan.NZ + 1, 0, 17)], 14, Color("fffaf0"), false, 6, Ink.LINE)
	for t: Array in [["DOWNTOWN", Vector3(0, 0, 90)], ["HARBORVIEW", Vector3(700, 0, -230)], ["UNIVERSITY HILL", Vector3(-560, 0, -430)], ["LANTERN ROW", Vector3(88, 0, 205)], ["THE DOCKS", Vector3(640, 0, 480)], ["FOUNDERS PARK", Vector3(0, 0, -560)], ["TAMARACK", Vector3(-5450, 0, -230)], ["ROUTE 44", Vector3(-3300, 0, -40)], ["THE BAY", Vector3(700, 0, 1050)]]: Ink.text(A, at(t[1]), t[0], int(14 + z * 3.0), Color("fffaf0"), true, 9, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	# where you can go
	for i in Races.RUNS.size(): var q := at(Races.RUNS[i].at); A.draw_arc(q, 7, 0, TAU, 20, Ink.LINE, 6, true); A.draw_arc(q, 7, 0, TAU, 20, Color("b8a8f0"), 3, true)
	for n: String in Plan.SIGHTS:
		var q := at(Plan.SIGHTS[n]); var got: bool = n in Game.s.cards; _badge(q, 10.5, Color("8fdbe0") if got else Color("fffaf0"))
		if got: _icon("camera", q, 6.5)
		else: Ink.text(A, q + Vector2(0, 7), "?", 19, Ink.RED, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	for id: String in Plan.PLACES: var d: Dictionary = Plan.PLACES[id]; var q := at(d.pos); _badge(q, 14.0 if id == Game.s.home else 12.5, Color(KIND[d.icon][1]) if d.icon != "home" or id == Game.s.home else Color("9ccac6")); _icon(d.icon, q, 7.5)
	var g := Goals.now(); if g.has("pos") and not Game.director.now: var q := at(g.pos); Ink.burst(A, q - Vector2(0, 24 + absf(sin(_t * 4)) * 5), 11, Ink.SUN, 8, .2)
	if Game.director.now: var q := at(Game.director.now.pos); Ink.burst(A, q, 19 + sin(_t * 6) * 4, Ink.RED, 9, _t); Ink.text(A, q + Vector2(0, 8), "!", 23, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	var tip := _under(_mouse, 22.0); if tip.is_empty() and _pick.has("p"): tip = [_pick.n, _pick.p]
	if not tip.is_empty(): A.draw_arc(at(tip[1]), 19 + sin(_t * 8) * 2, 0, TAU, 24, Ink.RED, 5, true)
	var me := at(_here()); var f := Vector2(0, -1).rotated(-Game.hero.yaw)
	for q: Array in [[1.0, Ink.LINE], [.66, Ink.RED]]: A.draw_colored_polygon(PackedVector2Array([me + f * 19 * q[0], me + f.rotated(2.45) * 16 * q[0], me - f * 5 * q[0], me + f.rotated(-2.45) * 16 * q[0]]), q[1])
	if z > 2.1 or not tip.is_empty():      # names
		for q: Array in _all() if z > 2.1 else [tip]: var c := at(q[1]); if seen.has_point(c) and (tip.is_empty() or q[0] != tip[0]): _name(q[0], c, false)
		if not tip.is_empty(): _name(tip[0], at(tip[1]), true)
	# the key, and which way is up
	var lx := 14.0; var ly := s.y - 24.0; A.draw_rect(Rect2(0, s.y - 46, s.x, 46), Color(Ink.LINE, .86))
	for k: Array in [["star", "f2b632", "Work"], ["home", "2f8f8a", "Home"], ["suit", "c8407a", "Suits"], ["camera", "8fdbe0", "Sight"], ["?", "fffaf0", "Not found yet"], ["o", "b8a8f0", "Sky run"], ["!", "d9483b", "Emergency"]]:
		var c := Vector2(lx + 12, ly)
		if k[0] == "o": A.draw_arc(c, 7, 0, TAU, 20, Color(k[1]), 3.5, true)
		elif k[0] in ["?", "!"]: A.draw_circle(c, 10, Color(k[1])); Ink.text(A, c + Vector2(0, 7), k[0], 19, Ink.RED if k[0] == "?" else Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		else: A.draw_circle(c, 11, Color(k[1])); _icon(k[0], c, 6.5)
		Ink.text(A, c + Vector2(17, 7), k[2], 17, Color("fffaf0")); lx += 44.0 + Ink.width(k[2], 17)
	var o := Vector2(s.x - 44, 48); A.draw_circle(o, 31, Ink.LINE); A.draw_circle(o, 27, Color("fffaf0")); for i in 4: var d := Vector2.UP.rotated(i * PI * .5); var e := d.orthogonal() * 8.0; A.draw_colored_polygon(PackedVector2Array([o + d * 23, o + e, o - e]), Ink.RED if i == 0 else Color("c9bfa8"))
	Ink.text(A, o + Vector2(0, -28), "N", 19, Color("fffaf0"), true, 7, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER); A.draw_rect(Rect2(Vector2.ZERO, s), Ink.LINE, false, 5)


func _name(n: String, c: Vector2, hot: bool) -> void:
	var w := Ink.width(n, 17) + 14.0; var r := Rect2(c + Vector2(-w * .5, 17), Vector2(w, 25)); r.position.x = clampf(r.position.x, 4, _area.size.x - w - 4); _area.draw_rect(r.grow(2.5), Ink.LINE); _area.draw_rect(r, Ink.SUN if hot else Ink.PAPER); Ink.text(_area, r.position + Vector2(7, 19), n, 17)


func _tree(q: Vector2, r: float) -> void: _area.draw_circle(q, r + 1.4, Color("3f6a3c")); _area.draw_circle(q - Vector2(r, r) * .16, r * .8, Color("74a858"))
func _badge(q: Vector2, r: float, k: Color) -> void: _area.draw_circle(q + Vector2(2, 3), r + 2.5, Color(Ink.LINE, .45)); _area.draw_circle(q, r + 2.5, Ink.LINE); _area.draw_circle(q, r, k)


## Pictograms, drawn in a box r out from the middle.
func _icon(k: String, q: Vector2, r: float) -> void:
	var A := _area; var w := Color("fffaf0"); var n := Ink.LINE
	var poly := func(p: Array, c: Color) -> void:
		var a := PackedVector2Array(); for i in p.size() / 2: a.append(q + Vector2(p[i * 2], p[i * 2 + 1]) * r)
		A.draw_colored_polygon(a, c)
	match k:
		"star":
			var a := PackedVector2Array(); for i in 10: a.append(q + Vector2.UP.rotated(i * PI / 5.0) * r * (1.15 if i % 2 == 0 else .48))
			A.draw_colored_polygon(a, n)
		"home": poly.call([-1.1, 0, 0, -1.05, 1.1, 0], w); poly.call([-.75, -.05, .75, -.05, .75, .95, -.75, .95], w); poly.call([-.22, .3, .22, .3, .22, .95, -.22, .95], n)
		"book": poly.call([-1.05, -.7, 0, -.45, 0, .85, -1.05, .6], n); poly.call([1.05, -.7, .12, -.45, .12, .85, 1.05, .6], n)
		"suit": poly.call([-.9, -.8, .9, -.8, 1.05, 1.0, 0, .55, -1.05, 1.0], w); poly.call([-.5, -.8, .5, -.8, 0, -.2], n)
		"bank": poly.call([-1.1, -.3, 0, -1.0, 1.1, -.3], w); poly.call([-1.0, .7, 1.0, .7, 1.0, 1.0, -1.0, 1.0], w); for x: float in [-.7, 0.0, .7]: poly.call([x - .16, -.2, x + .16, -.2, x + .16, .6, x - .16, .6], w)
		"med": poly.call([-.32, -1, .32, -1, .32, 1, -.32, 1], w); poly.call([-1, -.32, 1, -.32, 1, .32, -1, .32], w)
		"badge": poly.call([-.9, -.7, 0, -1.05, .9, -.7, .8, .3, 0, 1.1, -.8, .3], w); poly.call([-.35, -.2, .35, -.2, 0, .45], n)
		"bus": poly.call([-.95, -.85, .95, -.85, .95, .7, -.95, .7], w); poly.call([-.7, -.55, .7, -.55, .7, .05, -.7, .05], n); A.draw_circle(q + Vector2(-.5, .8) * r, r * .26, n); A.draw_circle(q + Vector2(.5, .8) * r, r * .26, n)
		"camera": poly.call([-1.05, -.5, -.4, -.5, -.25, -.85, .25, -.85, .4, -.5, 1.05, -.5, 1.05, .75, -1.05, .75], n); A.draw_circle(q + Vector2(0, .1) * r, r * .42, w)
