class_name Meteor
extends Incident
## A rock the size of a bus is coming down on a full street. Break it to bits, or get under it and walk it out to the water.

const TOP := 760.0
var rock: Foe
var at := Vector3.ZERO        # where it will land if nobody does anything
var from := Vector3.ZERO
var held := false
var _pace := 0.0              # a dropped rock comes down faster every second
var _spin := 0.0
var _tail: Fx.Trail
var _roar := 0.0
var _fire: Array[MeshInstance3D] = []


func begin() -> void:
	total = 40; at = Director.street(pos); at.y = Plan.ground(at.x, at.z); note = "Meet it in the air. Hit it until it breaks, or press %s to take the weight" % Game.key("grab")
	var a := randf() * TAU; from = at + Vector3(cos(a) * 420.0, TOP, sin(a) * 420.0); rock = foe("meteor", from); rock.global_position = from; rock.reset_physics_interpolation(); pos = from
	_tail = Fx.Trail.new(); rock.add_child(_tail); _tail.on = true; _tail.life = 1.1; _tail.wide = 5.5; _tail.ink = Color("ff8a2a")
	for i in 3: var c := MeshInstance3D.new(); c.mesh = Fx.cone(.04); c.material_override = Fx.paint(Color(["ff5a2a", "ff9a3a", "ffe08a"][i])); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rock.add_child(c); _fire.append(c)
	for i in 5: person(Plan.sidewalk_near(at + Vector3((i - 2) * 7.0, 0, 6)), "point" if i % 2 else "cower")


func marks() -> Array: return [rock.center()] if is_instance_valid(rock) else [at]
func view() -> float: return 14.0
func holding() -> bool: return held and not over
func status() -> String: return "" if rock == null else "%d%% left of it" % int(rock.hp / rock.full * 100.0) if not held else "Load %d%%" % int(hero().charge)


func step(dt: float) -> void:
	var h := hero(); var k := clampf(time / limit, 0.0, 1.0); _spin += dt * (.2 if held else .9); rock.body.rotation = Vector3(_spin, _spin * .6, 0); var p := rock.global_position
	if rock.down: _broken(); return
	_roar -= dt; var back := (from - at).normalized()
	for i in 3: _fire[i].visible = not held; var l: float = [30.0, 21.0, 13.0][i] * (1.0 + sin(age * (23.0 + i * 7.0)) * .09); Fx.cone_to(_fire[i], p + back * l, -back, l, [5.7, 5.0, 4.6][i])
	if _roar < 0.0: _roar = .55; Sfx.at("dive", p, .8)
	if held:
		time += dt; h.bracing = 2.0; h.held = null; h.charge -= 5.5 * dt
		var mv := Input.get_vector("left", "right", "fwd", "back") if h.local and not h.busy() else Vector2.ZERO
		var go := (h.eye.flat() * Vector3(mv.x, 0, mv.y)) * 27.0; go.y = -2.2 + 9.0 * Input.get_action_strength("jump") - 6.0 * Input.get_action_strength("sink")
		var under := Plan.ground(p.x, p.z) + 11.0; if p.y < under and go.y < 0.0: go.y = (under - p.y) * 2.0
		rock.vel = rock.vel.lerp(go, 1.0 - exp(-1.8 * dt)); p += rock.vel * dt; rock.global_position = p
		h.mode = Hero.FLY; h.velocity = Vector3.ZERO; h.global_position = p - Vector3(0, 5.9, 0)
		if randf() < dt * 14.0: h.shake(.14); Game.fx.chunks(p - Vector3(0, 3.5, 0), 1, Color("6a5a5e"), .2, 2.0)
		note = "Drop it: press %s" % Game.key("grab") if Plan.is_water(p.x, p.z) else "Not on the bridge! A little further along" if Plan.block_at(p).x == Plan.RIVER and Plan.in_city(p) else "Carry it out over the water. %s climbs" % Game.key("jump")
		if h.charge <= 0.0 or h.mode == Hero.KO: h.charge = 0.0; _let_go()
	else:
		time += dt * minf(rock.ice * 1.6, .7)            # frost slows it
		if _pace > 0.0: _pace += dt * 2.6; time = maxf(time - _pace * dt, .02)
		var want := at + (from - at) * k; var kick := rock.vel; rock.vel = rock.vel.move_toward(Vector3.ZERO, 60.0 * dt)
		if kick.length() > 6.0: time = minf(time + kick.length() * .02 * dt * 8.0, limit); at += Vector3(kick.x, 0, kick.z) * dt * .5
		p = p.lerp(want, 1.0 - exp(-5.0 * dt)); rock.global_position = p
		_tail.feed(p + (from - at).normalized() * 3.0, dt)
		if randf() < dt * 20.0: Game.fx.puff(p + (from - at).normalized() * 4.0, 1, Color("ff9a3a") if randf() < .5 else Color("4a4458"), 2.4, 3.0, 2.0)
		if Plan.is_water(p.x, p.z) and p.y < Plan.SEA + 4.0: _splash(); return
	pos = p


func grab_point(p: Vector3) -> Dictionary:
	if held: return {"do": "brace", "label": "Drop it"}
	return {"do": "brace", "label": "Take the weight"} if hero().mode == Hero.FLY and is_instance_valid(rock) and p.distance_to(rock.global_position) < 11.0 else {}


func grabbed(_t: Dictionary) -> void:
	if held: _let_go(); return
	held = true; _pace = 0.0; time = maxf(time, 20.0); rock.vel = Vector3.ZERO; hero().power("strength"); hero().charge = maxf(hero().charge, 45.0); Game.fx.word("grab", hero().chest(), 2.0); Sfx.play("lift"); hero().shake(.9); hero().eye.impact(); _tail.on = false


func _let_go() -> void:
	held = false; _pace = 1.0; hero().bracing = 0.0; var p := rock.global_position; at = Vector3(p.x, Plan.ground(p.x, p.z), p.z)
	if Plan.is_water(p.x, p.z): time = maxf(minf(time, limit * p.y / TOP), .6); at.y = Plan.SEA
	from = at + Vector3(0, TOP, 0); time = clampf((p.y - at.y) / TOP * limit, .4, limit); _tail.on = true


func _broken() -> void:
	held = false; hero().bracing = 0.0; saved = total; var p := rock.global_position; rock.visible = false
	Game.fx.blast(p, 9.0); Game.fx.chunks(p, 40, Color("6a5a5e"), .8, 24.0); Game.fx.word("KRAKOOM!", p + Vector3(0, 6, 0), 3.0); Sfx.play("boom"); hero().shake(1.0); Game.hitstop(.09); Game.bump("meteors")
	for q in cast: q.say(["It is raining gravel!", "My hat has a hole in it. I love it!", "Again! Do it again!"][randi() % 3], 4.0)
	close(true)


func _splash() -> void:
	saved = total; var p := Vector3(rock.global_position.x, Plan.SEA, rock.global_position.z)
	for i in 12: Game.fx.spray(p + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)), 3.6)
	Game.fx.word("SPLOOSH!", p + Vector3(0, 9, 0), 3.0); Sfx.play("splash"); Sfx.at("boom", p, .6); hero().bracing = 0.0; rock.queue_free(); Game.bump("meteors"); close(true)


func late() -> void:
	if held: time = 1.0; return
	Game.fx.blast(at + Vector3(0, 1, 0), 12.0); Game.fx.quake(at, 14.0, Fx.HOT); Game.fx.crack(at, 9.0); Sfx.play("boom"); hero().shake(1.0); rock.visible = false
	if hero().center_dist(at) < 14.0: hero().hurt(40.0, at, 20.0)
	Game.say("The street was cleared in time. There is a crater where the crosswalk was.", "bad"); close(false)


func wrap() -> void:
	held = false; hero().bracing = 0.0
	if is_instance_valid(rock): rock.down = true; rock.visible = false; rock.queue_free(); foes.clear()
	super()
