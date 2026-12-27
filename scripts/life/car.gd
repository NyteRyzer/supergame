class_name Car
extends AnimatableBody3D
## A vehicle: driving, parked, or running away from its brakes.

enum { PARKED, DRIVE, STOPPED, RUNAWAY }
static var _sizes := {}

var kind := "sedan"
var tint := Color.WHITE
var id := -1                 # parked scenery this stands in for
var state := DRIVE
var speed := 0.0
var top := 11.0
var yaw := 0.0
var way: Array = []          # points still to reach
var hot := 0.0
var cold := 0.0
var caught := false
var wait := 0.0
var mesh: MeshInstance3D
var size := Vector3.ONE
var smash_on := true
var dead := false


static func size_of(k: String) -> AABB:
	if not _sizes.has(k): _sizes[k] = Mesher.prop(k).get_aabb()
	return _sizes[k]


static func make(k: String, c: Color, shown := true) -> Car:
	var v := Car.new(); v.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; v.kind = k; v.tint = c; v.sync_to_physics = false; v.collision_layer = 2; v.collision_mask = 0
	var b := size_of(k); v.size = b.size
	var cs := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = b.size * Vector3(.94, .92, .96); cs.shape = s; cs.position = b.get_center(); v.add_child(cs)
	if shown: v.mesh = Mesher.prop_node(k, c); v.add_child(v.mesh)
	return v


func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func nose() -> Vector3: return global_position + fwd() * size.z * .5


## Turns into something you can lift.
func rip() -> Heavy:
	var h := Heavy.make(kind, tint, id)
	Game.world.add_child(h); h.global_position = global_position + Vector3(0, size.y * .5, 0); h.rotation.y = yaw
	if id >= 0: Game.world.scatter.take(id)
	elif state in [DRIVE, STOPPED] and Game.crowd: Game.crowd.bail_out(global_position + fwd().cross(Vector3.UP) * 2.0)
	if state == RUNAWAY and Game.director: Game.director.vehicle_gone(self)
	dead = true; queue_free()
	return h


func smash(push: Vector3, power: float) -> void:
	if dead: return
	if not smash_on: speed = 0.0; return
	var h := rip(); h.throw(push, power)


func cook(n: float) -> void:
	hot += n
	if randf() < .2: Game.fx.puff(global_position + Vector3(0, 1.2, 0), 1, Color("5a5468"), .6, 1.0, 3.0)
	if hot > 90.0 and not dead and smash_on:
		var p := global_position + Vector3(0, 1, 0)
		Game.fx.blast(p, 3.2); Game.fx.word("heavy", p + Vector3(0, 2, 0), 1.6); Sfx.at("boom", p); Foe.blast(p, 7.0, 60.0, 14.0)
		smash(Vector3(randf_range(-2, 2), 10, randf_range(-2, 2)), 1.0)


func step(dt: float) -> void:
	if state in [PARKED, STOPPED]:
		speed = move_toward(speed, 0, 20 * dt); wait -= dt
		if state == STOPPED and wait < 0.0 and cold < .5: state = DRIVE
		cold = maxf(cold - dt * .1, 0.0)
		return
	cold = maxf(cold - dt * .1, 0.0)
	var want := top * (1.0 - clampf(cold, 0, 1))
	if way.is_empty(): want = 0.0
	else:
		var to: Vector3 = way[0] - global_position; to.y = 0
		var ty := atan2(-to.x, -to.z)
		if to.length() > .5: yaw = lerp_angle(yaw, ty, 1.0 - exp(-4.2 * dt))
		if absf(wrapf(ty - yaw, -PI, PI)) > .3: want *= .55
		if to.length() < 2.2 or to.dot(fwd()) < -1.0: way.pop_front()
	if state == DRIVE and (Game.traffic.held(self) or Game.traffic.blocked(self)): want = 0.0
	speed = move_toward(speed, want, (7.0 if want > speed else 19.0) * dt)
	var p := global_position + fwd() * speed * dt
	p.y = Plan.ground(p.x, p.z)
	global_position = p; rotation.y = yaw
