class_name Arch
extends RefCounted
## Building designs. Every tower gets a different combination of shape, crown and colour, and its own name.

const STONE := ["f1e4c8", "e8cfa0", "dcd8cc", "d98b6a", "c98a80", "e6b98a", "cfd8d0", "e0a890", "b8c4b0", "f0d9a0"]
const GLASSY := ["5fa9ad", "4f86ae", "6f7fa6", "3f7f8c", "7fb4b8", "56649a", "5f9f8a", "8a86c0", "c08a7a", "3f6f9f"]
const BRICKS := ["c2603f", "a94f3e", "d99a6c", "b8784f", "8f5a4c", "cf8a5a", "9a4a4a", "b0a08a", "7f6a6a", "e0b080"]
const AWN := ["d9483b", "2f8f8a", "f2b632", "3a5f9a", "e87f3a", "5f8f4a", "8a4f9f", "c23b5a"]
const METAL := ["f0bb45", "e0764a", "3f8f7a", "d9dde0", "b9793a", "4f7f9a"]
const ROOF := "77708c"
const DARKC := "3b3550"
const SHAPES := ["deco", "slab", "round", "twin", "taper", "twist", "bullet", "braced", "terrace", "wedge", "bridge", "ledge", "portal", "flatiron", "campanile", "cubes", "cross", "fluted"]
const CROWNS := ["spire", "fins", "dome", "pyramid", "lantern", "ziggurat", "mast", "ring", "garden", "sign"]

var rng := RandomNumberGenerator.new()
var names := Names.new()
var host: Node3D
var made := {}              # every shape/crown/colour combination used so far
var signs := 0


func col(h: String, k := Mesher.PLAIN) -> Color:
	return Mesher.col(h, k)


func pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


# ------------------------------------------------------------------ signs
func text(t: String, p: Vector3, yaw: float, size: float, k := Color("fff3c0"), outline := Color("26202f"), far := 0.0, max_w := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/bangers.woff2")
	l.font_size = 64
	l.outline_size = 14
	if max_w > 0.0: size = minf(size, max_w / maxf(t.length() * .47, 1.0))
	l.pixel_size = size / 64.0
	l.modulate = k; l.outline_modulate = outline
	l.position = p; l.rotation_degrees.y = yaw
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.double_sided = false      # or the back of a sign reads as mirror writing
	l.visibility_range_end = far if far > 0.0 else 70.0 + size * 80.0
	host.add_child(l)
	signs += 1
	return l


## Letters stacked down a lit blade that sticks out over the pavement.
func blade(d: Mesher, t: String, p: Vector3, out: Vector3, k: String, tk: String, size := 1.5) -> void:
	var n := t.length()
	var h := n * size * .92 + .8
	var side := Vector3(-out.z, 0, out.x)
	var c := p + out * (size * .75 + .3)
	var s := Vector3(size * 1.35, h, .45) if absf(out.x) > .5 else Vector3(.45, h, size * 1.35)
	d.box(c - Vector3(0, h * .5, 0), s, col(k))
	var s2 := Vector3(size * 1.35 + .25, h + .25, .3) if absf(out.x) > .5 else Vector3(.3, h + .25, size * 1.35 + .25)
	d.box(c - Vector3(0, h * .5 + .125, 0), s2, col(tk, Mesher.GLOW))
	var stacked := "\n".join(t.split(""))
	for q: float in [-1.0, 1.0]:
		var l := text(stacked, c + side * q * .24, rad_to_deg(atan2(side.x * q, side.z * q)), size, Color(tk))
		l.line_spacing = -22.0
		l.visibility_range_end = 190.0


## Freestanding letters on a rooftop frame.
func roof_sign(m: Mesher, t: String, p: Vector3, yaw: float, w: float, k: String) -> void:
	var bs := Basis(Vector3.UP, deg_to_rad(yaw)); var size := clampf(w / maxf(t.length() * .47, 1.0), 1.4, 6.5)
	var half := t.length() * .235 * size
	for i in 4:
		var x := lerpf(-half, half, i / 3.0)
		m.beam(p + bs * Vector3(x, 0, 0), p + bs * Vector3(x, size * 1.25 + .8, 0), .22, col(DARKC))
		m.beam(p + bs * Vector3(x, size, 0), p + bs * Vector3(x, 0, -size * .7), .18, col(DARKC))
	for y: float in [.7, size * 1.15 + .7]: m.beam(p + bs * Vector3(-half - .4, y, 0), p + bs * Vector3(half + .4, y, 0), .2, col(DARKC))
	text(t, p + bs * Vector3(0, size * .62 + .7, .25), yaw, size, Color(k), Color("26202f"), 700.0)
	text(t, p + bs * Vector3(0, size * .62 + .7, -.25), yaw + 180.0, size, Color(k), Color("26202f"), 700.0)


func billboard(m: Mesher, p: Vector3, yaw: float, w := 9.0) -> void:
	var a: Array = names.ad(); var bs := Basis(Vector3.UP, deg_to_rad(yaw)); var h := w * .46
	var o := p + Vector3(0, 2.2, 0)
	for x: float in [-w * .35, w * .35]: m.beam(p + bs * Vector3(x, 0, -.3), p + bs * Vector3(x, 2.4 + h, -.3), .3, col(DARKC))
	var r := bs * Vector3.RIGHT * w * .5; var u := Vector3(0, h, 0); var f := bs * Vector3.BACK
	var g := .22
	m.quad(o - r - f * .1 - Vector3(0, g, 0), o + r - f * .1 - Vector3(0, g, 0), o + r + u - f * .1 + Vector3(0, g, 0), o - r + u - f * .1 + Vector3(0, g, 0), f, col("f7eeda"))
	m.quad(o + r - f * .4, o - r - f * .4, o - r + u - f * .4, o + r + u - f * .4, -f, col(DARKC))
	m.quad(o - r * .97 + f * .02, o + r * .97 + f * .02, o + r * .97 + u + f * .02, o - r * .97 + u + f * .02, f, col(a[2]))
	# a sunburst wedge and a big dot, so each one reads as a drawing from far away
	var c := o + u * .5 + r * (.55 if rng.randf() < .5 else -.55)
	for i in 7:
		var t0 := i * TAU / 7; var t1 := t0 + .42
		m.tri(c + f * .04, c + f * .04 + (bs * Vector3(cos(t0), sin(t0), 0)) * h * .46, c + f * .04 + (bs * Vector3(cos(t1), sin(t1), 0)) * h * .46, f, col(a[3]).lerp(col(a[2]), .45))
	text(a[0], o + u * .60 + f * .12, yaw, w * .19, Color(a[3]), Color("26202f") if a[3] != "26202f" else Color("fff3dc"), 260.0, w * .92)
	text(a[1], o + u * .20 + f * .12, yaw, w * .085, Color(a[3]), Color(a[2]), 170.0, w * .9)


# ------------------------------------------------------------------ street level
## Shop windows, awnings and named signs along one wall. a to b runs left to right seen from the street.
func shopfront(d: Mesher, a: Vector3, b: Vector3, out: Vector3, h := 4.2, named := true) -> void:
	var l := a.distance_to(b); var along := (b - a) / l
	var n := maxi(int(l / 9.0), 1); var w := l / n
	var yaw := rad_to_deg(atan2(out.x, out.z))
	for i in n:
		var p := a + along * (i * w); var q := p + along * w
		var e := out * .06; var m1 := along * .35
		var k: String = pick(AWN); var style := rng.randi() % 5
		d.quad(p + m1 + e + Vector3(0, .5, 0), q - m1 + e + Vector3(0, .5, 0), q - m1 + e + Vector3(0, h - 1.0, 0), p + m1 + e + Vector3(0, h - 1.0, 0), out, col("8fd3e0", Mesher.GLASS))
		d.quad(p + m1 + out * .12 + Vector3(0, h - 1.0, 0), q - m1 + out * .12 + Vector3(0, h - 1.0, 0), q - m1 + out * .12 + Vector3(0, h + .2, 0), p + m1 + out * .12 + Vector3(0, h + .2, 0), out, col(k).darkened(.12))
		var dx := along * (w * (.5 if style == 0 else .82 if style < 3 else .18))      # the door
		d.quad(p + dx - along * .65 + out * .1, p + dx + along * .65 + out * .1, p + dx + along * .65 + out * .1 + Vector3(0, 2.7, 0), p + dx - along * .65 + out * .1 + Vector3(0, 2.7, 0), out, col(k).darkened(.45))
		if style < 2:            # striped awning
			_awning(d, p + m1, q - m1, out, h - .8, col(k), col("f7eeda"), 7)
		elif style == 2:         # plain canvas
			_awning(d, p + m1, q - m1, out, h - .8, col(k), col(k), 1)
		elif style == 3:         # flat steel canopy
			var c := (p + q) * .5 + out * .9 + Vector3(0, h - 1.1, 0)
			d.box(c, Vector3(w - .7, .22, 1.8) if absf(out.z) > .5 else Vector3(1.8, .22, w - .7), col(DARKC))
		if named:
			text(names.shop(), (p + q) * .5 + out * (.2 if style != 3 else .25) + Vector3(0, h - .38, 0), yaw, .82, Color(["fff3dc", "ffe07a", "fffdf4"][rng.randi() % 3]), Color("26202f"), 95.0, w - 1.2)


func _awning(d: Mesher, a: Vector3, b: Vector3, out: Vector3, y: float, k: Color, k2: Color, n: int) -> void:
	var w := a.distance_to(b) / n; var along := (b - a).normalized(); var nn := (Vector3.UP + out * .6).normalized()
	for t in n:
		var c0 := a + along * (t * w); var c1 := c0 + along * w; var kk := k if t % 2 == 0 else k2
		d.quad(c0 + out * 1.7 + Vector3(0, y - .9, 0), c1 + out * 1.7 + Vector3(0, y - .9, 0), c1 + out * .1 + Vector3(0, y, 0), c0 + out * .1 + Vector3(0, y, 0), nn, kk)
		d.quad(c1 + out * 1.7 + Vector3(0, y - .9, 0), c0 + out * 1.7 + Vector3(0, y - .9, 0), c0 + out * .1 + Vector3(0, y, 0), c1 + out * .1 + Vector3(0, y, 0), -nn, kk.darkened(.35))


## Shops on the sides of a building that face a street. faces is a set of "nsew".
func fronts(d: Mesher, p: Vector3, w: float, dd: float, h := 4.2, faces := "nsew", named := true) -> void:
	if "s" in faces: shopfront(d, p + Vector3(-w * .5, 0, dd * .5), p + Vector3(w * .5, 0, dd * .5), Vector3.BACK, h, named)
	if "n" in faces: shopfront(d, p + Vector3(w * .5, 0, -dd * .5), p + Vector3(-w * .5, 0, -dd * .5), Vector3.FORWARD, h, named)
	if "e" in faces: shopfront(d, p + Vector3(w * .5, 0, dd * .5), p + Vector3(w * .5, 0, -dd * .5), Vector3.RIGHT, h, named)
	if "w" in faces: shopfront(d, p + Vector3(-w * .5, 0, -dd * .5), p + Vector3(-w * .5, 0, dd * .5), Vector3.LEFT, h, named)


func doorway(d: Mesher, p: Vector3, w: float, k: String) -> void:
	d.box(p + Vector3(0, 0, .3), Vector3(w + 1.6, 5.4, .8), col("efe0c2")); d.solids.append([Transform3D(Basis(), p + Vector3(0, 2.7, .3)), Vector3(w + 1.6, 5.4, 1.0)])
	d.box(p + Vector3(0, .1, .72), Vector3(w, 4.2, .12), col("8fd3e0", Mesher.GLASS))
	for i in 5: d.box(p + Vector3((i - 2) * w / 4, .1, .8), Vector3(.18, 4.2, .12), col(DARKC))
	d.box(p + Vector3(0, 4.3, 1.9), Vector3(w + 2.4, .4, 3.6), col(k))
	d.under(p + Vector3(0, 4.3, 1.9), Vector2(w + 2.4, 3.6), col(k).darkened(.3))
	d.box(p + Vector3(0, .02, 2.4), Vector3(w * .6, .03, 4.4), col(k).darkened(.1))


func rooftop(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float) -> void:
	var edge := col("e9dcc0")
	d.box(p + Vector3(0, 0, dd * .5 - .2), Vector3(w, .9, .4), edge); d.box(p + Vector3(0, 0, -dd * .5 + .2), Vector3(w, .9, .4), edge)
	d.box(p + Vector3(w * .5 - .2, 0, 0), Vector3(.4, .9, dd - .8), edge); d.box(p + Vector3(-w * .5 + .2, 0, 0), Vector3(.4, .9, dd - .8), edge)
	var r := rng.randf()
	if r < .30 and minf(w, dd) > 9: d.put("tank", p + Vector3(w * .22, 0, -dd * .18), rng.randf() * 90)
	elif r < .42:                       # roof garden
		for i in 5: d.put("bush", p + Vector3(w * rng.randf_range(-.35, .35), 0, dd * rng.randf_range(-.35, .35)), 0, 1.3)
	elif r < .54 and minf(w, dd) > 9:   # skylight
		m.gable(p + Vector3(w * .12, 0, 0), Vector3(w * .4, 1.8, dd * .4), col("8fd3e0", Mesher.GLASS), col("e9dcc0"))
	elif r < .62 and minf(w, dd) > 11:  # pool
		d.box(p + Vector3(w * .15, 0, 0), Vector3(w * .4, .4, dd * .55), col("f7eeda"), -1, 0, col("4fc0d0"))
	elif r < .72 and w > 10:
		billboard(m, p + Vector3(0, 0, dd * .3), 0, minf(w * .8, 11))
	if r > .3: m.box(p + Vector3(-w * .2, 0, dd * .1), Vector3(minf(w * .3, 6), 2.8, minf(dd * .3, 5)), col("b9ad9c"), -1, 0, col(ROOF))
	for k in 2: d.put("ac", p + Vector3(w * rng.randf_range(-.38, .38), 0, dd * rng.randf_range(-.38, .38)), 0, 2.0)
	if r > .85: d.put("dish", p + Vector3(w * .3, 0, dd * .3), rng.randf() * 360, .8)


# ------------------------------------------------------------------ towers
func crown(m: Mesher, d: Mesher, kind: String, p: Vector3, w: float, h: float, k: Color, metal: Color, nm: String) -> void:
	match kind:
		"spire":
			m.prism(p, Mesher.ngon(8, w * .42, PI / 8), h * .05, metal, -1, 0, metal, .7)
			m.prism(p + Vector3(0, h * .05, 0), Mesher.ngon(6, w * .05), h * .2, col("f7eeda"), -1, 0, metal, .1)
		"fins":
			for q in 5: m.box(p + Vector3((q - 2) * w * .19, 0, 0), Vector3(w * .07, h * [.03, .06, .10, .06, .03][q], w * .8), metal)
		"dome":
			m.prism(p, Mesher.ngon(12, w * .45), w * .12, k)
			m.lathe(p + Vector3(0, w * .12, 0), Mesher.ngon(12, w * .43), [[0.0, 1.0, 0.0], [w * .20, .90, 0.0], [w * .34, .62, 0.0], [w * .42, .2, 0.0]], metal)
			m.prism(p + Vector3(0, w * .54, 0), Mesher.ngon(6, w * .05), w * .4, metal, -1, 0, metal, .1)
		"pyramid":
			m.prism(p, Mesher.chamfer(w * .96, w * .96, w * .05), w * .9, metal, -1, 0, metal, .04)
		"lantern":
			m.prism(p, Mesher.ngon(8, w * .30, PI / 8), w * .42, col("ffe7a0", Mesher.GLOW))
			for i in 8:
				var a := i * TAU / 8 + PI / 8
				m.beam(p + Vector3(cos(a), 0, sin(a)) * w * .32, p + Vector3(cos(a) * w * .32, w * .42, sin(a) * w * .32), w * .05, metal)
			m.prism(p + Vector3(0, w * .42, 0), Mesher.ngon(8, w * .40, PI / 8), w * .34, metal, -1, 0, metal, .05)
		"ziggurat":
			for i in 4: m.box(p + Vector3(0, i * w * .13, 0), Vector3(w * (.86 - i * .19), w * .13, w * (.86 - i * .19)), k if i % 2 == 0 else metal)
		"mast":
			for i in 3: m.prism(p + Vector3(0, i * h * .07, 0), Mesher.ngon(5, w * (.07 - i * .02)), h * .07, col("d9483b") if i % 2 == 0 else col("f7eeda"))
			m.prism(p + Vector3(0, h * .21, 0), Mesher.ngon(6, w * .05), w * .06, col("ff5a4a", Mesher.GLOW))
			for s: float in [-1.0, 1.0]: m.beam(p + Vector3(0, h * .14, 0), p + Vector3(s * w * .4, 0, s * w * .3), .14, col(DARKC))
		"ring":
			for i in 12:
				var a := i * TAU / 12; var b := (i + 1) * TAU / 12; var r := w * .36
				m.beam(p + Vector3(cos(a) * r, r * 1.1 + sin(a) * r, 0), p + Vector3(cos(b) * r, r * 1.1 + sin(b) * r, 0), w * .09, metal)
		"garden":
			for i in 7: d.put("tree_a" if i % 2 == 0 else "bush", p + Vector3(w * rng.randf_range(-.34, .34), 0, w * rng.randf_range(-.34, .34)), i * 50, 1.0)
			for s: float in [-1.0, 1.0]:
				m.box(p + Vector3(0, 0, s * w * .46), Vector3(w * .92, w * .22, .4), k); m.box(p + Vector3(s * w * .46, 0, 0), Vector3(.4, w * .22, w * .92), k)
		"sign":
			var t := nm.get_slice(" ", 0).to_upper()
			roof_sign(m, t, p + Vector3(0, 0, w * .36), 0, w * .95, ["ffe07a", "ff7fb8", "7fe0d0", "ff9a5a"][rng.randi() % 4])


## Builds one tower and returns its name.
func tower(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, want := "") -> String:
	var shape := want; var cr := ""; var k := ""; var key := ""
	for i in 300:                                 # never the same combination twice
		if want == "": shape = pick(SHAPES)
		cr = pick(CROWNS)
		var glassy: bool = shape in ["slab", "round", "twin", "taper", "twist", "bullet", "braced", "wedge", "cubes", "bridge"]
		k = pick(GLASSY if glassy else STONE)
		key = "%s/%s/%s" % [shape, cr, k]
		if not made.has(key): break
	made[key] = true
	var nm := names.tower()
	var c := col(k); var s := rng.randf(); var metal := col(pick(METAL)); var roof := col("d8cbb0"); var fin := col("f3f1ea")
	var top := p + Vector3(0, h, 0); var tw := minf(w, dd)
	match shape:
		"deco":
			var n := 3 + rng.randi() % 3; var y := 0.0; var cw := w; var cd := dd; var left := h
			for i in n:
				var hh := left * (.52 if i < n - 1 else 1.0); left -= hh
				m.box(p + Vector3(0, y, 0), Vector3(cw, hh, cd), c, 2, s, roof, true)
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]: m.box(p + Vector3(sx * (cw * .5 - .7), y, sz * (cd * .5 - .7)), Vector3(1.9, hh + 2.6, 1.9), c.lightened(.14))
				y += hh; cw *= .77; cd *= .77
			tw = minf(cw, cd) / .77
		"slab":
			m.prism(p, Mesher.chamfer(w, dd * .7, dd * .12), h, c, 1, s, col(ROOF), 1.0, true)
			for sx: float in [-1.0, 1.0]: m.box(p + Vector3(sx * (w * .5 + .2), 0, 0), Vector3(.9, h + 5, 2.6), fin)
			tw = dd * .62
		"round":
			m.prism(p, Mesher.ngon(14, w * .5, 0, dd / w), h, c, 5, s, col(ROOF), 1.0, true)
			for i in 3: m.prism(p + Vector3(0, h * (.25 + i * .25), 0), Mesher.ngon(14, w * .53, 0, dd / w), 1.4, metal)
			tw *= .8
		"twin":
			m.box(p + Vector3(-w * .23, 0, 0), Vector3(w * .5, h, dd * .9), c, 1, s, col(ROOF), true)
			m.box(p + Vector3(w * .25, 0, dd * .05), Vector3(w * .46, h * .72, dd * .8), c.lightened(.16), 5, s, col("8fb06a"), true)
			top.x -= w * .23; tw = w * .46
		"taper":
			m.prism(p, Mesher.chamfer(w, dd, w * .1), h, c, 1, s, col(ROOF), .55, true)
			for i in 4:
				var a := i * PI * .5 + PI * .25; var r := w * .5
				m.beam(p + Vector3(cos(a) * r * 1.33, 0, sin(a) * r * 1.33), p + Vector3(cos(a) * r * .75, h + 3, sin(a) * r * .75), 1.3, fin)
			tw *= .5
		"twist":
			var rings := []
			for i in 13: rings.append([h * i / 12.0, 1.0 - i * .018, i * .105])
			m.lathe(p, Mesher.chamfer(w * .9, dd * .9, w * .06), rings, c, 1, s, col(ROOF))
			for i in range(0, 12, 3): m.hull(p, [[Mesher._scaled(Mesher.chamfer(w * .9, dd * .9, w * .06), rings[i][1], rings[i][2]), rings[i][0]], [Mesher._scaled(Mesher.chamfer(w * .9, dd * .9, w * .06), rings[i + 3][1], rings[i + 3][2]), rings[i + 3][0]]])
			tw *= .6
		"bullet":
			var rings := []
			for i in 11:
				var t := i / 10.0
				rings.append([h * t, (.82 + .22 * sin(minf(t * 1.9, PI * .5))) * (1.0 if t < .55 else sqrt(maxf(1.0 - pow((t - .55) / .47, 2.0), .02))), 0.0])
			m.lathe(p, Mesher.ngon(14, w * .47), rings, c, 5, s, metal)
			m.hull(p, rings.map(func(r: Array) -> Array: return [Mesher._scaled(Mesher.ngon(14, w * .47), r[1]), r[0]]))
			tw *= .2; cr = "mast"; top.y -= 1.0
		"braced":
			m.box(p, Vector3(w * .9, h, dd * .9), c, 1, s, col(ROOF), true)
			var n := maxi(int(h / (w * 1.1)), 2); var st := h / n
			for i in n:
				for f in 4:
					var bs := Basis(Vector3.UP, f * PI * .5); var hw := (w if f % 2 == 0 else dd) * .46; var out := (dd if f % 2 == 0 else w) * .46
					m.beam(p + bs * Vector3(-hw, i * st, out), p + bs * Vector3(hw, (i + 1) * st, out), .9, fin); m.beam(p + bs * Vector3(hw, i * st, out), p + bs * Vector3(-hw, (i + 1) * st, out), .9, fin)
			tw *= .8
		"terrace":
			var n := 6; var y := 0.0
			for i in n:
				var hh := h / n; var o := Vector3([-.08, .1, -.05, .08, -.1, .04][i] * w, 0, [.08, -.06, .1, -.1, .05, 0][i] * dd); var q := 1.0 - i * .10
				m.box(p + o + Vector3(0, y, 0), Vector3(w * .84 * q, hh, dd * .84 * q), c if i % 2 == 0 else c.lightened(.12), 5, s, col("7fae62"), true)
				for b in 3: d.put("bush", p + o + Vector3((b - 1) * w * .28 * q, y + hh, dd * .36 * q), 0, 1.3)
				y += hh; top = p + o + Vector3(0, y, 0)
			tw *= .4
		"wedge":
			m.box(p, Vector3(w, h * .82, dd), c, 1, s, col(ROOF), true)
			var y := h * .82; var a := p + Vector3(-w * .5, y, dd * .5); var b := p + Vector3(w * .5, y, dd * .5); var e := p + Vector3(w * .5, y, -dd * .5); var f := p + Vector3(-w * .5, y, -dd * .5); var u := Vector3(0, h * .18, 0)
			m.quad(a, b, e + u, f + u, Vector3(0, dd, h * .18).normalized(), col("8fd3e0", Mesher.GLASS)); m.quad(e, f, f + u, e + u, Vector3.FORWARD, Color(c, Mesher.FACADE), Vector2(0, y), Vector2(w, h), Vector2(1, s))
			m.tri(b, e, e + u, Vector3.RIGHT, c); m.tri(f, a, f + u, Vector3.LEFT, c)
			cr = ""
		"bridge":
			for sx: float in [-1.0, 1.0]:
				m.box(p + Vector3(sx * w * .32, 0, 0), Vector3(w * .34, h * (1.0 if sx < 0 else .88), dd * .7), c if sx < 0 else c.lightened(.1), 1, s, col(ROOF), true)
			for y: float in [.35, .66]: m.box(p + Vector3(0, h * y, 0), Vector3(w * .34, 5, dd * .3), fin, 5, .3, col(ROOF), true)
			top.x -= w * .32; tw = w * .32
		"ledge":
			m.box(p, Vector3(w * .9, h, dd * .9), c.darkened(.1), 5, s, col(ROOF), true)
			var y := 7.2
			while y < h: m.box(p + Vector3(0, y, 0), Vector3(w, 1.1, dd), c.lightened(.12)); y += 7.2
			tw *= .8
		"portal":
			for sx: float in [-1.0, 1.0]: m.box(p + Vector3(sx * w * .35, 0, 0), Vector3(w * .30, h, dd * .6), c, 2, s, roof, true)
			m.box(p, Vector3(w * .42, h * .55, dd * .6), c, 2, s, col("8fb06a"), true); m.box(p + Vector3(0, h * .82, 0), Vector3(w * .42, h * .18, dd * .6), c, 2, s, roof, true)
			tw = dd * .5
		"flatiron":
			var pts := PackedVector2Array([Vector2(-w * .5, dd * .5), Vector2(w * .38, dd * .5), Vector2(w * .5, dd * .42), Vector2(-w * .30, -dd * .5), Vector2(-w * .5, -dd * .5)])
			m.prism(p, pts, h, c, 2, s, roof, 1.0, true)
			m.prism(p + Vector3(0, h, 0), pts, 1.4, c.lightened(.15), -1, 0, roof, 1.05); m.prism(p + Vector3(0, h * .18, 0), pts, 1.0, c.lightened(.15), -1, 0, roof, 1.03)
			top += Vector3(-w * .22, 1.4, dd * .16); tw *= .42
		"campanile":
			m.box(p, Vector3(w * .62, h * .8, dd * .62), c, 0, s, roof, true); m.box(p, Vector3(w, h * .22, dd), c.darkened(.08), 0, s, roof, true)
			m.box(p + Vector3(0, h * .8, 0), Vector3(w * .7, 1.6, dd * .7), c.lightened(.14)); m.box(p + Vector3(0, h * .8 + 1.6, 0), Vector3(w * .56, h * .13, dd * .56), c.lightened(.1), -1, 0, roof, true)
			for f in 4:
				var bs := Basis(Vector3.UP, f * PI * .5); var out := (dd if f % 2 == 0 else w) * .285
				m.box(p + bs * Vector3(0, 0, out) + Vector3(0, h * .82, 0), Vector3(w * .3, w * .3, .3) if f % 2 == 0 else Vector3(.3, w * .3, w * .3), col("fffaf0", Mesher.GLOW))
				m.beam(p + bs * Vector3(0, 0, out + .25) + Vector3(0, h * .82 + w * .15, 0), p + bs * Vector3(w * .09, 0, out + .25) + Vector3(0, h * .82 + w * .2, 0), .35, col(DARKC)); m.beam(p + bs * Vector3(0, 0, out + .25) + Vector3(0, h * .82 + w * .15, 0), p + bs * Vector3(0, 0, out + .25) + Vector3(0, h * .82 + w * .27, 0), .3, col(DARKC))
			top = p + Vector3(0, h * .93 + 1.6, 0); tw *= .56
			if cr in ["garden", "sign", "ring"]: cr = "pyramid"
		"cubes":
			var y := 0.0
			for i in 5:
				var hh: float = h * [.26, .22, .20, .17, .15][i]; var o := Vector3([0, .10, -.10, .08, -.04][i] * w, 0, [0, -.08, .06, .08, -.06][i] * dd)
				m.box(p + o + Vector3(0, y, 0), Vector3(w * (.86 - i * .05), hh - .9, dd * (.86 - i * .05)), c if i % 2 == 0 else c.lightened(.2), 1, s + i * .1, col(ROOF), true)
				m.box(p + o + Vector3(0, y + hh - .9, 0), Vector3(w * .5, .9, dd * .5), col(DARKC)); y += hh; top = p + o + Vector3(0, y, 0)
			tw *= .6
		"cross":
			m.box(p, Vector3(w, h * .9, dd * .42), c, 2, s, roof, true); m.box(p, Vector3(w * .42, h, dd), c, 2, s, roof, true)
			for i in 4:
				var a := i * PI * .5 + PI * .25; m.box(p + Vector3(cos(a) * w * .32, 0, sin(a) * dd * .32), Vector3(w * .2, h * .55, dd * .2), c.lightened(.12), 0, s, col("8fb06a"))
			tw = w * .42
		"fluted":
			m.prism(p, Mesher.ngon(10, w * .46), h, c, 2, s, roof, .9, true)
			for i in 10:
				var a := i * TAU / 10; m.beam(p + Vector3(cos(a) * w * .47, 0, sin(a) * w * .47), p + Vector3(cos(a) * w * .425, h + 2, sin(a) * w * .425), 1.5, c.lightened(.18))
			m.prism(p + Vector3(0, h * .3, 0), Mesher.ngon(10, w * .47), 1.6, metal); tw *= .7
	if cr != "" and tw > 3.0: crown(m, d, cr, top, tw, h, c, metal, nm)
	return nm


# ------------------------------------------------------------------ small buildings
## A row house. side is the quarter turn it faces. Shape, trim, roof and colour all vary.
func rowhouse(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, side: int, shop: bool) -> void:
	h = snappedf(h, 3.3) + .8
	var q := side % 2; var bs := Basis(Vector3.UP, side * PI * .5)
	var ax := func(v: Vector3) -> Vector3: return v if q == 0 else Vector3(v.z, v.y, v.x)
	var k: String = pick(BRICKS + ["efe0c2", "9fb8b0", "b8a0b8", "d8c890"]); var c := col(k)
	var st: int = [3, 3, 3, 0][rng.randi() % 4]
	m.box(p, ax.call(Vector3(w, h, dd)), c, st, rng.randf_range(.5, 1.0) if rng.randf() < .7 else rng.randf() * .45, col(ROOF), true)
	var trim := col(pick(["efe0c2", "fbf4e4", "4a4460", "cfd8d0"])); var f := bs * Vector3(0, 0, dd * .5)
	var top := rng.randi() % 7
	match top:
		0: d.box(p + f + Vector3(0, h - .5, 0), ax.call(Vector3(w + .1, 1.0, 1.1)), trim)
		1:   # stepped gable
			for i in 4: m.box(p + bs * Vector3(0, h + i * .8, dd * .5 - .4), ax.call(Vector3(w * (1.0 - i * .24), .8, .8)), c)
			d.box(p + bs * Vector3(0, h + 3.2, dd * .5 - .4), ax.call(Vector3(w * .32, .25, 1.0)), trim)
		2:   # mansard with dormers
			var slate := col(pick(["4f6f7a", "5b5470", "8f3b34"]))
			m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, dd, .1) if q == 0 else Mesher.chamfer(dd, w, .1), 3.4, slate, -1, 0, col(ROOF), .8)
			for i in 2: m.box(p + bs * Vector3((i - .5) * w * .45, h + .3, dd * .5 - 1.1), ax.call(Vector3(1.4, 2.2, 1.6)), trim); d.box(p + bs * Vector3((i - .5) * w * .45, h + .6, dd * .5 - .28), ax.call(Vector3(.9, 1.5, .1)), col("8fd3e0", Mesher.GLASS))
		3:   # corner turret
			m.prism(p + bs * Vector3(w * .5 - 1.6, 3.4, dd * .5 - .9), Mesher.ngon(8, 1.9), h - 1.4, c.lightened(.08), 3, .2, trim)
			m.prism(p + bs * Vector3(w * .5 - 1.6, h + 2.0, dd * .5 - .9), Mesher.ngon(8, 2.4), 3.6, col(pick(METAL)), -1, 0, trim, .03)
		4:   # gable to the street
			m.gable(p + Vector3(0, h, 0), ax.call(Vector3(w + .4, 3.6, dd + .6)), col(pick(["5b5470", "8f3b34", "4f7f7a"])), c, q == 1)
		5: rooftop(m, d, p + Vector3(0, h, 0), w if q == 0 else dd, dd if q == 0 else w)
		6:   # arched pediment
			m.box(p + bs * Vector3(0, h, dd * .5 - .35), ax.call(Vector3(w, 1.1, .7)), trim); m.prism(p + bs * Vector3(0, h + 1.1, dd * .5 - .35), Mesher.ngon(4, w * .22, PI * .25), 1.6, trim, -1, 0, trim, .3)
	d.box(p + f + Vector3(0, 3.5, 0), ax.call(Vector3(w, .22, .3)), trim)
	if shop:
		var right := bs * Vector3.RIGHT
		shopfront(d, p + f - right * w * .5, p + f + right * w * .5, bs * Vector3.BACK, 3.9)
	else:
		var dx := w * (.25 if rng.randf() < .5 else -.25)
		for s in 3: d.box(p + f + bs * Vector3(dx, 0, .35 + (2 - s) * .38), ax.call(Vector3(1.7, .24 * (s + 1), .42)), col("cfc6b8"))
		d.box(p + f + bs * Vector3(dx, .72, .03), ax.call(Vector3(1.25, 2.3, .14)), col(pick(["2f6f6a", "8f2f2f", "3a5f9a", "4a3b33", "d9a441", "5f3f6f"])))
		d.box(p + f + bs * Vector3(dx, 3.0, .12), ax.call(Vector3(1.8, .25, .5)), trim)
	var extra := rng.randf()
	if extra < .28:         # fire escape
		var iron := col(DARKC); var yy := 4.2; var ex := -w * .22
		while yy < h - 2.5:
			d.box(p + f + bs * Vector3(ex, yy, .55), ax.call(Vector3(2.6, .1, 1.0)), iron); d.box(p + f + bs * Vector3(ex, yy + .9, 1.02), ax.call(Vector3(2.6, .07, .07)), iron)
			if yy + 3.3 < h - 2.5: d.beam(p + f + bs * Vector3(ex - 1.1, yy, .8), p + f + bs * Vector3(ex + 1.1, yy + 3.3, .8), .1, iron)
			yy += 3.3
	elif extra < .55:       # bay window
		m.prism(p + f + bs * Vector3(-w * .2, 3.8, .1), Mesher.ngon(6, 1.5), h - 5.0, trim, 3, .3, col(ROOF))
	elif extra < .72:       # balconies
		var yy := 4.4
		while yy < h - 2: d.box(p + f + bs * Vector3(w * .18, yy, .6), ax.call(Vector3(w * .4, .9, 1.1)), trim); yy += 3.3


## Mid-size buildings with a job to do: each one gets a name and a sign.
func midrise(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, faces: String) -> String:
	var kind := rng.randi() % 9; var k: String = pick(STONE + BRICKS); var c := col(k); var s := rng.randf(); var nm := ""
	var out := Vector3.BACK if "s" in faces else Vector3.FORWARD
	var yaw := 0.0 if "s" in faces else 180.0
	match kind:
		0, 1:   # hotel with a blade sign
			nm = names.hotel()
			m.box(p, Vector3(w, h, dd), c, 3, s, col(ROOF), true); m.box(p + Vector3(0, h, 0), Vector3(w + 1, 1.2, dd + 1), c.lightened(.15), -1, 0, col(ROOF))
			blade(d, nm.replace("HOTEL ", "").replace("THE ", ""), p + out * dd * .5 + Vector3(w * .32, h * .62, 0), out, pick(["8f2f3f", "2a2f5a", "2f5f5a"]), pick(["ffe07a", "ff9ac0", "9af0e0"]), 1.5)
			rooftop(m, d, p + Vector3(0, h + 1.2, 0), w, dd)
		2:      # offices with a company roof sign
			nm = names.firm(); h *= .8
			m.box(p, Vector3(w, h, dd), col(pick(GLASSY)), 5, s, col(ROOF), true); roof_sign(m, nm, p + out * dd * .4 + Vector3(0, h, 0), yaw, w * .92, pick(["ffe07a", "ff7f6a", "9af0e0", "fffdf4"]))
			m.box(p + Vector3(-w * .2, h, 0), Vector3(6, 3, 5), col("b9ad9c"), -1, 0, col(ROOF))
		3:      # parking garage
			nm = names.shop() + " Parking"
			var n := maxi(int(h * .5 / 3.4), 3)
			for i in n + 1:
				m.box(p + Vector3(0, i * 3.4 + (.0 if i == 0 else -.5), 0), Vector3(w, 1.3, dd), c.lightened(.1), -1, 0, col("6a6480"))
				if i < n: m.box(p + Vector3(0, i * 3.4 + .8, 0), Vector3(w - 1.2, 2.2, dd - 1.2), col("3f3a55"))
			m.solids.append([Transform3D(Basis(), p + Vector3(0, n * 1.7 + .4, 0)), Vector3(w, n * 3.4 + .8, dd)])
			blade(d, "PARK", p + out * dd * .5 + Vector3(-w * .3, n * 3.0, 0), out, "3a5f9a", "fff3dc", 1.6); h = n * 3.4
		4:      # apartments with balconies
			nm = names.tower() 
			m.box(p, Vector3(w * .94, h, dd * .94), c, 0, s, col(ROOF), true); var yy := 4.8
			while yy < h - 1:
				for sx in 3: d.box(p + out * dd * .47 + Vector3((sx - 1) * w * .3, yy, 0) + out * .6, Vector3(w * .2, 1.0, 1.2), c.lightened(.18))
				yy += 3.6
			text(nm, p + out * (dd * .47 + .15) + Vector3(0, 5.0, 0), yaw, 1.1, Color("fff3c0"), Color("26202f"), 120.0, w * .8); rooftop(m, d, p + Vector3(0, h, 0), w * .94, dd * .94)
		5:      # printing works: saw-tooth roof and a chimney
			nm = names.firm(); h = minf(h, 22)
			m.box(p, Vector3(w, h, dd), col(pick(BRICKS)), 4, s, col(ROOF), true)
			for t in 3: m.gable(p + Vector3(0, h, -dd * .33 + t * dd * .33), Vector3(w, 3.4, dd * .33), col("8fa4ac"), c)
			m.prism(p + Vector3(w * .38, h, -dd * .3), Mesher.ngon(8, 1.4), 15, col("a94f3e"), -1, 0, col(DARKC), .8); text(nm, p + out * (dd * .5 + .15) + Vector3(0, h - 2.4, 0), yaw, 2.4, Color("fff3dc"), Color("26202f"), 240.0, w * .9)
		6:      # stepped corner block with a painted billboard wall
			nm = names.tower()
			m.box(p, Vector3(w, h * .6, dd), c, 0, s, col("8fb06a"), true); m.box(p + Vector3(w * .12, h * .6, 0), Vector3(w * .7, h * .4, dd * .7), c.lightened(.1), 0, s, col(ROOF), true)
			billboard(m, p + Vector3(-w * .1, h * .6, dd * .36) if yaw == 0 else p + Vector3(w * .1, h * .6, -dd * .36), yaw, minf(w * .6, 11))
		7:      # round-cornered moderne block
			nm = names.firm()
			var cut := minf(w, dd) * .28
			m.box(p, Vector3(w, 5.6, dd), c.lightened(.1), -1, 0, col(ROOF), true); m.prism(p + Vector3(0, 5.6, 0), Mesher.chamfer(w, dd, cut), h - 5.6, c, 5, s, col(ROOF), 1.0, true); m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, dd, cut), 1.4, c.lightened(.2), -1, 0, col(ROOF), 1.03)
			m.box(p + out * (dd * .5 - .4), Vector3(2.4, h + 9, 2.4), c.lightened(.2)); blade(d, nm.get_slice(" ", 0).left(9), p + out * (dd * .5 + .4) + Vector3(0, h * .75, 0), out, DARKC, pick(["ffe07a", "9af0e0", "ff9a5a"]), 1.7)
		8:      # little tower block
			# shops need a wall behind them, and towers come in every shape
			m.box(p, Vector3(w, 7.4, dd), c, -1, 0, col("b9c49a"), true); nm = tower(m, d, p + Vector3(0, 7.4, 0), w * .92, dd * .92, maxf(h * 1.25, 44) - 7.4)
			text(nm, p + out * (dd * .5 + .4) + Vector3(0, 6.2, 0), yaw, 1.2, Color("fff3c0"), Color("26202f"), 120.0, w * .8)
	var snug := .94 if kind == 4 else 1.0
	fronts(d, p, w * snug, dd * snug, 4.2, faces, kind != 3)
	return nm
