class_name Fronts
## Shopfronts: windows with something in them, real doors, awnings, and the sign band above.

const CASE := ["d9483b", "ffd35c", "2f8f8a", "ff9a5a", "fff3dc", "8a4f9f", "5f9f5a", "3a7fb0", "ff8aa8", "9fd8d0"]
const TRIM := ["efe0c2", "fbf4e4", "4a4460", "cfd8d0", "7a4a2c", "2a3f4a", "5a2a3a", "3f4a3a", "d8c8a8", "2a2438"]
const CANVAS := ["stripe", "plain", "scallop", "dome", "shingle", "steel", "none", "stripe", "scallop", "dome"]
const DARK := "3b3550"

var sg: Signs
var rng: RandomNumberGenerator
var _rot := 0
var jobs: Variant = null       # when this is a list, fronts are noted there and drawn once somebody is near enough to see them


func K(h: String) -> Color: return Mesher.col(h, Mesher.LIT)
func P(h: String) -> Color: return Mesher.col(h)


## How high the ground floor of a building with shops h metres tall reaches; its own windows start here.
static func top(h: float) -> float: return h - .75 + _band(h) + .42
static func _band(h: float) -> float: return clampf(h * .44, 1.6, 2.2)


## Puts off a drawing: what is called with a mesher and args, with the dice set the same every time.
func later(what: Callable, args: Array) -> bool:
	if jobs == null: return false
	(jobs as Array).append([what, args, rng.randi()]); return true


func draw(d: Mesher, job: Array) -> void:
	rng.seed = job[2]; _rot = (job[2] as int) % 97; (job[0] as Callable).callv([d] + (job[1] as Array))


## Shops along one wall. f is the wall's middle at pavement height. lobby names the tower whose entrance goes in the middle.
func row(d: Mesher, f: Transform3D, l: float, h: float, names: Names, named := true, lobby := "") -> void:
	var cuts: Array = []; var spans: Array = [[-l * .5, l * .5]]
	if lobby != "":
		var lw := clampf(l * .26, 7.0, 11.0); spans = [[-l * .5, -lw * .5], [lw * .5, l * .5]]; _lobby(d, f, lw, h, lobby)
	for s: Array in spans:
		var len: float = s[1] - s[0]; var n := maxi(int(len / 8.6), 1); var parts: Array = []; var sum := 0.0
		for i in n: var q := rng.randf_range(.82, 1.18); parts.append(q); sum += q
		var x: float = s[0]
		for i in n: var w: float = len * float(parts[i]) / sum; cuts.append([x, x + w]); x += w
	for c: Array in cuts:
		var g := Signs.at(f, (c[0] + c[1]) * .5, 0); var w: float = c[1] - c[0]
		if named and w > 4.0: shopfront(d, g, w, h, names.shop())
		elif w > 3.0: _blank(d, g, w, h)


func _frame(d: Mesher, f: Transform3D, w: float, h: float, trim: Color, wall: Color) -> void:
	var y0 := h - .75; var y1 := y0 + _band(h)
	for k: float in [-1.0, 1.0]:
		var x := k * (w * .5 - .16); d.slab(f, Vector3(x - .16, 0, .0), Vector3(x + .16, y1, .22), trim); d.slab(f, Vector3(x - .2, 0, .0), Vector3(x + .2, .42, .27), trim.darkened(.18)); d.slab(f, Vector3(x - .2, y0 - .1, .0), Vector3(x + .2, y0 + .06, .28), trim.lightened(.1))
	d.slab(f, Vector3(-w * .5 + .03, y0, .0), Vector3(w * .5 - .03, y1, .10), wall)
	d.slab(f, Vector3(-w * .5, y1, .0), Vector3(w * .5, y1 + .12, .22), trim.darkened(.08)); d.slab(f, Vector3(-w * .5, y1 + .12, .0), Vector3(w * .5, y1 + .28, .40), trim)


func shopfront(d: Mesher, f: Transform3D, w: float, h: float, s: Dictionary) -> void:
	if jobs != null: sg.look(s, w - .55, s.get("style", "")); later(shopfront, [f, w, h, s]); return
	s = s.duplicate()      # drawn again on the next visit, so leave the record as it was
	var y0 := h - .75; var bh := _band(h); var iw := w - .7
	var trim := P(sg.choose("trim", TRIM))
	if not s.has("door"): s["door"] = [-1.0, 0.0, 1.0][rng.randi() % 3]
	if w < 6.0 and s["door"] == 0.0: s["door"] = 1.0
	_frame(d, f, w, h, trim, trim.lerp(P("26202f"), .35))
	var style := sg.shop(Signs.at(f, 0, y0 + bh * .5, .10), w - .55, bh, s, s.get("style", "")); var p: Array = s["paint"]
	# door and windows
	var two := w > 8.2 and rng.randf() < .45; var dw := 2.3 if two else 1.25; var side: float = s["door"]; var dx := side * (iw * .5 - dw * .5 - .1); var kind: String = sg.choose("window", ["plate", "grid", "arch", "bay", "tall", "round", "stall" if s["trade"] in ["grocer", "fish", "florist", "plants", "books", "antiques", "bakery"] else "plate"])
	if s["trade"] in ["garage", "laundry"] and w > 6.5 and rng.randf() < .7:
		_shutter(d, f, side, iw, y0, p); dx = (-1.0 if side >= 0 else 1.0) * (iw * .5 - dw * .5 - .1)
	else:
		if side != 0.0: _window(d, f, minf(-side * iw * .5, dx - side * (dw * .5 + .12)), maxf(-side * iw * .5, dx - side * (dw * .5 + .12)), y0, kind, p, s, trim, true)
		else:
			_window(d, f, -iw * .5, -dw * .5 - .12, y0, kind, p, s, trim, true); _window(d, f, dw * .5 + .12, iw * .5, y0, kind, p, s, trim, false)
	_door(d, f, dx, dw, y0, p, s, trim, two)
	# canvas over the window
	var canvas: String = "slope" if style == "awning" else "steel" if style == "rail" else sg.choose("canvas", CANVAS) if style != "marquee" else "none"
	if kind == "bay" and canvas == "dome": canvas = "plain"
	_canvas(d, f, w - .5, y0 - .04, canvas, p, s)
	# things that hang out over the pavement, and things that stand on it
	var hang := style != "marquee" and rng.randf() < .62
	if hang: sg.hanger(Signs.at(f, (w * .5 - .16) * (-1.0 if side >= 0 else 1.0), y0 + bh * .5 - .1, .22), s, rng.randf_range(1.0, 1.3))
	_stuff(d, f, dx, dw, iw, p, s)


## A front with no shop: garage walls, service doors and bill-posters.
func _blank(d: Mesher, f: Transform3D, w: float, h: float) -> void:
	if later(_blank, [f, w, h]): return
	var trim := P(sg.choose("trim", TRIM)); _frame(d, f, w, h, trim, trim.darkened(.12)); var y0 := h - .75; d.slab(f, Vector3(-w * .5 + .3, 0, .0), Vector3(w * .5 - .3, y0, .05), trim.darkened(.25))
	_door(d, f, w * .5 - 1.3, 1.1, y0, Signs.PAINT[rng.randi() % Signs.PAINT.size()], {}, trim, false)


## The back of a building, where the bins live: stone base, service doors, barred windows, pipes and somebody's paint.
func yard(d: Mesher, f: Transform3D, l: float, wall := Color(0, 0, 0, 0)) -> void:
	if later(yard, [f, l, wall]): return
	if wall.a > 0.0: d.slab(f, Vector3(-l * .5, 1.1, .0), Vector3(l * .5, 4.4, .06), wall); f = Signs.at(f, 0, 0, .06)      # wall up the windows behind
	var base := P(sg.choose("trim", TRIM)); d.slab(f, Vector3(-l * .5, 0, .0), Vector3(l * .5, 1.05, .14), base.darkened(.1)); d.slab(f, Vector3(-l * .5, 1.05, .0), Vector3(l * .5, 1.2, .20), base)
	d.slab(f, Vector3(-l * .5, 4.3, .0), Vector3(l * .5, 4.6, .16), base); var n := maxi(int(l / 4.4), 2); var art := rng.randi() % n
	for i in n:
		var x := (i + .5) * l / n - l * .5; var r := rng.randf()
		if i == art:      # street art
			var pic_: String = ["cat", "gull", "eye", "rocket", "flower", "heart", "crown", "owl", "bolt", "skull", "fish", "moon", "invader", "mask"][rng.randi() % 14]; var c: String = CASE[rng.randi() % 10]
			sg.near.icon(pic_, Signs.at(f, x, 2.75, .02), 2.5, Glyphs.Coat.new(c, "26202f", .05, "fffdf4", "worn", .5))
		elif r < .45:     # way in for deliveries, with a lamp over it
			var c := P(Signs.PAINT[rng.randi() % Signs.PAINT.size()][0]); d.slab(f, Vector3(x - .95, 0, .0), Vector3(x + .95, 2.75, .18), base.darkened(.25)); d.slab(f, Vector3(x - .78, 0, .17), Vector3(x + .78, 2.55, .24), c)
			d.slab(f, Vector3(x - .03, 0, .23), Vector3(x + .03, 2.55, .26), c.darkened(.35)); d.slab(f, Vector3(x - .3, 3.0, .0), Vector3(x + .3, 3.22, .5), P("3b3550")); d.slab(f, Vector3(x - .22, 2.94, .1), Vector3(x + .22, 3.0, .45), Mesher.col("ffe7a0", Mesher.GLOW))
		else:             # barred window, bins below
			d.slab(f, Vector3(x - 1.0, 1.9, .0), Vector3(x + 1.0, 3.5, .08), base.lightened(.15)); d.slab(f, Vector3(x - .85, 2.05, .07), Vector3(x + .85, 3.35, .10), Mesher.col("8fd3e0", Mesher.GLASS))
			for k in 5: d.slab(f, Vector3(x - .72 + k * .36 - .03, 2.0, .10), Vector3(x - .72 + k * .36 + .03, 3.4, .16), P("3b3550"))
			if r < .75: var c := P(["2f8f5b", "3a5f9a", "8f5a2f", "5b5470"][rng.randi() % 4]); d.slab(f, Vector3(x - 1.0, .12, .3), Vector3(x + 1.0, 1.25, 1.5), c); d.slab(f, Vector3(x - 1.06, 1.25, .26), Vector3(x + 1.06, 1.38, 1.56), c.darkened(.3)); d.solids.append([f * Transform3D(Basis(), Vector3(x, .7, .9)), Vector3(2.1, 1.4, 1.3)])
		if i > 0: d.slab(f, Vector3(x - l / n * .5 - .07, 0, .1), Vector3(x - l / n * .5 + .07, 4.3, .26), base.darkened(.35))


func _shutter(d: Mesher, f: Transform3D, side: float, iw: float, y0: float, p: Array) -> void:
	# a roller door
	var x0 := -iw * .5 if side < 0 else -iw * .5 + 1.6; var x1 := x0 + iw - 1.6; var top_ := y0 - .12; var k := P(p[0]); d.slab(f, Vector3(x0, 0, .0), Vector3(x1, y0, .06), P(DARK))
	for i in 7: var y := .02 + i * top_ / 7.0; d.slab(f, Vector3(x0 + .12, y + .03, .05), Vector3(x1 - .12, y + top_ / 7.0 - .02, .12), k if i % 2 == 0 else k.darkened(.10))
	d.slab(f, Vector3(x0 + .5, top_ * .58, .11), Vector3(x1 - .5, top_ * .70, .13), Mesher.col("bfe8f0", Mesher.SHOP))


func _window(d: Mesher, f: Transform3D, x0: float, x1: float, y0: float, kind: String, p: Array, s: Dictionary, trim: Color, main: bool) -> void:
	var w := x1 - x0; var cx := (x0 + x1) * .5
	if w < .8: return
	var g := Signs.at(f, cx, 0); var fr := P(p[2]) if rng.randf() < .5 else trim; var sill: float = {"plate": .55, "grid": .75, "arch": .7, "bay": .6, "tall": .18, "round": .85, "stall": .9}[kind]; var y1 := y0 - .12; var z := .08
	var glass := Mesher.col(["9fdce6", "a8e0d8", "a6d4ea", "b8e4e0"][rng.randi() % 4], Mesher.SHOP); var x := w * .5
	d.slab(g, Vector3(-x, 0, .0), Vector3(x, y0, .04), fr.darkened(.25))
	# the panel under the glass
	if sill > .3:
		var k := K(p[0]); d.slab(g, Vector3(-x, 0, .0), Vector3(x, sill, .16), k); d.slab(g, Vector3(-x, 0, .0), Vector3(x, .14, .2), k.darkened(.3))
		var n := maxi(int(w / 1.3), 1)
		for i in n: var a := -x + (i + .5) * w / n; var hw := w / n * .5 - .12; d.slab(g, Vector3(a - hw, .22, .15), Vector3(a + hw, sill - .1, .175), k.lightened(.14))
		d.slab(g, Vector3(-x - .03, sill - .02, .0), Vector3(x + .03, sill + .06, .26), fr.lightened(.08))
	var b := Signs.at(g, 0, 0)
	if kind == "bay" and w > 2.2:
		# the window stands out from the wall on a plinth
		var e := .55; var q := .5; z = e + .02; d.slab(g, Vector3(-x, sill - .1, .0), Vector3(x, sill, e + .06), fr)
		for k: float in [-1.0, 1.0]:
			var a := Vector3(k * x, 0, .05); var c := Vector3(k * (x - q), 0, e); var lo := a if k < 0 else c; var hi := c if k < 0 else a; var up := Vector3(0, 1, 0); var nn := (f.basis * (hi - lo)).cross(f.basis.y).normalized()
			d.quad(g * (lo + up * sill), g * (hi + up * sill), g * (hi + up * y1), g * (lo + up * y1), nn, glass)
		d.slab(g, Vector3(-x + q, sill, e - .03), Vector3(x - q, y1, e), glass); d.slab(g, Vector3(-x, y1, .0), Vector3(x, y1 + .14, e + .08), fr); x -= q; w = x * 2
		for k: float in [-1.0, 0.0, 1.0]: d.slab(g, Vector3(k * x - .035, sill, e), Vector3(k * x + .035, y1, e + .05), fr)
	elif kind == "arch":
		var n := clampi(int(w / 1.9), 1, 4); var hw := w / n * .5 - .10; var r := minf(hw, .75)
		for i in n:
			var o := PackedVector2Array([Vector2(-hw, sill), Vector2(hw, sill)]); Signs._arc(o, 0, y1 - r, hw, r, 0, 180, 8); var c := Signs.at(g, -x + (i + .5) * w / n, 0); d.plate(c, o, .03, .08, glass, fr); d.edge(c, o, -.07, .10, .115, fr.lightened(.1)); d.slab(c, Vector3(-.025, sill, .08), Vector3(.025, y1 - .05, .115), fr)
	elif kind == "round" and w < 9.0:
		var n := clampi(int(w / 2.1), 1, 4); var r := minf(w / n * .5 - .12, (y1 - sill) * .5)
		for i in n: var c := Signs.at(g, -x + (i + .5) * w / n, (sill + y1) * .5); var o := Signs.shape("disc", r * 2, r * 2); d.plate(c, o, .03, .08, glass, fr); d.edge(c, o, -.08, .13, .12, K(p[3]))
	else:
		d.slab(g, Vector3(-x + .08, sill, .03), Vector3(x - .08, y1, z), glass)
		for k: float in [-1.0, 1.0]: d.slab(g, Vector3(k * (x - .05) - .05, sill, .03), Vector3(k * (x - .05) + .05, y1, .14), fr)
		d.slab(g, Vector3(-x, y1 - .06, .03), Vector3(x, y1 + .04, .15), fr); var over := y1 - .62
		if kind == "grid":
			var n := maxi(int(w / .85), 2)
			for i in range(1, n): var a := -x + i * w / n; d.slab(g, Vector3(a - .025, sill, .08), Vector3(a + .025, y1, .115), fr)
			for i in range(1, 4): var y := lerpf(sill, y1, i / 4.0); d.slab(g, Vector3(-x, y - .025, .08), Vector3(x, y + .025, .115), fr)
		else:
			var n := maxi(int(w / 2.4), 1); d.slab(g, Vector3(-x, over - .035, .08), Vector3(x, over + .035, .12), fr)
			for i in range(1, n): var a := -x + i * w / n; d.slab(g, Vector3(a - .03, sill, .08), Vector3(a + .03, y1, .125), fr)
			var m := n * 3
			for i in range(1, m): var a := -x + i * w / m; d.slab(g, Vector3(a - .018, over, .08), Vector3(a + .018, y1, .11), fr)
	# what is in the window
	var show: PackedStringArray = s["show"]; var n2 := clampi(int(w / 1.05), 1, 7); var size := minf(w / n2 * .86, .98); var tall := y1 - sill; var rows := 2 if tall > 2.3 and rng.randf() < .6 and kind != "round" else 1; var pale: Array = CASE; _rot += 1; var zz := z + .02
	if kind == "stall": _stall(d, g, w, sill, s)
	if kind == "round" and w < 9.0: n2 = clampi(int(w / 2.1), 1, 4); size = minf(w / n2 * .5 - .12, tall * .5) * 1.30      # one thing to a porthole
	elif kind == "arch": n2 = clampi(int(w / 1.9), 1, 4); size = minf((w / n2 - .2) * .80, 1.15)
	for r in rows:
		var y := sill + .14 + r * tall * .44
		if rows > 1 and r == 1: d.slab(g, Vector3(-x + .12, y - .07, z), Vector3(x - .12, y - .03, z + .02), P(p[2]))
		for i in n2:
			var q: float = size * float([1.0, .82, .94, .74][(i + _rot) % 4]) * (1.0 if r == 0 else .72); var a := -x + (i + .5) * w / n2; var yy: float = y + q * .5 if kind != "round" else (sill + y1) * .5
			sg.near.icon(show[(i + r + _rot) % show.size()], Signs.at(b, a, yy, zz + .01), q, Glyphs.Coat.new(pale[(i * 3 + r + _rot) % pale.size()], "26202f", .05, "26202f", "flat", .85))
	if main and w > 2.4 and rows == 1 and kind in ["plate", "tall", "bay"]:      # gold leaf on the glass
		var t: String = s["line"] if rng.randf() < .55 else s["word"]; var font: String = ["staatliches", "yellowtail", "oleo-script", "limelight", "rye"][rng.randi() % 5]; var q := minf(Glyphs.fit(t, font, w * .74, .34), .34); var arc := rng.randf() < .5
		sg.near.line(t, font, Signs.at(b, 0, minf(sill + .14 + size + .28, y1 - 1.0 - (.12 if arc else 0.0)), zz), q, Glyphs.Coat.new("fff3c8", "7a3a1f", .07, "26202f", "flat", 1.0), "arc" if arc else "", .5)


## Crates of goods out in front, sloping toward the street.
func _stall(d: Mesher, g: Transform3D, w: float, sill: float, s: Dictionary) -> void:
	var n := maxi(int(w / 1.05), 1); var show: PackedStringArray = s["show"]; var k: String = sg.choose("wood", Signs.WOODS)
	for i in n:
		var x := -w * .5 + (i + .5) * w / n; var hw := w / n * .5 - .05; var lean := Signs.at(g, x, .28, .22) * Transform3D(Basis(Vector3.RIGHT, -.55), Vector3.ZERO)
		d.slab(lean, Vector3(-hw, 0, .0), Vector3(hw, .72, .18), P(k), P(CASE[(i * 2 + _rot) % CASE.size()])); d.slab(lean, Vector3(-hw, 0, .17), Vector3(hw, .10, .24), P(k)); d.slab(Signs.at(g, x, 0, .2), Vector3(-hw + .1, 0, .0), Vector3(hw - .1, .4, .3), P(k).darkened(.3))
		for j in 2: sg.near.icon(show[(i + j) % show.size()], Signs.at(lean, (j - .5) * hw * .9, .40, .20), hw * .85, Glyphs.Coat.new(CASE[(i * 3 + j + _rot + 4) % CASE.size()], "26202f", .06, "26202f", "", .7))


func _door(d: Mesher, f: Transform3D, x: float, w: float, y0: float, p: Array, s: Dictionary, trim: Color, two: bool) -> void:
	var g := Signs.at(f, x, 0); var hw := w * .5; var tall := minf(y0 - .62, 2.65); var k := K(p[3] if rng.randf() < .4 else p[0]); var glass := Mesher.col("a6dce8", Mesher.SHOP); var kind := rng.randi() % 5
	d.slab(g, Vector3(-hw - .14, 0, .0), Vector3(hw + .14, y0, .07), trim.darkened(.3)); d.slab(g, Vector3(-hw - .3, 0, .0), Vector3(hw + .3, .1, .75), P("b8ad9c"))
	for q: float in [-1.0, 1.0]: d.slab(g, Vector3(q * (hw + .08) - .07, 0, .0), Vector3(q * (hw + .08) + .07, y0 - .02, .20), trim)
	d.slab(g, Vector3(-hw - .14, tall, .0), Vector3(hw + .14, tall + .12, .22), trim); d.slab(g, Vector3(-hw, tall + .12, .06), Vector3(hw, y0 - .08, .09), glass)      # the light over the door
	for i in (2 if two else 1):
		var c := Signs.at(g, (i - .5) * w * .5 if two else 0.0, .1); var q := (w * .25 if two else hw) - .03; var y1 := tall - .1
		d.slab(c, Vector3(-q, 0, .05), Vector3(q, y1, .13), k)
		match kind:
			0: d.slab(c, Vector3(-q + .14, .42, .12), Vector3(q - .14, y1 - .16, .14), glass); d.slab(c, Vector3(-q + .1, .08, .12), Vector3(q - .1, .30, .145), P("d9a441"))
			1: d.slab(c, Vector3(-q + .16, 1.15, .12), Vector3(q - .16, y1 - .18, .14), glass); d.slab(c, Vector3(-q + .16, .22, .12), Vector3(q - .16, .95, .15), k.lightened(.14)); d.slab(c, Vector3(-.025, 1.15, .13), Vector3(.025, y1 - .18, .155), k)
			2: d.plate(Signs.at(c, 0, y1 * .66), Signs.shape("disc", q * 1.2, q * 1.2), .12, .14, glass, k.darkened(.3)); d.edge(Signs.at(c, 0, y1 * .66), Signs.shape("disc", q * 1.36, q * 1.36), .0, .07, .15, P("d9a441")); d.slab(c, Vector3(-q + .1, .08, .12), Vector3(q - .1, .34, .145), P("d9a441"))
			3:
				for j in 3: d.slab(c, Vector3(-q + .15, .2 + j * y1 * .31, .12), Vector3(q - .15, .2 + j * y1 * .31 + y1 * .25, .15), glass if j > 0 else k.lightened(.12))
			4:
				var o := PackedVector2Array([Vector2(-q + .15, .9), Vector2(q - .15, .9)]); Signs._arc(o, 0, y1 - .2 - q * .7, q - .15, q * .7, 0, 180, 6); d.plate(c, o, .12, .14, glass, k); d.slab(c, Vector3(-q + .15, .2, .12), Vector3(q - .15, .75, .15), k.lightened(.14))
		var hx := (q - .10) * (1.0 if (i == 0 if two else rng.randf() < .5) else -1.0); d.slab(c, Vector3(hx - .025, .92, .12), Vector3(hx + .025, 1.28, .20), P("f0c060"))
	if not s.is_empty() and not two:
		var c := Signs.at(g, 0, 1.55, .165); d.slab(c, Vector3(-.21, -.09, .0), Vector3(.21, .09, .015), K("fffdf4")); sg.centre(sg.near, ["OPEN", "OPEN", "COME IN", "PUSH", "PULL"][rng.randi() % 5], "staatliches", Signs.at(c, 0, 0, .02), .09, Glyphs.Coat.new("c8321f", "c8321f", .0))


# ------------------------------------------------------------------ awnings
func _canvas(d: Mesher, f: Transform3D, w: float, y: float, kind: String, p: Array, s: Dictionary) -> void:
	if kind == "none": return
	var hw := w * .5; var a: Color = K(p[0]); var b: Color = K("fbf4e4" if Signs.light(p[0]) < .75 else p[3])
	if kind == "steel":
		d.slab(f, Vector3(-hw, y - .26, .0), Vector3(hw, y - .04, 1.55), P(p[2])); d.slab(f, Vector3(-hw - .02, y - .20, 1.54), Vector3(hw + .02, y - .10, 1.59), K(p[3]))
		for k: float in [-.8, .8]: d.beam(f * Vector3(k * hw, y - .05, 1.4), f * Vector3(k * hw, y + 1.1, .1), .05, P(DARK))
		var n := int(w / 1.4)
		for i in n: d.slab(f, Vector3(-hw + (i + .5) * w / n - .16, y - .28, .6), Vector3(-hw + (i + .5) * w / n + .16, y - .25, .92), Mesher.col("ffe7a0", Mesher.GLOW))
		return
	if kind == "shingle":
		var m := maxi(int(w / .62), 6); var tone := Color(["8f5a34", "a56a3e", "5f7a5a", "8a4a3c", "5b6f8a"][rng.randi() % 5]); var W := hw + .08; var up := f.basis * Vector3(0, .87, .5)
		for i in 3:      # courses of shingles, each lapping the one below
			var y0 := y - .72 + i * .23; var y1 := y0 + .26; var z0 := 1.46 - i * .42; var z1 := z0 - .48
			for t in m:
				var x0 := -W + (t + (.5 if i == 1 else .0)) * W * 2 / m; var x1 := minf(x0 + W * 2 / m, W); var k := P(tone.lightened(rng.randf_range(.0, .16)).to_html(false)); var low := rng.randf_range(.0, .05)
				if i == 1 and t == 0: d.quad(f * Vector3(-W, y0, z0), f * Vector3(x0, y0, z0), f * Vector3(x0, y1, z1), f * Vector3(-W, y1, z1), up, k)
				d.quad(f * Vector3(x0, y0 - low, z0 + low), f * Vector3(x1, y0 - low, z0 + low), f * Vector3(x1, y1, z1), f * Vector3(x0, y1, z1), up, k)
			d.quad(f * Vector3(-W, y0 - .09, z0), f * Vector3(W, y0 - .09, z0), f * Vector3(W, y0, z0), f * Vector3(-W, y0, z0), f.basis.z, P(tone.darkened(.45).to_html(false)))
		d.slab(f, Vector3(-W, y - .82, .0), Vector3(W, y - .74, 1.44), P(tone.darkened(.35).to_html(false)))
		for k: float in [-1.0, 1.0]:
			var v := [f * Vector3(k * W, y - .74, .0), f * Vector3(k * W, y - .74, 1.46), f * Vector3(k * W, y, .14), f * Vector3(k * W, y, .0)]; var side := P(tone.darkened(.2).to_html(false))
			if k > 0: d.quad(v[1], v[0], v[3], v[2], f.basis.x, side)
			else: d.quad(v[0], v[1], v[2], v[3], -f.basis.x, side)
		for k: float in [-.92, .92]: d.beam(f * Vector3(k * hw, y - 1.35, .08), f * Vector3(k * hw, y - .80, 1.0), .09, P("5a3420"))
		return
	# the canvas, from the wall outward
	var prof: Array = [[y, .10], [y - .78, 1.45]]
	if kind == "slope": prof = [[y + .02, .10], [y - 1.0, 1.35]]
	elif kind == "dome": prof = [[y, .10], [y - .07, .52], [y - .24, .92], [y - .50, 1.22], [y - .80, 1.34]]
	var n := 1
	if kind == "stripe" or kind == "dome" and rng.randf() < .5: n = maxi(int(w / .62) | 1, 3)
	elif kind == "scallop" and rng.randf() < .5: n = maxi(int(w / .9) | 1, 3)
	for i in prof.size() - 1:
		var q0: Array = prof[i]; var q1: Array = prof[i + 1]; var nn := (f.basis * Vector3(0, float(q1[1]) - float(q0[1]), float(q0[0]) - float(q1[0]))).normalized()
		for t in n:
			var x0 := -hw + t * w / n; var x1 := x0 + w / n; var k := a if t % 2 == 0 else b
			d.quad(f * Vector3(x0, q1[0], q1[1]), f * Vector3(x1, q1[0], q1[1]), f * Vector3(x1, q0[0], q0[1]), f * Vector3(x0, q0[0], q0[1]), nn, k)
		d.quad(f * Vector3(hw, q1[0], q1[1]), f * Vector3(-hw, q1[0], q1[1]), f * Vector3(-hw, q0[0], q0[1]), f * Vector3(hw, q0[0], q0[1]), -nn, a.darkened(.35))
		for k: float in [-1.0, 1.0]:      # closed ends
			var v := [f * Vector3(k * hw, q0[0], .1), f * Vector3(k * hw, q0[0], q0[1]), f * Vector3(k * hw, q1[0], q1[1]), f * Vector3(k * hw, q1[0], .1)]
			if k > 0: d.quad(v[2], v[3], v[0], v[1], f.basis.x, a.darkened(.12))
			else: d.quad(v[3], v[2], v[1], v[0], -f.basis.x, a.darkened(.12))
	var e: Array = prof[-1]; var ey: float = e[0]; var ez: float = e[1]; var drop := .30
	if kind == "scallop" or kind == "stripe" and rng.randf() < .5:
		var m := n if n > 1 else maxi(int(w / .55), 4)
		for t in m:
			var c := -hw + (t + .5) * w / m; var r := w / m * .5; var o := PackedVector2Array([Vector2(r, 0), Vector2(-r, 0)]); Signs._arc(o, 0, -drop * .45, r, drop * .55, 180, 360, 5); o.reverse()
			d.plate(Signs.at(f, c, ey, ez), _ccw(o), -.02, .0, a if t % 2 == 0 else b, a.darkened(.2), true)
	else:
		d.slab(f, Vector3(-hw, ey - drop, ez - .02), Vector3(hw, ey, ez), a.darkened(.08)); d.quad(f * Vector3(hw, ey - drop, ez - .02), f * Vector3(-hw, ey - drop, ez - .02), f * Vector3(-hw, ey, ez - .02), f * Vector3(hw, ey, ez - .02), -f.basis.z, a.darkened(.35))
		if kind != "slope": sg.centre(sg.near, s["line"] if rng.randf() < .5 else (s["name"] as String).to_upper(), "staatliches", Signs.at(f, 0, ey - drop * .5, ez + .01), minf(Glyphs.fit(s["name"], "staatliches", w * .8, .2), .17), Glyphs.Coat.new("fffdf4" if Signs.light(p[0]) < .55 else p[2], p[2], .0))
	if kind == "slope":
		var up := (Vector3(0, prof[0][0], prof[0][1]) - Vector3(0, ey, ez)); var l := up.length(); up = up.normalized(); var g := f * Transform3D(Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), Vector3(0, (float(prof[0][0]) + ey) * .5, (float(prof[0][1]) + ez) * .5))
		sg.title(sg.near, s, s["font"], Signs.at(g, 0, 0, .02), w - .6, l * .80, sg.inkfor(s["font"], p[1], p[2], p[3])); var show: PackedStringArray = s["show"]; var m := int(w / .9)
		for i in m: sg.near.icon(show[i % show.size()], Signs.at(f, -hw + (i + .5) * w / m, ey - drop * .5, ez + .01), .22, Glyphs.Coat.new(p[3] if absf(Signs.light(p[3]) - Signs.light(p[0])) > .15 else p[1], p[2], .0))


static func _ccw(o: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(o): o.reverse()
	return o


# ------------------------------------------------------------------ on the pavement
func _stuff(d: Mesher, f: Transform3D, dx: float, dw: float, iw: float, p: Array, s: Dictionary) -> void:
	var r := rng.randf(); var x := dx + (dw * .5 + .75) * (1.0 if dx < 0 else -1.0)
	if r < .20:      # a folding board
		var g := Signs.at(f, x, 0, 1.15)
		for q in 2:
			var h := g * Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -.22), Vector3(0, 0, .2)); d.slab(h, Vector3(-.36, 0, -.03), Vector3(.36, 1.08, .0), P("7a4a2c"), P("2f3f3a"))
			if q == 0: sg.near.icon(s["icon"], Signs.at(h, 0, .66, .01), .44, Glyphs.Coat.new("ffd35c", "26202f", .0, "26202f", "worn", .5)); sg.centre(sg.near, ["TODAY", "FRESH", "SALE", "NEW", "HOT", "YES!", "HALF OFF", "TRY ME"][rng.randi() % 8], "permanent-marker", Signs.at(h, 0, .26, .01), .13, Glyphs.Coat.new("fff3dc", "26202f", .0))
	elif r < .42:    # tubs of flowers by the door
		for k: float in [-1.0, 1.0]:
			var g := Signs.at(f, dx + k * (dw * .5 + .55), 0, .45); var c := P(p[3] if rng.randf() < .5 else "c2603f"); d.slab(g, Vector3(-.26, 0, -.26), Vector3(.26, .46, .26), c, c); d.put("bush", g * Vector3(0, .40, 0), rng.randf() * 90, .42)
	elif r < .54 and s["trade"] in ["cafe", "bakery", "icecream", "donut", "tea", "diner", "pizza", "wine", "cocktails", "juice", "taco", "deli", "burger", "pub"]:
		for i in 2:   # tables
			var g := Signs.at(f, x + (.0 if i == 0 else 1.7 * signf(x - dx)), 0, 1.05)
			if absf(g.origin.distance_to(f.origin)) > iw * .5: continue
			d.slab(g, Vector3(-.03, 0, -.03), Vector3(.03, .72, .03), P(DARK)); d.prism(g * Vector3(0, .70, 0), Mesher.ngon(8, .38), .05, P("fbf4e4")); d.prism(g * Vector3(-.55, .0, 0), Mesher.ngon(6, .17), .45, K(p[0])); d.prism(g * Vector3(.55, .0, 0), Mesher.ngon(6, .17), .45, K(p[0]))
	elif r < .66 and s["trade"] == "barber" or s["trade"] == "barber":
		var g := Signs.at(f, dx + (dw * .5 + .42) * (1.0 if dx < 0 else -1.0), 1.5, .38); d.prism(g.origin, Mesher.ngon(8, .16), 1.1, P("fffdf4"))
		for i in 5: d.lathe(g.origin + Vector3(0, i * .22, 0), Mesher.ngon(8, .165), [[0.0, 1.0, 0.0], [.10, 1.0, .4]], P("d9342a") if i % 2 == 0 else P("2f5fae"))
		for q: float in [-.12, 1.1]: d.prism(g.origin + Vector3(0, q, 0), Mesher.ngon(8, .22), .14, P("f0c060"))


## The way into a tower: tall portal, glass doors, and the name above them.
func _lobby(d: Mesher, f: Transform3D, w: float, h: float, nm: String) -> void:
	if later(_lobby, [f, w, h, nm]): return
	var y0 := h - .35; var y1 := h - .75 + _band(h) + .28; var stone := P(sg.choose("stone", ["efe0c2", "d8cfc0", "3a3448", "2a3a44", "7a4a3a", "c9b9a0"])); var au: String = "f0c060"; var hw := w * .5; var kind := rng.randi() % 4
	d.slab(f, Vector3(-hw, 0, .0), Vector3(hw, y1 + .5, .32), stone); d.slab(f, Vector3(-hw - .1, y1 + .5, .0), Vector3(hw + .1, y1 + .78, .55), stone.lightened(.12))
	d.slab(f, Vector3(-hw + 1.0, 0, .30), Vector3(hw - 1.0, y0 - .5, .36), Mesher.col("a6dce8", Mesher.SHOP)); var n := 4 if w > 8 else 3
	for i in n + 1: var x := lerpf(-hw + 1.0, hw - 1.0, float(i) / n); d.slab(f, Vector3(x - .06, 0, .32), Vector3(x + .06, y0 - .5, .46), P(au))
	d.slab(f, Vector3(-hw + 1.0, 2.7, .32), Vector3(hw - 1.0, 2.82, .44), P(au))
	for i in n: var x := lerpf(-hw + 1.0, hw - 1.0, (i + .5) / n); d.slab(f, Vector3(x - .3, 1.05, .34), Vector3(x + .3, 1.12, .46), P(au))
	for k: float in [-1.0, 1.0]:
		match kind:
			0: d.prism(f * Vector3(k * (hw - .5), 0, .5), Mesher.ngon(8, .34), y0 - .4, stone.lightened(.16))
			1: d.slab(f, Vector3(k * (hw - .5) - .32, 0, .3), Vector3(k * (hw - .5) + .32, y0 - .4, .62), stone.lightened(.12)); d.slab(f, Vector3(k * (hw - .5) - .08, .5, .6), Vector3(k * (hw - .5) + .08, y0 - .8, .70), Mesher.col("ffe7a0", Mesher.GLOW))
			_: d.slab(f, Vector3(k * (hw - .5) - .26, 1.7, .3), Vector3(k * (hw - .5) + .26, 2.9, .58), Mesher.col("ffe7a0", Mesher.GLOW)); d.put("bush", f * Vector3(k * (hw - .5), .5, .8), 0, .6); d.slab(f, Vector3(k * (hw - .5) - .4, 0, .4), Vector3(k * (hw - .5) + .4, .6, 1.2), stone.darkened(.2))
	d.slab(f, Vector3(-hw + .6, y0 - .55, .3), Vector3(hw - .6, y0 - .22, 2.2), P("3a3448")); d.slab(f, Vector3(-hw + .58, y0 - .46, 2.18), Vector3(hw - .58, y0 - .32, 2.24), P(au)); d.slab(f, Vector3(-hw + 1.4, y0 - .57, .8), Vector3(hw - 1.4, y0 - .54, 1.8), Mesher.col("ffe7a0", Mesher.GLOW))
	d.slab(f, Vector3(-hw + 1.2, .02, .4), Vector3(hw - 1.2, .05, 3.0), P(["8f2f3f", "2f5f5a", "26304f", "6a4fa0"][rng.randi() % 4]))
	var font: String = sg.choose("lobbyfont", ["limelight", "abril-fatface", "righteous", "alfa-slab-one", "audiowide", "staatliches", "fascinate", "oleo-script", "monoton", "ultra", "bungee-inline", "vast-shadow", "rye", "stardos-stencil"]); var dark := stone.get_luminance() < .5; var s := {"name": nm, "lead": "", "main": nm}
	sg.title(sg.near, s, font, Signs.at(f, 0, (y0 - .1 + y1 + .5) * .5, .33), w - .7, y1 + .5 - y0 - .1, Glyphs.Coat.new("f0c060" if dark else ["7a2f2a", "26304f", "2f4f3a", "4a2a5a"][rng.randi() % 4], "26202f", .0, "7a4a1f" if dark else "26202f", "", .95, .08)); sg.log.append([nm, "lobby %d" % kind, font, stone.to_html(false), ""])


## The way into a picture house: posters in lit cases, a ticket booth and a row of doors.
func cinema(d: Mesher, f: Transform3D, w: float, h: float) -> void:
	var y0 := h - .1; d.slab(f, Vector3(-w * .5, 0, .0), Vector3(w * .5, y0 + _band(h) + .1, .12), P("5a2030")); var hw := w * .5
	for k: float in [-1.0, 1.0]:
		for i in 2:
			var x := k * (hw - .95 - i * 1.55)
			if absf(x) < 2.6: continue
			var g := Signs.at(f, x, 1.75, .12); d.slab(g, Vector3(-.66, -1.0, .0), Vector3(.66, 1.0, .10), P("f0c060")); var p: Array = Signs.PAINT[rng.randi() % Signs.PAINT.size()]; d.slab(g, Vector3(-.56, -.9, .09), Vector3(.56, .9, .12), Mesher.col(p[0], Mesher.SHOP))
			sg.near.icon(["rocket", "robot", "skull", "heart", "invader", "mask", "crown", "moon", "plane", "owl", "eye", "bolt"][rng.randi() % 12], Signs.at(g, 0, .18, .13), .88, Glyphs.Coat.new(p[1], p[2], .05, p[2], "", .9)); sg.centre(sg.near, ["THE THING UPSTAIRS", "ROCKET SUMMER", "KISS THE PILOT", "ROBOT WALTZ", "MIDNIGHT TAXI", "THE LAST TROLLEY", "NIGHT OF THE OWL", "TWO TICKETS WEST"][rng.randi() % 8], "staatliches", Signs.at(g, 0, -.62, .13), .13, Glyphs.Coat.new(p[1], p[2], .0, p[2], "", .9)); sg.near.lines.pop_back()
	d.slab(f, Vector3(-2.5, 0, .1), Vector3(2.5, 3.0, .16), P("26202f"))
	for i in 4:
		var x := -1.8 + i * 1.2; d.slab(f, Vector3(x - .54, 0, .14), Vector3(x + .54, 2.6, .22), P("d9a441")); d.slab(f, Vector3(x - .42, .3, .2), Vector3(x + .42, 2.45, .24), Mesher.col("ffd9a0", Mesher.SHOP))
	d.slab(f, Vector3(-2.5, 2.7, .14), Vector3(2.5, 3.0, .2), P("d9a441")); d.slab(f, Vector3(-2.4, .02, .2), Vector3(2.4, .05, 3.0), P("8f2f3f"))
	d.prism(f * Vector3(0, 0, 1.5), Mesher.ngon(8, .62), 1.1, P("8f2f3f")); d.prism(f * Vector3(0, 1.1, 1.5), Mesher.ngon(8, .58), 1.1, Mesher.col("9fdce6", Mesher.SHOP)); d.prism(f * Vector3(0, 2.2, 1.5), Mesher.ngon(8, .74), .4, P("f0c060"), -1, 0, P("f0c060"), .5)
