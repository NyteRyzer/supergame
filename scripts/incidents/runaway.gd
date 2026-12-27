class_name RunawayTrain
extends Incident
## The Fourteenth Street train has lost its brakes and the line ends in the park. Get in front of it.

const Z := 132.0
const RAIL := 9.75
const HALF := 34.5
var train: Node3D
var dir := 1.0
var v := 13.0
var grip := false
var _end := 0.0
var _spark := 0.0
var _screech := 0.0


func begin() -> void:
	train = Game.world.city._train; if train == null: time = .01; return
	total = 62; Game.world.city.train_busy = true; dir = -1.0 if hero().global_position.x < -265.0 else 1.0; train.position = Vector3(-858.0 if dir > 0 else 328.0, RAIL, Z); _end = 352.0 if dir > 0 else -882.0
	pos = front(); note = "Get in front of the train and press %s to stop it" % Game.key("grab")
	for i in 4: person(Plan.sidewalk_near(Vector3(-265.0 + dir * (60 + i * 40), 0, 150)), "point")


func front() -> Vector3: return train.global_position + Vector3(dir * HALF, 0, 0)
func marks() -> Array: return [front() + Vector3(0, 2.4, 0)]
func view() -> float: return 4.5
func holding() -> bool: return grip and not over
func status() -> String: return "%d m of track left" % maxi(int(absf(_end - front().x)), 0) if not grip else "%d km/h" % int(v * 3.6)


func step(dt: float) -> void:
	var h := hero(); pos = front(); time = maxf(time, 1.0)
	if not grip: v = minf(v + .24 * dt, 27.0)
	else:
		h.bracing = 1.0; h.held = null
		var push := clampf(-Input.get_axis("fwd", "back") + Input.get_action_strength("block"), 0.0, 1.0) if h.local and not h.busy() else 0.0
		v = maxf(v - (1.6 + push * (2.9 + Game.tier("strength") * .5)) * dt, 0.0); h.charge = maxf(h.charge - 3.0 * dt, 0.0)
		h.mode = Hero.WALK; h.velocity = Vector3.ZERO; h.yaw = atan2(dir, 0.0); h.rotation.y = h.yaw; h.global_position = Vector3(front().x + dir * .72, RAIL, Z)
		if h.local: h.eye.yaw = lerp_angle(h.eye.yaw, h.yaw + .42 * dir, 1.0 - exp(-2.4 * dt)); h.eye.pitch = lerpf(h.eye.pitch, -.10, 1.0 - exp(-2.4 * dt))
		_spark -= dt; _screech -= dt
		if _spark < 0.0:
			_spark = .06; Game.fx.sparks(h.global_position + Vector3(0, .1, randf_range(-.4, .4)), 5, 9.0, Color("ffd23f"), Vector3(-dir, .6, 0), 40.0)
			Game.fx.sparks(front() + Vector3(-dir * randf_range(2, 60), .1, [-1.2, 1.2][randi() % 2]), 4, 7.0, Color("ff9a3a"), Vector3(-dir, .5, 0), 40.0); h.shake(.12)
		if _screech < 0.0: _screech = .7; Sfx.at("skid", pos, .8)
		if v <= .05: _stopped(); return
	train.position.x += dir * v * dt
	# anyone standing on the track gets the chance to hold it back just by bracing
	if not grip and h.mode != Hero.KO and absf(h.global_position.z - Z) < 2.4 and absf(h.global_position.y - RAIL) < 2.6:
		var gap := (h.global_position.x - front().x) * dir
		if gap > -1.5 and gap < 1.6:
			if h.blocking: grabbed({})
			else: h.hurt(18.0, front(), 0.0); h.velocity = Vector3(dir * v * 1.2, 11.0, [-9.0, 9.0][randi() % 2]); h.shake(.6)
	if (front().x - _end) * dir >= 0.0: _crash()


func grab_point(p: Vector3) -> Dictionary:
	if grip or train == null: return {}
	var gap := (p.x - front().x) * dir
	return {"do": "brace", "label": "Stop the train"} if gap > -3.0 and gap < 11.0 and absf(p.z - Z) < 4.5 and absf(p.y - RAIL) < 5.5 else {}


func grabbed(_t: Dictionary) -> void:
	grip = true; var h := hero(); h.power("strength"); h.set_mode_walk(); Game.fx.word("SKREEEE!", h.chest() + Vector3(0, 2.6, 0), 2.0); Sfx.play("hit_heavy"); h.shake(.9); h.eye.impact(); Game.fx.quake(Vector3(front().x + dir, RAIL, Z), 4.0, Fx.STEEL, false)
	note = "Hold %s to dig your heels in" % ("forward" if Game.pad or Game.touch else "W")


func _stopped() -> void:
	saved = total; grip = false; hero().bracing = 0.0; Game.fx.say_burst("END OF THE LINE!", hero().chest() + Vector3(0, 3, 0), 1.7); Sfx.play("hiss"); Game.bump("trains")
	Game.fx.puff(front() + Vector3(0, .5, 0), 14, Color("efe6d6"), 1.4, 6.0); close(true)


func _crash() -> void:
	hero().bracing = 0.0; grip = false; Game.fx.blast(front(), 6.0); Sfx.at("crash", front()); hero().shake(1.0); Game.say("The buffers held, just. Sixty-two people are walking home with bruises.", "bad"); close(false)


func late() -> void: time = 1.0


func wrap() -> void:
	super(); hero().bracing = 0.0
	get_tree().create_timer(9.0).timeout.connect(func() -> void: Game.world.city.free_train())
