class_name Arch
extends RefCounted
## Building designs. Every tower gets a different combination of shape, crown and colour, and its own name.

const STONE := ["f1e4c8", "e8cfa0", "dcd8cc", "d98b6a", "c98a80", "e6b98a", "cfd8d0", "e0a890", "b8c4b0", "f0d9a0"]
const GLASSY := ["5fa9ad", "4f86ae", "6f7fa6", "3f7f8c", "7fb4b8", "56649a", "5f9f8a", "8a86c0", "c08a7a", "3f6f9f"]
const BRICKS := ["c2603f", "a94f3e", "d99a6c", "b8784f", "8f5a4c", "cf8a5a", "9a4a4a", "b0a08a", "7f6a6a", "e0b080"]
const METAL := ["f0bb45", "e0764a", "3f8f7a", "d9dde0", "b9793a", "4f7f9a"]
const ROOF := "77708c"
const DARKC := "3b3550"
const SHAPES := ["deco", "slab", "round", "twin", "taper", "twist", "bullet", "braced", "terrace", "wedge", "bridge", "ledge", "portal", "flatiron", "campanile", "cubes", "cross", "fluted"]
const CROWNS := ["spire", "fins", "dome", "pyramid", "lantern", "ziggurat", "mast", "ring", "garden", "sign"]

var rng := RandomNumberGenerator.new()
var names := Names.new()
var host: Node3D
var made := {}              # every shape/crown/colour combination used so far
var sg := Signs.new()
var fr := Fronts.new()
var written: Array = []     # every line of lettering put up, for the tests


func _init() -> void:
	sg.rng = rng; fr.rng = rng; fr.sg = sg


## Signs go into two meshes per block: small ones for the street, big ones that read across town.
func begin(m: Mesher, d: Mesher) -> void:
	sg.m = m; sg.d = d; sg.near = Glyphs.new(); sg.far = Glyphs.new()


func finish(parent: Node3D, close := 210.0, long := 950.0) -> void:
	for q: Array in [[sg.near, close], [sg.far, long]]:
		var l: Glyphs = q[0]
		if not l.v.is_empty(): parent.add_child(l.node(q[1]))
		written.append_array(l.lines)


func col(h: String, k := Mesher.PLAIN) -> Color:
	return Mesher.col(h, k)


func pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


## The door side of a building as a wall to put things on: the middle of its foot, x to the right, z outward.
static func side(p: Vector3, w: float, dd: float, face: String) -> Transform3D:
	var out: Vector3 = {"s": Vector3.BACK, "n": Vector3.FORWARD, "e": Vector3.RIGHT, "w": Vector3.LEFT}[face]
	return Signs.wall(p + Vector3(out.x * w * .5, 0, out.z * dd * .5), out)


## Shops on the sides of a building that face a street. faces is a set of "nsew"; lobbies are the names over the doors, one side each.
func fronts(d: Mesher, p: Vector3, w: float, dd: float, h := 4.2, faces := "nsew", named := true, lobbies: Array = []) -> void:
	for i in faces.length():
		var c := faces[i]; fr.row(d, side(p, w, dd, c), w if c in "sn" else dd, h, names, named, lobbies[i] if i < lobbies.size() else "")


func doorway(d: Mesher, p: Vector3, w: float, k: String) -> void:
	d.box(p + Vector3(0, 0, .3), Vector3(w + 1.6, 5.4, .8), col("efe0c2")); d.solids.append([Transform3D(Basis(), p + Vector3(0, 2.7, .3)), Vector3(w + 1.6, 5.4, 1.0)])
	d.box(p + Vector3(0, .1, .72), Vector3(w, 4.2, .12), col("8fd3e0", Mesher.GLASS))
	for i in 5: d.box(p + Vector3((i - 2) * w / 4, .1, .8), Vector3(.18, 4.2, .12), col(DARKC))
	d.box(p + Vector3(0, 4.3, 1.9), Vector3(w + 2.4, .4, 3.6), col(k))
	d.under(p + Vector3(0, 4.3, 1.9), Vector2(w + 2.4, 3.6), col(k).darkened(.3))
	d.box(p + Vector3(0, .02, 2.4), Vector3(w * .6, .03, 4.4), col(k).darkened(.1))


func rooftop(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, yaw := 0.0) -> void:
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
		var bs := Basis(Vector3.UP, deg_to_rad(yaw)); var turned := absf(sin(deg_to_rad(yaw))) > .5
		sg.billboard(names.ad(), p + bs * Vector3(0, 0, (w if turned else dd) * .5 - 1.6), yaw, minf((dd if turned else w) * .86, 12))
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
			sg.roof(nm.get_slice(" ", 0), ["star", "sun", "bolt", "crown", "gem", "atom", "moon", "eye"][rng.randi() % 8], p + Vector3(0, 0, w * .36), 0, w * .95)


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
func rowhouse(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, side_: int, shop: bool) -> void:
	h = snappedf(h, 3.3) + .8
	var lift := Fronts.top(3.9) if shop else 0.0
	if shop: h = maxf(h, lift + 4.2)
	var q := side_ % 2; var bs := Basis(Vector3.UP, side_ * PI * .5)
	var ax := func(v: Vector3) -> Vector3: return v if q == 0 else Vector3(v.z, v.y, v.x)
	var k: String = pick(BRICKS + ["efe0c2", "9fb8b0", "b8a0b8", "d8c890"]); var c := col(k)
	var st: int = [3, 3, 3, 0][rng.randi() % 4]; var cols := maxi(roundi(w / Mesher.CELL[st].x), 1); var pitch := w / cols
	m.box(p, ax.call(Vector3(w, h, dd)), c, st, rng.randf_range(.5, 1.0) if rng.randf() < .7 else rng.randf() * .45, col(ROOF), true, lift)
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
			m.prism(p + bs * Vector3(w * .5 - 1.6, 5.6, dd * .5 - .9), Mesher.ngon(8, 1.9), h - 3.6, c.lightened(.08), 3, .2, trim)
			m.prism(p + bs * Vector3(w * .5 - 1.6, h + 2.0, dd * .5 - .9), Mesher.ngon(8, 2.4), 3.6, col(pick(METAL)), -1, 0, trim, .03)
			m.prism(p + bs * Vector3(w * .5 - 1.6, 5.0, dd * .5 - .9), Mesher.ngon(8, 1.2), .6, trim, -1, 0, trim, 1.6)
		4:   # gable to the street
			m.gable(p + Vector3(0, h, 0), ax.call(Vector3(w + .4, 3.6, dd + .6)), col(pick(["5b5470", "8f3b34", "4f7f7a"])), c, q == 1)
		5: rooftop(m, d, p + Vector3(0, h, 0), w if q == 0 else dd, dd if q == 0 else w, side_ * 90.0)
		6:   # arched pediment
			m.box(p + bs * Vector3(0, h, dd * .5 - .35), ax.call(Vector3(w, 1.1, .7)), trim); m.prism(p + bs * Vector3(0, h + 1.1, dd * .5 - .35), Mesher.ngon(4, w * .22, PI * .25), 1.6, trim, -1, 0, trim, .3)
	var g := Signs.wall(p + f, bs * Vector3.BACK); var hall := rng.randi() % cols; var dx := -w * .5 + (hall + .5) * pitch
	if shop: fr.row(d, g, w, 3.9, names)
	else: _stoop(d, Signs.at(g, dx, 0), minf(pitch - .1, 2.5), trim)
	if not shop: d.box(p + f + Vector3(0, 3.42, 0), ax.call(Vector3(w, .2, .3)), trim)
	# iron and stone on the front, lined up with the windows and clear of the door
	var extra := rng.randf(); var at := (hall + 1 + rng.randi() % maxi(cols - 1, 1)) % cols; var ex := -w * .5 + (at + .5) * pitch; var y0 := lift if shop else 3.3; var fl: float = (h - lift) / maxf(floorf((h - lift) / Mesher.CELL[st].y + .35), 1.0); y0 = lift + (0.0 if shop else fl)
	if top == 3: ex = -absf(ex)
	if extra < .28:         # fire escape
		var iron := col(DARKC); var yy := y0 + .1
		while yy < h - 2.5:
			d.slab(g, Vector3(ex - 1.3, yy, .0), Vector3(ex + 1.3, yy + .09, 1.0), iron); d.slab(g, Vector3(ex - 1.3, yy + .85, .94), Vector3(ex + 1.3, yy + .92, 1.0), iron)
			for i in 6: d.slab(g, Vector3(ex - 1.3 + i * .51, yy, .95), Vector3(ex - 1.26 + i * .51, yy + .9, .99), iron)
			if yy + fl < h - 2.5: d.beam(g * Vector3(ex - 1.1, yy, .7), g * Vector3(ex + 1.1, yy + fl, .7), .09, iron); d.beam(g * Vector3(ex - 1.1, yy, .4), g * Vector3(ex + 1.1, yy + fl, .4), .09, iron)
			yy += fl
	elif extra < .55 and top != 3:       # bay window
		m.prism(g * Vector3(ex, y0, -.1), Mesher.ngon(6, 1.5), h - y0 - 1.0, trim, 3, .3, col(ROOF)); m.prism(g * Vector3(ex, y0 - .7, -.1), Mesher.ngon(6, .7), .7, trim, -1, 0, trim, 2.2)
	elif extra < .72:       # window boxes
		var yy := y0
		while yy < h - 2:
			for i in cols: d.slab(g, Vector3(-w * .5 + (i + .5) * pitch - .55, yy + fl * .14, .0), Vector3(-w * .5 + (i + .5) * pitch + .55, yy + fl * .22, .32), trim); d.put("bush", g * Vector3(-w * .5 + (i + .5) * pitch, yy + fl * .20, .16), i * 40, .24)
			yy += fl


## Front steps and a door in a stone surround, wide enough to take the place of the window behind it.
func _stoop(d: Mesher, g: Transform3D, w: float, trim: Color) -> void:
	var k := col(pick(["2f6f6a", "8f2f2f", "3a5f9a", "4a3b33", "d9a441", "5f3f6f", "3f6f4a", "c8602f"])); var hw := w * .5; var y := .66
	d.slab(g, Vector3(-hw, 0, .0), Vector3(hw, 3.4, .10), trim.darkened(.10))
	for i in 3: d.slab(g, Vector3(-.95, 0, .1), Vector3(.95, .22 * (i + 1), 1.35 - i * .4), col("cfc6b8"))
	for s: float in [-1.0, 1.0]: d.slab(g, Vector3(s * .78 - .12, y, .08), Vector3(s * .78 + .12, 3.02, .26), trim); d.slab(g, Vector3(s * 1.02 - .06, 0, .1), Vector3(s * 1.02 + .06, .95, 1.4), trim.darkened(.2))
	d.slab(g, Vector3(-1.05, 3.0, .08), Vector3(1.05, 3.22, .55), trim); d.slab(g, Vector3(-.62, y, .1), Vector3(.62, 2.72, .16), k); d.slab(g, Vector3(-.62, 2.76, .1), Vector3(.62, 2.98, .14), col("a6dce8", Mesher.SHOP))
	if rng.randf() < .5:
		for i in 4: d.slab(g, Vector3((i % 2) * .54 - .46, y + .18 + (i / 2) * .95, .15), Vector3((i % 2) * .54 - .08, y + .92 + (i / 2) * .95, .18), k.lightened(.13))
	else: d.slab(g, Vector3(-.4, y + 1.05, .15), Vector3(.4, y + 1.85, .18), col("a6dce8", Mesher.SHOP)); d.slab(g, Vector3(-.4, y + .15, .15), Vector3(.4, y + .85, .18), k.lightened(.13))
	d.slab(g, Vector3(.44, y + .9, .15), Vector3(.52, y + 1.05, .24), col("f0c060")); sg.near.line(str(100 + rng.randi() % 880), "staatliches", Signs.at(g, 0, 2.80, .15), .13, Glyphs.Coat.new("26202f", "26202f", .0)); sg.near.lines.pop_back()


## Mid-size buildings with a job to do: each one gets a name and a sign.
func midrise(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, faces: String) -> String:
	var kind: int = sg.choose("midrise", range(11)); var k: String = pick(STONE + BRICKS); var c := col(k); var s := rng.randf(); var nm := ""
	var main := faces[0]; var out := Vector3.BACK if "s" in faces else Vector3.FORWARD
	var yaw := 0.0 if "s" in faces else 180.0; var lift := Fronts.top(4.2); var shops := true; var roof := col(ROOF); var g := side(p, w, dd, main)
	var corner := Signs.at(g, w * .5 - 1.3 if rng.randf() < .5 else -w * .5 + 1.3, 0)
	match kind:
		0, 1:   # hotel: a tall blade, or its name along the roof
			nm = names.hotel(); h = maxf(h, 19.0)
			var ps: String = pick(["moon", "crown", "star", "key", "gull", "sun", "cat", "heart", "owl", "anchor"]); m.box(p, Vector3(w, h, dd), c, 3 if kind == 0 else 0, s, roof, true, lift); m.box(p + Vector3(0, h, 0), Vector3(w + 1, 1.2, dd + 1), c.lightened(.15), -1, 0, roof)
			if kind == 0: var tall := clampf(h - 10.0, 9.0, 24.0); sg.blade(Names.short(nm) if rng.randf() < .8 else "HOTEL", ps, corner * Vector3(0, 8.6 + tall * .5, 0), out, tall); rooftop(m, d, p + Vector3(0, h + 1.2, 0), w, dd, yaw)
			else: sg.roof(nm, ps, p + out * (dd * .5 - 1.6) + Vector3(0, h + 1.2, 0), yaw, w * .94)
		2:      # offices with a company roof sign
			nm = names.firm(); h = maxf(h * .8, 15.0)
			m.box(p, Vector3(w, h, dd), col(pick(GLASSY)), 5, s, roof, true, lift); sg.roof(nm, pick(["atom", "bolt", "envelope", "plane", "gem", "wrench", "leaf", "ring", "rocket", "book", "drop", "eye"]), p + out * (dd * .5 - 1.6) + Vector3(0, h, 0), yaw, w * .92)
			m.box(p + Vector3(-w * .2, h, 0), Vector3(6, 3, 5), col("b9ad9c"), -1, 0, roof)
		3:      # parking garage
			var t := names.shop("garage"); nm = t["name"]; shops = false
			var n := maxi(int(h * .5 / 3.4), 3)
			for i in n + 1:
				m.box(p + Vector3(0, i * 3.4 + (.0 if i == 0 else -.5), 0), Vector3(w, 1.3, dd), c.lightened(.1), -1, 0, col("6a6480"))
				if i < n:
					m.box(p + Vector3(0, i * 3.4 + .8, 0), Vector3(w - 1.2, 2.2, dd - 1.2), col("3f3a55"))
					for q in 5: d.slab(g, Vector3(lerpf(-w * .5, w * .5, q / 4.0) - .25 + (.25 if q == 0 else -.25 if q == 4 else 0.0), i * 3.4 + .8, -.5), Vector3(lerpf(-w * .5, w * .5, q / 4.0) + .25 + (.25 if q == 0 else -.25 if q == 4 else 0.0), i * 3.4 + 2.95, -.02), c)
			m.solids.append([Transform3D(Basis(), p + Vector3(0, n * 1.7 + .4, 0)), Vector3(w, n * 3.4 + .8, dd)])
			h = n * 3.4 + .8; t["lead"] = ""; t["main"] = nm; sg.shop(Signs.at(g, 0, 3.55, .02), minf(w * .62, 13), 1.75, t, pick(["checker", "lightbox", "arrow", "plank", "neon", "tiles" if nm.length() < 11 else "channel"]))
			var tall := clampf(h - 7.0, 8.0, 14.0); sg.blade("PARK", "car", corner * Vector3(0, 7.4 + tall * .5, 0), out, tall)
			for q: float in [-.27, .27]: d.slab(g, Vector3(q * w - 2.3, .05, -.58), Vector3(q * w + 2.3, 2.75, -.05), col("2a2438")); d.slab(g, Vector3(q * w - 2.3, 2.45, -.05), Vector3(q * w + 2.3, 2.70, .06), col("ffd35c")); sg.centre(sg.near, "IN" if q < 0 else "OUT", "staatliches", Signs.at(g, q * w, 2.575, .08), .18, Glyphs.Coat.new("26202f", "26202f", .0))
		4:      # apartments with balconies on every window bay
			nm = names.tower(); w *= .94; dd *= .94; g = side(p, w, dd, main); h = maxf(h, 14.0)
			m.box(p, Vector3(w, h, dd), c, 0, s, roof, true, lift); var cols := maxi(roundi(w / 3.2), 1); var fl := (h - lift) / maxf(floorf((h - lift) / 3.6 + .35), 1.0); var yy := lift; var stagger := rng.randf() < .5; var i := 0
			while yy < h - 2:
				for q in cols:
					if q % 2 == (i % 2 if stagger else 0): var x := -w * .5 + (q + .5) * w / cols; d.slab(g, Vector3(x - 1.25, yy + .06, .0), Vector3(x + 1.25, yy + .24, 1.3), c.lightened(.2)); d.slab(g, Vector3(x - 1.25, yy + .24, 1.22), Vector3(x + 1.25, yy + 1.0, 1.3), c.lightened(.1))
				yy += fl; i += 1
			rooftop(m, d, p + Vector3(0, h, 0), w, dd, yaw)
		5:      # printing works: saw-tooth roof and a chimney
			nm = names.firm(); h = clampf(h, 15.0, 22.0)
			m.box(p + Vector3(0, h - 3.6, 0), Vector3(w, 3.6, dd), c, -1, 0, roof, true); m.box(p, Vector3(w, h - 3.6, dd), c, 4, s, roof, true, lift)
			for t in 3: m.gable(p + Vector3(0, h, -dd * .33 + t * dd * .33), Vector3(w, 3.4, dd * .33), col("8fa4ac"), c)
			m.prism(p + Vector3(w * .38, h, -dd * .3), Mesher.ngon(8, 1.4), 15, col("a94f3e"), -1, 0, col(DARKC), .8); _wall_name(Signs.at(g, 0, h - 1.9, .02), w - 1.0, 3.0, nm)
		6:      # stepped corner block with a billboard on the terrace
			nm = names.tower(); h = maxf(h, 20.0)
			m.box(p, Vector3(w, h * .6, dd), c, 0, s, col("8fb06a"), true, lift); m.box(p + Vector3(w * .12, h * .6, 0), Vector3(w * .7, h * .4, dd * .7), c.lightened(.1), 0, s, roof, true)
			sg.billboard(names.ad(), Signs.at(g, -w * .14, h * .6, -1.4).origin, yaw, minf(w * .62, 12))
			for i in 3: d.put("bush", Signs.at(g, w * (.26 + i * .09), h * .6, -1.0).origin, i * 50, 1.1)
		7:      # round-cornered moderne block
			nm = names.firm()
			var cut := minf(w, dd) * .28; h = maxf(h, 17.0)
			m.box(p, Vector3(w, 6.1, dd), c.lightened(.1), -1, 0, roof, true); m.prism(p + Vector3(0, 6.1, 0), Mesher.chamfer(w, dd, cut), h - 6.1, c, 5, s, roof, 1.0, true); m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, dd, cut), 1.4, c.lightened(.2), -1, 0, roof, 1.03)
			m.box(p + out * (dd * .5 - 1.0), Vector3(2.4, h + 7, 1.9), c.lightened(.2)); var tall := clampf(h - 4.0, 10.0, 22.0); sg.blade(Names.short(nm), pick(["bolt", "atom", "spark", "star", "eye", "sun"]), g * Vector3(0, 7.6 + tall * .5, -.05), out, tall)
		8:      # little tower block
			# shops need a wall behind them, and towers come in every shape
			m.box(p, Vector3(w, 7.4, dd), c, -1, 0, col("b9c49a"), true); nm = tower(m, d, p + Vector3(0, 7.4, 0), w * .92, dd * .92, maxf(h * 1.25, 44) - 7.4)
		9:      # a blank wall is a gift to a painter
			nm = names.tower(); h = clampf(h, 17.0, 30.0)
			m.box(p, Vector3(w, h, dd), c, 3, s, roof, true, lift); sg.mural(Signs.at(g, 0, lift + .3, .03), w - 1.2, h - lift - 1.2, names.motto(), [pick(["guitar", "note", "vinyl", "rocket"]), pick(["heart", "sun", "eye", "star"]), pick(["flower", "gull", "cat", "fish", "leaf"])]); rooftop(m, d, p + Vector3(0, h, 0), w, dd, yaw)
			for i in 3: d.beam(g * Vector3((i - 1) * w * .3, h + .1, .1), g * Vector3((i - 1) * w * .3, h + .5, 1.6), .08, col(DARKC)); d.slab(g, Vector3((i - 1) * w * .3 - .3, h + .36, 1.5), Vector3((i - 1) * w * .3 + .3, h + .56, 1.9), col("ffe7a0", Mesher.GLOW))
		10:     # a department store: glass corner, its name across the front
			nm = names.firm(); h = clampf(h, 16.0, 26.0)
			m.box(p + Vector3(0, h - 4.4, 0), Vector3(w, 4.4, dd), c, -1, 0, roof, true); m.box(p, Vector3(w, h - 4.4, dd), c, [4, 2, 0][rng.randi() % 3], s, roof, true, lift); m.box(p + Vector3(0, h, 0), Vector3(w + .8, .9, dd + .8), c.lightened(.16), -1, 0, roof)
			_wall_name(Signs.at(g, 0, h - 2.2, .02), w - 1.2, 3.4, nm); rooftop(m, d, p + Vector3(0, h + .9, 0), w, dd, yaw)
			for i in 4: var x := lerpf(-w * .42, w * .42, i / 3.0); d.beam(g * Vector3(x, h + .6, .2), g * Vector3(x, h + 5.0, .9), .10, col("f7eeda")); d.plate(Signs.at(g, x + .75, h + 3.9, .8), Signs.shape("flag", 1.4, .8), .0, .03, col(["d9483b", "2f8f8a", "ffd35c", "3a5f9a"][i]), col(DARKC), true)
	if shops: fronts(d, p, w, dd, 4.2, faces, true, [nm] if w > 13.0 else []); fr.yard(d, side(p, w, dd, "n" if "s" in faces else "s"), w)
	return nm


## A firm's name along the top of its wall: painted, boxed, or in solid letters with a badge.
func _wall_name(f: Transform3D, w: float, h: float, nm: String) -> void:
	var p: Array = Signs.PAINT[sg.choose("wallpaint", range(Signs.PAINT.size()))]; var font: String = sg.choose("wallfont", ["alfa-slab-one", "rye", "limelight", "bowlby", "staatliches", "luckiest-guy", "holtwood-one-sc", "righteous", "ultra", "lobster", "black-ops-one", "sancreek", "abril-fatface", "chango", "bungee", "racing-sans-one"].filter(func(q: String) -> bool: return q != "bowlby")); var kind := rng.randi() % 4; var s := {"name": nm, "lead": "", "main": nm}
	var ic: String = pick(["atom", "bolt", "star", "wrench", "gem", "anchor", "book", "leaf", "crown", "owl", "ring", "sun"]); var i := h * .8; var fill := "fff3dc"; var K := func(x: String) -> Color: return col(x, Mesher.LIT)
	match kind:
		0: sg.m.slab(f, Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .05), K.call(p[2])); sg.m.edge(f, Signs.shape("", w, h), .12, .08, .06, K.call(p[3]))
		1: sg.m.plate(f, Signs.shape("round", w, h), .0, .3, K.call(p[0]), K.call(p[2])); sg.m.edge(f, Signs.shape("round", w, h), .10, .10, .32, col(p[3], Mesher.GLOW)); fill = p[1]
		2: sg.m.slab(f, Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .04), K.call(p[0])); fill = p[1]
		3: sg.m.slab(f, Vector3(-w * .5, -h * .30, .0), Vector3(w * .5, h * .30, .06), K.call(p[2])); sg.m.slab(f, Vector3(-w * .5, -h * .42, .0), Vector3(w * .5, -h * .34, .1), K.call(p[3])); sg.m.slab(f, Vector3(-w * .5, h * .34, .0), Vector3(w * .5, h * .42, .1), K.call(p[3]))
	var z := .33 if kind == 1 else .08; sg.m.plate(Signs.at(f, -w * .5 + i * .72, 0, z - .03), Signs.shape(["disc", "shield", "hex", "burst"][rng.randi() % 4], i, i), .0, .12, K.call(p[3]), K.call(p[2])); sg.pic(sg.far, ic, Signs.at(f, -w * .5 + i * .72, 0, z + .12), i * .62, p[0] if absf(Signs.light(p[0]) - Signs.light(p[3])) > .15 else p[2], p[2], .9)
	sg.title(sg.far, s, font, Signs.at(f, i * .62, 0, z), w - i * 1.5 - .8, h * (.62 if kind != 3 else .44), sg.inkfor(font, fill, p[2], p[3], ["block", "drop", "fade", "shine", "inline"][rng.randi() % 5] if kind != 2 else "worn", .9, .0 if kind == 2 else .10)); sg.log.append([nm, "wall %d" % kind, font, p[0], ic])


## Plain lettering in the house comic face, for small notices.
func text(t: String, p: Vector3, yaw: float, size: float, k := Color("fff3c0"), outline := Color("26202f"), far := 0.0, max_w := 0.0) -> void:
	sg.plain(t, "bangers", p, yaw, size * .74, k.to_html(false), outline.to_html(false), max_w, 0.0, "", far >= 200.0 or size > 2.0)
