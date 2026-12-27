class_name Blaze
extends Incident
## A burning building: people on the ledges, flames in the windows.

var w := {}
var fires: Array = []         # {node, hp, p}
var waiting: Array[Person] = []
var n := Vector3.BACK
var side := Vector3.RIGHT


func begin() -> void:
	note = "Fly people down. Smother flames with Shockfront or Cold Front"
	w = Incident.wall(15.0, 62.0)
	if w.is_empty(): time = 0.01; return
	n = w.n; side = n.cross(Vector3.UP); pos = w.p + Vector3(0, 13, 0); total = 3
	var m := Mesher.new(); var yaw := atan2(-n.x, -n.z)
	for i in 3:
		var p: Vector3 = w.p + side * (i - 1) * 6.0 + n * .8 + Vector3(0, [9.4, 13.0, 9.4][i], 0)
		m.box(p - Vector3(0, .35, 0), Vector3(3.0, .3, 1.7) if absf(n.z) > .5 else Vector3(1.7, .3, 3.0), Mesher.col("e9dcc0"), -1, 0, Color(0, 0, 0, 0), true)
		var q := person(p, "help", yaw); waiting.append(q)
	add_child(m.node()); add_child(m.body())
	for i in 5: _fire(w.p + side * ([-9.0, -3.2, 3.2, 8.6, 0.0][i]) + n * .3 + Vector3(0, [12.4, 9.2, 12.4, 9.2, 6.0][i], 0))
	Game.traffic.add_car("ambulance", Vector3(w.p.x, 0, w.p.z) + n * 9.6, yaw + PI * .5).set_meta("keep", true)
	var am: Car = Game.traffic.cars.back(); am.state = Car.STOPPED; am.wait = 9999.0; set_meta("am", am)


func _fire(p: Vector3) -> void:
	var f := Node3D.new(); add_child(f); f.global_position = p
	for i in 3:
		var m := Mesher.new(); m.prism(Vector3.ZERO, Mesher.ngon(5, 1.25 - i * .32, i), 3.4 - i * .8, Color(["e8502a", "ff9a2e", "ffe07a"][i], Mesher.GLOW), -1, 0, Color(0, 0, 0, 0), .06)
		var k := m.node(); k.position = n * (.25 * i); f.add_child(k)
	fires.append({"node": f, "hp": 1.0, "p": p})


func status() -> String:
	return "%d of %d safe, %d fires" % [saved, total, fires.size()]


func marks() -> Array:
	var a := []
	for q in waiting: a.append(q.global_position + Vector3(0, 2.4, 0))
	if a.is_empty(): for f: Dictionary in fires: a.append(f.p + Vector3(0, 2, 0))
	return a if arrived else [pos]


func step(dt: float) -> void:
	for f: Dictionary in fires.duplicate():
		var t: float = age * 9.0 + f.p.x * 2.0
		for i in 3: (f.node.get_child(i) as Node3D).scale = Vector3(1 + sin(t + i) * .15, .8 + absf(sin(t * .7 + i * 2)) * .5, 1 + cos(t + i) * .15) * maxf(f.hp, .15); (f.node.get_child(i) as Node3D).rotation.y = t * .3 * (1 if i % 2 else -1)
		if randf() < dt * 3.5 and hero().center_dist(f.p) < 160.0: Game.fx.puff(f.p + Vector3(0, 2.6, 0), 1, Color("5a5468"), 1.3, 1.5, 6.0)
		if hero().center_dist(f.p + Vector3(0, 1, 0)) < 1.7 and hero()._since_hit > .7: hero().hurt(6.0, f.p, 6.0)
		if f.hp <= 0.0: Game.fx.puff(f.p + Vector3(0, 1, 0), 10, Color("e6fbf6"), 1.0, 4.0); f.node.queue_free(); fires.erase(f); Sfx.at("hiss", f.p)
	if saved == total and fires.is_empty(): close(true)
	if waiting.is_empty() and saved == total: note = "Put out the last flames"


func late() -> void:
	for q in waiting: q.state = "goto"; q.goal = q.global_position
	Game.say("The ladder trucks got the rest of them out.", "note"); close(saved >= 2)


func grab_point(p: Vector3) -> Dictionary:
	for q in waiting:
		if q.global_position.distance_to(p) < 3.4: return {"do": "person", "node": q, "label": "Carry them down"}
	return {}


func grabbed(t: Dictionary) -> void:
	var q: Person = t.node; waiting.erase(q); q.state = "carried"; hero().carry(q); q.say(["Don't look down don't look down", "I left my slippers!", "This beats the elevator!"][randi() % 3], 4.0)


func delivered(q: Node3D, p: Vector3) -> void:
	if not q in cast: return
	if p.y > Plan.ground(p.x, p.z) + 2.0: waiting.append(q); return
	saved += 1; (q as Person).state = "cheer"; (q as Person).say("Thank you!", 3.0); Game.fx.say_burst("SAFE!", p + Vector3(0, 2.4, 0), 1.0); Sfx.play("saved")


func gust(o: Vector3, f: Vector3, r: float) -> void:
	for q: Dictionary in fires:
		var to: Vector3 = q.p + Vector3(0, 1.2, 0) - o
		if to.length() < r and to.normalized().dot(f) > .62: q.hp -= .75


func chill(o: Vector3, f: Vector3, r: float, k: float) -> void:
	for q: Dictionary in fires:
		var to: Vector3 = q.p + Vector3(0, 1.2, 0) - o
		if to.length() < r + 3.0 and to.normalized().dot(f) > .84: q.hp -= k * .9


func wrap() -> void:
	super()
	for q: Dictionary in fires: q.node.queue_free()
	var am: Variant = get_meta("am") if has_meta("am") else null
	if is_instance_valid(am): am.wait = 6.0; am.remove_meta("keep"); am.set_meta("node", Vector2i.ZERO); am.set_meta("dir", Vector2i(1, 0)); am.state = Car.STOPPED; get_tree().create_timer(16.0).timeout.connect(func() -> void: if is_instance_valid(am): am.queue_free())
