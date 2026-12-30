class_name City
extends Node3D
## Builds Metro City block by block from the plan. The same seed gives everyone the same city.

const ROOF := "77708c"
const GOLD := "f0bb45"
const DARKC := "3b3550"

const KIT_SIGN := [4.6, .75]      # height and distance out from the wall of the sign on the kit-built houses
const KIT_SIGN2 := [4.2, .75]

var scatter: Scatter
var ar: Arch
var towers: Array = []        # [name, position, height] of every named tower
var spinners: Array = []      # [node, axis, speed]
var _rng: RandomNumberGenerator
var _train: Node3D
var _train_t := 0.0
var train_busy := false       # an emergency is driving it


func build(sc: Scatter, tick: Callable) -> void:
	scatter = sc
	ar = Arch.new(); ar.host = self; _rng = ar.rng
	for q: Array in Tamarack.STREET: ar.names.used[q[1]] = true      # taken
	var w := Mesher.new(); w.shade = true; w.put("bush", Vector3.ZERO, 0, 9.0)      # the one library model the shopfronts use, ready before another thread wants it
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
	var m := Mesher.new(); ar.begin(m, m); var ez := (Plan.NZ + .5) * Plan.PITCH + Plan.ROAD + 9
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
	for k: float in [-1.0, 1.0]: ar.sg.plain("HALDEN BRIDGE", "limelight", Vector3(440 + k * 27.36, 22.95, 44), k * 90.0, 1.9, "c8402f", "fff3dc", 18.0, .14, "7a2230")
	ar.finish(self)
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


## Back to the timetable, from the end it stopped nearest to. Nobody is looking by then, or it slips away behind a puff of steam.
func free_train() -> void:
	if not train_busy: return
	train_busy = false; _train_t = 0.0 if _train.position.x < -265.0 else 1.0


func _process(dt: float) -> void:
	if not todo.is_empty(): _stream()
	for q: Array in spinners: (q[0] as Node3D).rotate_object_local(q[1], dt * q[2])
	if train_busy: return
	_train_t += dt * .022
	_train.position = Vector3(lerpf(-860, 330, smoothstep(.04, .96, pingpong(_train_t, 1.0))), 9.75, 132)


func _block(b: Vector2i) -> void:
	_rng.seed = hash(b) * 31 + 77
	var o := Plan.block_center(b)
	var kind := Plan.district(b)
	var m := Mesher.new()        # always drawn
	var d := Mesher.new(); d.shade = true        # street-level detail, drawn up close
	ar.begin(m, d); ar.fr.jobs = []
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
	_street(o, kind); _corner(d, o, kind)
	ar.finish(self)
	add_child(m.node())
	if not d.v.is_empty(): add_child(d.node(false, 260.0))
	m.solids.append_array(d.solids)
	add_child(m.body())
	todo[b] = ar.fr.jobs; ar.fr.jobs = null


# ------------------------------------------------------------------ shopfronts, put up as somebody comes near and taken down behind them
const NEAR := 330.0             # they show from 260 m
var todo := {}                  # block to the fronts in it
var live := {}                  # block to the node holding them
var _now: Variant = null        # the block being worked on
var _job := 0
var _dm: Mesher
var _last := Vector3(0, -999, 0)
var _task := -1                 # drawing goes on beside the game, on a processor core that has time
var _bare: Array = []           # a finished block still without anything to bump into: [node, mesher]


func _missing(p: Vector3, r: float) -> Variant:
	var best: Variant = null; var bd := r; var c := Vector2i(roundi(p.x / Plan.PITCH), roundi(p.z / Plan.PITCH)); var n := ceili(r / Plan.PITCH)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var b := c + Vector2i(i, j)
			if live.has(b) or not todo.has(b) or (todo[b] as Array).is_empty(): continue
			var q := p.distance_to(Plan.block_center(b))
			if q < bd: bd = q; best = b
	return best


## One step of the work: a single front, or hanging up a finished block.
func _step_on() -> void:
	var jobs: Array = todo[_now]
	if _job == 0: _open()
	if _job < jobs.size(): ar.fr.draw(_dm, jobs[_job]); _job += 1; return
	_hang(); _solid()


func _open() -> void: _dm = Mesher.new(); _dm.shade = true; ar.begin(_dm, _dm); ar.sg.tally = {}


func _draw_all(jobs: Array) -> void:
	while _job < jobs.size(): ar.fr.draw(_dm, jobs[_job]); _job += 1
	_dm.bake(); ar.sg.near.bake(); ar.sg.far.bake()


func _hang() -> void:
	var n := Node3D.new(); n.add_child(_dm.node(false, 260.0)); var k := ar.written.size(); ar.finish(n); ar.written.resize(k); add_child(n); live[_now] = n; _bare = [n, _dm]; _now = null; _dm = null


func _solid() -> void:
	if not _bare.is_empty() and is_instance_valid(_bare[0]): (_bare[0] as Node3D).add_child((_bare[1] as Mesher).body())
	_bare = []


func _join() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1


func _exit_tree() -> void: _join()


## Everything within r metres of p, at once.
func attend(p: Vector3, r := 175.0) -> void:
	_join(); _solid()
	while _now != null: _step_on()
	_now = _missing(p, r); _job = 0
	while _now != null:
		while _now != null: _step_on()
		_now = _missing(p, r); _job = 0


func _stream() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.y < -100.0: return
	var p := cam.global_position
	if p.distance_to(_last) > 90.0: attend(p)
	_last = p
	for b: Vector2i in live.keys():
		if p.distance_to(Plan.block_center(b)) > NEAR + 90.0: (live[b] as Node).queue_free(); live.erase(b); break      # one a frame
	if not _bare.is_empty(): _solid(); return
	if OS.has_feature("web"): _by_turns(p); return      # a browser gives us one thread
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task): _join(); _hang()
		return
	if _now != null: _join(); _step_on(); return
	_now = _missing(p, NEAR); _job = 0
	if _now != null: _open(); _task = WorkerThreadPool.add_task(_draw_all.bind(todo[_now]))


func _by_turns(p: Vector3) -> void:
	var t := Time.get_ticks_usec(); var budget := 3000
	while Time.get_ticks_usec() - t < budget:
		if _now == null:
			_now = _missing(p, NEAR); _job = 0
			if _now == null: return
			if p.distance_to(Plan.block_center(_now)) < 200.0: budget = 6000
		_step_on()


# ------------------------------------------------------------------ street furniture
## The two street names on a post at the corner, each plate running along the street it names.
func _corner(d: Mesher, o: Vector3, kind: String) -> void:
	if ar.fr.later(_corner, [o, kind]): return
	var p := o + Vector3(34.7, Plan.CURB, -36.3); var k := Mesher.col(DARKC); var nm := Plan.corner(o + Vector3(43, 0, -43)).split(" & "); var c: String = {"homes": "2f6f4f", "studio": "2f6f4f", "terraces": "2f6f4f", "neon": "7a2a6f", "market": "7a2a6f", "harborview": "2f5f9a", "eastbank": "8f4a2f", "docks": "8f4a2f"}.get(kind, "26304f")
	d.prism(p, Mesher.ngon(6, .06), 3.12, k); d.prism(p + Vector3(0, 3.72, 0), Mesher.ngon(6, .09), .12, Mesher.col(GOLD))
	for i in 2:
		var g := Transform3D(Basis(Vector3.UP, PI * .5 if i == 0 else 0.0), p + Vector3(0, 3.26 + i * .31, 0)); var t := nm[i] + (" Ave" if i == 0 and not " " in nm[i] else " St" if i == 1 and not nm[i].ends_with("Shore") else ""); var w := Glyphs.width(t, "staatliches") * .17 + .34
		d.plate(g, Signs.shape("round", w, .30), -.02, .02, Mesher.col("fffdf4"), Mesher.col("fffdf4"), true)
		for s in 2:
			var h := g * Transform3D(Basis(Vector3.UP, s * PI), Vector3.ZERO); d.plate(h, Signs.shape("round", w - .05, .25), .01, .03, Mesher.col(c, Mesher.LIT), Mesher.col(c)); ar.sg.centre(ar.sg.near, t, "staatliches", Signs.at(h, 0, 0, .035), .17, Glyphs.Coat.new("fffdf4", c, .0, c, "", .9)); ar.sg.near.lines.pop_back()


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
		m.box(p, Vector3(44, 8, 44), Mesher.col(ar.pick(Arch.STONE)), -1, .3, Mesher.col("8fb06a"), true)
		var nm := ar.tower(m, d, p + Vector3(0, 8, 0), 36, 36, hh); ar.fronts(d, p, 44, 44, 5, "sewn", true, [nm, nm]); towers.append([nm, o, hh])
		for i in 4: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3([-27, 27][i % 2], y + .5, [-27, 27][i / 2]), i * 40, 1.0)
		var f := Mesher.ngon(12, 3.0); d.prism(o + Vector3(27, y + .5, 0), f, .6, Mesher.col("cfc6b8"), -1, 0, Mesher.col("5fb8c4")); d.prism(o + Vector3(-27, y + .5, 0), f, .6, Mesher.col("cfc6b8"), -1, 0, Mesher.col("5fb8c4"))
	elif layout < 3:        # two towers on a shared podium
		var ph := _rng.randf_range(9, 16); var pc: String = ar.pick(Arch.STONE)
		m.box(o + Vector3(0, y, 0), Vector3(62, ph, 62), Mesher.col(pc), _rng.randi() % 3, .3, Mesher.col("b9c49a"), true, Fronts.top(4.2)); var nms := []; var taken: Array[Rect2] = []
		var big := _rng.randi() % 2; var swap := _rng.randf() < .5
		for i in 2:
			var s := -1.0 if i == 0 else 1.0; var hh: float = h * (_rng.randf_range(.9, 1.15) if i == big else _rng.randf_range(.45, .7)); var w := 32.0 if i == big else 24.0
			var off := Vector3(s * 14.5, y + ph, _rng.randf_range(-9, 9))
			if swap: off = Vector3(off.z, off.y, off.x)
			var nm := ar.tower(m, d, o + off, w, w * _rng.randf_range(.9, 1.1), hh); towers.append([nm, o + off, hh]); taken.append(Rect2(off.x - w * .5, off.z - w * .55, w, w * 1.1).grow(2.6))
			nms.append(nm)
		ar.fronts(d, o + Vector3(0, y, 0), 62, 62, 4.2, "snew", true, nms)
		for i in 5: d.put("bush", o + Vector3(_rng.randf_range(-26, 26), y + ph, (22 + _rng.randf() * 5) * [-1, 1][i % 2]), 0, 1.6)
		_terrace(d, o + Vector3(0, y + ph, 0), taken)
	else:                   # tower and three neighbours
		for i in 4:
			var sx: float = [-1.0, 1.0][i % 2]; var sz: float = [-1.0, 1.0][i / 2]; var w := 29.5
			var p := o + Vector3(sx * 16.2, y, sz * 16.2); var f := ("s" if sz > 0 else "n") + ("e" if sx > 0 else "w")
			if i == 0:
				var hh: float = h * _rng.randf_range(.85, 1.1); m.box(p, Vector3(w, 7, w), Mesher.col(ar.pick(Arch.STONE)), -1, 0, Mesher.col("b9c49a"), true); var nm := ar.tower(m, d, p + Vector3(0, 7, 0), w, w, hh - 7.0); towers.append([nm, p, hh]); ar.fronts(d, p, w, w, 4.2, f, true, [nm])
			else: ar.midrise(m, d, p, w, w, _rng.randf_range(24, 52), f)


## What people do with the flat roof between two towers: tables under parasols, planting beds, skylights and vents.
func _terrace(d: Mesher, o: Vector3, taken: Array[Rect2]) -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(o.x * 31.0 + o.z * 7.0) + 5; var edge := Mesher.col("e9dcc0"); var full := taken.duplicate()
	for s: float in [-1.0, 1.0]: d.box(o + Vector3(0, 0, s * 30.75), Vector3(62, .95, .5), edge); d.box(o + Vector3(s * 30.75, 0, 0), Vector3(.5, .95, 61), edge)
	var cloth: Array = [["e8553d", "fffaf0"], ["2f8f8a", "f6ecd4"], ["f2b632", "fffaf0"], ["35507a", "f0a8b0"]][r.randi() % 4]
	for i in 46:
		var p := Vector2(r.randf_range(-27.5, 27.5), r.randf_range(-27.5, 27.5)); if full.any(func(q: Rect2) -> bool: return q.has_point(p)): continue
		var at := o + Vector3(p.x, 0, p.y); var k := r.randf(); full.append(Rect2(p - Vector2(3.6, 3.6), Vector2(7.2, 7.2)))
		if k < .42:      # a table, two stools and some shade
			d.prism(at, Mesher.ngon(4, 2.6, PI / 4), .06, Mesher.col("c49a6c")); d.prism(at, Mesher.ngon(6, .07), 2.7, Mesher.col("fffaf0")); d.prism(at + Vector3(0, .8, 0), Mesher.ngon(8, .7), .08, Mesher.col("fffaf0"))
			d.prism(at + Vector3(0, 2.35, 0), Mesher.ngon(8, 1.9), .12, Mesher.col(cloth[1])); d.prism(at + Vector3(0, 2.47, 0), Mesher.ngon(8, 1.9), .62, Mesher.col(cloth[0]), -1, 0, Mesher.col(cloth[0]), .08)
			for s: float in [-1.0, 1.0]: d.box(at + Vector3(s * 1.15, .06, .2), Vector3(.45, .45, .45), Mesher.col(cloth[0]))
		elif k < .74:    # planting
			var l := r.randf_range(3.0, 5.2); d.box(at, Vector3(l, .7, 1.7), Mesher.col("a9683f"), -1, 0, Mesher.col("5f8f4a")); for j in 3: d.put("bush", at + Vector3((j - 1) * l * .3, .55, 0), r.randf() * 90, r.randf_range(.65, 1.0))
		elif k < .88: d.box(at, Vector3(3.4, .7, 3.4), edge); d.prism(at + Vector3(0, .7, 0), Mesher.ngon(4, 2.1, PI / 4), 1.1, Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col("8fd3e0", Mesher.GLASS), .1)
		else: d.put("ac", at, 0, 1.8)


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
				var g := Transform3D(Basis(), o + Vector3(cx, y, z0))
				if studio: ar.sg.blade("Fulton Arms", "key", g * Vector3(w * .5 - 1.2, 13.4, .1), Vector3.BACK, 13.0); ar.sg.landmark(Signs.at(g, 0, KIT_SIGN[0], KIT_SIGN[1]), 9.0, 1.5, "Fulton Arms", "key", "crest", ["7a2230", "ffe7b0", "2a0f18", "d9a441"], "rye", "")
				else:
					var at: Array = KIT_SIGN if kit == "kit_medium" else KIT_SIGN2; ar.sg.shop(Signs.at(g, 0, at[0], at[1]), w - 2.4, 1.5, ar.names.shop())
			else:
				var corner := x <= -lim + .1 or x + w >= lim - .1
				ar.rowhouse(m, d, o + bs * Vector3(x + w * .5, y, 25.5), w - .1, 12.5, _rng.randf_range(9, 20), side, corner and side % 2 == 0 or _rng.randf() < .18)
			x += w


## Detached houses with yards out at the edge of the grid.
const FAMILY := ["Abara", "Bello", "Castro", "Dubois", "Eriksen", "Flores", "Goldberg", "Hwang", "Ito", "Jovanovic", "Kaplan", "Lindqvist", "Mbeki", "Novak", "Okafor", "Petrov", "Quispe", "Rossi", "Singh", "Tanaka", "Usman", "Varga", "Walsh", "Xu", "Yilmaz", "Zamora"]

func _garage(d: Mesher, p: Vector3, sz: float) -> void:
	var g := Signs.wall(p, Vector3(0, 0, sz)); var k := Mesher.col(ar.pick(["f7f1e0", "cfd8d0", "8fa9c4", "c98a80", "6b4634"]))
	for i in 4: for j in 4: d.slab(g, Vector3(-1.52 + j * .77, .08 + i * .54, .0), Vector3(-1.52 + j * .77 + .69, .08 + i * .54 + .46, .05), Mesher.col("bfe0ea", Mesher.GLASS) if i == 3 else k)
	d.slab(g, Vector3(-1.75, 2.24, .0), Vector3(1.75, 2.42, .12), Mesher.col("fbf4e4")); d.slab(g, Vector3(-.12, 2.6, .0), Vector3(.12, 2.82, .16), Mesher.col("ffe7a0", Mesher.GLOW))


## What makes a house somebody's: pickets, a gate, flower beds, a porch light and the family's name.
## How far along a house its front door is: between two windows, a bit left of the middle.
static func _door(w: float) -> float:
	var n := maxf(roundf(w / Mesher.CELL[3].x), 1.0); return -w * .5 + roundf(n * .35) * w / n


func _yard(d: Mesher, p: Vector3, w: float, dd: float, h: float, sz: float) -> void:
	var rg := ar.rng; var g := Signs.wall(p + Vector3(0, 0, sz * 10.6), Vector3(0, 0, sz)); var pale := Mesher.col(ar.pick(["fbf4e4", "fbf4e4", "cfe0d8", "8f5a34", "3b3550"])); var gate := _door(w) * sz; var kind := rg.randi() % 3
	for y: float in [.28, .66]:
		for s: float in [-1.0, 1.0]: var a := gate + s * .8; var b := s * 7.7; d.slab(g, Vector3(minf(a, b), y, -.05), Vector3(maxf(a, b), y + .08, .0), pale)
	for i in 34:
		var x := -7.6 + i * .46
		if absf(x - gate) < .85: continue
		var t: float = .92 if kind == 0 else .82 + .14 * absf(sin(i * .7)) if kind == 1 else .74
		if kind == 0: d.plate(Signs.at(g, x, 0), PackedVector2Array([Vector2(-.10, .04), Vector2(.10, .04), Vector2(.10, t - .12), Vector2(0, t), Vector2(-.10, t - .12)]), .0, .05, pale, pale)
		else: d.slab(g, Vector3(x - (.10 if kind == 1 else .17), .04, .0), Vector3(x + (.10 if kind == 1 else .17), t, .05), pale)
	for s: float in [-1.0, 1.0]: d.box(p + Vector3(gate * sz + s * .85, 0, sz * 10.6), Vector3(.2, 1.15, .2), pale.darkened(.08))
	d.box(p + Vector3(gate * sz, .0, sz * (dd * .5 + 10.6) * .5), Vector3(1.3, .07, 10.6 - dd * .5), Mesher.col("d8c8b0"))       # the path
	var f := Signs.wall(p + Vector3(0, 0, sz * dd * .5), Vector3(0, 0, sz)); var hue: String = ar.pick(["ff6a6a", "ffd35c", "ff8ad0", "b088ff", "ff9a5a"])
	for x: float in [-w * .32, w * .04, w * .32]:
		if absf(x - gate) < 2.1: continue
		d.slab(f, Vector3(x - 1.2, 0, .1), Vector3(x + 1.2, .34, .9), Mesher.col("6b4634"), Mesher.col("8f5a34"))
		for j in 5: ar.sg.near.icon("flower", Signs.at(f, x - .96 + j * .48, .62 + .08 * (j % 2), .5 + .2 * (j % 2)), .62, Glyphs.Coat.new(hue if j % 2 == 0 else "fff3dc", "2f6f4f", .06, "26202f", "", .5))
	d.slab(f, Vector3(gate - 1.15, 1.75, .0), Vector3(gate - .93, 2.05, .2), Mesher.col("ffe7a0", Mesher.GLOW))
	var post := Signs.at(g, gate + 1.35, 0, .28); d.slab(post, Vector3(-.05, 0, -.05), Vector3(.05, 1.0, .05), Mesher.col(DARKC)); d.slab(post, Vector3(-.34, .95, -.16), Vector3(.34, 1.32, .16), Mesher.col(ar.pick(["d9483b", "3a5f9a", "2f8f8a", "f2b632", "5f3f6f"])))
	var nm: String = FAMILY[rg.randi() % FAMILY.size()]; ar.sg.centre(ar.sg.near, nm, "staatliches", Signs.at(post, 0, 1.13, .17), minf(.17, .6 / Glyphs.width(nm, "staatliches")), Glyphs.Coat.new("fffdf4", DARKC, .0, DARKC, "", .6)); ar.sg.near.lines.pop_back()


func _terraces(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(66, .05, 66), Mesher.col("8fb85f"))
	for sz: float in [-1.0, 1.0]:
		for i in 4:
			var p := o + Vector3(-24.5 + i * 16.3, y, sz * 21.0); var w := _rng.randf_range(9, 12); var dd := _rng.randf_range(9, 13); var h := _rng.randf_range(3.6, 7.0)
			var c := Mesher.col(ar.pick(["f1e4c8", "9fc0b8", "e6b98a", "d8d0e0", "f0d27a", "c98a80", "b8cfa0", "fbf4e4", "8fa9c4", "d98b6a"])); var r := Mesher.col(ar.pick(["5b5470", "8f3b34", "4f6f7a", "6b4634", "3f7f6f", "4a4460"]))
			m.box(p, Vector3(w, h, dd), c, 3, _rng.randf() * .4, r, true); m.gable(p + Vector3(0, h, 0), Vector3(w + 1, _rng.randf_range(2.2, 4.4), dd + 1), r, c, _rng.randf() < .5)
			var f := sz * (dd * .5); var dx := _door(w)
			if _rng.randf() < .6: m.box(p + Vector3(w * .5 + 1.8, 0, f * .3), Vector3(4.2, 2.9, 6), c.lightened(.1), -1, 0, r, true); d.box(p + Vector3(w * .5 + 1.8, .1, f * .3 + sz * 3.02), Vector3(3.2, 2.2, .1), Mesher.col("f7f1e0")); ar.fr.later(_garage, [p + Vector3(w * .5 + 1.8, .1, f * .3 + sz * 3.07), sz])
			d.box(p + Vector3(dx, 2.7, f + sz * 1.0), Vector3(4, .2, 2.2), r); d.box(p + Vector3(dx, 0, f + sz * .05), Vector3(1.1, 2.3, .12), Mesher.col(ar.pick(["8f2f2f", "2f6f6a", "3a5f9a", "f2b632", "5f3f6f"])))
			for k: float in [-1.0, 1.0]: d.box(p + Vector3(dx + k * 1.8, 0, f + sz * 2.0), Vector3(.18, 2.7, .18), Mesher.col("fbf4e4"))
			if _rng.randf() < .5: m.box(p + Vector3(w * .3, h, 0), Vector3(1, 4.6, 1), Mesher.col("a94f3e", Mesher.BRICK))
			ar.fr.later(_yard, [p, w, dd, h, sz])
			scatter.add(["tree_a", "tree_b", "maple_b"][_rng.randi() % 3], p + Vector3(5.5, 0, -sz * 8.5), i * 80, _rng.randf_range(.8, 1.3))


func _shops(m: Mesher, d: Mesher, o: Vector3, kind: String) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	for i in 6:
		var sx := float(i % 3 - 1); var sz: float = [-1.0, 1.0][i / 3]; var h := _rng.randf_range(12, 26); var q := p + Vector3(sx * 20.9, 0, sz * 17.4)
		var f := ("s" if sz > 0 else "n") + ("w" if sx < 0 else "e" if sx > 0 else "")
		if sx == 0.0 and sz > 0:
			h = 34.0 if kind == "loft" else 15.0
			m.box(q, Vector3(20.6, h, 28), Mesher.col("a94f3e" if kind == "loft" else "4b2148"), 4 if kind == "loft" else 3, .8, Mesher.col(ROOF), true, Fronts.top(4.2))
			d.box(q + Vector3(0, h - .4, 0), Vector3(21.1, 1.0, 28.5), Mesher.col("efe0c2"), -1, 0, Mesher.col(ROOF)); var g := Arch.side(q, 20.6, 28, "s")
			var own := ar.names.own("tailor", "Thimble & Rivet", "", "ALTERATIONS. NO QUESTIONS.") if kind == "tailor" else ar.names.own("furniture", "Cannery Lofts", "", "HIGH CEILINGS, LOW DOORS"); own["door"] = 0.0; own["style"] = "gilt" if kind == "tailor" else "plank"
			if kind == "loft": own["icon"] = "fish"; own["show"] = PackedStringArray(["key", "lamp", "vase", "chair"])
			ar.fr.shopfront(d, g, 10.6, 4.2, own)
			for k: float in [-1.0, 1.0]: ar.fr.shopfront(d, Signs.at(g, k * 7.8, 0), 5.0, 4.2, ar.names.shop())
			ar.rooftop(m, d, q + Vector3(0, h + .6, 0), 19, 27); ar.fr.yard(d, Arch.side(q, 20.6, 28, "n"), 20.6)
		else: ar.midrise(m, d, q, 20.4, 28, h, f)
	if kind == "tailor": ar.sg.blade("Suits", "spool", p + Vector3(8.9, 10.3, 31.4), Vector3.BACK, 7.6)
	else: ar.sg.roof("Cannery", "fish", p + Vector3(0, 34.6, 29.4), 0, 18)


## Lantern Row: theatres, noodle bars and more neon than wall.
func _neon(m: Mesher, d: Mesher, o: Vector3, market: bool) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var cols := ["3a1c4f", "26324f", "4b2148", "1f3f4a", "5a2a3a", "2f2a4a"]
	for sz: float in [-1.0, 1.0]:
		var x := -32.0
		while x < 26.0:
			var w := minf(_rng.randf_range(10, 17), 32 - x)
			if 32 - x - w < 9: w = 32 - x
			var h := _rng.randf_range(12, 34); var q := p + Vector3(x + w * .5, 0, sz * 18.0); var out := Vector3(0, 0, sz); var yaw := 0.0 if sz > 0 else 180.0
			m.box(q, Vector3(w - .2, h, 28), Mesher.col(ar.pick(cols if _rng.randf() < .6 else Arch.BRICKS)), [0, 3, 5][_rng.randi() % 3], _rng.randf(), Mesher.col(ROOF), true, Fronts.top(3.9))
			var t: Array = ["Neon Noodle", "bowl"] if market and sz > 0 and x < -31 else ar.names.neon(); var nm: String = t[0]; var ic: String = t[1]; var g := Arch.side(q, w - .2, 28, "s" if sz > 0 else "n"); var lo := Fronts.top(3.9)
			var style: String = ar.sg.choose("neonrow", ["blade", "wall", "roof", "marquee", "both", "disc"]); var skip := false
			if style in ["blade", "both"] and h < 15.0: style = "roof"
			if style == "wall" and h < 13.0: style = "disc"
			if style in ["blade", "both"]: var tall := clampf(h - 7.5, 7.0, 20.0); ar.sg.blade(Names.short(nm), ic, g * Vector3((w * .5 - 1.6) * (-1.0 if _rng.randf() < .5 else 1.0), lo + .8 + tall * .5, 0), out, tall)
			if style == "both": ar.sg.roof(ar.names.neon()[0], ic, q + out * 12.6 + Vector3(0, h, 0), yaw, w * .9)
			if style == "roof": ar.sg.roof(nm, ic, q + out * 12.6 + Vector3(0, h, 0), yaw, w * .92)
			if style == "wall":        # a whole wall of tubing
				var H := minf(h - lo - 2.6, 7.5); m.slab(g, Vector3(-w * .46, lo + .7, .0), Vector3(w * .46, lo + 1.5 + H, .16), Mesher.col("1a1428")); var c1: String = ar.sg.choose("tube", Signs.TUBES); var c2: String = ar.sg.choose("tube", Signs.TUBES); var c := Signs.at(g, 0, lo + 1.1 + H * .5, .16); var e := Signs.shape(["round", "cut", "steps", "hex"][_rng.randi() % 4], w * .9, H + .5)
				for r in 2: m.edge(c, e, .12 + r * .34, .10, .02, Mesher.col([c1, c2][r], Mesher.GLOW))
				ar.sg.far.icon(ic, Signs.at(c, 0, H * .20, .05), H * .50, Glyphs.Coat.new(c2, "0f0c16", .04, "ffffff", "neon", 1.0)); var font: String = ar.sg.choose("neonfont", ["yellowtail", "righteous", "limelight", "lobster", "pacifico", "bungee", "audiowide", "oleo-script", "shrikhand"]); ar.sg.title(ar.sg.far, {"name": nm, "lead": "", "main": nm}, font, Signs.at(c, 0, -H * .27, .05), w * .78, H * .36, Glyphs.Coat.new(c1, "0f0c16", .05, "ffffff", "neon", 1.0)); ar.sg.log.append([nm, "neon wall", font, c1, ic])
			if style == "marquee":     # a picture house
				skip = true; var z := 2.6; m.slab(g, Vector3(-w * .42, 4.1, .0), Vector3(w * .42, 6.7, z), Mesher.col("c8321f", Mesher.LIT)); m.slab(g, Vector3(-w * .40, 4.05, .3), Vector3(w * .40, 4.10, z - .2), Mesher.col("ffe7a0", Mesher.GLOW)); ar.sg.landmark(Signs.at(g, 0, 5.4, z), w * .955, 3.2, nm, ic, "marquee", Signs.PAINT[[0, 9, 14, 24, 26][_rng.randi() % 5]], ["limelight", "bungee", "righteous", "fascinate", "monoton"][_rng.randi() % 5], "")
				var tall := clampf(h - 7.0, 6.0, 16.0); ar.sg.blade(Names.short(nm), ic, g * Vector3(0, 7.6 + tall * .5, 0), out, tall); ar.fr.cinema(d, g, w - .2, 3.9)
			if style == "disc":        # one huge picture in a ring of light
				var r := clampf(minf(w * .34, (h - lo) * .42), 1.6, 4.6); var c := Signs.at(g, 0, lo + .6 + r, .0); var c1: String = ar.sg.choose("tube", Signs.TUBES); m.plate(c, Signs.shape(["disc", "burst", "hex"][_rng.randi() % 3], r * 2, r * 2), .0, .3, Mesher.col("1a1428"), Mesher.col("0f0c16")); m.edge(c, Signs.shape("disc", r * 1.84, r * 1.84), .0, .12, .32, Mesher.col(c1, Mesher.GLOW)); ar.sg.far.icon(ic, Signs.at(c, 0, r * .12, .34), r * 1.02, Glyphs.Coat.new("ffe04f", "0f0c16", .04, "ffffff", "neon", 1.0)); ar.sg.title(ar.sg.far, {"name": nm, "lead": "", "main": nm}, "righteous", Signs.at(c, 0, -r * .60, .34), r * 1.12, r * .30, Glyphs.Coat.new(c1, "0f0c16", .05, "ffffff", "neon", 1.0)); ar.sg.log.append([nm, "neon disc", "righteous", c1, ic])
			if not skip: ar.fronts(d, q, w - .2, 28, 3.9, "s" if sz > 0 else "n")
			if x < -31.0 or x + w > 31.0: ar.fronts(d, q, w - .2, 28, 3.9, "w" if x < -31.0 else "e")
			ar.fr.yard(d, Arch.side(q, w - .2, 28, "n" if sz > 0 else "s"), w - .2)
			ar.rooftop(m, d, q + Vector3(0, h, 0), w - .4, 27, yaw)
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
		m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, w, w * .2), hh, Mesher.col("f3ead2"), 2, .37 + i * .1, Mesher.col("dcd0b4"), 1.0, true, Fronts.top(5.0) if i == 0 else 0.0)
		for s in 4:
			var bs := Basis(Vector3.UP, s * PI * .5)
			m.box(p + bs * Vector3(0, 0, w * .5) + Vector3(0, h, 0), Vector3(w * .16, hh + 6, 1.6) if s % 2 == 0 else Vector3(1.6, hh + 6, w * .16), Mesher.col(GOLD))
		h += hh; w *= .76
	m.prism(p + Vector3(0, h, 0), Mesher.ngon(8, 6.5, PI / 8), 10, Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD))
	for i in 4: m.prism(p + Vector3(0, h + 10 + i * 3.0, 0), Mesher.ngon(8, 7.0 - i * 1.7, PI / 8), 1.4, Mesher.col(GOLD), -1, 0, Mesher.col(GOLD))
	m.prism(p + Vector3(0, h + 20, 0), Mesher.ngon(6, 1.2), 46, Mesher.col("f7eeda"), -1, 0, Mesher.col(GOLD), .05)
	ar.fronts(d, p, 44, 44, 5, "sewn", true, ["Meridian Spire", "Sky Lobby", "Observation Deck"])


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
	ar.sg.plain("HALDEN MEMORIAL", "abril-fatface", o + Vector3(0, y + 1.55, 2.53), 0, .40, "6b4a1f", "efe4cc", 4.4, .03, "", false); ar.sg.plain("41 floors. Everyone got out.", "special-elite", o + Vector3(0, y + .95, 2.53), 0, .22, "4a4460", "efe4cc", 4.2, .0, "", false)


func _daily_star(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	var p := o + Vector3(0, y, 0)
	var st := Mesher.col("f1e4c8")
	m.box(p, Vector3(58, 15, 58), st, 0, .2, Mesher.col("d8cbb0"), true, Fronts.top(5.0))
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
	var news := ["MASKED FLYER CATCHES FALLING BUS", "RAVENS WIN IT IN THE LAST MINUTE", "HALDEN BRIDGE OPEN AGAIN BY NOON", "PIE PRICES HOLD STEADY"]
	for s in 4:
		var f := Transform3D(Basis(Vector3.UP, s * PI * .5), p)
		ar.sg.plain("DAILY STAR", "limelight", f * Vector3(0, 115.5, 10.02), s * 90.0, 4.6, "ffe07a", "4a0f14", 18.4, .5, "7a1f1a"); ar.sg.ticker(Signs.at(f, 0, 14.5, 29.02), 57.0, 1.5, news[s])
	# the masthead over the front doors
	var g := Signs.at(Transform3D(Basis(), p), 0, 10.55, 29.0); m.slab(g, Vector3(-19, -3.0, .0), Vector3(19, 2.9, .5), Mesher.col("1d2a4f", Mesher.LIT)); m.edge(g, Signs.shape("", 38, 5.9), .22, .14, .52, Mesher.col("ffd35c", Mesher.GLOW))
	ar.sg.title(ar.sg.far, {"name": "The Daily Star", "lead": "", "main": "The Daily Star"}, "pirata-one", Signs.at(g, 0, .05, .55), 27, 5.0, Glyphs.Coat.new("fff3dc", "0f1630", .05, "0f1630", "", 1.0, .22))
	for k: float in [-1.0, 1.0]: ar.sg.pic(ar.sg.far, "star", Signs.at(g, k * 15.8, 0, .55), 3.6, "ffd35c", "0f1630", 1.0, .2)
	ar.fronts(d, p, 58, 58, 5, "snew", true, ["Newsroom", "Press Hall", "Archives", "Classifieds"])


func _bank(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	var st := Mesher.col("e9e2d0")
	m.box(p, Vector3(56, 1.4, 58), st, -1, 0, Color(0, 0, 0, 0), true)
	m.box(p + Vector3(0, 1.4, -4), Vector3(50, 17, 46), st, 0, .1, Mesher.col("cfc6b0"), true)
	for i in 8: m.prism(p + Vector3(-21 + i * 6, 1.4, 24), Mesher.ngon(10, 1.15), 13.6, Mesher.col("f7f1e0"), -1, 0, Color(0, 0, 0, 0), .86, true)
	m.box(p + Vector3(0, 15, 22), Vector3(50, 3.46, 9), st, -1, 0, Color(0, 0, 0, 0), true)
	m.gable(p + Vector3(0, 18.46, 22), Vector3(50, 6, 9), Mesher.col("3f8f7a"), Mesher.col("f7f1e0"), false)
	m.box(p + Vector3(0, 18.4, -8), Vector3(26, 46, 26), Mesher.col("d8cbb0"), 2, .6, Mesher.col(ROOF), true)
	m.prism(p + Vector3(0, 64.4, -8), Mesher.ngon(8, 13, PI / 8), 8, Mesher.col("3f8f7a"), -1, 0, Mesher.col("3f8f7a"), .1)
	ar.sg.plain("FIRST METRO BANK", "holtwood-one-sc", p + Vector3(0, 16.7, 26.52), 0, 1.9, "8a5a1f", "fff6dc", 40.0, .16, "5a3a14"); ar.sg.pic(ar.sg.far, "coin", Signs.at(Transform3D(Basis(), p), 0, 20.6, 26.52), 3.6, "f0c060", "6b4a1f", .9, .2)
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
	ar.sg.landmark(Signs.at(Transform3D(Basis(), p), 0, 8.3, 28.05), 30, 4.4, "St. Brigid's Hospital", "heart", "lightbox", ["c8321f", "fffdf4", "26202f", "e0452f"], "righteous", "")
	for q: float in [-1.0, 1.0]: ar.sg.landmark(Signs.at(Transform3D(Basis(), p), q * 19.5, 3.7, 28.05), 11, 1.6, "Emergency" if q < 0 else "Visitors", "bolt" if q < 0 else "flower", "plank", ["c8321f" if q < 0 else "2f8f8a", "fffdf4", "26202f", "fff3dc"], "staatliches", "")
	ar.doorway(d, p + Vector3(0, 0, 28.0), 7, "e0452f")


func _precinct(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, 6), Vector3(50, 16, 42), Mesher.col("6f86b0"), 0, .3, Mesher.col(ROOF), true)
	m.box(p + Vector3(0, 0, 27.4), Vector3(22, 19, 3), Mesher.col("e9dcc0"), -1, 0, Color(0, 0, 0, 0), true)
	ar.tower(m, d, p + Vector3(-12, 16, 0), 20, 20, 48, "campanile")
	for s: float in [-1.0, 1.0]:
		m.prism(p + Vector3(s * 7.4, 0, 29.8), Mesher.ngon(6, .3), 3.2, Mesher.col(DARKC)); m.prism(p + Vector3(s * 7.4, 3.2, 29.8), Mesher.ngon(8, .7), 1.1, Mesher.col("5fa0e8", Mesher.GLOW))
	ar.sg.landmark(Signs.at(Transform3D(Basis(), p), 0, 12.6, 28.92), 21, 4.6, "Ninth Precinct", "star", "crest", ["26304f", "ffe7b0", "141a30", "d9a441"], "alfa-slab-one", ""); ar.sg.plain("TO HELP. MOSTLY.", "staatliches", p + Vector3(0, 9.3, 28.92), 0, .9, "26304f", "e9dcc0", 14.0, .0)
	for q: String in ["n", "e", "w"]: ar.fr.yard(d, Arch.side(p + Vector3(0, 0, 6), 50, 42, q), 50.0 if q == "n" else 42.0, Mesher.col("6f86b0", Mesher.BRICK))
	ar.sg.blade("POLICE", "star", p + Vector3(17, 9.8, 27.1), Vector3.BACK, 8.5)
	ar.doorway(d, p + Vector3(0, 0, 28.8), 5, "3a5f9a")
	for i in 3: scatter.add("police", o + Vector3(-22 + i * 9, .15, 33.2), 90.0)


func _larkspur(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(58, 9.4, 58), Mesher.col("e6b98a"), -1, .2, Mesher.col("8fb06a"), true)
	ar.fronts(d, p, 58, 58, 4.2, "snew", true, ["Residents", "Garden Gate"])
	for i in 3:
		m.prism(p + Vector3(0, 9 + i * 48, 0), Mesher.ngon(14, 19 - i * 3.0), 48, Mesher.col("6a6fb0").lightened(i * .1), 5, .3 + i * .2, Mesher.col("b9c49a"), 1.0, true)
		m.prism(p + Vector3(0, 8.6 + i * 48, 0), Mesher.ngon(14, 20.2 - i * 3.0), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("f7eeda"))
	m.prism(p + Vector3(0, 153, 0), Mesher.ngon(14, 14.5), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("e9dcc0", Mesher.PAVE))
	for i in 5: d.put("bush", p + Vector3(cos(i * 1.3) * 11, 154, sin(i * 1.3) * 11), 0, 1.8)
	m.box(p + Vector3(0, 154, 0), Vector3(9, 4, 9), Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD), true)
	for s in 4: ar.sg.plain("The Larkspur", "yellowtail", p + Basis(Vector3.UP, s * PI * .5) * Vector3(0, 7.55, 29.02), s * 90.0, 1.75, "6a4fa0", "fff3dc", 24.0, .22, "3a2a5a"); m.slab(Transform3D(Basis(Vector3.UP, s * PI * .5), p), Vector3(-29.2, 9.0, 28.8), Vector3(29.2, 9.6, 29.4), Mesher.col("f7eeda"))
	ar.sg.roof("The Larkspur", "flower", p + Vector3(0, 154, 11), 0, 17, 3.4)


func _depot(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, -8), Vector3(56, 9, 32), Mesher.col("2f8f8a"), 4, .2, Mesher.col("dfe8dc"), true)
	for i in 5: m.prism(p + Vector3(-22 + i * 11, 0, 20), Mesher.ngon(8, .4), 5, Mesher.col("f7eeda"))
	m.box(p + Vector3(0, 5, 18), Vector3(56, .7, 20), Mesher.col("f2b632"))
	m.under(p + Vector3(0, 5, 18), Vector2(56, 20), Mesher.col("c98a2a"))
	ar.sg.roof("Metro Bus Depot", "bus", p + Vector3(0, 5.7, 26.4), 0, 44, 4.0); ar.sg.landmark(Signs.at(Transform3D(Basis(), p), 0, 2.9, 8.05), 26, 2.2, "All Aboard", "bus", "tiles", ["26202f", "ffd35c", "0f0c16", "c8321f"], "bungee", "")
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
	ar.sg.landmark(Signs.at(Transform3D(Basis(), p), 0, 10.4, -7.46), 12.4, 4.0, "Metro University", "owl", "gilt", ["7a2230", "f4d9a0", "2a0f18", "d9a441"], "abril-fatface", "")
	# gate posts at the street, where the door marker is
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(s * 5, 0, 32), Vector3(1.6, 5, 1.6), k, -1, 0, Mesher.col("efe0c2"), true)
	m.box(p + Vector3(0, 5, 32), Vector3(11.6, .5, 1), Mesher.col("efe0c2")); var g := Signs.at(Transform3D(Basis(), p), 0, 7.1, 32.1); ar.sg.back(g, 8.6, 2.2, "7a2230"); ar.sg.landmark(g, 10.4, 3.0, "Metro University", "owl", "arch", ["7a2230", "ffe7b0", "2a0f18", "d9a441"], "abril-fatface", "", "LEARN SOMETHING")


func _campus(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	m.box(p + Vector3(-14, 0, 0), Vector3(26, 22, 40), Mesher.col("dcd8cc"), 1, .3, Mesher.col("8fb06a"), true)
	m.box(p + Vector3(15, 0, -16), Vector3(24, 15, 24), Mesher.col("b8604a"), 3, .8, Mesher.col(ROOF), true)
	m.prism(p + Vector3(16, 0, 16), Mesher.ngon(12, 10), 9, Mesher.col("efe0c2"), 0, .5, Mesher.col("efe0c2"), 1.0, true)
	m.prism(p + Vector3(16, 9, 16), Mesher.ngon(12, 10.6), 6, Mesher.col("4f7f7a"), -1, 0, Mesher.col("4f7f7a"), .25)
	m.slab(Transform3D(Basis(), p), Vector3(-26.6, 16.4, 20.0), Vector3(-1.4, 21.4, 20.35), Mesher.col("efe6d2")); ar.sg.landmark(Signs.at(Transform3D(Basis(), p), -14, 18.9, 20.36), 24, 3.9, "Library", "book", "tiles", ["2a4f3a", "f4e3b0", "101f18", "c8502f"], "alfa-slab-one", ""); ar.sg.plain("Planetarium", "righteous", p + Vector3(16, 7.0, 26.02), 0, 1.5, "3a5f9a", "fff3dc", 8.0, .12)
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
	if is_zero_approx(o.x): _founder(m, p)
	else:      # a small jet in the other ponds
		m.prism(p + Vector3(0, .1, 0), Mesher.ngon(10, 1.6), .7, Mesher.col("cfc4b0"), -1, 0, Mesher.col("8fdbe0")); for i in 8: var a := i * TAU / 8; m.beam(p + Vector3(0, 3.6, 0), p + Vector3(cos(a) * 1.1, 2.6, sin(a) * 1.1), .12, Mesher.col("e6f7fa")); m.beam(p + Vector3(cos(a) * 1.1, 2.6, sin(a) * 1.1), p + Vector3(cos(a) * 1.5, .8, sin(a) * 1.5), .10, Mesher.col("e6f7fa"))
		m.beam(p + Vector3(0, .8, 0), p + Vector3(0, 3.7, 0), .22, Mesher.col("e6f7fa"))
	for s in [0, 2]:      # an iron arch over the way in
		var g := Transform3D(Basis(Vector3.UP, s * PI * .5), p + Basis(Vector3.UP, s * PI * .5) * Vector3(0, 0, 32.4)); var nm: String = "Founders Park" if o.is_equal_approx(Vector3(0, 0, -484 + 0.0)) or int(o.x) == 0 else ["Bell Green", "Orchard Park", "Halden Common", "Tanner Fields", "Mercer Gardens", "Pigeon Park", "Union Green"][absi(hash(o)) % 7]
		for k: float in [-1.0, 1.0]: m.prism(g * Vector3(k * 3.6, 0, 0), Mesher.ngon(6, .28), 4.6, Mesher.col("2f4a44")); m.prism(g * Vector3(k * 3.6, 4.6, 0), Mesher.ngon(6, .42), .6, Mesher.col(GOLD))
		var b := Signs.at(g, 0, 4.4); ar.sg.back(b, 6.6, 1.1, "2f4a44"); ar.sg.landmark(b, 7.4, 1.9, nm, "leaf", "arch", ["2f4a44", "ffe7b0", "14241f", "d9a441"], "oleo-script", "", "OPEN DAWN TO DUSK")


## Old Constance Halden with her lantern, a raven on her arm, standing in the middle of the pond she paid for.
func _founder(m: Mesher, p: Vector3) -> void:
	var st := Mesher.col("e6dcc6"); var dk := Mesher.col("b9ad96"); var br := Mesher.col("4f9a86"); var lt := Mesher.col("6fb8a0"); var g := Mesher.col(GOLD)
	m.prism(p, Mesher.ngon(8, 5.4), .8, dk, -1, 0, st, .96, true); m.prism(p + Vector3(0, .8, 0), Mesher.ngon(8, 3.4), 1.0, st, -1, 0, st, .92, true); m.prism(p + Vector3(0, 1.8, 0), Mesher.ngon(8, 2.3), 4.2, st, -1, 0, dk, .84, true); m.prism(p + Vector3(0, 6.0, 0), Mesher.ngon(8, 2.5), .5, dk, -1, 0, st, 1.0, true)
	var q := p + Vector3(0, 6.5, 0); m.lathe(q, Mesher.ngon(10, 1.7, 0, .86), [[0.0, 1.0, 0.0], [.5, .94, 0.0], [2.6, .52, 0.0], [3.6, .40, 0.0], [4.6, .52, 0.0], [5.3, .56, 0.0], [5.7, .26, 0.0], [6.0, .20, 0.0]], br)      # gown and shoulders
	m.lathe(q + Vector3(0, 5.95, 0), Mesher.ngon(8, .56), [[0.0, .5, 0.0], [.35, .95, 0.0], [.85, 1.0, 0.0], [1.25, .6, 0.0]], lt); m.prism(q + Vector3(0, 6.85, 0), Mesher.ngon(10, 1.05), .12, br); m.prism(q + Vector3(0, 6.95, 0), Mesher.ngon(8, .6), .7, br, -1, 0, br, .8)      # head and hat
	m.beam(q + Vector3(.75, 5.1, 0), q + Vector3(1.5, 6.3, .7), .42, br); m.beam(q + Vector3(1.5, 6.3, .7), q + Vector3(1.6, 7.9, 1.1), .34, lt)      # the lantern, held up
	m.prism(q + Vector3(1.6, 7.9, 1.1), Mesher.ngon(6, .5), .16, g); m.prism(q + Vector3(1.6, 8.06, 1.1), Mesher.ngon(6, .36), .8, Mesher.col("ffe7a0", Mesher.GLOW)); m.prism(q + Vector3(1.6, 8.86, 1.1), Mesher.ngon(6, .55), .5, g, -1, 0, g, .1)
	m.beam(q + Vector3(-.75, 5.1, 0), q + Vector3(-1.5, 4.3, .5), .42, br); m.beam(q + Vector3(-1.5, 4.3, .5), q + Vector3(-1.3, 4.6, 1.5), .34, lt); m.prism(q + Vector3(-1.3, 4.7, 1.4), Mesher.ngon(6, .3, 0, 1.6), .6, Mesher.col("26324f"), -1, 0, Mesher.col("26324f"), .5); m.beam(q + Vector3(-1.3, 5.1, 1.7), q + Vector3(-1.3, 5.2, 2.3), .2, g)
	for i in 8:      # water from under her feet
		var a := i * TAU / 8 + .2; var last := p + Vector3(cos(a) * 2.6, 1.9, sin(a) * 2.6)
		for k in range(1, 5): var t := k / 4.0; var r := 2.6 + t * 5.0; var n := p + Vector3(cos(a) * r, 1.9 + sin(t * PI) * 1.7 - t * 1.75, sin(a) * r); m.beam(last, n, .16 - t * .05, Mesher.col("dff4f8")); last = n
	ar.sg.plain("CONSTANCE HALDEN", "limelight", p + Vector3(0, 4.3, 2.06), 0, .42, "7a4a1f", "fff6dc", 3.2, .06)


func _city_hall(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var st := Mesher.col("efe6d2"); var cop := Mesher.col("3f8f7a")
	m.box(p, Vector3(62, 1.6, 62), Mesher.col("d9cdb6", Mesher.PAVE), -1, 0, Color(0, 0, 0, 0), true); p.y += 1.6
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(s * 19, 0, -6), Vector3(18, 16, 30), st, 0, .4, cop, true); m.gable(p + Vector3(s * 19, 16, -6), Vector3(18.6, 5, 31), cop, st, false)
	m.box(p + Vector3(0, 0, -6), Vector3(24, 20, 36), st, 0, .1, st, true)
	for i in 6: m.prism(p + Vector3(-9.5 + i * 3.8, 0, 14.5), Mesher.ngon(10, .9), 14, Mesher.col("fbf4e4"), -1, 0, Color(0, 0, 0, 0), .88)
	m.box(p + Vector3(0, 14, 13), Vector3(24, 2.4, 6), st, -1, 0, Color(0, 0, 0, 0), true); m.gable(p + Vector3(0, 16.4, 13), Vector3(24.6, 4.6, 6.4), cop, Mesher.col("fbf4e4"), false)
	m.prism(p + Vector3(0, 20, -8), Mesher.ngon(16, 9.5), 9, st, 2, .3, st); m.lathe(p + Vector3(0, 29, -8), Mesher.ngon(16, 9.6), [[0.0, 1.0, 0.0], [4.5, .9, 0.0], [8.0, .62, 0.0], [9.8, .25, 0.0]], cop); m.prism(p + Vector3(0, 38.8, -8), Mesher.ngon(8, 1.8), 4, Mesher.col("ffe7a0", Mesher.GLOW)); m.prism(p + Vector3(0, 42.8, -8), Mesher.ngon(8, 2.2), 6, Mesher.col(GOLD), -1, 0, cop, .04)
	ar.sg.plain("METRO CITY HALL", "vast-shadow", p + Vector3(0, 15.2, 16.03), 0, 1.25, "7a4a1f", "fff6dc", 21.0, .10); ar.sg.pic(ar.sg.far, "crown", Signs.at(Transform3D(Basis(), p), 0, 18.0, 16.22), 2.6, GOLD, "6b4a1f", .9, .15)
	for i in 4: d.box(p + Vector3(0, -1.6, 31.2 + i * .5), Vector3(26, 1.6 - i * .4, .6), Mesher.col("cfc6b8"))


func _museum(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var w := Mesher.col("f3f1ea")
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	for i in 5:       # five shells, like pages being turned
		var t := i / 4.0; var x := -22.0 + i * 11.0; var r := 11.0 + sin(t * PI) * 9.0
		var sh := Mesher.ngon(10, r * .62, 0, 1.9); m.hull(p + Vector3(x, 0, -4), [[sh, 0.0], [Mesher._scaled(sh, .92), r * .5], [Mesher._scaled(sh, .66), r * .95], [Mesher._scaled(sh, .18), r * 1.25]])
		m.lathe(p + Vector3(x, 0, -4), sh, [[0.0, 1.0, 0.0], [r * .5, .92, 0.0], [r * .95, .66, 0.0], [r * 1.25, .18, 0.0]], w if i % 2 == 0 else Mesher.col("e0764a"))
	m.box(p + Vector3(0, 0, 16), Vector3(50, 6, 10), Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, w, true); m.slab(Transform3D(Basis(), p), Vector3(-24, 5.6, 20.6), Vector3(24, 6.4, 21.6), w); ar.sg.back(Signs.at(Transform3D(Basis(), p), 0, 7.6, 21.0), 43, 2.0, "26304f"); ar.sg.plain("MUSEUM OF TOMORROW, ETC.", "audiowide", p + Vector3(0, 7.6, 21.02), 0, 1.9, "ff9a5a", "0f1630", 41.0, .3, "7a2f1f")
	d.put("raven", p + Vector3(20, 0, 26), 160, 1.4); m.prism(p + Vector3(-20, 0, 26), Mesher.ngon(4, 2.0), 7, Mesher.col("d9483b"), -1, 0, Mesher.col("d9483b"), .1)


func _station(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); var b := Mesher.col("c98a5a")
	m.box(p + Vector3(0, 0, -4), Vector3(60, 14, 44), b, 0, .4, Mesher.col("3f8f7a"), true, Fronts.top(4.2)); ar.fronts(d, p + Vector3(0, 0, -4), 60, 44, 4.2, "ewn")
	for s: float in [-1.0, 1.0]: ar.fr.row(d, Signs.at(Arch.side(p + Vector3(0, 0, -4), 60, 44, "s"), s * 20, 0), 19.6, 4.2, ar.names)
	for i in 5: m.gable(p + Vector3(-24 + i * 12, 14, -4), Vector3(12, 6, 44), Mesher.col("8fd3e0", Mesher.GLASS), b, false)
	m.box(p + Vector3(0, 0, 19), Vector3(20, 24, 6), Mesher.col("efe0c2"), -1, 0, Color(0, 0, 0, 0), true); m.gable(p + Vector3(0, 24, 19), Vector3(20.6, 5, 7), Mesher.col("3f8f7a"), Mesher.col("efe0c2"), false)
	m.prism(p + Vector3(0, 0, 22.2), Mesher.ngon(4, .1), .1, b); d.box(p + Vector3(0, 13, 22.1), Vector3(6.5, 6.5, .25), Mesher.col("fffaf0", Mesher.GLOW)); d.beam(p + Vector3(0, 16.2, 22.4), p + Vector3(0, 18.6, 22.4), .4, Mesher.col(DARKC)); d.beam(p + Vector3(0, 16.2, 22.4), p + Vector3(1.8, 15.2, 22.4), .4, Mesher.col(DARKC))
	ar.sg.landmark(Signs.at(Transform3D(Basis(), p), 0, 9.6, 22.02), 19.6, 4.2, "Fourteenth Street Station", "clock", "deco", ["1f4f4b", "ffe7b0", "14241f", "f0c060"], "limelight", ""); ar.doorway(d, p + Vector3(0, 0, 22.1), 8, "2f8f8a")
	for s: float in [-1.0, 1.0]: ar.sg.billboard(ar.names.ad(), p + Vector3(s * 21, 14, 17), 0, 11)


func _arena(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.prism(p, Mesher.ngon(20, 31), 15, Mesher.col("d9603a"), 1, .4, Mesher.col("e9e4d6"), 1.0, true); m.prism(p + Vector3(0, 15, 0), Mesher.ngon(20, 32.5), 2.6, Mesher.col("f7eeda"), -1, 0, Mesher.col("e9e4d6"))
	m.lathe(p + Vector3(0, 17.6, 0), Mesher.ngon(20, 31), [[0.0, 1.0, 0.0], [5.0, .8, 0.0], [8.0, .45, 0.0], [9.0, .1, 0.0]], Mesher.col("e9e4d6"))
	for i in 10:
		var a := i * TAU / 10; m.beam(p + Vector3(cos(a) * 34, 0, sin(a) * 34), p + Vector3(cos(a) * 31, 20, sin(a) * 31), 1.4, Mesher.col("26324f"))
	var bill := ["TONIGHT: RAVENS V COMETS", "SAT: THE BRASS THUNDER BAND", "SUN: ROLLER DERBY FINAL", "SOLD OUT. SORRY, KID."]
	for s in 4:
		var f := Transform3D(Basis(Vector3.UP, s * PI * .5), p); m.slab(f, Vector3(-13, 6.2, 27), Vector3(13, 14.6, 32.4), Mesher.col("26324f")); ar.sg.landmark(Signs.at(f, 0, 11.0, 32.4), 29, 7.4, "The Drum", "note", "marquee", ["c8321f", "ffe07a", "26202f", "ffd35c"], "bungee", "")
		ar.sg.ticker(Signs.at(f, 0, 7.0, 32.4), 25.4, 1.3, bill[s], "ffe04f")


func _pier(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0); m.box(p, Vector3(70, .06, 70), Mesher.col("c9a677", Mesher.PAVE))
	var w := Node3D.new(); add_child(w); w.position = p + Vector3(-6, 23, -10); var f := Mesher.new(); var R := 20.0
	for i in 16:
		var a := i * TAU / 16; var b := (i + 1) * TAU / 16
		for z: float in [-1.3, 1.3]: f.beam(Vector3(cos(a) * R, sin(a) * R, z), Vector3(cos(b) * R, sin(b) * R, z), .4, Mesher.col("fff3dc", Mesher.LIT)); f.beam(Vector3(0, 0, z), Vector3(cos(a) * R, sin(a) * R, z), .18, Mesher.col("d9dde0", Mesher.LIT)); f.beam(Vector3(cos(a) * R * .55, sin(a) * R * .55, z), Vector3(cos(b) * R * .55, sin(b) * R * .55, z), .22, Mesher.col(["ff6a8a", "ffe07a", "6af0e0", "b088ff"][i % 4], Mesher.GLOW))
		f.box(Vector3(cos(a) * R, sin(a) * R - 1.6, 0), Vector3(2.0, 2.0, 2.0), Mesher.col(["d9483b", "f2b632", "2f8f8a", "6a4fa0"][i % 4], Mesher.LIT)); f.box(Vector3(cos(a) * R, sin(a) * R - 1.1, 0), Vector3(2.04, .6, 2.04), Mesher.col("ffe7a0", Mesher.GLOW))
		for z: float in [-1.55, 1.55]:
			for t: float in [0.0, .5]: var q := a + t * TAU / 16; f.box(Vector3(cos(q) * R, sin(q) * R - .3, z), Vector3(.6, .6, .12), Mesher.col(["ff6a8a", "ffe07a", "6af0e0", "b088ff"][(i + int(t * 2)) % 4], Mesher.GLOW))
	w.add_child(f.node()); spinners.append([w, Vector3.BACK, .12])
	for z: float in [-2.6, 2.6]:
		for s: float in [-1.0, 1.0]: m.beam(p + Vector3(-6 + s * 11, 0, -10 + z), p + Vector3(-6, 23, -10 + z), .8, Mesher.col("26324f"))
	var gate := Signs.at(Transform3D(Basis(), p), 0, 8.6, 33.0)
	for k: float in [-1.0, 1.0]:
		m.prism(p + Vector3(k * 11.5, 0, 33), Mesher.ngon(8, .9), 8.4, Mesher.col("fff3dc"), -1, 0, Color(0, 0, 0, 0), .8, true); m.prism(p + Vector3(k * 11.5, 8.4, 33), Mesher.ngon(8, 1.3), 2.4, Mesher.col("d9483b"), -1, 0, Color(0, 0, 0, 0), .1)
		for i in 4: m.prism(p + Vector3(k * 11.5, .6 + i * 2.0, 33), Mesher.ngon(8, .95 - i * .04), .9, Mesher.col("2f8f8a" if i % 2 == 0 else "d9483b"))
	ar.sg.back(gate, 19.6, 4.0, "1f5f5b"); ar.sg.landmark(gate, 24, 4.6, "Boardwalk Pier", "gull", "marquee", ["1f5f5b", "ffe07a", "123a44", "ff9a5a"], "shrikhand", "")
	for i in 5:       # striped booths
		var q := p + Vector3(24, 0, -24 + i * 11); var t := ar.names.own(["candy", "icecream", "toys", "donut", "fish"][i], ["Taffy Pull", "Cone Zone", "Ring Toss", "Hole Story", "Batter Up"][i])
		var face := Signs.wall(q + Vector3(-3, 0, 0), Vector3.LEFT); m.box(q, Vector3(6, 3, 6), Mesher.col("f7eeda"), -1, 0, Color(0, 0, 0, 0), true); ar.sg.shop(Signs.at(face, 0, 3.55, .95), 6.0, 1.5, t, ["pop", "sunset", "burst", "tiles", "cutout"][i]); ar.sg.back(Signs.at(face, 0, 3.55, .93), 5.2, 1.1, (t["paint"] as Array)[2]); var k: String = (t["paint"] as Array)[0]
		m.prism(q + Vector3(0, 3, 0), Mesher.ngon(4, 5.2, PI / 4), 3, Mesher.col(k), -1, 0, Mesher.col(k), .05); d.slab(face, Vector3(-2.4, 1.0, .0), Vector3(2.4, 2.6, .04), Mesher.col("9fdce6", Mesher.SHOP)); d.slab(face, Vector3(-2.6, .85, .0), Vector3(2.6, 1.0, .7), Mesher.col("fff3dc")); d.slab(face, Vector3(-2.8, 0, .0), Vector3(2.8, .85, .08), Mesher.col(k, Mesher.LIT))
		for r in 3:                      # canvas sides, laced at the back
			var g := Signs.wall(q + [Vector3(3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)][r], [Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD][r]); var pic_: String = (t["show"] as PackedStringArray)[r % (t["show"] as PackedStringArray).size()]
			for j in 5: d.slab(g, Vector3(-3 + j * 1.2 + .6 * (r % 2) - (.6 if j == 5 else .0), 0, .0), Vector3(minf(-3 + j * 1.2 + .6 * (r % 2) + .6, 3.0), 3, .03), Mesher.col(k, Mesher.LIT))
			d.slab(g, Vector3(-3.1, 2.6, .0), Vector3(3.1, 3.02, .14), Mesher.col((t["paint"] as Array)[2], Mesher.LIT)); d.plate(Signs.at(g, 0, 1.45), Signs.shape("disc", 1.9, 1.9), .03, .08, Mesher.col("fff3dc", Mesher.LIT), Mesher.col((t["paint"] as Array)[2]))
			ar.sg.near.icon(pic_, Signs.at(g, 0, 1.45, .09), 1.35, Glyphs.Coat.new(Fronts.CASE[(i * 2 + r) % 10], "26202f", .05, "26202f", "", .7))
		for j in 4: ar.sg.near.icon((t["show"] as PackedStringArray)[j % (t["show"] as PackedStringArray).size()], Signs.at(face, -1.65 + j * 1.1, 1.75, .06), .8, Glyphs.Coat.new(Fronts.CASE[(i + j) % 10], "26202f", .05, "26202f", "", .9))


const LINES := {"Halden Line": "anchor", "Gullwing Freight": "gull", "Osprey": "raven", "Big Tide": "wave", "Northstar": "star", "Kestrel Lines": "arrow", "Moreau & Daughters": "crown", "Pelican": "fish", "Tern Marine": "sun", "Blue Whale": "drop", "Lodestar": "spark", "Anchor & Oar": "moon"}

## The ribs, bars and lettering that make a steel box a shipping container.
func _container(d: Mesher, p: Vector3, kk: String) -> void:
	var k := Mesher.col(kk); var ln: String = ar.sg.choose("line", LINES.keys()); var ink := "fff3dc" if Signs.light(kk) < .5 else "26304f"; var ic: String = LINES[ln]
	for s: float in [-1.0, 1.0]:
		var g := Signs.wall(p + Vector3(0, 0, s * 1.3), Vector3(0, 0, s))
		for i in 13: d.slab(g, Vector3(-2.95 + i * .47, .16, .0), Vector3(-2.95 + i * .47 + .22, 2.40, .07), k.darkened(.10))
		for y: float in [.0, 2.38]: d.slab(g, Vector3(-3.1, y, .0), Vector3(3.1, y + .17, .10), k.darkened(.28))
		ar.sg.near.icon(ic, Signs.at(g, -2.2, 1.36, .08), 1.1, Glyphs.Coat.new(ink, kk, .0, kk, "worn", .5)); ar.sg.centre(ar.sg.near, ln, ["staatliches", "alfa-slab-one", "black-ops-one", "bungee"][LINES.keys().find(ln) % 4], Signs.at(g, .55, 1.36, .08), minf(.62, 4.0 / Glyphs.width(ln, ["staatliches", "alfa-slab-one", "black-ops-one", "bungee"][LINES.keys().find(ln) % 4])), Glyphs.Coat.new(ink, kk, .0, kk, "worn", .5)); ar.sg.near.lines.pop_back()
		var e := Signs.wall(p + Vector3(s * 3.1, 0, 0), Vector3(s, 0, 0)); d.slab(e, Vector3(-1.3, 0, .0), Vector3(1.3, 2.55, .04), k.darkened(.12)); d.slab(e, Vector3(-.02, .1, .03), Vector3(.02, 2.45, .05), k.darkened(.45))
		for x: float in [-.85, -.3, .3, .85]: d.slab(e, Vector3(x - .035, .1, .04), Vector3(x + .035, 2.45, .11), Mesher.col("c9c4d0")); d.slab(e, Vector3(x - .10, 1.0, .10), Vector3(x + .10, 1.14, .15), Mesher.col(DARKC))


func _docks(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(70, .04, 70), Mesher.col("9a92a4", Mesher.PAVE))
	for i in 2:
		var q := p + Vector3(-14 + i * 30, 0, -10 + _rng.randf_range(-6, 6))
		var w := 24.0; var dd := 40.0; var k: String = ar.pick(["a94f3e", "6f86b0", "c9a45a", "7f9a8a"])
		m.box(q, Vector3(w, 10, dd), Mesher.col(k), 4, .3, Mesher.col(ROOF), true)
		for t in 3: m.gable(q + Vector3(0, 10, -dd * .33 + t * dd * .33), Vector3(w, 4, dd * .33), Mesher.col("8fa4ac"), Mesher.col(k))
		var g := Transform3D(Basis(), q + Vector3(0, 0, dd * .5)); m.slab(g, Vector3(-w * .5, 0, .0), Vector3(w * .5, 10.2, .1), Mesher.col(k)); ar._wall_name(Signs.at(g, 0, 7.6, .1), w - 2, 3.6, ar.names.firm())
		ar.fr.yard(d, Arch.side(q, w, dd, "n"), w, Mesher.col(k, Mesher.BRICK)); var sd := Arch.side(q, w, dd, "w" if i == 0 else "e")
		if _rng.randf() < .6: ar.sg.mural(Signs.at(sd, dd * (.24 if i == 0 else -.24), .1, .02), 15.0, 9.4, ar.names.motto(), [["anchor", "fish", "gull", "bolt"][_rng.randi() % 4], ["star", "wrench", "heart", "eye"][_rng.randi() % 4], ["sun", "moon", "leaf", "crown"][_rng.randi() % 4]])
		for t in 2: ar.fr._shutter(d, Signs.at(g, (t - .5) * 11, 0, .1), -1.0, 8.6, 4.6, Signs.PAINT[_rng.randi() % Signs.PAINT.size()])
	for i in 9:
		var h := _rng.randi() % 2
		var kk: String = ar.pick(["d9483b", "3a7ca5", "f2b632", "5f8f4a", "e87f3a"])
		for t in h + 1:
			var at_ := p + Vector3(-28 + i * 7, t * 2.6, 26); m.box(at_, Vector3(6.2, 2.55, 2.6), Mesher.col(kk), -1, 0, Mesher.col(kk).lightened(.1), true); _container(d, at_, kk)
	for i in 5: scatter.add("barrel", o + Vector3(-30 + i * 1.1, .15, 17), i * 30); 
	for i in 4: scatter.add("crate", o + Vector3(22 + i * 2, .15, 18), i * 20)
	if _rng.randf() < .5: d.put("tank", p + Vector3(28, 0, -26), 0, 1.6)
