class_name Crowd
extends Node3D
## Keeps the pavements around the player populated, and answers the one question that matters:
## did anybody see that?

const MAX := 26
var people: Array[Person] = []
var _t := 0.0
var _cur := 0


func _ready() -> void:
	for i in MAX:
		var p := Person.new(); add_child(p); p.dress(Person.random_look(i)); p.visible = false; people.append(p)


func _physics_process(dt: float) -> void:
	var h := Game.hero
	if h == null: return
	var f := h.global_position
	visible = not h.indoors
	if h.indoors: return
	var city := Plan.in_city(f); var town := Plan.in_town(f)
	var want := int(MAX * Rules.crowd(Game.s.hour) * (1.0 - .5 * Game.world.air.rain)) if (city or town) and f.y < 130.0 else 0
	if Game.opts.quality == 0: want /= 2
	_t -= dt
	if _t < 0.0:
		_t = .12; _cur = (_cur + 1) % MAX; var p := people[_cur]
		if p.free:
			var far := p.global_position.distance_to(Vector3(f.x, 0, f.z)) > 95.0
			if _cur >= want and (far or not p.visible): p.visible = false
			elif _cur < want and (far or not p.visible): _place(p, f, town)
	var cam := get_viewport().get_camera_3d()
	for p in people:
		if not p.visible: continue
		p.step(dt)
		var d := cam.global_position.distance_to(p.global_position) if cam else 0.0
		p.animate(dt, 0.0 if d < 28.0 else .066 if d < 55.0 else .2)
		# bystanders react to a hero passing close by
		if p.state == "walk" and h.suited and d < 36.0 and randf() < dt * .22 and p.global_position.distance_to(f) < 26.0:
			p.state = "film" if randf() < .6 else "cheer" if randf() < .6 else "point"; p.t = 0.0
			if randf() < .4: p.say(Person.LOOKS[randi() % Person.LOOKS.size()])


func _place(p: Person, f: Vector3, town: bool) -> void:
	if town:
		var a := Vector3(Plan.TOWN.x + randf_range(-120, 120), 0, Plan.TOWN.z + (9.5 if randf() < .5 else -9.5))
		if a.distance_to(f) < 22.0: return
		p.global_position = a; p.goal = Vector3(Plan.TOWN.x + (130.0 if randf() < .5 else -130.0), 0, a.z); p.state = "walk"; p.visible = true; p.block = Vector2i(-64, 0)
		p.global_position.y = Plan.ground(a.x, a.z); p.goal.y = p.global_position.y; p.reset_physics_interpolation()
		return
	for tries in 6:
		var b := Plan.block_at(f) + Vector2i(randi_range(-1, 1), randi_range(-1, 1))
		if absi(b.x) > Plan.NX or absi(b.y) > Plan.NZ or b.x == Plan.RIVER: continue
		p.place_on(b, randi() % 1000)
		var d := p.global_position.distance_to(Vector3(f.x, 0, f.z))
		if d > 24.0 and d < 90.0: p.visible = true; return


# ------------------------------------------------------------------ the mask rule
## A pedestrian who can really see point p, or null.
func witness(p: Vector3) -> Person:
	var sp := get_world_3d().direct_space_state
	for w in people:
		if not w.visible or w.state in ["cower", "carried", "falling"]: continue
		var eye := w.global_position + Vector3(0, 1.6, 0)
		if not Rules.in_view(eye, w.fwd(), p): continue
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p, 1)).is_empty(): return w
	return null


func gasp(w: Person) -> void:
	if w == null: return
	w.state = "film"; w.t = 0.0; w.say(Person.GASP[randi() % Person.GASP.size()], 3.4)


func scare(p: Vector3, r: float) -> void:
	for w in people:
		if w.visible and w.free and w.global_position.distance_to(p) < r:
			w.state = "flee"; w.from = p; w.t = randf(); if randf() < .3: w.say(Person.FEAR[randi() % Person.FEAR.size()])


func wow(p: Vector3, r: float) -> void:
	for w in people:
		if w.visible and w.free and w.state in ["walk", "stand"] and w.global_position.distance_to(p) < r: w.state = "film" if randf() < .6 else "cheer"; w.t = randf()


## The driver of a car you just picked up.
func bail_out(p: Vector3) -> void:
	for w in people:
		if w.free and (not w.visible or w.global_position.distance_to(p) > 60.0):
			w.visible = true; w.global_position = Vector3(p.x, Plan.ground(p.x, p.z), p.z); w.reset_physics_interpolation(); w.state = "flee"; w.from = Game.hero.global_position; w.t = 0; w.say("My car! That's my car!", 3.5); return


func in_road(n: Vector3, f: Vector3, l: float) -> bool:
	for w in people:
		if w.visible and w.state in ["flee", "goto", "cower"] and Traffic._ahead(n, f, w.global_position, l, 1.5): return true
	return false


## Borrows someone for an incident. They are given back with free = true.
func cast(p: Vector3, state: String, yaw := 0.0) -> Person:
	for w in people:
		if w.free and (not w.visible or w.global_position.distance_to(Game.hero.global_position) > 50.0):
			w.free = false; w.visible = true; w.global_position = p; w.yaw = yaw; w.rotation = Vector3(0, yaw, 0); w.reset_physics_interpolation(); w.state = state; w.t = 0.0; return w
	var w := Person.new(); add_child(w); w.dress(Person.random_look(randi() % 40)); people.append(w); w.free = false; w.global_position = p; w.yaw = yaw; w.rotation.y = yaw; w.reset_physics_interpolation(); w.state = state
	return w
