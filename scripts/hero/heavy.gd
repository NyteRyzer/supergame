class_name Heavy
extends Node3D
## Something ripped loose: a car, a street light, a bench. Held, thrown, then left lying around.

enum { HELD, FLY, REST }
const LONG := ["lamp", "signal", "tree_a", "tree_b", "maple_a", "maple_b", "maple_c", "pine_a", "pine_b"]
static var all: Array[Heavy] = []

var _tail: Fx.Trail
var kind := "sedan"
var tint := Color.WHITE
var id := -1                 # where it came from in the scenery, so it can go back
var state := HELD
var vel := Vector3.ZERO
var spin := Vector3.ZERO
var size := Vector3.ONE
var r := 1.0                 # rough radius
var power := 1.0             # strength of whoever threw it
var age := 0.0
var mid: Node3D              # turns about the middle
var _hit: Array = []
var _bounces := 0


static func make(k: String, c: Color, from_id := -1) -> Heavy:
	var h := Heavy.new(); h.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; h.kind = k; h.tint = c; h.id = from_id
	h.mid = Node3D.new(); h.add_child(h.mid)
	var m := Mesher.prop_node(k, c); h.mid.add_child(m)
	var b := m.mesh.get_aabb(); h.size = b.size
	m.position = -b.get_center() if not k in LONG else Vector3.ZERO      # long things are held by the foot
	h.r = b.size.length() * .5 if not k in LONG else 1.4
	all.append(h)
	return h


func is_long() -> bool: return kind in LONG
func is_car() -> bool: return kind in Scatter.CARS or kind == "bus"
func _exit_tree() -> void: all.erase(self)


func throw(v: Vector3, p: float) -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; reset_physics_interpolation(); state = FLY; vel = v; power = p; age = 0.0; _hit.clear(); _bounces = 0
	spin = Vector3(randf_range(-3, 3) - 5, randf_range(-2, 2), randf_range(-3, 3)) * (.5 if is_car() else 1.4)


func set_down(p: Vector3, yaw: float) -> void:
	state = REST; age = 0.0
	global_position = p + Vector3(0, size.y * .5 if not is_long() else .2, 0); mid.rotation = Vector3(0, yaw, 0) if not is_long() else Vector3(PI * .5, yaw, 0)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	age += dt
	if state == REST:
		if is_car() and age < 20.0 and _bounces > 0 and randf() < dt * 5.0: Game.fx.puff(global_position + Vector3(0, 1, 0), 2, Color("5a5468"), .7, 1.0, 3.5)
		if age > 40.0: _go_home()
		return
	if state != FLY: return
	if _tail == null and vel.length() > 14.0: _tail = Fx.Trail.new(); add_child(_tail); _tail.on = true; _tail.life = .34; _tail.wide = .75 if is_car() else .28; _tail.ink = Color("ffd23f")
	if _tail: _tail.feed(global_position - vel.normalized() * r * .85, dt)
	vel.y -= 20.0 * dt
	mid.rotate_x(spin.x * dt); mid.rotate_z(spin.z * dt); mid.rotate_y(spin.y * dt)
	var a := global_position; var b := a + vel * dt; var nn := Vector3.ZERO
	var q := PhysicsRayQueryParameters3D.create(a, b + vel.normalized() * minf(r, 1.2), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): nn = hit.normal; b = hit.position + nn * minf(r, 1.2)
	var g := Plan.ground(b.x, b.z) + minf(size.y * .5, 1.0)
	if b.y < g:
		if Plan.is_water(b.x, b.z):
			Game.fx.spray(b, 2.5); Game.fx.word("SPLOOSH!", b + Vector3(0, 2, 0), 1.2); Sfx.at("splash", b); _go_home(); return
		nn = Vector3.UP; b.y = g
	global_position = b
	_sweep(b)
	if nn != Vector3.ZERO: _crash(nn)


## Bowls over whatever is in the way.
func _sweep(p: Vector3) -> void:
	for f: Foe in Foe.all.duplicate():
		if f.down or f in _hit or f.center().distance_to(p) > r * .7 + f.reach: continue
		_hit.append(f)
		f.hit((55.0 if is_car() else 38.0) * power, vel * .5 + Vector3(0, 5, 0), true, "thrown")
		Game.fx.word("heavy", p + Vector3(0, 1.5, 0), 1.3); Sfx.at("crash", p); Game.hero.shake(.5)
		vel *= .7


func _crash(nn: Vector3) -> void:
	var sp := vel.length(); var p := global_position
	if sp > 9.0 and _bounces < 3:
		Game.fx.word("metal" if is_car() or kind in ["lamp", "signal", "hydrant", "mailbox", "trash", "newsbox", "bench"] else "land", p + nn * 1.5 + Vector3(0, 1.4, 0), 1.0 if _bounces else 1.4)
		Game.fx.puff(p, 10, Color("d8cfc4"), .9, 5.0); Game.fx.chunks(p, 8, tint if tint != Color.WHITE else Color("8d8794"), .2, 9.0)
		if nn.y > .8 and _bounces == 0 and is_car(): Game.fx.quake(Vector3(p.x, Plan.ground(p.x, p.z), p.z), 6.0, Fx.STEEL)
		elif is_car(): Game.fx.sparks(p, Fx.much(14), 12.0, Color("ffd23f"), nn, 70.0)
		Sfx.at("crash" if is_car() else "clank", p)
		if _bounces == 0: Foe.blast(p, r + 2.5, 26.0 * power, 9.0)
		if Game.hero: Game.hero.shake(clampf(24.0 / maxf(p.distance_to(Game.hero.global_position), 8.0), 0, .8))
	_bounces += 1
	vel = vel.bounce(nn) * .38; spin *= .55
	if vel.length() < 4.0 or _bounces > 5:
		state = REST; age = 0.0
		if _tail: _tail.queue_free(); _tail = null
		var f := mid.global_basis.z; f.y = 0
		var yaw := atan2(f.x, f.z)
		var flat := Vector3(0 if absf(mid.global_basis.y.y) > .3 else PI * .5, yaw, 0) if not is_long() else Vector3(PI * .5, yaw, 0)
		if is_car() and mid.global_basis.y.y < -.2: flat.x = PI
		var tw := create_tween(); tw.tween_property(mid, "rotation", flat, .18)
		global_position.y = Plan.ground(global_position.x, global_position.z) + (size.y * .5 if not is_long() else .25) if nn.y > .8 and global_position.y < 3.0 else global_position.y


func _go_home() -> void:
	state = REST
	if Game.hero and Game.hero.global_position.distance_to(global_position) < 40.0: Game.fx.puff(global_position, 8, Color("efe6d6"), 1.0)
	if id >= 0 and Game.world: Game.world.scatter.put_back(id)
	queue_free()
