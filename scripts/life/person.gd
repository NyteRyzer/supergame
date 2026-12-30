class_name Person
extends Node3D
## A pedestrian: walks the pavements, films heroes, runs from trouble, and notices bare faces.

const TOPS := ["tee", "shirt", "tie", "hoodie", "blazer", "suit", "jacket", "tank"]
const COLS := ["e8553d", "2f8f8a", "f2b632", "35507a", "8a4f9f", "5f8f4a", "e9e4d6", "c23b5a", "3a7ca5", "d98b4a", "4a4660", "f0a8b0"]
const LOOKS := ["Nice cape!", "Hey! Thank you!", "Do a loop!", "My phone's at two percent!", "You're on the front page!", "Wave! Wave!", "I told Greg you were real!", "Is that legal here?"]
const FEAR := ["Run!", "Not the car!", "My lunch!", "Somebody call somebody!", "Nope nope nope!"]
const GASP := ["That's their FACE!", "I saw that!", "No mask? Officer!", "Wait, don't I know you?"]

var rig: Rig
var state := "walk"           # walk, stand, film, flee, cheer, cower, sit, talk, carried
var t := 0.0
var speed := 1.5
var goal := Vector3.ZERO
var corner := 0
var turn := 1
var block := Vector2i.ZERO
var yaw := 0.0
var free := true              # may be recycled by the crowd
var from := Vector3.ZERO
var look := {}
var gaze := Vector3.INF      # turn the head to look here
var who := 0                 # which look they were born with
var number := -1             # who they are in the Throng, while they are borrowed from it
var lane := -1.0             # how far out from the middle of the block they walk
var mood := ""                # a face to keep on, whatever they are doing
var _ph := randf() * 6.0
var _t := randf() * 9.0
var _acc := 0.0
var _says: Label3D
var _yp := ""


func _init() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON


static func random_look(sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = sd * 7919 + 13
	var l := {"skin": r.randi() % 6, "hair": Parts.HAIR[r.randi() % Parts.HAIR.size()], "hairc": r.randi() % 8, "hatc": COLS[r.randi() % 12], "top": TOPS[r.randi() % 8], "topc": COLS[r.randi() % 12], "bottom": ["jeans", "jeans", "shorts", "skirt"][r.randi() % 4], "bottomc": ["35507a", "3a3340", "6b5a4a", "4f6f5a", "8a7a6a"][r.randi() % 5], "shoes": ["f0eee6", "2b2737", "8a4b25", "c23b2e"][r.randi() % 4], "extra": []}
	if r.randf() < .2: l.extra.append("glasses")
	if r.randf() < .18: l.extra.append("backpack")
	var b: String = ["cm", "cf"][r.randi() % 2]
	if b == "cm" and l.bottom == "skirt": l.bottom = "jeans"
	if b == "cm" and r.randf() < .2: l.extra.append("beard")
	l.body = b
	return l


func dress(l: Dictionary) -> void:
	look = l
	if rig == null: rig = Rig.new(); add_child(rig)
	rig.setup(l.get("body", "cm"), Parts.civilian(l))


func set_down(p: Vector3) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), p); state = "stand"; t = 0.0; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; reset_physics_interpolation()


func say(s: String, secs := 2.6) -> void:
	if _says == null:
		_says = Label3D.new(); _says.font = load("res://assets/fonts/comic-neue-bold.woff2"); _says.font_size = 40; _says.outline_size = 18; _says.pixel_size = .0062; _says.modulate = Color("26202f"); _says.outline_modulate = Color("fffaf0"); _says.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _says.no_depth_test = false; _says.position.y = 2.25; _says.alpha_cut = Label3D.ALPHA_CUT_DISCARD; add_child(_says)
	_says.text = s; _says.visible = true
	_hush(secs, s)


func face(p: Vector3, dt: float, rate := 6.0) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < .05: return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt)); rotation.y = yaw


func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))


func _corner_pos(i: int) -> Vector3:
	var c := Plan.block_center(block); var w := lane if lane > 0.0 else Plan.WALK - .6 + float(get_instance_id() % 5) * .3
	return Vector3(c.x + [-w, w, w, -w][i % 4], Plan.CURB, c.z + [-w, -w, w, w][i % 4])


func place_on(b: Vector2i, sd: int) -> void:
	block = b; corner = sd % 4; turn = 1 if (sd / 4) % 2 == 0 else -1; speed = 1.25 + (sd % 7) * .12
	var a := _corner_pos(corner); corner = posmod(corner + turn, 4); goal = _corner_pos(corner)
	global_position = a.lerp(goal, fmod(sd * .137, 1.0)); state = "walk"; t = 0.0; yaw = atan2(-(goal - a).x, -(goal - a).z); rotation.y = yaw; reset_physics_interpolation()


## Takes over from a walker in the Throng, in mid stride.
func join(b: Vector2i, c: int, way: int, v: float, w: float, p: Vector3) -> void:
	block = b; corner = posmod(c, 4); turn = way; speed = v; lane = w; goal = _corner_pos(corner); global_position = p; state = "walk"; t = 0.0; yaw = atan2(-(goal - p).x, -(goal - p).z); rotation = Vector3(0, yaw, 0); visible = true; reset_physics_interpolation()


func step(dt: float) -> void:
	t += dt
	match state:
		"walk":
			face(goal, dt); global_position = global_position.move_toward(goal, speed * dt)
			if global_position.distance_to(goal) < .4: corner = posmod(corner + turn, 4); goal = _corner_pos(corner); if randf() < .12: state = "stand"; t = 0.0
		"stand", "talk":
			if free and t > 5.0: state = "walk"
		"film", "cheer":
			if Game.hero: face(Game.hero.global_position, dt)
			if t > 5.0 and free: state = "walk"
		"flee":
			var d := global_position - from; d.y = 0
			var to := global_position + d.normalized() * 4.0
			face(to, dt); var p := global_position + fwd() * 5.6 * dt
			if not free or not _blocked(p): p.y = Plan.ground(p.x, p.z); global_position = p
			else: from = global_position + fwd() * 3.0 + Vector3(randf() - .5, 0, randf() - .5) * 6.0
			if t > 6.0 and free: state = "walk"; block = Plan.block_at(global_position); block.x = clampi(block.x, -Plan.NX, Plan.NX); if block.x == Plan.RIVER: block.x -= 1
		"goto":
			face(goal, dt); global_position = global_position.move_toward(goal, 5.0 * dt)
			if global_position.distance_to(goal) < .5: state = "stand"; t = 0.0
		"cower":
			if free and t > 7.0: state = "walk"


func _blocked(p: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, .9, 0), p + fwd() * .5 + Vector3(0, .9, 0), 1)).is_empty()


## Poses update less often the farther away someone is.
func animate(dt: float, every: float) -> void:
	_acc += dt; _t += dt
	if _acc < every: return
	var d := _acc; _acc = 0.0
	var f := "neutral"
	match state:
		"walk": _ph += d * (2.0 + speed * 2.0); Poses.walk(rig, _ph)
		"flee", "goto": _ph += d * 9.5; Poses.run(rig, _ph); f = "scared"
		"film": Poses.film(rig, _t); f = "happy"
		"cheer": Poses.cheer(rig, _t); f = "happy"
		"cower": Poses.cower(rig, _t); f = "scared"
		"hands": Poses.hands_up(rig, _t); f = "scared"
		"help": Poses.hands_up(rig, _t); rig.arm(0, 150, 20 + 16 * sin(_t * 9)); rig.elbow(0, 10); f = "scared"
		"carried": Poses.carried(rig, _t); f = "happy"
		"falling": Poses.tumble(rig, _t); f = "scared"
		"sit": Poses.sit(rig, _t)
		"type": Poses.sit(rig, _t, true)
		"talk": Poses.talk(rig, _t)
		"point": Poses.point_up(rig, _t); f = "happy"
		"pose": rig.clip(_yp, _t)
		_: Poses.idle(rig, _t)
	if mood != "": f = mood
	if gaze != Vector3.INF: var g := gaze - global_position - Vector3(0, 1.6, 0); var a := rad_to_deg(wrapf(atan2(-g.x, -g.z) - yaw, -PI, PI)); rig.torso(2, clampf(a * .3, -20, 20)); rig.head(sin(_t * 3.4) * 3.0, clampf(a * .7, -58, 58) + sin(_t * 1.1) * 3.0)
	if f != rig._expr: rig.expression(f)
	rig.commit(d, 12.0)


func _hush(secs: float, s: String) -> void:
	var tw := create_tween(); tw.tween_interval(secs); tw.tween_callback(func() -> void: if _says and _says.text == s: _says.visible = false)
