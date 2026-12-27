class_name ScaffoldFall
extends Incident
## A window-washing platform lets go. Catch whoever falls, then hold the thing up while the rest climb in.

var w := {}
var n := Vector3.BACK
var side := Vector3.RIGHT
var deck: Node3D
var y := 24.0
var vy := 0.0
var crew: Array[Person] = []
var dangler: Person
var stage := 0                # 0 swinging, 1 someone is falling, 2 needs holding, 3 held, 4 done
var t := 0.0
var _hold := 0.0


func begin() -> void:
	w = Incident.wall(26.0, 200.0)
	if w.is_empty(): w = Incident.wall(20.0, 200.0)
	if w.is_empty(): time = .01; return
	n = w.n; side = n.cross(Vector3.UP); y = 21.0; total = 3; note = "A platform is about to drop. Get up there"
	deck = Node3D.new(); deck.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; add_child(deck); deck.global_position = w.p + n * 1.7 + Vector3(0, y, 0); deck.rotation.y = atan2(n.x, n.z); deck.reset_physics_interpolation()
	var m := Mesher.new()
	m.box(Vector3(0, -.2, 0), Vector3(9.0, .3, 1.8), Mesher.col("e0a03a"))
	for s: float in [-4.3, 0.0, 4.3]: m.box(Vector3(s, .1, .8), Vector3(.1, 1.1, .1), Mesher.col("d9483b"))
	m.box(Vector3(0, 1.1, .8), Vector3(9.0, .1, .1), Mesher.col("d9483b")); m.box(Vector3(-3, .1, .2), Vector3(.5, .6, .5), Mesher.col("3a7ca5"))
	for s: float in [-4.2, 4.2]: m.beam(Vector3(s, .1, 0), Vector3(s, 26, -.8), .07, Mesher.col("3b3550"))
	deck.add_child(m.node())
	for i in 2: var q := person(deck.global_position + side * (i * 3.0 - 1.0) + Vector3(0, .1, 0), "help", atan2(-n.x, -n.z)); crew.append(q)
	dangler = person(deck.global_position + side * 4.0 - Vector3(0, 2.0, 0) + n * .5, "help", atan2(-n.x, -n.z)); dangler.say("I DO NOT WORK HERE!", 6.0)
	pos = deck.global_position
	for i in 3: person(w.p + n * (3.0 + i) + side * (i * 2.0 - 2.0), "point")


func status() -> String:
	return ["Three up there", "Catch them!", "Hold it up!", "Hold on... %d" % ceili(4.5 - _hold), ""][stage]


func marks() -> Array:
	if stage == 1: return [dangler.global_position + Vector3(0, 2, 0)]
	return [deck.global_position + Vector3(0, -1.5, 0)] if deck else [pos]


func step(dt: float) -> void:
	t += dt; var h := hero()
	if stage < 3: deck.rotation.z = sin(age * 1.7) * .05 + (.12 if stage > 0 else .03)
	match stage:
		0:
			if (arrived and h.center_dist(pos) < 30.0 and h.mode == Hero.FLY) or time < limit * .45: stage = 1; t = 0.0; dangler.state = "falling"; vy = 0; Sfx.at("snap", pos); note = "Someone is falling! Fly into them to catch them"
		1:
			if dangler.state == "falling":
				vy = minf(vy + 7.0 * dt, 9.0); dangler.global_position.y -= vy * dt
				if h.chest().distance_to(dangler.global_position + Vector3(0, .8, 0)) < 3.2 and h.carrying == null and h.held == null and h.mode != Hero.KO:
					dangler.state = "carried"; h.carry(dangler); h.velocity *= .3; Game.fx.say_burst("GOTCHA!", h.chest() + Vector3(0, 1.6, 0), 1.3); Sfx.play("saved"); h.shake(.3); note = "Set them down somewhere safe"
				elif dangler.global_position.y < Plan.CURB + .3:
					dangler.global_position.y = Plan.CURB; dangler.state = "cower"; Game.fx.puff(dangler.global_position, 10); Game.say("The awning broke their fall. Barely.", "bad"); stage = 2; t = 0.0; note = "Get under the platform and press %s to hold it up" % Game.key("grab")
		2:
			if t > 16.0 or time < 12.0:       # it goes
				vy = minf(vy + 3.0 * dt, 5.0); y -= vy * dt; _place()
				if y < 1.5: Game.fx.blast(deck.global_position, 3.0); Sfx.at("crash", pos); _fell()
		3:
			_hold += dt; h.bracing = 2.0; h.velocity = Vector3.ZERO; h.mode = Hero.FLY if h.global_position.y > 3.0 else h.mode
			h.global_position = deck.global_position - Vector3(0, 2.25, 0); h.yaw = deck.rotation.y; h.rotation.y = h.yaw; deck.rotation.z = lerpf(deck.rotation.z, sin(age * 30) * .004, .1)
			if randf() < dt * 10: Game.fx.chunks(deck.global_position + side * randf_range(-4, 4), 1, Color("b9ad9c"), .12, 1.0)
			for i in crew.size(): crew[i].global_position = crew[i].global_position.move_toward(deck.global_position - n * 1.9 + side * (i - .5), 1.1 * dt); crew[i].state = "walk" if false else "help"
			if _hold > 4.5:
				saved += crew.size(); stage = 4; h.bracing = 0.0; note = ""
				for q in crew: q.visible = false; q.state = "stand"; q.free = true
				crew.clear(); Game.fx.say_burst("ALL IN!", h.chest() + Vector3(0, 2.6, 0), 1.2); _check()
		4:
			y = maxf(y - 5.0 * dt, .3); _place(); _check()
	if stage == 2 and h.carrying: note = "Set them down somewhere safe, then hold the platform up"


func _fell() -> void:
	for q in crew: q.state = "cower"
	close(false)


func _place() -> void:
	deck.global_position.y = y; pos = deck.global_position
	for q in crew: q.global_position.y = y + .1


func grab_point(p: Vector3) -> Dictionary:
	if stage in [1, 2] and hero().carrying == null and (stage == 2 or dangler.state != "falling") and p.distance_to(deck.global_position - Vector3(0, 1.5, 0)) < 6.5: return {"do": "brace", "label": "Hold it up"}
	return {}


func grabbed(_t: Dictionary) -> void:
	stage = 3; _hold = 0.0; vy = 0.0; hero().power("strength"); Game.fx.word("grab", hero().chest() + Vector3(0, 2, 0), 1.2); hero().shake(.6); Sfx.play("lift"); note = "Hold steady while they climb inside"


func delivered(q: Node3D, p: Vector3) -> void:
	if q != dangler: return
	if p.y > Plan.ground(p.x, p.z) + 2.0 and stage < 2: pass
	saved += 1; dangler.state = "cheer"; Game.fx.say_burst("SAFE!", p + Vector3(0, 2.4, 0), 1.0); Sfx.play("saved"); dangler.say("I'm calling in sick. Forever.", 4.0)
	if stage < 2: stage = 2; t = 0.0; note = "Get under the platform and press %s to hold it up" % Game.key("grab")
	_check()


func _check() -> void:
	if stage == 4 and hero().carrying != dangler and y <= .5: close(saved >= 2)


func view() -> float: return 3.5
func holding() -> bool: return stage == 3 and not over
