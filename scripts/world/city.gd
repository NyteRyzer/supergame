class_name City
extends Node3D
## Builds Metro City block by block from the plan. The same seed gives everyone the same city.

const ROOF := "77708c"
const GOLD := "f0bb45"
const DARKC := "3b3550"

var scatter: Scatter
var ar: Arch
var towers: Array = []        # [name, position, height] of every named tower
var spinners: Array = []      # [node, axis, speed]
var _rng: RandomNumberGenerator
var _train: Node3D
var _train_t := 0.0


func build(sc: Scatter, tick: Callable) -> void:
	scatter = sc
	ar = Arch.new(); ar.host = self; _rng = ar.rng
	_ground()
	var n := 0; var all := (Plan.NX * 2 + 1.0) * (Plan.NZ * 2 + 1.0)
	for i in range(-Plan.NX, Plan.NX + 1):
		for j in range(-Plan.NZ, Plan.NZ + 1):
			n += 1
			if i == Plan.RIVER: continue
			_block(Vector2i(i, j))
			if n % 8 == 0: await tick.call(n / all)
	_edge()
	_river()
	_railway()


## Street surface, split in strips so far parts can be skipped, with a gap for the river.
func _ground() -> void:
	var ex := (Plan.NX + .5) * Plan.PITCH + Plan.ROAD; var ez := (Plan.NZ + .5) * Plan.PITCH + Plan.ROAD
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ground.gdshader")
	var cuts := [-ex, -396.0, 0.0, 403.0]
	for q: Array in [[-ex, -480.0], [-480.0, 0.0], [0.0, 403.0], [477.0, ex]]:
		var g := MeshInstance3D.new(); var pm := PlaneMesh.new()
		pm.size = Vector2(q[1] - q[0], ez * 2); pm.subdivide_width = 8; pm.subdivide_depth = 20
		g.mesh = pm; g.position.x = (q[0] + q[1]) * .5; g.material_override = m; add_child(g)
	for z: float in Plan.BRIDGES:
		var g := MeshInstance3D.new(); var pm := PlaneMesh.new()
		pm.size = Vector2(74, 14); g.mesh = pm; g.position = Vector3(440, 0, z); g.material_override = m; add_child(g)


## Promenade and sea wall around the grid.
func _edge() -> void:
	var m := Mesher.new()
	var ex := (Plan.NX + .5) * Plan.PITCH + Plan.ROAD; var ez := (Plan.NZ + .5) * Plan.PITCH + Plan.ROAD
	var pave := Mesher.col("cfc4b4", Mesher.PAVE); var wall := Mesher.col("8d8794")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3((-ex - 9 + 403) * .5, -8, s * (ez + 4.5)), Vector3(ex + 9 + 403, 8.15, 9), wall, -1, 0, pave)
		m.box(Vector3((ex + 9 + 477) * .5, -8, s * (ez + 4.5)), Vector3(ex + 9 - 477, 8.15, 9), wall, -1, 0, pave)
		if s > 0:
			m.box(Vector3(ex + 4.5, -8, 0), Vector3(9, 8.15, ez * 2), wall, -1, 0, pave)
		else:
			for k: float in [-1.0, 1.0]:        # leave a gap for the highway on the west side
				var a := Plan.HIGHWAY_Z + k * 9.0; var b := k * ez
				m.box(Vector3(-ex - 4.5, -8, (a + b) * .5), Vector3(9, 8.15, absf(b - a)), wall, -1, 0, pave)
			m.box(Vector3(-ex - 4.5, -8, Plan.HIGHWAY_Z), Vector3(9, 8.02, 18), Mesher.col("5c5673"))
	for i in range(-Plan.NX, Plan.NX + 1):
		if i == Plan.RIVER: continue
		for s: float in [-1.0, 1.0]:
			scatter.add("lamp", Vector3(i * 88.0, .15, s * (ez + 7.6)), 0 if s > 0 else 180)
			scatter.add("bench", Vector3(i * 88.0 + 20, .15, s * (ez + 6)), 0 if s > 0 else 180)
			scatter.add("tree_b", Vector3(i * 88.0 + 38, .15, s * (ez + 6)), i * 40, .9)
	add_child(m.node())


## The Halden River: stone embankments, five crossings, and one bridge worth a postcard.
func _river() -> void:
	var m := Mesher.new(); var ez := (Plan.NZ + .5) * Plan.PITCH + Plan.ROAD + 9
	var pave := Mesher.col("d2c8b8", Mesher.PAVE); var stone := Mesher.col("a8a0a0")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(440 + s * 34.5, -8, 0), Vector3(5, 8.15, ez * 2), stone, -1, 0, pave)
		m.box(Vector3(440 + s * 32.3, .15, 0), Vector3(.5, .9, ez * 2), stone, -1, 0, Mesher.col("cfc6b8"))
		for j in range(-Plan.NZ, Plan.NZ + 1):
			scatter.add("lamp", Vector3(440 + s * 33.4, .15, j * 88.0 + 20), 90 * s); scatter.add("bench", Vector3(440 + s * 34.4, .15, j * 88.0), -90 * s)
	var copper := Mesher.col("3f8f7a"); var red := Mesher.col("d9603a")
	for z: float in Plan.BRIDGES:
		m.box(Vector3(440, -1.3, z), Vector3(76, 1.28, 21), Mesher.col("8d8794"))
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(440, -.1, z + s * 8.7), Vector3(76, .25, 3.2), stone, -1, 0, pave); m.box(Vector3(440, .1, z + s * 10.3), Vector3(76, 1.0, .3), copper if z != 44.0 else red)
		if z == 44.0: continue
		var kind := int(absf(z)) % 3
		for s: float in [-1.0, 1.0]:
			if kind == 1:       # bowstring arch
				var last := Vector3(404, 0, z + s * 10.4)
				for i in 13:
					var t := i / 12.0; var q := Vector3(lerpf(404, 476, t), sin(t * PI) * 13.0, z + s * 10.4)
					if i > 0: m.beam(last, q, .9, copper); m.beam(q, Vector3(q.x, 0, q.z), .25, copper)
					last = q
			elif kind == 0:     # truss
				for i in 9:
					var x := 404.0 + i * 8.0
					m.beam(Vector3(x, 0, z + s * 10.4), Vector3(x + 4, 6, z + s * 10.4), .45, red); m.beam(Vector3(x + 4, 6, z + s * 10.4), Vector3(x + 8, 0, z + s * 10.4), .45, red)
				m.beam(Vector3(408, 6, z + s * 10.4), Vector3(472, 6, z + s * 10.4), .6, red)
			else:               # stone piers with lamps
				for i in 4: m.box(Vector3(413 + i * 18, -8, z + s * 9.6), Vector3(4, 12, 4), stone, -1, 0, Mesher.col("e9dcc0")); m.box(Vector3(413 + i * 18, 4, z + s * 9.6), Vector3(1.4, 1.8, 1.4), Mesher.col("ffe7a0", Mesher.GLOW))
		for x: float in [420.0, 440.0, 460.0]: m.box(Vector3(x, -8, z), Vector3(3, 7, 18), stone)
	# Halden Bridge: twin deco pylons, swept cables
	for x: float in [414.0, 466.0]:
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(x, -8, 44 + s * 11.5), Vector3(5, 38, 4.6), Mesher.col("f1e4c8"), -1, 0, Color(0, 0, 0, 0), true); m.box(Vector3(x, 30, 44 + s * 11.5), Vector3(3.8, 14, 3.5), Mesher.col("f1e4c8")); m.box(Vector3(x, 44, 44 + s * 11.5), Vector3(2.4, 7, 2.2), Mesher.col(GOLD))
		for y: float in [22.0, 40.0]: m.box(Vector3(x, y, 44), Vector3(2.6, 3.0, 20), Mesher.col("e2c69a"))
	for s: float in [-1.0, 1.0]:
		var pts := []
		for i in 25:
			var t := i / 24.0; var x := lerpf(380, 500, t); var y := 0.0
			if x < 414: y = lerpf(3, 43, (x - 380) / 34.0)
			elif x > 466: y = lerpf(43, 3, (x - 466) / 34.0)
			else: y = 43 - 33.0 * (1.0 - pow((x - 440) / 26.0, 2))
			pts.append(Vector3(x, y, 44 + s * 11.5))
		for i in 24:
			m.beam(pts[i], pts[i + 1], .7, red)
			if i > 0: m.beam(pts[i], Vector3(pts[i].x, .5, 44 + s * 11.0), .16, red)
	ar.text("HALDEN BRIDGE", Vector3(412.6, 23.5, 44), -90, 2.4, Color("c8402f"), Color("fff3dc"), 260.0); ar.text("HALDEN BRIDGE", Vector3(467.4, 23.5, 44), 90, 2.4, Color("c8402f"), Color("fff3dc"), 260.0)
	add_child(m.node()); add_child(m.body())


## The elevated line runs over Fourteenth Street from the station to the park, one silver train on it.
func _railway() -> void:
	var m := Mesher.new(); var z := 132.0; var iron := Mesher.col("3f7f6f"); var x := -900.0
	while x < 396.0:
		for s: float in [-1.0, 1.0]: m.box(Vector3(x, 0, z + s * 3.3), Vector3(.8, 8.4, .8), iron)
		m.box(Vector3(x, 8.0, z), Vector3(1.0, 1.0, 8.4), iron); m.beam(Vector3(x, 6.4, z - 3.3), Vector3(x, 8.2, z - 1.6), .3, iron); m.beam(Vector3(x, 6.4, z + 3.3), Vector3(x, 8.2, z + 1.6), .3, iron)
		x += 22.0
	m.box(Vector3(-255, 9.0, z), Vector3(1300, .7, 6.4), iron, -1, 0, Mesher.col("6b5a5a")); m.under(Vector3(-255, 9.0, z), Vector2(1300, 6.4), iron.darkened(.3))
	for s: float in [-1.0, 1.0]: m.box(Vector3(-255, 9.7, z + s * 3.1), Vector3(1300, .9, .2), iron)
	m.solids.append([Transform3D(Basis(), Vector3(-255, 9.3, z)), Vector3(1300, .9, 6.4)])
	add_child(m.node()); add_child(m.body())
	_train = Node3D.new(); add_child(_train)
	var t := Mesher.new()
	for i in 4:
		var o := Vector3((i - 1.5) * 17.4, 0, 0)
		t.box(o + Vector3(0, .5, 0), Vector3(16.6, 3.2, 3.0), Mesher.col("d9dde0"), -1, 0, Mesher.col("b0b6bc")); t.box(o + Vector3(0, 1.0, 0), Vector3(16.7, .4, 3.08), Mesher.col("d9483b"))
		for w in 6:
			for s: float in [-1.0, 1.0]: t.box(o + Vector3(-6.6 + w * 2.64, 1.9, s * 1.5), Vector3(1.9, 1.1, .08), Mesher.col("8fd3e0", Mesher.GLASS))
		t.box(o, Vector3(13, .5, 2.4), Mesher.col(DARKC))
	for s: float in [-1.0, 1.0]: t.box(Vector3(s * 34.4, 1.7, 0), Vector3(.1, 1.3, 2.2), Mesher.col("8fd3e0", Mesher.GLASS)); t.box(Vector3(s * 34.45, .9, 0), Vector3(.1, .4, 1.8), Mesher.col("fff3c0", Mesher.GLOW))
	_train.add_child(t.node())


func _process(dt: float) -> void:
	for q: Array in spinners: (q[0] as Node3D).rotate_object_local(q[1], dt * q[2])
	_train_t += dt * .022
	_train.position = Vector3(lerpf(-860, 330, smoothstep(.04, .96, pingpong(_train_t, 1.0))), 9.75, 132)


func _block(b: Vector2i) -> void:
	_rng.seed = hash(b) * 31 + 77
	var o := Plan.block_center(b)
	var kind := Plan.district(b)
	var m := Mesher.new()        # always drawn
	var d := Mesher.new()        # street-level detail, drawn up close
	m.box(o, Vector3(Plan.SLAB * 2, Plan.CURB, Plan.SLAB * 2), Mesher.col("d2c8b8", Mesher.PAVE))
	match kind:
		"spire": _spire(m, d, o)
		"memorial": _memorial(m, d, o)
		"star": _daily_star(m, d, o)
		"bank": _bank(m, d, o)
		"hospital": _hospital(m, d, o)
		"precinct": _precinct(m, d, o)
		"penthouse": _larkspur(m, d, o)
		"depot": _depot(m, d, o)
		"quad": _quad(m, d, o)
		"campus": _campus(m, d, o)
		"park": _park(m, d, o)
		"cityhall": _city_hall(m, d, o)
		"museum": _museum(m, d, o)
		"station": _station(m, d, o)
		"arena": _arena(m, d, o)
		"pier": _pier(m, d, o)
		"tailor", "loft": _shops(m, d, o, kind)
		"neon", "market": _neon(m, d, o, kind == "market")
		"studio": _homes(m, d, o, true)
		"docks": _docks(m, d, o)
		"terraces": _terraces(m, d, o)
		"downtown": _towers(m, d, o, lerpf(225.0, 120.0, clampf(Vector2(b).length() / 4.0, 0, 1)), 2)
		"harborview": _towers(m, d, o, lerpf(185.0, 90.0, clampf(Vector2(b.x - 8, b.y + 1.5).length() / 3.5, 0, 1)), 2)
		"midtown", "eastbank": _mixed(m, d, o, lerpf(62.0, 26.0, clampf((Vector2(b).length() - 3.0) / 4.0, 0, 1)) if kind == "midtown" else 24.0)
		_: _homes(m, d, o, false)
	_street(o, kind)
	add_child(m.node())
	if not d.v.is_empty(): add_child(d.node(false, 260.0))
	m.solids.append_array(d.solids)
	add_child(m.body())


# ------------------------------------------------------------------ street furniture
func _street(o: Vector3, kind: String) -> void:
	var leafy := kind in ["homes", "studio", "quad", "campus", "park", "memorial", "terraces"]
	for side in 4:
		var yaw := side * 90.0
		var bs := Basis(Vector3.UP, deg_to_rad(yaw))
		for k: float in [-30.0, -10.0, 10.0, 30.0]:
			scatter.add("lamp", o + bs * Vector3(k, .15, -35.9), yaw)
		var step := 12.0 if leafy else 24.0
		var x := -18.0
		while x <= 18.0:
			if absf(fposmod(x, 24.0)) > 1.0 and _rng.randf() < (.9 if leafy else .55):
				scatter.add(["tree_a", "tree_b"][_rng.randi() % 2], o + bs * Vector3(x, .15, -35.6), _rng.randf() * 360, _rng.randf_range(.75, 1.0))
			x += step * .5
		if _rng.randf() < .7: scatter.add("hydrant", o + bs * Vector3(-29.5, .15, -36.2), yaw)
		if _rng.randf() < .6: scatter.add("trash", o + bs * Vector3(28.5, .15, -36.0), yaw)
		if _rng.randf() < .45: scatter.add("mailbox", o + bs * Vector3(31.0, .15, -36.0), yaw)
		if _rng.randf() < .5: scatter.add("newsbox", o + bs * Vector3(-27.5, .15, -36.1), yaw)
		if _rng.randf() < .6: scatter.add("bench", o + bs * Vector3(9, .15, -35.6), yaw + 180)
		scatter.add("signal", o + bs * Vector3(36.2, .15, -36.2), yaw)
		for k in 6:
			if _rng.randf() < .34:
				scatter.park(o + bs * Vector3(-26.0 + k * 9.5, 0, -38.45), yaw + 90.0, _rng.randi())


# ------------------------------------------------------------------ districts
func _towers(m: Mesher, d: Mesher, o: Vector3, h: float, _n: int) -> void:
	var y := Plan.CURB; var layout := _rng.randi() % 4
	if layout == 0:         # one giant in a plaza
		var hh: float = h * _rng.randf_range(1.05, 1.3)
		m.box(o + Vector3(0, y, 0), Vector3(63, .5, 63), Mesher.col("e6dcc8", Mesher.PAVE)); var p := o + Vector3(0, y + .5, 0)
		m.box(p, Vector3(44, 8, 44), Mesher.col(ar.pick(Arch.STONE)), 0, .3, Mesher.col("8fb06a"), true); ar.fronts(d, p, 44, 44, 5)
		var nm := ar.tower(m, d, p + Vector3(0, 8, 0), 36, 36, hh); _title(nm, p + Vector3(0, 6.6, 22.3), 36); towers.append([nm, o, hh])
		for i in 4: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3([-27, 27][i % 2], y + .5, [-27, 27][i / 2]), i * 40, 1.0)
		var f := Mesher.ngon(12, 3.0); d.prism(o + Vector3(27, y + .5, 0), f, .6, Mesher.col("cfc6b8"), -1, 0, Mesher.col("5fb8c4")); d.prism(o + Vector3(-27, y + .5, 0), f, .6, Mesher.col("cfc6b8"), -1, 0, Mesher.col("5fb8c4"))
	elif layout < 3:        # two towers on a shared podium
		var ph := _rng.randf_range(9, 16); var pc: String = ar.pick(Arch.STONE)
		m.box(o + Vector3(0, y, 0), Vector3(62, ph, 62), Mesher.col(pc), _rng.randi() % 3, .3, Mesher.col("b9c49a"), true)
		ar.fronts(d, o + Vector3(0, y, 0), 62, 62)
		var big := _rng.randi() % 2; var swap := _rng.randf() < .5
		for i in 2:
			var s := -1.0 if i == 0 else 1.0; var hh: float = h * (_rng.randf_range(.9, 1.15) if i == big else _rng.randf_range(.45, .7)); var w := 32.0 if i == big else 24.0
			var off := Vector3(s * 14.5, y + ph, _rng.randf_range(-9, 9))
			if swap: off = Vector3(off.z, off.y, off.x)
			var nm := ar.tower(m, d, o + off, w, w * _rng.randf_range(.9, 1.1), hh); towers.append([nm, o + off, hh])
			_title(nm, o + Vector3(s * 14.5, y + ph - 1.8, 31.3), 26)
		for i in 5: d.put("bush", o + Vector3(_rng.randf_range(-26, 26), y + ph, (22 + _rng.randf() * 5) * [-1, 1][i % 2]), 0, 1.6)
	else:                   # tower and three neighbours
		for i in 4:
			var sx: float = [-1.0, 1.0][i % 2]; var sz: float = [-1.0, 1.0][i / 2]; var w := 29.5
			var p := o + Vector3(sx * 16.2, y, sz * 16.2); var f := ("s" if sz > 0 else "n") + ("e" if sx > 0 else "w")
			if i == 0:
				var hh: float = h * _rng.randf_range(.85, 1.1); m.box(p, Vector3(w, 7, w), Mesher.col(ar.pick(Arch.STONE)), -1, 0, Mesher.col("b9c49a"), true); var nm := ar.tower(m, d, p + Vector3(0, 7, 0), w, w, hh - 7.0); towers.append([nm, p, hh]); ar.fronts(d, p, w, w, 4.2, f); _title(nm, p + Vector3(0, 5.6, sz * (w * .5 + .3)), 26, 0 if sz > 0 else 180)
			else: ar.midrise(m, d, p, w, w, _rng.randf_range(24, 52), f)


func _title(nm: String, p: Vector3, w: float, yaw := 0.0) -> void:
	ar.text(nm.to_upper(), p, yaw, 1.5, Color(["ffe07a", "fff3dc", "fffdf4", "9af0e0"][_rng.randi() % 4]), Color("26202f"), 170.0, w)


func _mixed(m: Mesher, d: Mesher, o: Vector3, h: float) -> void:
	# split the lot unevenly, so no two blocks line up the same way
	var cx := _rng.randf_range(-7, 7); var cz := _rng.randf_range(-7, 7); var g := 1.2
	for i in 4:
		var x0 := -32.0 if i % 2 == 0 else cx + g; var x1 := cx - g if i % 2 == 0 else 32.0
		var z0 := -32.0 if i < 2 else cz + g; var z1 := cz - g if i < 2 else 32.0
		var p := o + Vector3((x0 + x1) * .5, Plan.CURB, (z0 + z1) * .5); var f := ("s" if i >= 2 else "n") + ("e" if i % 2 == 1 else "w")
		if _rng.randf() < .1:
			_pocket(m, d, p, x1 - x0, z1 - z0); continue
		ar.midrise(m, d, p, x1 - x0, z1 - z0, h * _rng.randf_range(.6, 1.45), f)


## A pocket park or a basketball court squeezed between buildings.
func _pocket(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float) -> void:
	if _rng.randf() < .5:
		m.box(p, Vector3(w, .06, dd), Mesher.col("7fae62"))
		for i in 6: scatter.add(["tree_a", "tree_b"][i % 2], p + Vector3(_rng.randf_range(-.4, .4) * w, 0, _rng.randf_range(-.4, .4) * dd), i * 60, .9)
		for i in 2: scatter.add("bench", p + Vector3((i - .5) * 6, .05, 0), i * 180)
	else:
		m.box(p, Vector3(w, .06, dd), Mesher.col("c8663f")); m.box(p + Vector3(0, .02, 0), Vector3(w * .8, .07, dd * .7), Mesher.col("3f7f8c"))
		for s: float in [-1.0, 1.0]:
			d.box(p + Vector3(s * w * .38, 0, 0), Vector3(.25, 3.6, .25), Mesher.col(DARKC)); d.box(p + Vector3(s * w * .37, 2.9, 0), Vector3(.15, 1.3, 2.0), Mesher.col("f7f1e0")); d.box(p + Vector3(s * w * .34, 3.0, 0), Vector3(.8, .1, .8), Mesher.col("e87f3a"))


## Row houses around a courtyard, with kit-built fronts on one corner.
func _homes(m: Mesher, d: Mesher, o: Vector3, studio: bool) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(36, .06, 36), Mesher.col("7fae62"))
	for i in 5: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3(_rng.randf_range(-14, 14), y, _rng.randf_range(-14, 14)), _rng.randf() * 360, 1.1)
	for side in 4:
		var bs := Basis(Vector3.UP, side * PI * .5); var lim := 31.5 if side % 2 == 0 else 17.5; var x := -lim
		while x < lim - 6.0:
			var w := minf(_rng.randf_range(7.5, 12.0), lim - x)
			if lim - x - w < 6.0: w = lim - x
			var kit := ""
			if side == 0 and x < -31.0 and (studio or _rng.randf() < .45): kit = "kit_medium" if studio or _rng.randf() < .5 else "kit_small"
			if kit != "":
				w = 15.1 if kit == "kit_medium" else 12.5
				var cx := x + w * .5; var z0 := 32.0 - (.6 if kit == "kit_medium" else 2.4); var kh := 25.0 if kit == "kit_medium" else 17.0
				var near := Mesher.prop_node(kit); near.visibility_range_end = 170.0; near.position = o + Vector3(cx + (0.0 if kit == "kit_medium" else 1.0), y, z0); add_child(near)
				var far := Mesher.new(); far.box(o + Vector3(cx, y, z0 - 6.2), Vector3(w, kh, 12.4), Mesher.col("c2603f" if kit == "kit_medium" else "d99a6c"), 3, .8, Mesher.col(ROOF))
				var fn := far.node(); fn.visibility_range_begin = 168.0; add_child(fn)
				m.solids.append([Transform3D(Basis(), o + Vector3(cx, y + kh * .5, z0 - 6.2)), Vector3(w, kh, 12.4)])
				ar.text("FULTON ARMS" if studio else ar.names.shop(), o + Vector3(cx, y + (6.6 if kit == "kit_medium" else 4.4), z0 + .75), 0, 1.0, Color("fff3c0"), Color("26202f"), 110.0, w - 2)
			else:
				var corner := x <= -lim + .1 or x + w >= lim - .1
				ar.rowhouse(m, d, o + bs * Vector3(x + w * .5, y, 25.5), w - .1, 12.5, _rng.randf_range(9, 20), side, corner and side % 2 == 0 or _rng.randf() < .18)
			x += w


## Detached houses with yards out at the edge of the grid.
func _terraces(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(66, .05, 66), Mesher.col("8fb85f"))
	for sz: float in [-1.0, 1.0]:
		for i in 4:
			var p := o + Vector3(-24.5 + i * 16.3, y, sz * 21.0); var w := _rng.randf_range(9, 12); var dd := _rng.randf_range(9, 13); var h := _rng.randf_range(3.6, 7.0)
			var c := Mesher.col(ar.pick(["f1e4c8", "9fc0b8", "e6b98a", "d8d0e0", "f0d27a", "c98a80", "b8cfa0", "fbf4e4", "8fa9c4", "d98b6a"])); var r := Mesher.col(ar.pick(["5b5470", "8f3b34", "4f6f7a", "6b4634", "3f7f6f", "4a4460"]))
			m.box(p, Vector3(w, h, dd), c, 3, _rng.randf() * .4, r, true); m.gable(p + Vector3(0, h, 0), Vector3(w + 1, _rng.randf_range(2.2, 4.4), dd + 1), r, c, _rng.randf() < .5)
			var f := sz * (dd * .5)
			if _rng.randf() < .6: m.box(p + Vector3(w * .5 + 1.8, 0, f * .3), Vector3(4.2, 2.9, 6), c.lightened(.1), -1, 0, r, true); d.box(p + Vector3(w * .5 + 1.8, .1, f * .3 + sz * 3.02), Vector3(3.2, 2.2, .1), Mesher.col("f7f1e0"))
			d.box(p + Vector3(-w * .15, 2.7, f + sz * 1.0), Vector3(4, .2, 2.2), r); d.box(p + Vector3(-w * .15, 0, f + sz * .05), Vector3(1.1, 2.3, .12), Mesher.col(ar.pick(["8f2f2f", "2f6f6a", "3a5f9a", "f2b632", "5f3f6f"])))
			for k: float in [-1.0, 1.0]: d.box(p + Vector3(-w * .15 + k * 1.8, 0, f + sz * 2.0), Vector3(.18, 2.7, .18), Mesher.col("fbf4e4"))
			if _rng.randf() < .5: m.box(p + Vector3(w * .3, h, 0), Vector3(1, 4.6, 1), Mesher.col("a94f3e", Mesher.BRICK))
			d.box(p + Vector3(0, 0, sz * 10.6), Vector3(15.4, .8, .12), Mesher.col("fbf4e4"))
			scatter.add(["tree_a", "tree_b", "maple_b"][_rng.randi() % 3], p + Vector3(5.5, 0, -sz * 8.5), i * 80, _rng.randf_range(.8, 1.3))


func _shops(m: Mesher, d: Mesher, o: Vector3, kind: String) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	for i in 6:
		var sx := float(i % 3 - 1); var sz: float = [-1.0, 1.0][i / 3]; var h := _rng.randf_range(12, 26); var q := p + Vector3(sx * 20.9, 0, sz * 17.4)
		var f := ("s" if sz > 0 else "n") + ("w" if sx < 0 else "e" if sx > 0 else "")
		if sx == 0.0 and sz > 0:
			h = 34.0 if kind == "loft" else 15.0
			m.box(q, Vector3(20.6, h, 28), Mesher.col("a94f3e" if kind == "loft" else "4b2148"), 4 if kind == "loft" else 3, .8, Mesher.col(ROOF), true)
			d.box(q + Vector3(0, h - .4, 0), Vector3(21.1, 1.0, 28.5), Mesher.col("efe0c2"), -1, 0, Mesher.col(ROOF)); ar.fronts(d, q, 20.6, 28, 4.2, "s", false); ar.rooftop(m, d, q + Vector3(0, h + .6, 0), 19, 27)
		else: ar.midrise(m, d, q, 20.4, 28, h, f)
	if kind == "tailor":
		ar.text("THIMBLE & RIVET", p + Vector3(0, 6.6, 31.8), 0, 1.9, Color("ecd9a8")); ar.text("ALTERATIONS. NO QUESTIONS.", p + Vector3(0, 5.2, 31.8), 0, .7, Color("fff3c0"))
		ar.blade(d, "SUITS", p + Vector3(8, 10.5, 31.4), Vector3.BACK, "ecd9a8", "4b2148", 1.3)
	else: ar.text("CANNERY LOFTS", p + Vector3(0, 6.6, 31.8), 0, 1.8, Color("fff3c0")); ar.roof_sign(m, "CANNERY", p + Vector3(0, 34.6, 26), 0, 17, "ffb36a")


## Lantern Row: theatres, noodle bars and more neon than wall.
func _neon(m: Mesher, d: Mesher, o: Vector3, market: bool) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var cols := ["3a1c4f", "26324f", "4b2148", "1f3f4a", "5a2a3a", "2f2a4a"]
	for sz: float in [-1.0, 1.0]:
		var x := -32.0
		while x < 26.0:
			var w := minf(_rng.randf_range(10, 17), 32 - x)
			if 32 - x - w < 9: w = 32 - x
			var h := _rng.randf_range(12, 34); var q := p + Vector3(x + w * .5, 0, sz * 18.0); var out := Vector3(0, 0, sz); var yaw := 0.0 if sz > 0 else 180.0
			m.box(q, Vector3(w - .2, h, 28), Mesher.col(ar.pick(cols if _rng.randf() < .6 else Arch.BRICKS)), [0, 3, 5][_rng.randi() % 3], _rng.randf(), Mesher.col(ROOF), true)
			var t := "NEON NOODLE" if market and sz > 0 and x < -31 else ar.names.neon(); var nk: String = ar.pick(["ff7fb8", "7ff0e0", "ffe07a", "ff9a5a", "b8a0ff", "9aff9a"])
			var style := _rng.randi() % 4
			if style == 0 and t.length() < 10: ar.blade(d, t, q + out * 14 + Vector3(w * .28, minf(h * .6, 13), 0), out, ar.pick(cols), nk, 1.5); ar.text(t, q + out * 14.2 + Vector3(-1, 5.4, 0), yaw, 1.4, Color(nk), Color("26202f"), 180.0, w * .6)
			elif style == 1:        # marquee with chasing bulbs
				d.box(q + out * 15.4 + Vector3(0, 4.4, 0), Vector3(w * .8, 2.0, 2.8), Mesher.col("f7eeda")); d.under(q + out * 15.4 + Vector3(0, 4.38, 0), Vector2(w * .8, 2.8), Mesher.col("ffe7a0", Mesher.GLOW))
				for i in 9:
					for yy: float in [4.4, 6.3]: d.box(q + out * 16.85 + Vector3((i - 4) * w * .095, yy, 0), Vector3(.2, .2, .15), Mesher.col("ffd35c", Mesher.GLOW))
				ar.text(t, q + out * 16.95 + Vector3(0, 5.45, 0), yaw, 1.5, Color("c8402f"), Color("fffdf4"), 200.0, w * .74); m.box(q + out * 14.2 + Vector3(0, 6, 0), Vector3(2.0, h - 2, .8), Mesher.col(nk, Mesher.GLOW))
			elif style == 2: ar.roof_sign(m, t, q + out * 11 + Vector3(0, h, 0), yaw, w * .9, nk); ar.text(ar.names.shop(), q + out * 14.2 + Vector3(0, 5.2, 0), yaw, 1.0, Color(nk), Color("26202f"), 120.0, w * .8)
			else: ar.text(t, q + out * 14.25 + Vector3(0, h * .55, 0), yaw, 3.2, Color(nk), Color("26202f"), 260.0, w * .86); d.box(q + out * 14.05 + Vector3(0, h * .55 + 2.0, 0), Vector3(w * .86, .2, .2), Mesher.col(nk, Mesher.GLOW)); d.box(q + out * 14.05 + Vector3(0, h * .55 - 2.0, 0), Vector3(w * .86, .2, .2), Mesher.col(nk, Mesher.GLOW))
			ar.fronts(d, q, w - .2, 28, 3.9, "s" if sz > 0 else "n"); ar.rooftop(m, d, q + Vector3(0, h, 0), w - .4, 27)
			x += w
	# lantern strings across the alley
	for i in 7:
		var x := -27.0 + i * 9; d.beam(p + Vector3(x, 7, -4), p + Vector3(x, 7, 4), .06, Mesher.col(DARKC)); d.prism(p + Vector3(x, 6, 0), Mesher.ngon(6, .5), .9, Mesher.col(["ff6a4a", "ffd35c"][i % 2], Mesher.GLOW))


# ------------------------------------------------------------------ landmarks
func _spire(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	for i in 3: m.box(o + Vector3(0, y + i * .4, 0), Vector3(62 - i * 3, .4, 62 - i * 3), Mesher.col("e9dcc0", Mesher.PAVE), -1, 0, Color(0, 0, 0, 0), i == 2)
	var p := o + Vector3(0, y + 1.2, 0)
	var w := 44.0; var h := 0.0
	for i in 5:
		var hh: float = [78.0, 66.0, 54.0, 40.0, 26.0][i]
		m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, w, w * .2), hh, Mesher.col("f3ead2"), 2, .37 + i * .1, Mesher.col("dcd0b4"), 1.0, true)
		for s in 4:
			var bs := Basis(Vector3.UP, s * PI * .5)
			m.box(p + bs * Vector3(0, 0, w * .5) + Vector3(0, h, 0), Vector3(w * .16, hh + 6, 1.6) if s % 2 == 0 else Vector3(1.6, hh + 6, w * .16), Mesher.col(GOLD))
		h += hh; w *= .76
	m.prism(p + Vector3(0, h, 0), Mesher.ngon(8, 6.5, PI / 8), 10, Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD))
	for i in 4: m.prism(p + Vector3(0, h + 10 + i * 3.0, 0), Mesher.ngon(8, 7.0 - i * 1.7, PI / 8), 1.4, Mesher.col(GOLD), -1, 0, Mesher.col(GOLD))
	m.prism(p + Vector3(0, h + 20, 0), Mesher.ngon(6, 1.2), 46, Mesher.col("f7eeda"), -1, 0, Mesher.col(GOLD), .05)
	ar.fronts(d, p, 44, 44, 5)
	ar.text("MERIDIAN SPIRE", p + Vector3(0, 7.6, 22.9), 0, 2.6, Color(GOLD))


## The Halden Memorial: one bent column left standing where the tower came down.
func _memorial(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(64, .05, 64), Mesher.col("7fae62"))
	for s in 2: m.box(o + Vector3(0, y + .02, 0), Vector3(7, .06, 64) if s == 0 else Vector3(64, .06, 7), Mesher.col("e6d8bc", Mesher.PAVE))
	m.prism(o + Vector3(0, y, 0), Mesher.ngon(16, 14), .5, Mesher.col("d9cdb6"), -1, 0, Mesher.col("e9dcc0", Mesher.PAVE))
	m.prism(o + Vector3(0, y + .5, 0), Mesher.ngon(16, 9), .7, Mesher.col("d9cdb6"), -1, 0, Mesher.col("5fb8c4"))
	m.box(o + Vector3(0, y, 0), Vector3(5, 2.6, 5), Mesher.col("efe4cc"), -1, 0, Color(0, 0, 0, 0), true)
	# the column: stacked drums, each a little more out of line, held by a pair of bronze hands
	var c := o + Vector3(0, y + 2.6, 0)
	for i in 9:
		var t := i / 8.0
		m.prism(c + Vector3(sin(t * 2.2) * 2.4 * t, i * 2.5, t * t * 1.2), Mesher.ngon(8, 1.55, i * .16), 2.42, Mesher.col("e8dfc8"), -1, 0, Mesher.col("cfc3a8"))
	for s: float in [-1.0, 1.0]:
		m.box(c + Vector3(s * 2.0, 3.2, .2), Vector3(.7, 3.0, 1.7), Mesher.col("b9793a"))
		for f in 4: m.box(c + Vector3(s * 1.75, 5.9, -.62 + f * .42), Vector3(.55, 1.3 - absf(f - 1.5) * .18, .34), Mesher.col("c98a45"))
	m.solids.append([Transform3D(Basis(), c + Vector3(0, 11, 0)), Vector3(4, 22, 3.6)])
	for i in 14:
		var a := i * TAU / 14 + .22
		scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3(cos(a) * 24, y, sin(a) * 24), i * 50, 1.15)
	for i in 4: scatter.add("bench", o + Basis(Vector3.UP, i * PI * .5 + .5) * Vector3(0, y + .5, -12), rad_to_deg(i * PI * .5 + .5) + 180)
	ar.text("HALDEN MEMORIAL", o + Vector3(0, y + 1.7, 2.56), 0, .52, Color("fff3c0"))
	ar.text("41 floors. Everyone got out.", o + Vector3(0, y + 1.0, 2.56), 0, .32, Color("f7eeda"))


func _daily_star(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	var p := o + Vector3(0, y, 0)
	var st := Mesher.col("f1e4c8")
	m.box(p, Vector3(58, 15, 58), st, 0, .2, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 15, 0), Vector3(42, 62, 42), st, 2, .4, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 77, 0), Vector3(30, 34, 30), st, 2, .4, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 111, 0), Vector3(20, 9, 20), Mesher.col("c8402f"), -1, 0, Mesher.col("d8cbb0"), true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.box(p + Vector3(sx * 20, 15, sz * 20), Vector3(4, 68, 4), Mesher.col("e2c69a")); m.box(p + Vector3(sx * 14, 77, sz * 14), Vector3(3, 39, 3), Mesher.col("e2c69a"))
	# the star, turning slowly above the roof
	for s in 2:
		m.box(p + Vector3((s * 2 - 1) * 4, 120, 0), Vector3(.7, 7, .7), Mesher.col(DARKC))
	var star := Mesher.prop_node("star"); star.scale = Vector3.ONE * 11; star.position = p + Vector3(0, 136, 0); star.name = "NeonStar"; add_child(star)
	spinners.append([star, Vector3.UP, .35])
	for s in 4:
		var bs := Basis(Vector3.UP, s * PI * .5)
		ar.text("DAILY STAR", p + Vector3(0, 115.4, 0) + bs * Vector3(0, 0, 10.2), s * 90.0, 6.4, Color("ffe07a"))
	ar.text("THE DAILY STAR", p + Vector3(0, 7.4, 29.4), 0, 3.4, Color("c8402f"), Color("fff3dc"))
	ar.fronts(d, p, 58, 58, 5)
	ar.doorway(d, p + Vector3(0, 0, 29.1), 6, "c8402f")


func _bank(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	var st := Mesher.col("e9e2d0")
	m.box(p, Vector3(56, 1.4, 58), st, -1, 0, Color(0, 0, 0, 0), true)
	m.box(p + Vector3(0, 1.4, -4), Vector3(50, 17, 46), st, 0, .1, Mesher.col("cfc6b0"), true)
	for i in 8: m.prism(p + Vector3(-21 + i * 6, 1.4, 24), Mesher.ngon(10, 1.15), 13.6, Mesher.col("f7f1e0"), -1, 0, Color(0, 0, 0, 0), .86, true)
	m.box(p + Vector3(0, 15, 22), Vector3(50, 3.4, 9), st, -1, 0, Color(0, 0, 0, 0), true)
	m.gable(p + Vector3(0, 18.4, 22), Vector3(50, 6, 9), Mesher.col("3f8f7a"), Mesher.col("f7f1e0"), false)
	m.box(p + Vector3(0, 18.4, -8), Vector3(26, 46, 26), Mesher.col("d8cbb0"), 2, .6, Mesher.col(ROOF), true)
	m.prism(p + Vector3(0, 64.4, -8), Mesher.ngon(8, 13, PI / 8), 8, Mesher.col("3f8f7a"), -1, 0, Mesher.col("3f8f7a"), .1)
	ar.text("FIRST METRO BANK", p + Vector3(0, 16.7, 26.6), 0, 2.4, Color(GOLD))
	d.box(p + Vector3(0, 1.4, 19.1), Vector3(7, 6, .3), Mesher.col("7a5236")); d.box(p + Vector3(0, 1.4, 19.2), Vector3(.2, 6, .3), Mesher.col(DARKC))
	for i in 4: d.box(p + Vector3(0, 0, 29.3 + i * .5), Vector3(24, 1.4 - i * .35, .6), Mesher.col("cfc6b8"))


func _hospital(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	var k := Mesher.col("eef2ee")
	m.box(p + Vector3(0, 0, 4), Vector3(58, 11, 48), k, 5, .2, Mesher.col("b9c4c4"), true)
	m.box(p + Vector3(-10, 11, 0), Vector3(24, 44, 30), k, 5, .5, Mesher.col("8fa4ac"), true)
	m.box(p + Vector3(14, 11, 0), Vector3(22, 28, 24), Mesher.col("bfe0dc"), 5, .7, Mesher.col("8fa4ac"), true)
	m.prism(p + Vector3(14, 39, 0), Mesher.ngon(16, 9.5), .4, Mesher.col("e0452f"), -1, 0, Mesher.col("e9e4d6"))
	for s in [Vector3(1.4, .1, 8), Vector3(8, .1, 1.4)]: d.box(p + Vector3(14, 39.4, 0), s, Mesher.col("e0452f"))
	for s in [Vector3(2.6, 8, .5), Vector3(8, 2.6, .5)]: m.box(p + Vector3(-10, 46 + (8 - s.y) * .5, 15.2), s, Mesher.col("e0452f", Mesher.GLOW))
	ar.text("ST. BRIGID'S", p + Vector3(0, 8.2, 28.3), 0, 2.6, Color("e0452f"), Color("fffdf4"))
	ar.doorway(d, p + Vector3(0, 0, 28.0), 7, "e0452f")


func _precinct(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, 6), Vector3(50, 16, 42), Mesher.col("6f86b0"), 0, .3, Mesher.col(ROOF), true)
	m.box(p + Vector3(0, 0, 27.4), Vector3(22, 19, 3), Mesher.col("e9dcc0"), -1, 0, Color(0, 0, 0, 0), true)
	ar.tower(m, d, p + Vector3(-12, 16, 0), 20, 20, 48, "campanile")
	for s: float in [-1.0, 1.0]:
		m.prism(p + Vector3(s * 7.4, 0, 29.8), Mesher.ngon(6, .3), 3.2, Mesher.col(DARKC)); m.prism(p + Vector3(s * 7.4, 3.2, 29.8), Mesher.ngon(8, .7), 1.1, Mesher.col("5fa0e8", Mesher.GLOW))
	ar.text("NINTH PRECINCT", p + Vector3(0, 13.6, 29.0), 0, 2.1, Color("3a5f9a"), Color("fffdf4"))
	ar.doorway(d, p + Vector3(0, 0, 28.8), 5, "3a5f9a")
	for i in 3: scatter.park(o + Vector3(-22 + i * 9, .15, 33.2), 90.0, -1)


func _larkspur(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(58, 9, 58), Mesher.col("e6b98a"), 0, .2, Mesher.col("8fb06a"), true)
	ar.fronts(d, p, 58, 58)
	for i in 3:
		m.prism(p + Vector3(0, 9 + i * 48, 0), Mesher.ngon(14, 19 - i * 3.0), 48, Mesher.col("6a6fb0").lightened(i * .1), 5, .3 + i * .2, Mesher.col("b9c49a"), 1.0, true)
		m.prism(p + Vector3(0, 8.6 + i * 48, 0), Mesher.ngon(14, 20.2 - i * 3.0), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("f7eeda"))
	m.prism(p + Vector3(0, 153, 0), Mesher.ngon(14, 14.5), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("e9dcc0", Mesher.PAVE))
	for i in 5: d.put("bush", p + Vector3(cos(i * 1.3) * 11, 154, sin(i * 1.3) * 11), 0, 1.8)
	m.box(p + Vector3(0, 154, 0), Vector3(9, 4, 9), Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD), true)
	ar.doorway(d, p + Vector3(0, 0, 29.1), 5, "6a4fa0")
	ar.text("THE LARKSPUR", p + Vector3(0, 6.9, 29.5), 0, 1.6, Color("d8c8ff"))


func _depot(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, -8), Vector3(56, 9, 32), Mesher.col("2f8f8a"), 4, .2, Mesher.col("dfe8dc"), true)
	for i in 5: m.prism(p + Vector3(-22 + i * 11, 0, 20), Mesher.ngon(8, .4), 5, Mesher.col("f7eeda"))
	m.box(p + Vector3(0, 5, 18), Vector3(56, .7, 20), Mesher.col("f2b632"))
	m.under(p + Vector3(0, 5, 18), Vector2(56, 20), Mesher.col("c98a2a"))
	ar.text("METRO BUS DEPOT", p + Vector3(0, 7.4, 8.3), 0, 2.2, Color("fff3c0"))
	for i in 2:
		var bus := Mesher.prop_node("bus"); bus.position = p + Vector3(-16 + i * 26, 0, 15.0); bus.rotation_degrees.y = 90; add_child(bus)
		m.solids.append([Transform3D(Basis(), bus.position + Vector3(0, 1.5, 0)), Vector3(11, 3, 2.6)])
	for i in 3: scatter.add("bench", o + Vector3(-18 + i * 18, .15, 24), 180)


func _quad(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	m.box(p + Vector3(0, .02, 0), Vector3(6, .06, 66), Mesher.col("e6d8bc", Mesher.PAVE)); m.box(p + Vector3(0, .02, 6), Vector3(66, .06, 6), Mesher.col("e6d8bc", Mesher.PAVE))
	var k := Mesher.col("b8604a")
	# the hall: long wings, a clock tower in the middle
	m.box(p + Vector3(0, 0, -20), Vector3(60, 13, 16), k, 3, .9, Mesher.col("4f7f7a"), true)
	m.gable(p + Vector3(0, 13, -20), Vector3(60, 6, 17), Mesher.col("4f7f7a"), k)
	m.box(p + Vector3(0, 0, -14), Vector3(13, 30, 13), Mesher.col("efe0c2"), 0, .3, Mesher.col("e9dcc0"), true)
	m.prism(p + Vector3(0, 30, -14), Mesher.ngon(8, 5.5, PI / 8), 8, Mesher.col("efe0c2"), -1, 0, Mesher.col("e9dcc0"))
	m.prism(p + Vector3(0, 38, -14), Mesher.ngon(8, 6.6, PI / 8), 11, Mesher.col("4f7f7a"), -1, 0, Mesher.col(GOLD), .04)
	m.prism(p + Vector3(0, 22, -7.4), Mesher.ngon(4, .1), .1, k)
	d.box(p + Vector3(0, 22.5, -7.45), Vector3(5, 5, .2), Mesher.col("fffaf0", Mesher.GLOW)); d.box(p + Vector3(0, 25, -7.3), Vector3(.3, 2, .1), Mesher.col(DARKC)); d.box(p + Vector3(.7, 24.8, -7.3), Vector3(1.4, .3, .1), Mesher.col(DARKC))
	for s: float in [-1.0, 1.0]:
		m.box(p + Vector3(s * 24, 0, 8), Vector3(12, 11, 34), k, 3, .7, Mesher.col("4f7f7a"), true)
		m.gable(p + Vector3(s * 24, 11, 8), Vector3(13, 5, 34), Mesher.col("4f7f7a"), k, false)
	for i in 6: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3([-11, 11][i % 2], .15, -2 + (i / 2) * 13), i * 70, 1.2)
	ar.text("METRO UNIVERSITY", p + Vector3(0, 9.6, -7.3), 0, 1.5, Color("fff3c0"))
	# gate posts at the street, where the door marker is
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(s * 5, 0, 32), Vector3(1.6, 5, 1.6), k, -1, 0, Mesher.col("efe0c2"), true)
	m.box(p + Vector3(0, 5, 32), Vector3(11.6, 1.2, 1), Mesher.col("efe0c2"))


func _campus(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	m.box(p + Vector3(-14, 0, 0), Vector3(26, 22, 40), Mesher.col("dcd8cc"), 1, .3, Mesher.col("8fb06a"), true)
	m.box(p + Vector3(15, 0, -16), Vector3(24, 15, 24), Mesher.col("b8604a"), 3, .8, Mesher.col(ROOF), true)
	m.prism(p + Vector3(16, 0, 16), Mesher.ngon(12, 10), 9, Mesher.col("efe0c2"), 0, .5, Mesher.col("efe0c2"), 1.0, true)
	m.prism(p + Vector3(16, 9, 16), Mesher.ngon(12, 10.6), 6, Mesher.col("4f7f7a"), -1, 0, Mesher.col("4f7f7a"), .25)
	ar.text("LIBRARY", p + Vector3(-14, 18, 20.4), 0, 2.2, Color("fff3c0"))
	for i in 5: scatter.add("tree_a", o + Vector3(-26 + i * 13, .15, 29), i * 70, 1.0)


func _park(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(68, .05, 68), Mesher.col("7fae62"))
	m.prism(p + Vector3(0, .02, 0), Mesher.ngon(20, 17), .08, Mesher.col("e6d8bc"), -1, 0, Mesher.col("e6d8bc", Mesher.PAVE))
	m.prism(p + Vector3(0, .06, 0), Mesher.ngon(20, 12), .1, Mesher.col("5fb8c4"), -1, 0, Mesher.col("5fb8c4"))
	for s in 4: m.box(p + Basis(Vector3.UP, s * PI * .5) * Vector3(0, .02, 25), Vector3(5, .06, 17) if s % 2 == 0 else Vector3(17, .06, 5), Mesher.col("e6d8bc", Mesher.PAVE))
	for i in 22:
		var a := _rng.randf() * TAU; var r := _rng.randf_range(20, 31)
		var q := Vector3(cos(a) * r * 1.05, .15, sin(a) * r * 1.05)
		if absf(q.x) > 4 and absf(q.z) > 4: scatter.add(["tree_a", "tree_b"][i % 2], o + q, _rng.randf() * 360, _rng.randf_range(1.0, 1.5))
	for i in 6: scatter.add("bench", o + Basis(Vector3.UP, i * TAU / 6) * Vector3(0, .2, -15), rad_to_deg(i * TAU / 6) + 180)


func _city_hall(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var st := Mesher.col("efe6d2"); var cop := Mesher.col("3f8f7a")
	m.box(p, Vector3(62, 1.6, 62), Mesher.col("d9cdb6", Mesher.PAVE), -1, 0, Color(0, 0, 0, 0), true); p.y += 1.6
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(s * 19, 0, -6), Vector3(18, 16, 30), st, 0, .4, cop, true); m.gable(p + Vector3(s * 19, 16, -6), Vector3(18.6, 5, 31), cop, st, false)
	m.box(p + Vector3(0, 0, -6), Vector3(24, 20, 36), st, 0, .1, st, true)
	for i in 6: m.prism(p + Vector3(-9.5 + i * 3.8, 0, 14.5), Mesher.ngon(10, .9), 14, Mesher.col("fbf4e4"), -1, 0, Color(0, 0, 0, 0), .88)
	m.box(p + Vector3(0, 14, 13), Vector3(24, 2.4, 6), st, -1, 0, Color(0, 0, 0, 0), true); m.gable(p + Vector3(0, 16.4, 13), Vector3(24.6, 4.6, 6.4), cop, Mesher.col("fbf4e4"), false)
	m.prism(p + Vector3(0, 20, -8), Mesher.ngon(16, 9.5), 9, st, 2, .3, st); m.lathe(p + Vector3(0, 29, -8), Mesher.ngon(16, 9.6), [[0.0, 1.0, 0.0], [4.5, .9, 0.0], [8.0, .62, 0.0], [9.8, .25, 0.0]], cop); m.prism(p + Vector3(0, 38.8, -8), Mesher.ngon(8, 1.8), 4, Mesher.col("ffe7a0", Mesher.GLOW)); m.prism(p + Vector3(0, 42.8, -8), Mesher.ngon(8, 2.2), 6, Mesher.col(GOLD), -1, 0, cop, .04)
	ar.text("METRO CITY HALL", p + Vector3(0, 15.3, 16.2), 0, 1.7, Color("ffe07a"))
	for i in 4: d.box(p + Vector3(0, -1.6, 31.2 + i * .5), Vector3(26, 1.6 - i * .4, .6), Mesher.col("cfc6b8"))


func _museum(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var w := Mesher.col("f3f1ea")
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	for i in 5:       # five shells, like pages being turned
		var t := i / 4.0; var x := -22.0 + i * 11.0; var r := 11.0 + sin(t * PI) * 9.0
		var sh := Mesher.ngon(10, r * .62, 0, 1.9); m.hull(p + Vector3(x, 0, -4), [[sh, 0.0], [Mesher._scaled(sh, .92), r * .5], [Mesher._scaled(sh, .66), r * .95], [Mesher._scaled(sh, .18), r * 1.25]])
		m.lathe(p + Vector3(x, 0, -4), sh, [[0.0, 1.0, 0.0], [r * .5, .92, 0.0], [r * .95, .66, 0.0], [r * 1.25, .18, 0.0]], w if i % 2 == 0 else Mesher.col("e0764a"))
	m.box(p + Vector3(0, 0, 16), Vector3(50, 6, 10), Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, w, true); ar.text("MUSEUM OF TOMORROW, ETC.", p + Vector3(0, 7.0, 21.2), 0, 2.0, Color("e0764a"), Color("fff3dc"))
	d.put("raven", p + Vector3(20, 0, 26), 160, 1.4); m.prism(p + Vector3(-20, 0, 26), Mesher.ngon(4, 2.0), 7, Mesher.col("d9483b"), -1, 0, Mesher.col("d9483b"), .1)


func _station(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var b := Mesher.col("c98a5a")
	m.box(p + Vector3(0, 0, -4), Vector3(60, 14, 44), b, 0, .4, Mesher.col("3f8f7a"), true)
	for i in 5: m.gable(p + Vector3(-24 + i * 12, 14, -4), Vector3(12, 6, 44), Mesher.col("8fd3e0", Mesher.GLASS), b, false)
	m.box(p + Vector3(0, 0, 19), Vector3(20, 24, 6), Mesher.col("efe0c2"), -1, 0, Color(0, 0, 0, 0), true); m.gable(p + Vector3(0, 24, 19), Vector3(20.6, 5, 7), Mesher.col("3f8f7a"), Mesher.col("efe0c2"), false)
	m.prism(p + Vector3(0, 0, 22.2), Mesher.ngon(4, .1), .1, b); d.box(p + Vector3(0, 13, 22.1), Vector3(6.5, 6.5, .25), Mesher.col("fffaf0", Mesher.GLOW)); d.beam(p + Vector3(0, 16.2, 22.4), p + Vector3(0, 18.6, 22.4), .4, Mesher.col(DARKC)); d.beam(p + Vector3(0, 16.2, 22.4), p + Vector3(1.8, 15.2, 22.4), .4, Mesher.col(DARKC))
	ar.text("FOURTEENTH STREET STATION", p + Vector3(0, 10.4, 22.3), 0, 1.5, Color("fff3c0"), Color("26202f"), 200.0, 19); ar.doorway(d, p + Vector3(0, 0, 22.1), 8, "2f8f8a")
	for s: float in [-1.0, 1.0]: ar.billboard(m, p + Vector3(s * 21, 14, 17), 0, 11)


func _arena(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.prism(p, Mesher.ngon(20, 31), 15, Mesher.col("d9603a"), 1, .4, Mesher.col("e9e4d6"), 1.0, true); m.prism(p + Vector3(0, 15, 0), Mesher.ngon(20, 32.5), 2.6, Mesher.col("f7eeda"), -1, 0, Mesher.col("e9e4d6"))
	m.lathe(p + Vector3(0, 17.6, 0), Mesher.ngon(20, 31), [[0.0, 1.0, 0.0], [5.0, .8, 0.0], [8.0, .45, 0.0], [9.0, .1, 0.0]], Mesher.col("e9e4d6"))
	for i in 10:
		var a := i * TAU / 10; m.beam(p + Vector3(cos(a) * 34, 0, sin(a) * 34), p + Vector3(cos(a) * 31, 20, sin(a) * 31), 1.4, Mesher.col("26324f"))
	for s in 4: ar.text("THE DRUM", p + Vector3(0, 11, 0) + Basis(Vector3.UP, s * PI * .5) * Vector3(0, 0, 31.6), s * 90.0, 5.0, Color("fff3dc"), Color("26202f"), 500.0)


func _pier(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); m.box(p, Vector3(70, .06, 70), Mesher.col("c9a677", Mesher.PAVE))
	var w := Node3D.new(); add_child(w); w.position = p + Vector3(-6, 23, -10); var f := Mesher.new(); var R := 20.0
	for i in 16:
		var a := i * TAU / 16; var b := (i + 1) * TAU / 16
		for z: float in [-1.3, 1.3]: f.beam(Vector3(cos(a) * R, sin(a) * R, z), Vector3(cos(b) * R, sin(b) * R, z), .4, Mesher.col("fff3dc")); f.beam(Vector3(0, 0, z), Vector3(cos(a) * R, sin(a) * R, z), .18, Mesher.col("d9dde0"))
		f.box(Vector3(cos(a) * R, sin(a) * R - 1.6, 0), Vector3(2.0, 2.0, 2.0), Mesher.col(["d9483b", "f2b632", "2f8f8a", "6a4fa0"][i % 4])); f.box(Vector3(cos(a) * R, sin(a) * R, 1.5), Vector3(.5, .5, .2), Mesher.col("ffe07a", Mesher.GLOW))
	w.add_child(f.node()); spinners.append([w, Vector3.BACK, .12])
	for z: float in [-2.6, 2.6]:
		for s: float in [-1.0, 1.0]: m.beam(p + Vector3(-6 + s * 11, 0, -10 + z), p + Vector3(-6, 23, -10 + z), .8, Mesher.col("26324f"))
	ar.roof_sign(m, "BOARDWALK PIER", p + Vector3(0, 0, 33), 0, 30, "ff9a5a")
	for i in 5:       # striped booths
		var q := p + Vector3(24, 0, -24 + i * 11); var k: String = ar.pick(Arch.AWN)
		m.box(q, Vector3(6, 3, 6), Mesher.col("f7eeda"), -1, 0, Color(0, 0, 0, 0), true); m.prism(q + Vector3(0, 3, 0), Mesher.ngon(4, 5.2, PI / 4), 3, Mesher.col(k), -1, 0, Mesher.col(k), .05); ar.text(ar.names.shop(), q + Vector3(-3.1, 2.2, 0), -90, .7, Color("c8402f"), Color("fffdf4"), 80.0, 5.4)


func _docks(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(70, .04, 70), Mesher.col("9a92a4", Mesher.PAVE))
	for i in 2:
		var q := p + Vector3(-14 + i * 30, 0, -10 + _rng.randf_range(-6, 6))
		var w := 24.0; var dd := 40.0; var k: String = ar.pick(["a94f3e", "6f86b0", "c9a45a", "7f9a8a"])
		m.box(q, Vector3(w, 10, dd), Mesher.col(k), 4, .3, Mesher.col(ROOF), true)
		for t in 3: m.gable(q + Vector3(0, 10, -dd * .33 + t * dd * .33), Vector3(w, 4, dd * .33), Mesher.col("8fa4ac"), Mesher.col(k))
	for i in 9:
		var h := _rng.randi() % 2
		var kk: String = ar.pick(["d9483b", "3a7ca5", "f2b632", "5f8f4a", "e87f3a"])
		for t in h + 1:
			m.box(p + Vector3(-28 + i * 7, t * 2.6, 26), Vector3(6.2, 2.55, 2.6), Mesher.col(kk), -1, 0, Mesher.col(kk).lightened(.1), true)
	for i in 5: scatter.add("barrel", o + Vector3(-30 + i * 1.1, .15, 17), i * 30); 
	for i in 4: scatter.add("crate", o + Vector3(22 + i * 2, .15, 18), i * 20)
	if _rng.randf() < .5: d.put("tank", p + Vector3(28, 0, -26), 0, 1.6)
