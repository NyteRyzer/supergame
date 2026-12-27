class_name Chase
extends Incident
## A getaway car or a bus with no brakes.

var car: Car
var out := false              # the crew has jumped out
var held: Heavy
var _shot := 0.0


func begin() -> void:
	var r: Array = Plan.road_near(pos); var line: Vector3 = r[0]; var i := floori(line.x / Plan.PITCH); var j := floori(line.z / Plan.PITCH)
	if kind == "bus":
		total = 12; note = "Get in front and hold %s to stop it with your hands" % Game.key("block")
		# a long straight run along a street, from one side of town toward the other
		var a := Vector2i(clampi(i, -Plan.NX, Plan.RIVER - 2), clampi(j, -Plan.NZ, Plan.NZ - 1)); var d := Vector2i(1, 0) if a.x < -2 else Vector2i(-1, 0)
		var nd := Vector3(d.x, 0, 0); var side := Vector3(0, 0, d.x) * Traffic.LANE; var p := Vector3(Traffic._line(a.x), 0, Traffic._line(a.y)) + side
		car = Game.traffic.add_car("bus", p, atan2(-nd.x, 0), Color.WHITE); car.set_meta("straight", true); car.top = 15.0
		car.way = [p + nd * 1200.0]
	else:
		note = "Stop the car any way you like"
		var a := Vector2i(clampi(i, -Plan.NX, Plan.RIVER - 2), clampi(j, -Plan.NZ + 1, Plan.NZ - 1)); var d := Vector2i(0, 1) if a.y < 0 else Vector2i(0, -1)
		var nd := Vector3(0, 0, d.y); var p := Vector3(Traffic._line(a.x), 0, Traffic._line(a.y)) + Vector3(-d.y, 0, 0) * Traffic.LANE
		car = Game.traffic.add_car("coupe", p, atan2(0, -nd.z), Color("2b2737")); car.top = 21.0 + Game.level() * .3
		car.set_meta("node", a + d); car.set_meta("dir", d); car.way = [p + nd * 70.0]
	car.set_meta("incident", true); car.state = Car.RUNAWAY; car.speed = car.top * .6; car.smash_on = kind != "bus"; pos = car.global_position


func status() -> String:
	if out: return "%d left" % foes_left()
	return "%d aboard" % total if kind == "bus" else "Armed and driving badly"


func marks() -> Array:
	if out:
		var a := []
		for f: Variant in foes:
			if is_instance_valid(f) and not f.down: a.append(f.center() + Vector3(0, 1.4, 0))
		return a
	return [pos + Vector3(0, 3, 0)]


func holds_clock() -> bool: return out


func step(dt: float) -> void:
	if is_instance_valid(car) and not car.dead: pos = car.global_position
	elif is_instance_valid(held): pos = held.global_position
	if held and is_instance_valid(held) and not out:
		if kind == "bus":
			if held.state == Heavy.REST and held._bounces == 0: saved = total; close(true)
			elif held.state == Heavy.FLY: note = "There are people in there!"; saved = 0; close(false)
		elif held.state == Heavy.REST or (held.state == Heavy.FLY and held._bounces > 0): _crew(held.global_position)
	if kind == "bus" and is_instance_valid(car) and not car.dead:
		if absf(pos.x) > 905.0 or (pos.x > 398.0 and pos.x < 482.0 and not _on_bridge(pos)): _wreck()
		if randf() < dt * 6: Game.fx.puff(pos + Vector3(0, .4, 0) - car.fwd() * 5.0, 1, Color("5a5468"), .5, 1.0, 2.0)
		if randf() < dt * .7: Sfx.at("horn", pos)
	if kind == "getaway" and not out and is_instance_valid(car) and not car.dead:
		_shot -= dt
		if _shot < 0.0 and hero().suited and hero().center_dist(pos) < 45.0:
			_shot = randf_range(.8, 1.6); var from := pos + Vector3(0, 1.3, 0); Shot.fire(from, (hero().chest() + hero().velocity * .1 - from).normalized() * 60.0, 5.0); Sfx.at("shot", from)
	if out and foes_left() == 0: saved = total; close(true)


func _on_bridge(p: Vector3) -> bool:
	for b: float in Plan.BRIDGES:
		if absf(p.z - b) < 8.0: return true
	return false


func _wreck() -> void:
	Game.fx.blast(pos + Vector3(0, 1.5, 0), 4.0); Sfx.at("boom", pos); car.state = Car.STOPPED; car.wait = 9999; close(false)


func late() -> void:
	if kind == "bus" and is_instance_valid(car): _wreck()
	else: close(false)


func vehicle_stopped(c: Car) -> void:
	if c != car: return
	if kind == "bus":
		saved = total; close(true)
		for i in 4: var w := person(c.global_position + c.fwd().cross(Vector3.UP) * (2.2 + i * .3) + c.fwd() * (3.0 - i * 1.5), "cheer"); if i == 0: w.say("They stopped a BUS!", 4.0)
	else: _crew(c.global_position)


func vehicle_gone(c: Car) -> void:
	if c == car: held = Heavy.all.back(); car = null


func _crew(p: Vector3) -> void:
	if out: return
	out = true; note = "Round up the crew"
	for i in 3: var a := i * TAU / 3 + .4; foe(["thug", "gun", "thug"][i], p + Vector3(cos(a), 0, sin(a)) * 3.2); foes[i]._go(Foe.STUN)


func wrap() -> void:
	super()
	if is_instance_valid(car): var c := car; c.set_meta("nolift", kind == "bus"); get_tree().create_timer(25.0).timeout.connect(func() -> void: if is_instance_valid(c): c.queue_free())
