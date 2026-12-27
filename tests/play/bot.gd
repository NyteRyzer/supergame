class_name Bot
extends Node
## Plays the game through the same input actions a person uses. Used by the playthrough tests.

var h: Hero
var log: Array = []
var stuck := 0.0
var _down := {}
var _tap := {}
var _t := 0.0
var _last := Vector3.ZERO
var _lift := 0.0


func _init() -> void: process_physics_priority = -100


func hold(a: String, on := true) -> void:
	if on and not _down.get(a, false): Input.action_press(a); _down[a] = true
	elif not on and _down.get(a, false): Input.action_release(a); _down[a] = false


## One press, at most every gap seconds.
func tap(a: String, gap := .3) -> void:
	if _t < _tap.get(a, 0.0): return
	_tap[a] = _t + gap; Input.action_press(a)
	get_tree().create_timer(.07).timeout.connect(func() -> void: Input.action_release(a))


func free_all() -> void:
	for a: String in _down.keys(): hold(a, false)


func look_at_point(p: Vector3) -> void:
	var o := h.eye.global_position if h.eye.global_position.distance_to(h.chest()) < 12.0 else h.chest()
	var d := (p - o).normalized(); h.eye.yaw = atan2(-d.x, -d.z); h.eye.pitch = clampf(asin(clampf(d.y, -1, 1)), -1.3, 1.3)


func steer(p: Vector3) -> void:
	var d := (p - h.global_position).normalized(); h.eye.yaw = atan2(-d.x, -d.z); h.eye.pitch = clampf(asin(clampf(d.y, -1, 1)), -1.3, 1.3)


func stop() -> void: hold("fwd", false); hold("dodge", false); hold("fast", false); hold("jump", false); hold("sink", false)


## Flies toward a point, over the rooftops when it is far. True once close.
func go(p: Vector3, near := 3.0, dt := .033) -> bool:
	var me := h.global_position; var flat := Vector2(p.x - me.x, p.z - me.z).length(); var d := me.distance_to(p)
	if d < near: stop(); return true
	if h.mode != Hero.FLY and h.mode != Hero.KO: tap("fly", .6); return false
	var goal := p
	if flat > 60.0:
		goal.y = maxf(p.y + 20.0, 175.0 if me.distance_to(_last) < 0.0 else 150.0)
		if me.y < 90.0 and flat > 90.0: goal = me + Vector3(0, 60, 0)
	if h.velocity.length() < 2.0: stuck += dt
	else: stuck = maxf(stuck - dt, 0.0)
	if stuck > .8: _lift = 1.2; stuck = 0.0
	if _lift > 0.0: _lift -= dt; goal = me + Vector3(0, 30, 0) + (me - p).normalized() * 8.0
	steer(goal); hold("fwd"); hold("fast", d > 45.0); hold("dodge", flat > 380.0 and h.charge > 25.0 and _lift <= 0.0 and me.y > 120.0)
	if d < 14.0: h.velocity = h.velocity.limit_length(maxf(d * 3.0, 5.0))      # a person lets go of the stick here
	return false


func fight(dt: float) -> void:
	var f := Foe.nearest(h.global_position, 260.0)
	if f == null: stop(); return
	var d := f.center().distance_to(h.chest())
	if d > 9.0: go(f.center() - Vector3(0, .8, 0), 6.0, dt); return
	stop(); look_at_point(f.center()); 
	if h.mode != Hero.FLY and f.center().y - h.global_position.y > 4.0: tap("fly", .8)
	if h.held or h.gripped: tap("heavy", .5)
	elif h.charge > 60.0 and randf() < dt * .8: tap("wave", 2.0)
	elif f.state == Foe.WIND and randf() < dt * 6.0: tap("dodge", .7)
	else: tap("heavy" if randf() < .3 else "light", .22)


# ------------------------------------------------------------------ whole emergencies
func play(dt: float) -> void:
	_t += dt; h = Game.hero
	if Game.hud: Game.hud.cool = 0.0
	if Game.hud and Game.hud.modal:
		stop()
		if _t > _tap.get("page", 0.0):
			_tap["page"] = _t + .4; var e := InputEventAction.new(); e.action = "jump"; e.pressed = true; Input.parse_input_event(e); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
		return
	var i := Game.director.now
	if i == null: stop(); return
	if h.mode == Hero.KO: stop(); return
	if h.indoors:
		stop()
		for q: Dictionary in Game.places.room.spots:
			if q.id == "exit": h.global_position = Room.BASE + q.p
		tap("use", 1.5); return
	if not h.suited and h.mode == Hero.WALK: tap("suit", 2.5); return
	if i is Raid or i is Crooks: _crooks(i, dt)
	elif i is Chase: _chase(i, dt)
	elif i is Blaze: _blaze(i, dt)
	elif i is ScaffoldFall: _scaffold(i, dt)
	elif i is Airliner: _airliner(i, dt)
	elif i is Meteor: _meteor(i, dt)
	elif i is RunawayTrain: _train(i, dt)
	elif i is Bomb: _bomb(i, dt)


## Breaks it one time, carries it the next.
func _meteor(i: Meteor, dt: float) -> void:
	var p := i.rock.global_position; var carry_ := int(Game.s.saves) % 2 == 1
	if i.held:
		stop(); var to := Vector3(Plan.block_center(Vector2i(Plan.RIVER, 0)).x, 0, i.from.z + 44.0); look_at_point(Vector3(to.x, h.chest().y, to.z)); hold("jump", p.y < 70.0); hold("fwd", Vector2(to.x - p.x, to.z - p.z).length() > 6.0)
		if Plan.is_water(p.x, p.z): tap("grab", .8)
		return
	if go(p - Vector3(0, 5.0, 0), 7.0, dt): look_at_point(p); tap("grab" if carry_ else "heavy" if randf() < .5 else "light", .25)


func _train(i: RunawayTrain, dt: float) -> void:
	if i.grip: stop(); hold("fwd"); return
	var ahead := i.front() + Vector3(i.dir * (4.0 + i.v * clampf(h.center_dist(i.front()) / 80.0, 0, 3.0)), 1.0, 0)
	if go(ahead, 4.0, dt) or h.global_position.distance_to(i.front()) < 9.0: tap("grab", .2)


func _bomb(i: Bomb, dt: float) -> void:
	if not is_instance_valid(i.it): stop(); return
	if h.held == i.it:
		if i.up() < 64.0: stop(); hold("jump"); if h.mode != Hero.FLY: tap("fly", .6)
		else: stop(); h.eye.pitch = 1.0; tap("light", .5)
		return
	if go(i.it.global_position + Vector3(0, 1.0, 0), 2.4, dt): tap("grab", .4)


func _crooks(i: Incident, dt: float) -> void:
	if i.arrived and i.foes_left() > 0: fight(dt)
	else: go(i.pos + Vector3(0, 2, 0), 5.0, dt)


func _chase(i: Chase, dt: float) -> void:
	if i.out: fight(dt); return
	if not is_instance_valid(i.car): return
	var c := i.car; var ahead := c.global_position + c.fwd() * (11.0 + c.speed * .35)
	if i.kind == "bus":
		if _bus(i, c): return
	var d := h.global_position.distance_to(c.global_position)
	if d > 9.0: go(c.global_position + c.fwd() * c.speed * clampf(d / 60.0, 0, 2.0) + Vector3(0, 2.0, 0), 3.0, dt)
	else: stop(); look_at_point(c.global_position); hold("fwd"); hold("fast"); tap("heavy", .5)


func _bus(i: Chase, c: Car) -> bool:
	var me := h.global_position; var rel := me - c.global_position; var f := c.fwd(); var along := rel.dot(f); var off := absf(rel.dot(f.cross(Vector3.UP)))
	if along > 4.0 and along < 60.0 and off < 1.8 and me.y < 2.0:
		stop(); hold("sink", h.mode == Hero.FLY); look_at_point(c.global_position + Vector3(0, 1, 0)); hold("block", h.mode != Hero.FLY or along < 26.0); return true
	hold("block", false)
	var p := c.global_position + f * (30.0 + c.speed * clampf(me.distance_to(c.global_position) / 70.0, 0, 3.0)); p.y = 30.0
	var flat := Vector2(p.x - me.x, p.z - me.z).length()
	if flat < 26.0: p.y = .3
	go(p, 1.0, .033)
	return true


func _blaze(i: Blaze, dt: float) -> void:
	var foot: Vector3 = i.w.p + i.n * 4.5
	if h.carrying:
		if go(foot + Vector3(0, .3, 0), 1.6, dt) or h.mode == Hero.WALK or h.global_position.y < .9: stop(); tap("grab", .5)
		return
	if not i.waiting.is_empty():
		var q: Person = i.waiting[0]
		if not i.arrived: go(q.global_position + i.n * 12.0, 8.0, dt); return
		if go(q.global_position + i.n * 1.6 + Vector3(0, .2, 0), 2.0, dt): tap("grab", .4)
		return
	if not i.fires.is_empty():
		var p: Vector3 = i.fires[0].p
		if go(p + i.n * 6.0, 2.5, dt): look_at_point(p + Vector3(0, 1.2, 0)); tap("wave", 1.3)


func _scaffold(i: ScaffoldFall, dt: float) -> void:
	var me := h.global_position
	match i.stage:
		0: go(i.pos + i.n * 9.0, 4.0, dt)
		1:
			if h.carrying: _land_with(i.w.p + i.n * 7.0, dt)
			else: go(i.dangler.global_position - Vector3(0, 1.2, 0) + i.n * .5, .3, dt)
		2:
			if h.carrying: _land_with(i.w.p + i.n * 7.0, dt)
			elif go(i.deck.global_position - Vector3(0, 2.0, 0) + i.n * .8, 2.2, dt): tap("grab", .4)
		3: stop()
		4:
			if h.carrying: _land_with(i.w.p + i.n * 7.0, dt)


func _land_with(foot: Vector3, dt: float) -> void:
	if go(foot + Vector3(0, .3, 0), 1.6, dt) or h.mode == Hero.WALK or h.global_position.y < .9: stop(); tap("grab", .5)


func _airliner(i: Airliner, dt: float) -> void:
	if not i.grip:
		hold("left", false); hold("right", false)
		if go(i.nose() + i.vel * clampf(h.global_position.distance_to(i.nose()) / 90.0, 0, 3), 5.0, dt) or h.global_position.distance_to(i.nose()) < 11.0: tap("grab", .3)
		return
	stop(); hold("fwd"); hold("right", i.tip > .12); hold("left", i.tip < -.12)
