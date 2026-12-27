class_name Room
extends Node3D
## One interior, built far below the city. Furniture is described here; what it does lives in Places.

const BASE := Vector3(0, -300, 0)
var kind := ""
var place := ""
var size := Vector3(14, 4.2, 10)
var spots: Array = []         # {p, label, id}
var solid: Array = []         # Rect2 on the floor plan
var people := {}              # id -> Person
var door := Vector3(0, 0, 4.2)
var m := Mesher.new()


static func make(p_place: String) -> Room:
	var r := Room.new(); r.place = p_place; r.kind = Plan.PLACES[p_place].room; r.position = BASE
	return r


func _ready() -> void:
	match kind:
		"newsroom": _newsroom()
		"lecture": _lecture()
		"tailor": _tailor()
		"home":
			match place:
				"loft": _loft()
				"penthouse": _penthouse()
				"farmhouse": _farmhouse()
				_: _studio()
	add_child(m.node(true))
	spot(door + Vector3(0, 0, -.2), "Go outside", "exit")
	var who := kind if kind != "home" else place
	for id: String in Folk.ALL:
		var at := Folk.now(id, Game.s.hour)
		if at.is_empty() or at[0] != who: continue
		var w := Person.new(); add_child(w); w.dress(Folk.ALL[id].look); w.free = false; w.position = at[2]; w.yaw = deg_to_rad(at[3]); w.rotation.y = w.yaw; w.state = at[1]; people[id] = w
		w.set_meta("home", at[1]); spot(at[2] + Vector3(0, 0, 1.1 if absf(at[3]) > 90 else -1.1), "Talk to " + (Folk.ALL[id].name as String), "talk:" + id)


func _process(dt: float) -> void:
	for id: String in people:
		var w: Person = people[id]; w.t += dt
		if w.has_meta("home") and w.state != w.get_meta("home") and w.t > 4.0: w.state = w.get_meta("home")
		w.animate(dt, 0.0)


# ------------------------------------------------------------------ used by the hero and camera
func keep_in(p: Vector3) -> Vector3:
	var q := p - BASE
	q.x = clampf(q.x, -size.x * .5 + .5, size.x * .5 - .5); q.z = clampf(q.z, -size.z * .5 + .5, size.z * .5 - .5); q.y = maxf(q.y, 0.0)
	for r: Rect2 in solid:
		var g := r.grow(.32)
		if q.y < 1.0 and g.has_point(Vector2(q.x, q.z)):
			var l := q.x - g.position.x; var rr := g.end.x - q.x; var t := q.z - g.position.y; var b := g.end.y - q.z; var k := minf(minf(l, rr), minf(t, b))
			if k == l: q.x = g.position.x
			elif k == rr: q.x = g.end.x
			elif k == t: q.z = g.position.y
			else: q.z = g.end.y
	return q + BASE


func camera_fit(at: Vector3, focus: Vector3) -> Vector3:
	var a := focus - BASE; var d := at - focus; var k := 1.0; var h := size * .5 - Vector3(.3, 0, .3)
	if absf(d.x) > .001: k = minf(k, ((h.x if d.x > 0 else -h.x) - a.x) / d.x)
	if absf(d.z) > .001: k = minf(k, ((h.z if d.z > 0 else -h.z) - a.z) / d.z)
	if absf(d.y) > .001: k = minf(k, ((size.y - .25 if d.y > 0 else .3) - a.y) / d.y)
	return focus + d * maxf(k, .12)


func nearest(p: Vector3) -> Dictionary:
	var best := {}; var bd := 1.9
	for s: Dictionary in spots:
		var d := Vector2(p.x - BASE.x - s.p.x, p.z - BASE.z - s.p.z).length()
		if d < bd: bd = d; best = s
	return best


# ------------------------------------------------------------------ building blocks
func spot(p: Vector3, label: String, id: String) -> void: spots.append({"p": p, "label": label, "id": id})
func c(h: String, k := Mesher.PLAIN) -> Color: return Mesher.col(h, k)
func bx(p: Vector3, s: Vector3, h: String, k := Mesher.PLAIN) -> void: m.box(p, s, c(h, k))


func item(p: Vector3, s: Vector3, h: String, blocks := true) -> void:
	bx(p, s, h)
	if blocks: solid.append(Rect2(p.x - s.x * .5, p.z - s.z * .5, s.x, s.z))


func put(nm: String, p: Vector3, yaw := 0.0, sc := 1.0, block := Vector2.ZERO) -> void:
	m.put(nm, p, yaw, sc)
	if block != Vector2.ZERO: solid.append(Rect2(p.x - block.x * .5, p.z - block.y * .5, block.x, block.y))


func words(t: String, p: Vector3, yaw: float, px: int, k := "fffaf0", outline := 14, loud := true) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Ink.loud() if loud else Ink.plain(); l.font_size = px; l.pixel_size = .005; l.modulate = Color(k); l.outline_modulate = Ink.LINE; l.outline_size = outline; l.position = p; l.rotation.y = deg_to_rad(yaw); l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.double_sided = false; add_child(l); return l


## Floor, ceiling and four walls with a skirting band.
func shell(s: Vector3, floor_: String, wall: String, trim: String, band := 1.1, brick := false) -> void:
	size = s; door = Vector3(0, 0, s.z * .5 - .9); var w := s.x; var d := s.z; var h := s.y; var kd := Mesher.BRICK if brick else Mesher.PLAIN
	bx(Vector3(0, -.2, 0), Vector3(w + .6, .2, d + .6), floor_); m.under(Vector3(0, h, 0), Vector2(w, d), c("f3e8d2"))
	for i in int(w): if i % 2 == 0: bx(Vector3(-w * .5 + i + .5, 0, 0), Vector3(.02, .012, d), trim)
	for q: Array in [[Vector3(0, 0, -d * .5 - .15), Vector3(w + .6, h, .3)], [Vector3(-w * .5 - .15, 0, 0), Vector3(.3, h, d)], [Vector3(w * .5 + .15, 0, 0), Vector3(.3, h, d)], [Vector3(0, 0, d * .5 + .15), Vector3(w + .6, h, .3)]]:
		bx(q[0], q[1], wall, kd)
	for z: float in [-1.0, 1.0]: bx(Vector3(0, 0, z * (d * .5 - .04)), Vector3(w, band, .08), trim); bx(Vector3(0, h - .3, z * (d * .5 - .06)), Vector3(w, .3, .12), trim)
	for x: float in [-1.0, 1.0]: bx(Vector3(x * (w * .5 - .04), 0, 0), Vector3(.08, band, d), trim); bx(Vector3(x * (w * .5 - .06), h - .3, 0), Vector3(.12, .3, d), trim)
	bx(Vector3(0, 0, d * .5 - .06), Vector3(1.5, 2.6, .14), "3b3550"); bx(Vector3(0, 0, d * .5 - .1), Vector3(1.2, 2.4, .14), "c8402f"); bx(Vector3(.42, 1.1, d * .5 - .2), Vector3(.1, .1, .1), "f2b632"); words("EXIT", Vector3(0, 2.9, d * .5 - .12), 180, 60, "ffd23f")


## A window on the back wall with a skyline behind it.
func window(x: float, y: float, w: float, h: float, z := INF, side := 0) -> void:
	var zz := -size.z * .5 + .02 if z == INF else z; var night: bool = Game.s.hour < 6.5 or Game.s.hour > 19.0
	var at := func(p: Vector3, s: Vector3, k: Color) -> void:
		if side == 0: m.box(p, s, k)
		else: m.box(Vector3(side * (size.x * .5 - .02 - (p.z - zz)), p.y, p.x), Vector3(s.z, s.y, s.x), k)
	at.call(Vector3(x, y, zz), Vector3(w + .3, h + .3, .06), c("3b3550")); at.call(Vector3(x, y + .15, zz + .03), Vector3(w, h, .06), c("26305f" if night else "9fdbe6", Mesher.GLOW))
	var r := RandomNumberGenerator.new(); r.seed = int(x * 31 + w * 7 + place.hash()); var q := x - w * .5
	if place != "farmhouse":
		while q < x + w * .5 - .15:
			var bw := minf(r.randf_range(.25, .6), x + w * .5 - q); var bh := r.randf_range(.2, .75) * h
			at.call(Vector3(q + bw * .5, y + .15, zz + .05), Vector3(bw, bh, .06), c("4a4a80" if night else ["6f9fb4", "e0a890", "8a86c0"][r.randi() % 3], Mesher.GLOW))
			if night: for i in 3: at.call(Vector3(q + r.randf_range(.08, maxf(bw - .08, .09)), y + .2 + r.randf() * bh * .8, zz + .09), Vector3(.05, .07, .02), c("ffd35c", Mesher.GLOW))
			q += bw
	else: at.call(Vector3(x, y + .15, zz + .05), Vector3(w, h * .35, .06), c("3f6a4a" if night else "9fc060", Mesher.GLOW))
	at.call(Vector3(x, y + .15, zz + .1), Vector3(.08, h, .06), c("f6ecd4")); at.call(Vector3(x, y + .15 + h * .5, zz + .1), Vector3(w, .07, .06), c("f6ecd4")); at.call(Vector3(x, y, zz + .14), Vector3(w + .4, .12, .28), c("f6ecd4"))


func lamp(p: Vector3, k := "ffe0a0") -> void: bx(Vector3(p.x, p.y, p.z), Vector3(.03, size.y - p.y, .03), "3b3550"); bx(p - Vector3(0, .22, 0), Vector3(.7, .24, .7), "e8a33a"); bx(p - Vector3(0, .26, 0), Vector3(.5, .05, .5), k, Mesher.GLOW)
func rug(p: Vector3, w: float, d: float, k: String, k2: String) -> void: bx(p, Vector3(w, .02, d), k2); bx(p, Vector3(w - .3, .03, d - .3), k)


func desk(p: Vector3, k := "b9793a", screen := true) -> void:
	item(p, Vector3(1.7, .06, .8), k, false); bx(p + Vector3(0, .72, 0), Vector3(1.7, .07, .8), k); solid.append(Rect2(p.x - .85, p.z - .4, 1.7, .8))
	for x: float in [-.72, .72]: bx(p + Vector3(x, 0, 0), Vector3(.18, .72, .7), "7a4e2a")
	if screen: bx(p + Vector3(0, .79, -.15), Vector3(.12, .16, .1), "3b3550"); bx(p + Vector3(0, .92, -.15), Vector3(.72, .46, .08), "3b3550"); bx(p + Vector3(0, .95, -.10), Vector3(.64, .38, .02), "8fdbe0", Mesher.GLOW); bx(p + Vector3(0, .79, .14), Vector3(.5, .03, .18), "e9e4d6")
	bx(p + Vector3(.55, .79, .1), Vector3(.28, .04, .34), "fffaf0"); bx(p + Vector3(-.6, .79, .1), Vector3(.1, .13, .1), "d9483b")


func chair(p: Vector3, k := "c8402f") -> void: bx(p + Vector3(0, .42, 0), Vector3(.5, .08, .5), k); bx(p + Vector3(0, .5, .24), Vector3(.5, .55, .07), k); bx(p, Vector3(.08, .42, .08), "3b3550"); bx(p, Vector3(.46, .05, .46), "3b3550")


func bed(p: Vector3, k: String, big := false) -> void:
	var w := 1.9 if big else 1.2; item(p, Vector3(w, .38, 2.2), "8a5a3a"); bx(p + Vector3(0, .38, 0), Vector3(w - .06, .2, 2.12), "fffaf0"); bx(p + Vector3(0, .5, .35), Vector3(w + .04, .12, 1.5), k); bx(p + Vector3(0, 0, -1.12), Vector3(w + .1, 1.05, .12), "8a5a3a")
	for i in (2 if big else 1): bx(p + Vector3((i - .5) * .9 if big else 0.0, .56, -.78), Vector3(.72, .16, .42), "e9f2f0")


func wardrobe(p: Vector3, k := "8a5a3a") -> void:
	item(p, Vector3(1.8, 2.3, .7), k)
	for x: float in [-.45, .45]: bx(p + Vector3(x, .12, .34), Vector3(.82, 2.05, .05), "a87348"); bx(p + Vector3(x * .2, 1.1, .39), Vector3(.05, .25, .05), "f2b632")
	bx(p + Vector3(.7, 2.3, 0), Vector3(.5, .25, .5), "d9a05b")


func kitchen(p: Vector3, w := 3.2, k := "2f8f8a") -> void:
	item(p, Vector3(w, .86, .7), k); bx(p + Vector3(0, .86, 0), Vector3(w + .06, .08, .76), "fffaf0")
	bx(p + Vector3(-w * .5 + .5, 0, .02), Vector3(.8, 1.95, .74), "e9e4d6"); bx(p + Vector3(-w * .5 + .22, 1.0, .42), Vector3(.06, .5, .05), "9a94a6")
	bx(p + Vector3(w * .5 - .7, .94, .02), Vector3(.62, .03, .5), "3b3550"); for i in 4: bx(p + Vector3(w * .5 - .85 + (i % 2) * .3, .97, -.1 + (i / 2) * .25), Vector3(.18, .02, .18), "d9483b")
	bx(p + Vector3(w * .5 - .85, .99, .15), Vector3(.24, .18, .24), "9aa0ae"); bx(p + Vector3(.35, 1.75, -.18), Vector3(w - 1.4, .7, .36), k)


func plant(p: Vector3) -> void:
	bx(p, Vector3(.4, .4, .4), "d8662f")
	for i in 7: var a := i * .9; m.beam(p + Vector3(0, .4, 0), p + Vector3(cos(a) * .42, .9 + (i % 3) * .22, sin(a) * .42), .09, c("4f9a4a" if i % 2 else "2f7a4a"))


func shelf(p: Vector3, w := 1.6, yaw := 0.0) -> void:
	var s := Vector3(w, 2.0, .36) if yaw == 0.0 else Vector3(.36, 2.0, w); item(p, s, "7a4e2a"); var r := RandomNumberGenerator.new(); r.seed = int(p.x * 13 + p.z * 7)
	for j in 4:
		var x := -w * .5 + .1
		while x < w * .5 - .15:
			var bw := r.randf_range(.05, .11); var h := r.randf_range(.24, .38); var o := Vector3(x + bw * .5, .12 + j * .47, .16) if yaw == 0.0 else Vector3(.16 * signf(-p.x), .12 + j * .47, x + bw * .5)
			bx(p + o, Vector3(bw, h, .1) if yaw == 0.0 else Vector3(.1, h, bw), ["d9483b", "2f8f8a", "f2b632", "35507a", "e9e4d6", "8a4f9f"][r.randi() % 6]); x += bw + .012


func frame(p: Vector3, w: float, h: float, k: String, t := "", yaw := 0.0) -> void:
	var s := Vector3(w, h, .05) if yaw == 0.0 or yaw == 180.0 else Vector3(.05, h, w); bx(p, s + Vector3(.08, .08, .08) * Vector3(1 if s.x > .1 else 0, 1, 1 if s.z > .1 else 0), "3b3550"); bx(p + Basis(Vector3.UP, deg_to_rad(yaw)).z * .03 + Vector3(0, .04, 0), s, k)
	if t != "": var l := words(t, p + Basis(Vector3.UP, deg_to_rad(yaw)).z * .07 + Vector3(0, h * .5 + .04, 0), yaw, 30, "26202f", 0); l.width = w * 180; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.line_spacing = -8


# ------------------------------------------------------------------ the rooms
func _newsroom() -> void:
	shell(Vector3(17, 5, 12), "6f5f7a", "f2b95a", "2f6f78")
	for i in 5: window(-6.4 + i * 3.2, 1.5, 2.6, 2.6)
	words("DAILY STAR", Vector3(0, 4.55, -5.82), 0, 150, "ffd23f", 30); words("ALL THE CITY, ALL THE TIME", Vector3(-8.44, 4.2, 0), 90, 70, "fffaf0")
	for i in 3:
		for j in 2:
			var p := Vector3(-5.8 + i * 2.5, 0, -.1 + j * 2.6); desk(p, ["b9793a", "a86a34", "c98a4a"][i]); chair(p + Vector3(0, 0, .75), ["2f8f8a", "c8402f", "3a5f9a"][(i + j) % 3])
	spot(Vector3(-5.8, 0, 3.6), "Write tomorrow's headline", "headline")
	bx(Vector3(-5.8, .95, 2.42), Vector3(.5, .2, .03), "ffd23f"); words((Game.s.name as String).split(" ")[0].to_upper(), Vector3(-5.8, 1.05, 2.2), 0, 34, "26202f", 0)
	desk(Vector3(4.6, 0, -1.4), "7a3a2a"); item(Vector3(6.9, 0, -3.6), Vector3(1.0, 1.4, 1.0), "9aa0ae"); bx(Vector3(6.9, 1.4, -3.6), Vector3(.7, .3, .7), "5a6070")
	for z: float in [-3.7, .8]: bx(Vector3(2.7, 0, z), Vector3(.1, 1.0, 2.4), "2f6f78"); bx(Vector3(2.7, 1.0, z), Vector3(.04, 1.6, 2.4), "8fd3e0", Mesher.GLASS)
	words("CITY EDITOR", Vector3(4.6, 3.6, -3.2), 0, 60, "ffd23f")
	item(Vector3(7.7, 0, 3.0), Vector3(.9, .9, 2.2), "8a5a3a"); bx(Vector3(7.7, .9, 2.6), Vector3(.5, .6, .5), "3b3550"); bx(Vector3(7.45, 1.0, 2.6), Vector3(.1, .2, .2), "d9483b", Mesher.GLOW); spot(Vector3(6.7, 0, 2.8), "Coffee, $4", "coffee"); words("COFFEE", Vector3(8.42, 2.4, 3.0), -90, 60, "fffaf0")
	shelf(Vector3(-7.9, 0, -3.8), 1.0); plant(Vector3(7.9, 0, 5.2)); plant(Vector3(-7.9, 0, 5.2)); for x: float in [-5.0, 0.0, 5.0]: lamp(Vector3(x, 3.6, 1.0))
	# front pages you made
	var f: Array = Game.s.fronts
	for i in 4:
		var t := ["BRIDGE HOLDS", "RAVENS WIN AGAIN", "WHO IS THE FLIER?", "RENT UP, CITY DOWN"][i] as String
		if i < f.size(): t = Headlines.auto(f[i])
		frame(Vector3(-4.6 + i * 1.7, 1.6, 5.9), 1.15, 1.5, "f3ead2", t, 180.0)


func _lecture() -> void:
	shell(Vector3(15, 5.4, 12), "a8794a", "cfe0d0", "5b6b4a")
	bx(Vector3(-.6, 1.2, -5.9), Vector3(7.6, 2.5, .1), "7a4e2a"); bx(Vector3(-.6, 1.3, -5.84), Vector3(7.3, 2.3, .1), "24564a")
	words("F = m a\nweight of one (1) bus: 12,000 kg\nwho stopped it? show your work", Vector3(-.6, 2.5, -5.76), 0, 62, "f2f5e6", 0, false)
	bx(Vector3(-.5, 0, -4.6), Vector3(9, .25, 2.4), "8a5a3a"); item(Vector3(-3.2, 0, -4.2), Vector3(1.0, 1.35, .7), "7a3a2a"); words("M U", Vector3(-3.2, 1.0, -3.82), 0, 60, "ffd23f")
	for j in 3:
		for i in 4:
			var p := Vector3(-4.6 + i * 3.1, 0, -.6 + j * 1.9)
			if i == 3 and j == 2: continue
			desk(p, "c98a4a", false); chair(p + Vector3(0, 0, .75), "35507a")
	window(5.6, 1.6, 2.4, 2.6); window(0, 1.6, 2.6, 2.4, INF, -1); window(3.4, 1.6, 2.6, 2.4, INF, -1); shelf(Vector3(7.2, 0, -2.0), 2.4, 90.0); shelf(Vector3(7.2, 0, 1.2), 2.4, 90.0); plant(Vector3(-6.8, 0, -5.2)); for x: float in [-4.0, 0.0, 4.0]: lamp(Vector3(x, 4.2, 1.0))
	bx(Vector3(4.9, 0, -4.6), Vector3(.9, .9, .9), "3b3550"); bx(Vector3(4.9, .9, -4.6), Vector3(.12, .8, .12), "9aa0ae"); bx(Vector3(5.1, 1.6, -4.6), Vector3(.7, .1, .1), "f2703a"); solid.append(Rect2(4.4, -5.1, 1, 1))
	spot(Vector3(-1.5, 0, .75), "Take your seat for class", "class"); words("STRUCTURES AND FORCES", Vector3(-7.44, 4.6, 1.2), 90, 70, "ffd23f")


func _tailor() -> void:
	shell(Vector3(12, 4.4, 10), "7a4e5a", "e8cfa0", "2f5f5a")
	words("THIMBLE & RIVET", Vector3(0, 3.75, -4.86), 0, 110, "ffd23f", 24); words("alterations, repairs, no questions", Vector3(0, 3.15, -4.86), 0, 44, "fffaf0", 12, false)
	item(Vector3(3.2, 0, -1.0), Vector3(3.2, 1.0, .7), "7a3a2a"); bx(Vector3(3.2, 1.0, -1.0), Vector3(3.3, .07, .8), "e9e4d6"); bx(Vector3(4.2, 1.07, -1.0), Vector3(.5, .36, .24), "26202f"); bx(Vector3(3.95, 1.4, -1.0), Vector3(.12, .12, .2), "f2b632")
	rug(Vector3(-1.4, 0, 1.0), 5.4, 3.6, "c23b5a", "ffd23f"); spot(Vector3(3.2, 0, .2), "Shop for suits", "shop"); spot(Vector3(5.0, 0, .3), "Repairs", "repair")
	for i in 8: bx(Vector3(-5.6, .3 + (i / 4) * 1.4, -3.4 + (i % 4) * .8), Vector3(.5, .5, .62), ["d9483b", "2f8f8a", "f2b632", "8a4f9f", "35507a", "e87f3a", "5f8f4a", "c23b5a"][i])
	bx(Vector3(-5.65, 0, -2.2), Vector3(.6, 3.0, 3.4), "7a4e2a"); solid.append(Rect2(-6, -4, .8, 3.6))
	window(-3.5, 1.2, 2.2, 1.7); window(0, 1.4, 3, 2.2, INF, 1); lamp(Vector3(3.2, 3.2, -1)); lamp(Vector3(-2, 3.2, 1)); plant(Vector3(5.4, 0, 4.4))
	# three suits on stands: the next ones you could buy
	var order: Array = Rules.suits().order; var i := 0
	for id: String in order:
		if id in Game.s.owned or i >= 4 or Rules.suits().suits[id].get("reward", false): continue
		var p := Vector3(-3.8 + i * 1.7, 0, -2.4); var su: Dictionary = Rules.suits().suits[id]; bx(p, Vector3(1.1, .22, 1.1), "3b3550"); solid.append(Rect2(p.x - .55, p.z - .55, 1.1, 1.1))
		var r := Rig.new(); add_child(r); r.position = p + Vector3(0, .22, 0); r.rotation.y = PI; r.setup("hm" if i % 2 == 0 else "hf", Parts.hero({"skin": i + 1, "hair": "none"}, su, true)); Poses.akimbo(r, i); r.commit(1, 99)
		words("%s\n$%d" % [su.name, su.price], p + Vector3(0, 2.45, .2), 0, 44, "fffaf0"); i += 1


func _home_common(bedp: Vector3, bedk: String, ward: Vector3, deskp: Vector3, kit: Vector3, big := false) -> void:
	bed(bedp, bedk, big); wardrobe(ward); desk(deskp); chair(deskp + Vector3(0, 0, .75)); kitchen(kit)
	spot(bedp + Vector3(1.6 if bedp.x < 0 else -1.6, 0, .3), "Sleep until morning", "sleep"); spot(ward + Vector3(0, 0, 1.1), "Wardrobe", "wardrobe"); spot(deskp + Vector3(1.2, 0, .7), "Desk", "desk"); spot(kit + Vector3(.3, 0, 1.1), "Eat something", "eat")
	# postcards you have found, on a cork board
	bx(deskp + Vector3(0, 1.75, -size.z * .5 - deskp.z + .06), Vector3(2.0, 1.1, .06), "c98a4a")
	for i in Game.s.cards.size(): var o := Vector3(-.8 + (i % 5) * .4, 1.85 + (i / 5) * .32, -size.z * .5 - deskp.z + .1); bx(deskp + o, Vector3(.34, .24, .02), ["8fdbe0", "f2703a", "ffd23f", "a9c46a", "f0a8b0"][i % 5])


func _studio() -> void:
	shell(Vector3(9, 3.4, 8), "a8794a", "c98a80", "7a4e5a", .2, true); _home_common(Vector3(-3.6, 0, -2.5), "2f8f8a", Vector3(3.3, 0, -3.6), Vector3(.7, 0, -3.5), Vector3(-2.6, 0, 3.6))
	solid[-1] = Rect2(-4.2, 3.2, 3.2, .8); spots[-1].p = Vector3(-2.3, 0, 2.5); window(-1.6, 1.2, 1.4, 1.5); window(0, 1.2, 1.5, 1.4, INF, 1); rug(Vector3(0, 0, .4), 3.2, 2.2, "f2b632", "8a4f9f"); lamp(Vector3(0, 2.6, .4))
	frame(Vector3(4.4, 1.3, 2.2), .8, 1.1, "c23b2e", "GO RAVENS", -90.0); plant(Vector3(4.0, 0, 3.2)); bx(Vector3(-4.3, 0, .6), Vector3(.3, .5, 1.0), "d9dde0")


func _loft() -> void:
	shell(Vector3(15, 5, 11), "8a5f42", "c2603f", "3b3550", .15, true); _home_common(Vector3(-6.2, 0, -3.8), "3a5f9a", Vector3(6.2, 0, -5.0), Vector3(3.0, 0, -4.9), Vector3(-4.6, 0, 5.0), true)
	solid[-1] = Rect2(-6.2, 4.5, 3.2, .9); spots[-1].p = Vector3(-4.3, 0, 3.8)
	for i in 3: window(-3.2 + i * 2.1, .8, 1.7, 3.2)
	window(-1, .9, 2.6, 3, INF, 1); window(2.4, .9, 2.6, 3, INF, 1); rug(Vector3(0, 0, .6), 5, 3.4, "2f8f8a", "ffd23f"); item(Vector3(0, 0, 1.6), Vector3(3.0, .45, 1.0), "d9483b"); bx(Vector3(0, .45, 2.0), Vector3(3.0, .5, .3), "c23b2e"); item(Vector3(0, 0, -.2), Vector3(1.4, .4, .7), "7a4e2a")
	desk(Vector3(6.4, 0, 2.6), "8a5a3a", false); bx(Vector3(6.4, .79, 2.6), Vector3(.5, .36, .24), "26202f"); spot(Vector3(5.2, 0, 3.4), "Sewing corner: repair your suit", "repair"); plant(Vector3(-7, 0, 1.2)); plant(Vector3(7, 0, 5)); shelf(Vector3(-7.2, 0, -.6), 2.0, 90.0)
	for x: float in [-4.0, 0.0, 4.0]: lamp(Vector3(x, 3.8, .5))


func _penthouse() -> void:
	shell(Vector3(19, 5.4, 13), "4b3a5e", "e9dfc8", "b98a3e", .12); _home_common(Vector3(-7.8, 0, -4.6), "4b2148", Vector3(8.0, 0, -5.9), Vector3(5.2, 0, -5.8), Vector3(-6.6, 0, 6.0), true)
	solid[-1] = Rect2(-8.2, 5.5, 3.2, .9); spots[-1].p = Vector3(-6.3, 0, 4.8)
	for i in 4: window(-5.2 + i * 2.7, .3, 2.5, 4.4)
	for i in 3: window(-3.6 + i * 3.4, .3, 3.0, 4.4, INF, 1)
	rug(Vector3(0, 0, .8), 7, 4.4, "d98a5b", "fffaf0"); item(Vector3(0, 0, 2.4), Vector3(4.6, .45, 1.1), "2f8f8a"); bx(Vector3(0, .45, 2.8), Vector3(4.6, .5, .3), "24706c"); item(Vector3(0, 0, .3), Vector3(1.8, .35, .9), "f2b632")
	item(Vector3(-8.6, 0, 1.6), Vector3(1.2, .9, 2.0), "26202f"); bx(Vector3(-8.0, .7, 1.6), Vector3(.35, .06, 1.8), "fffaf0"); words("LARKSPUR 47", Vector3(-9.42, 3.6, 1.6), 90, 60, "ffd23f")
	for x: float in [-6.0, 0.0, 6.0]: lamp(Vector3(x, 4.2, .8))
	plant(Vector3(8.8, 0, 5.6)); plant(Vector3(-3.6, 0, -5.8)); spot(Vector3(7.6, 0, 3.4), "Step out onto the roof", "roof"); spot(Vector3(8.0, 0, -2.4), "Suit rack: repair", "repair"); item(Vector3(9.0, 0, -2.4), Vector3(.5, 1.8, 1.4), "3b3550")


func _farmhouse() -> void:
	shell(Vector3(13, 3.8, 10), "b9874f", "f0dca8", "8fb0a0"); _home_common(Vector3(-5.4, 0, -3.4), "d9483b", Vector3(-2.7, 0, -4.6), Vector3(.4, 0, -4.4), Vector3(4.4, 0, -4.4))
	solid[-1] = Rect2(2.8, -4.9, 3.4, .9); spots[-1].p = Vector3(5.4, 0, -3.1); spots[-1].label = "Eat what Ma made"
	window(-3.9, 1.3, 1.3, 1.4, INF, -1); window(.6, 1.3, 1.6, 1.4, INF, -1); window(0, 1.3, 2.0, 1.4, INF, 1); item(Vector3(.4, 0, 0), Vector3(2.4, .06, 1.3), "a8703a", false); bx(Vector3(.4, .74, 0), Vector3(2.4, .08, 1.3), "a8703a"); solid.append(Rect2(-.8, -.65, 2.4, 1.3)); for x: float in [-.7, 1.5]: for z: float in [-.5, .5]: bx(Vector3(x, 0, z), Vector3(.12, .74, .12), "7a4e2a")
	chair(Vector3(.4, 0, 1.15), "8a5a3a"); chair(Vector3(-1.4, 0, .3), "8a5a3a"); bx(Vector3(.4, .82, 0), Vector3(.5, .16, .5), "d98b4a"); bx(Vector3(1.1, .82, .2), Vector3(.3, .03, .3), "fffaf0"); rug(Vector3(.4, 0, 0), 4.4, 3.2, "2f6f78", "e9e4d6"); lamp(Vector3(.4, 2.6, 0))
	frame(Vector3(-6.4, 1.6, 2.8), 1.2, .9, "2b3b5f", "TAMARACK RAVENS", 90.0); item(Vector3(-5.4, 0, 3.6), Vector3(1.5, 1.6, .9), "8f4a33"); bx(Vector3(-5.4, .25, 3.12), Vector3(.8, .7, .1), "f2703a", Mesher.GLOW); shelf(Vector3(6.2, 0, 2.6), 1.8, 90.0); plant(Vector3(5.8, 0, 4.4)); words("HOME SWEET TAMARACK", Vector3(0, 3.1, -4.86), 0, 60, "ffd23f")
