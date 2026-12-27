class_name Favours
extends Node3D
## Small things between emergencies: lost cats, loose balloons, people with a pen, food carts, and comic pages left on the rooftops.

const CARTS := [[Vector3(140, 0, 36), "HOT DOGS", "hot dog", "d9483b"], [Vector3(-500, 0, -316), "NOODLES", "noodle box", "2f8f8a"], [Vector3(210, 0, 388), "TACOS", "taco", "f2b632"], [Vector3(800, 0, 580), "SHAVED ICE", "shaved ice", "3a7ca5"], [Vector3(40, 0, -404), "PRETZELS", "pretzel", "8a4f9f"], [Vector3(-310, 0, 480), "BURRITOS", "burrito", "5f8f4a"], [Vector3(-150, 0, 124), "FALAFEL", "falafel wrap", "e0893a"], [Vector3(-30, 0, -52), "BAGELS", "bagel", "c23b5a"]]
const YUM := ["Best thing you have eaten all day.", "Extra mustard. You did not ask. You are glad.", "The cook says heroes get the big one.", "You feel almost human.", "Worth every cent."]
const PAGES := 24
const KEEP := {"cat": 30, "balloon": 20}

var kind := ""                # what is going on nearby: "cat", "balloon", "fans"
var pos := Vector3.ZERO
var owner_: Person
var cat: Critter
var balloon: Node3D
var fans: Array[Person] = []
var next := 25.0
var age := 0.0
var _carts: Array = []        # [node, place, vendor or null, what, cook seed]
var _pages: Array = []        # [id, spot, node or null, true once its height is known]
var _had := false             # the balloon is on your wrist
var _slow := 0.0


func _ready() -> void:
	for i in CARTS.size(): _cart(i)
	for i in PAGES: var q := page_at(i); _pages.append([i, q, null, false])


# ------------------------------------------------------------------ comic pages
## Where page i was left: most on city roofs, the rest further out. The same for everybody.
static func page_at(i: int) -> Vector3:
	if i >= 18: return ([Vector3(-5566, 0, 20), Vector3(-1850, 0, 470), Vector3(-2900, 0, -520), Vector3(-4150, 0, -760), Vector3(330, 0, 1250), Vector3(-3650, 0, 430)] as Array)[i - 18]
	var r := RandomNumberGenerator.new(); r.seed = 7000 + i * 37; var b := Vector2i.ZERO
	for t in 60:
		b = Vector2i(-8 + (i % 6) * 3 + r.randi_range(-1, 1), -6 + (i / 6) * 5 + r.randi_range(-2, 2))
		if b.x != Plan.RIVER and absi(b.x) <= Plan.NX and absi(b.y) <= Plan.NZ and not Plan.district(b) in ["river", "park", "memorial", "pier", "quad"]: break
	return Plan.block_center(b) + Vector3(r.randf_range(-16, 16), 0, r.randf_range(-16, 16))


func _page_step(h: Hero) -> void:
	for q: Array in _pages:
		var got: bool = q[0] in Game.s.pages; var at: Vector3 = q[1]; var near := not got and Vector2(at.x - h.global_position.x, at.z - h.global_position.z).length() < 170.0
		if near and q[2] == null:
			if not q[3]:
				q[3] = true; q[1] = _perch(at) + Vector3(0, 2.3, 0); at = q[1]
			q[2] = _sheet(); add_child(q[2]); q[2].global_position = at
		elif not near and q[2] != null: q[2].queue_free(); q[2] = null


## The best rooftop near a spot: the highest place that is flat enough to stand on.
func _perch(at: Vector3) -> Vector3:
	var top := func(x: float, z: float) -> float:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 700, z), Vector3(x, -20, z), 1)); return hit.position.y if not hit.is_empty() else Plan.ground(x, z)
	var best := Vector3(at.x, top.call(at.x, at.z), at.z); if not Plan.in_city(at): return best
	var c := Plan.block_center(Plan.block_at(at)); var any := best; best.y = minf(best.y, 5.0)
	for i in range(-3, 4):
		for j in range(-3, 4):
			var x := c.x + i * 9.0; var z := c.z + j * 9.0; var y: float = top.call(x, z); if y > any.y: any = Vector3(x, y, z)
			if y <= best.y: continue
			var flat := true
			for o: Vector2 in [Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3)]: flat = flat and absf(float(top.call(x + o.x, z + o.y)) - y) < .4
			if flat: best = Vector3(x, y, z)
	return best if best.y > 5.5 else any


func _sheet() -> Node3D:
	var n := Node3D.new(); var m := Mesher.new(); m.box(Vector3(0, -.62, 0), Vector3(.92, 1.24, .03), Mesher.col("fffaf0", Mesher.GLOW))
	var k := ["f2703a", "3a7ca5", "ffd23f", "8a4f9f", "2f8f8a", "d9342b"]; k.shuffle(); var at := [[-.20, .30, .42, .46], [.24, .30, .36, .46], [0.0, -.08, .82, .22], [-.24, -.40, .34, .34], [.18, -.40, .46, .34]]
	for i in 5:
		for s: float in [-1.0, 1.0]: m.box(Vector3(at[i][0] * s, at[i][1] - at[i][3] * .5, s * .022), Vector3(at[i][2], at[i][3], .012), Mesher.col(k[i], Mesher.GLOW))
	n.add_child(m.node()); var r := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 1.02; t.outer_radius = 1.10; t.rings = 24; t.ring_segments = 5; r.mesh = t; r.material_override = Fx.paint(Color("ffd23f")); r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.position.y = -.9; n.add_child(r); n.scale = Vector3.ONE * 1.5; return n


func _pick_up(q: Array) -> void:
	var s := Game.s; (s.pages as Array).append(int(q[0])); var n: int = s.pages.size(); var p: Vector3 = q[1]; q[2].queue_free(); q[2] = null
	Game.fx.facing(Fx.STAR, p, 2.6, ["ffd23f", "fffaf0", "ffffff"], .4, false, .8); Game.fx.glints(p, 10, 1.6, ["ffd23f", "fffaf0", "fffaf0"], .5); Sfx.play("level"); Game.hud.banner = "Comic page %d of %d" % [n, PAGES]; Game.hud.banner_t = 0.0
	Game.pay(25, "Comic page"); if n % 6 == 0: Game.pay(120 if n < PAGES else 700, "Chapter complete" if n < PAGES else "The whole lost issue")
	if n == 1: Game.say("A page from a lost comic about you. There are %d around the map." % PAGES, "good")
	Game.save()


## The nearest page still out there, in words, for the phone.
func page_hint() -> String:
	var b := INF; var w := Vector3.ZERO; var o := Game.hero.global_position
	for q: Array in _pages: var d := Vector2(q[1].x - o.x, q[1].z - o.z).length(); if not q[0] in Game.s.pages and d < b: b = d; w = q[1]
	return "" if b == INF else "The nearest is somewhere high up by %s." % Plan.corner(w) if Plan.in_city(w) else "The nearest is out past %s." % Plan.area(w)


# ------------------------------------------------------------------ food
func _cart(i: int) -> void:
	var c: Array = CARTS[i]; var p := Plan.sidewalk_near(c[0]); var b := Plan.block_center(Plan.block_at(p)); var o := p - b; var out := Vector3(signf(o.x), 0, 0) if absf(o.x) > absf(o.z) else Vector3(0, 0, signf(o.z)); var side := out.cross(Vector3.UP)
	var k0 := clampf(o.dot(side), -22.0, 22.0)
	for t in 14:      # clear of trees, street lights and crossings
		p = b + out * 34.9 + side * clampf(k0 + 1.7 * ((t + 1) / 2) * (1.0 if t % 2 == 0 else -1.0), -27.0, 27.0)
		if Game.world == null or Game.world.scatter.near(p, 2.6) < 0: break
	p.y = Plan.CURB; var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = atan2(-out.x, -out.z)
	var m := Mesher.new(); var k := Mesher.col(c[3]); var cream := Mesher.col("f6e7c8"); var steel := Mesher.col("b0b6bc"); var dark := Mesher.col("33293f")
	m.box(Vector3(0, .38, 0), Vector3(1.9, .74, .92), k); m.box(Vector3(0, 1.12, 0), Vector3(2.06, .07, 1.06), steel); m.box(Vector3(0, .62, .47), Vector3(1.72, .34, .03), cream); m.box(Vector3(.55, 1.19, -.1), Vector3(.6, .26, .5), steel); m.box(Vector3(-.5, 1.19, -.05), Vector3(.34, .20, .34), Mesher.col("ffd23f"))
	for s: float in [-.66, .66]: m.beam(Vector3(s, .32, -.50), Vector3(s, .32, .50), .06, dark); for z: float in [-.52, .52]: var w := Mesher.new(); w.prism(Vector3(0, -.04, 0), Mesher.ngon(12, .30), .08, dark, -1, 0, steel); m.add(w.mesh(), Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(s, .32, z)))
	m.beam(Vector3(-.72, 1.15, 0), Vector3(-.72, 2.5, 0), .06, dark)
	for a in 10: var u := a * TAU / 10; var v := (a + 1) * TAU / 10; m.tri(Vector3(-.72, 2.72, 0), Vector3(-.72 + cos(v) * 1.25, 2.28, sin(v) * 1.25), Vector3(-.72 + cos(u) * 1.25, 2.28, sin(u) * 1.25), Vector3(cos((u + v) * .5) * .35, .93, sin((u + v) * .5) * .35), k if a % 2 else cream); m.tri(Vector3(-.72, 2.70, 0), Vector3(-.72 + cos(u) * 1.25, 2.27, sin(u) * 1.25), Vector3(-.72 + cos(v) * 1.25, 2.27, sin(v) * 1.25), Vector3.DOWN, k if a % 2 else cream)
	var g := m.node(); g.visibility_range_end = 230.0; n.add_child(g)
	var l := Label3D.new(); l.text = c[1]; l.font = load("res://assets/fonts/bangers.woff2") if ResourceLoader.exists("res://assets/fonts/bangers.woff2") else load("res://assets/fonts/comic-neue-bold.woff2"); l.font_size = 64; l.outline_size = 0; l.pixel_size = .0040; l.modulate = Color("33293f"); l.position = Vector3(0, .79, .49); l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.shaded = false; l.visibility_range_end = 60.0; n.add_child(l)
	_carts.append([n, p, null, c[2], 300 + i])


func _open() -> bool: return Game.s.hour > 7.0 and Game.s.hour < 23.0


func _cart_step(h: Hero) -> void:
	for q: Array in _carts:
		var near: bool = _open() and (q[1] as Vector3).distance_to(h.global_position) < 95.0
		if near and q[2] == null:
			var w := Person.new(); add_child(w); var l := Person.random_look(q[4]); l.hair = "cap"; l.hatc = "f6e7c8"; w.dress(l); w.free = false; w.state = "stand"; var n: Node3D = q[0]; w.global_position = q[1] + n.global_basis.z * -.95; w.yaw = n.rotation.y + PI; w.rotation.y = w.yaw; w.reset_physics_interpolation(); q[2] = w
		elif not near and q[2] != null: q[2].queue_free(); q[2] = null


## What the use button does here.
func near(p: Vector3) -> Dictionary:
	for i in _carts.size():
		if _open() and (_carts[i][1] as Vector3).distance_to(p) < 2.9: return {"label": "Buy a %s, $4" % _carts[i][3], "id": "food:%d" % i}
	if kind == "fans" and Game.hero.suited:
		for i in fans.size(): if fans[i].global_position.distance_to(p) < 3.0 and not fans[i].has_meta("signed"): return {"label": "Sign an autograph", "id": "sign:%d" % i}
	return {}


func use(id: String, i: int) -> void:
	var h := Game.hero
	if id == "food":
		if Game.s.money < 4: Game.say("Four dollars. You do not have four dollars.", "bad"); return
		Game.pay(-4, (_carts[i][3] as String).capitalize()); h.hp = minf(h.hp + 45.0, h.max_hp()); h.charge = minf(h.charge + 15.0, 100.0); h.hp_changed.emit(); Game.bump("meals"); Sfx.play("grab"); Game.fx.glints(h.chest(), 6, .8, ["8fc06a", "fffaf0", "fffaf0"], .4); Game.say(YUM[randi() % YUM.size()], "good")
		if _carts[i][2]: _carts[i][2].say(["Come back hungry!", "For you, the big one.", "My kid has your poster!"][randi() % 3], 3.0)
	else:
		var f := fans[i]; f.set_meta("signed", true); f.state = "cheer"; f.t = 0.0; f.say(["I am never washing this!", "Can you make it out to Greg?", "You are taller on the news.", "My sister is going to SCREAM."][randi() % 4], 3.4); h.emote = "akimbo"; Sfx.play("text"); famous(60); Game.bump("autographs"); Game.fx.say_burst("+60 FANS", f.global_position + Vector3(0, 2.5, 0), .8)
		if fans.all(func(w: Person) -> bool: return w.has_meta("signed")): _done(0, "")


# ------------------------------------------------------------------ fame
## People who follow what you do. They buy shirts.
static func famous(n: int) -> void: Game.s.fans = maxi(int(Game.s.fans) + n, 0)
static func merch() -> int: return mini(int(Game.s.fans) / 40, 90)


# ------------------------------------------------------------------ somebody nearby needs a small thing
func _physics_process(dt: float) -> void:
	var h := Game.hero; if not Game.playing or h == null: return
	visible = not h.indoors; _slow -= dt
	for q: Array in _pages:
		if q[2] == null: continue
		q[2].rotation.y += dt * 1.6; q[2].position.y = q[1].y + sin(Time.get_ticks_msec() * .002 + q[0]) * .15
		if not h.indoors and h.mode != Hero.KO and h.chest().distance_to(q[2].global_position) < 2.8 + h.velocity.length() * dt: _pick_up(q); break
	if _slow < 0.0: _slow = .4; _page_step(h); _cart_step(h)
	for q: Array in _carts: if q[2]: q[2].animate(dt, .05)
	if kind == "":
		if Game.director.now or h.indoors or int(Game.s.tut) < 4 or not Plan.in_city(h.global_position): return
		next -= dt
		if next <= 0.0: _begin(["cat", "balloon", "fans"][randi() % 3] if h.suited else ["cat", "balloon"][randi() % 2])
		return
	age += dt
	for w: Person in fans + ([owner_] if owner_ else []): w.step(dt); w.animate(dt, 0.0)
	if h.indoors or (h.global_position.distance_to(pos) > 420.0 and not _had and h.carrying != cat) or age > 200.0: _clear(); return
	match kind:
		"cat": _cat(h)
		"balloon": _balloon(h, dt)
		"fans":
			for w in fans: if not w.has_meta("signed"): w.face(h.global_position, dt); if w.t > 4.0: w.state = "cheer"; w.t = 0.0
			if age > 80.0: _clear()


func _begin(k: String) -> void:
	next = randf_range(70.0, 130.0); age = 0.0; _had = false; var o := Game.hero.global_position; var ok := false
	for t in 24:
		var a := randf() * TAU; var p := Plan.sidewalk_near(o + Vector3(cos(a), 0, sin(a)) * randf_range(35.0, 130.0))
		if not Plan.in_city(p) or Plan.block_at(p).x == Plan.RIVER or p.distance_to(o) < 22.0: continue
		if k == "cat":
			var id := Game.world.scatter.near(p, 11.0, false); if id < 0: continue
			var it: Dictionary = Game.world.scatter.items[id]; if not (it.kind as String).begins_with("tree"): continue
			var top: float = Mesher.prop(it.kind).get_aabb().end.y * it.xf.basis.y.length(); var foot: Vector3 = it.xf.origin
			cat = Critter.new(); add_child(cat); cat.global_position = foot + Vector3(0, top - .22, 0); cat.rotation.y = randf() * TAU; pos = foot; p = foot + (p - foot).normalized() * 2.6 if p.distance_to(foot) > 1.0 else foot + Vector3(2.4, 0, 0)
		p.y = Plan.CURB; pos = p if k != "cat" else pos; ok = true
		if k == "fans":
			for i in 2 + randi() % 2: var w := _someone(p + Vector3(i * 1.1 - 1.0, 0, (i % 2) * .7), "cheer"); fans.append(w)
			fans[0].say("It's %s! Sign my cast! Sign my FACE!" % Game.s.hero_name, 6.0)
		else: owner_ = _someone(p, "point", .68 if k == "balloon" else 1.0); owner_.say("Mister Biscuits! Come down!" if k == "cat" else "MY BALLOON!", 7.0)
		break
	if not ok: next = 6.0; return
	kind = k
	if k == "balloon":
		balloon = Node3D.new(); balloon.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; add_child(balloon); balloon.global_position = pos + Vector3(.4, 3.0, 0); balloon.reset_physics_interpolation()
		var m := Mesher.new(); var c := Mesher.col(["e8453a", "ffd23f", "3a9ad9", "f27ab0"][randi() % 4]); m.lathe(Vector3(0, .2, 0), Mesher.ngon(12, .52), [[-.04, .10, 0.0], [.12, .40, 0.0], [.42, .92, 0.0], [.70, 1.0, 0.0], [.98, .82, 0.0], [1.14, .44, 0.0], [1.20, .06, 0.0]], c); m.beam(Vector3(0, .16, 0), Vector3(.05, -1.1, 0), .02, Mesher.col("fffaf0")); m.box(Vector3(-.24, .86, -.40), Vector3(.10, .22, .05), Mesher.col("fffaf0")); balloon.add_child(m.node())
	Game.say({"cat": "Someone's cat is up a tree nearby.", "balloon": "A kid just lost a balloon. Catch it before it is gone.", "fans": "Some fans have spotted you. They brought pens."}[k])


func _someone(p: Vector3, state: String, size := 1.0) -> Person:
	var w := Person.new(); add_child(w); w.dress(Person.random_look(randi() % 900)); w.free = false; w.state = state; p.y = Plan.ground(p.x, p.z); w.global_position = p; w.scale = Vector3.ONE * size; w.reset_physics_interpolation(); return w


func _cat(h: Hero) -> void:
	if h.carrying == cat and h.global_position.distance_to(owner_.global_position) < 3.4 and h.velocity.length() < 14.0:
		h.carrying = null; cat.reparent(owner_, false); cat.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.1), Vector3(0, 1.02, -.34)); cat.up = false; cat = null; Game.bump("cats"); owner_.say("You are a menace. Not you, you're wonderful.", 5.0); _done(KEEP.cat, "Cat rescue")


func _balloon(h: Hero, dt: float) -> void:
	if _had:
		balloon.global_position = h.global_position + Vector3(0, 2.4, 0) - h.velocity * .012
		if h.global_position.distance_to(owner_.global_position) < 4.0: balloon.reparent(owner_, true); balloon.position = Vector3(.35, 2.1, 0); balloon = null; Game.bump("balloons"); owner_.say("You FLEW! With MY balloon!", 5.0); _done(KEEP.balloon, "Balloon returned")
		return
	balloon.global_position += Vector3(sin(age * .5) * .7, 2.5, cos(age * .37) * .7) * dt
	if h.chest().distance_to(balloon.global_position + Vector3(0, .5, 0)) < 2.8 and h.mode != Hero.KO: _had = true; Sfx.play("grab"); Game.fx.say_burst("GOTCHA!", h.chest() + Vector3(0, 1.8, 0), 1.0); Game.say("Take it back to the kid.", "good")
	elif balloon.global_position.y > 260.0: Game.say("That balloon belongs to the sky now."); _clear()


func grab_point(p: Vector3) -> Dictionary:
	if kind == "cat" and is_instance_valid(cat) and Game.hero.carrying == null and p.distance_to(cat.global_position) < 3.6: return {"do": "favour", "label": "Pick up the cat"}
	return {}


func grabbed() -> void: Game.hero.carry(cat); Sfx.play("meow"); Game.say("Bring the cat down to its owner.", "good")


## Where to point the marker.
func mark() -> Variant:
	var h := Game.hero.global_position
	match kind:
		"cat": return owner_.global_position + Vector3(0, 2.6, 0) if Game.hero.carrying == cat else cat.global_position + Vector3(0, 1.2, 0) if h.distance_to(pos) < 200.0 else null
		"balloon": return owner_.global_position + Vector3(0, 2.4, 0) if _had else balloon.global_position + Vector3(0, 2.0, 0)
		"fans": return pos + Vector3(0, 2.8, 0) if h.distance_to(pos) < 150.0 else null
	return null


func _done(cash: int, why: String) -> void:
	if cash > 0: Game.pay(cash, why); famous(40); Game.s.rep += 2; Game.gain("hero", 20); Sfx.play("saved")
	if owner_: owner_.state = "cheer"; owner_.t = 0.0; Game.fx.say_burst("THANK YOU!", owner_.global_position + Vector3(0, 2.6, 0), .9)
	Game.bump("favours")
	for w: Person in fans + ([owner_] if owner_ else []): Game.expire(w, 9.0); _wave.append(w)
	fans.clear(); owner_ = null; kind = ""


var _wave: Array = []         # still waving goodbye
func _process(dt: float) -> void:
	for w: Variant in _wave: if is_instance_valid(w): w.step(dt); w.animate(dt, 0.0)
	_wave = _wave.filter(func(w: Variant) -> bool: return is_instance_valid(w))


func _clear() -> void:
	if is_instance_valid(cat): if Game.hero.carrying == cat: Game.hero.carrying = null
	for n: Variant in [cat, balloon, owner_] + fans: if is_instance_valid(n): n.queue_free()
	cat = null; balloon = null; owner_ = null; fans.clear(); kind = ""; _had = false
