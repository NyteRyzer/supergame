class_name Shot
extends MeshInstance3D
## A bullet or bolt drawn as a streak. Slow enough to see coming.

var v := Vector3.ZERO
var dmg := 5.0
var age := 0.0
var _whizzed := false


static func fire(p: Vector3, vel: Vector3, d: float, energy := false) -> void:
	var s := Shot.new(); s.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; s.v = vel; s.dmg = d
	var b := BoxMesh.new(); b.size = Vector3(.07, .07, 1.5) if not energy else Vector3(.2, .2, 1.1); s.mesh = b; s.material_override = Game.fx._mat(Color("ffe07a") if not energy else Color("ff5a8a")); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d > 0.0: Net.shot(p, vel, energy)
	Game.fx.add_child(s); s.global_transform = Transform3D(Basis.looking_at(vel.normalized(), Vector3.UP if absf(vel.normalized().y) < .98 else Vector3.RIGHT), p); s.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	age += dt
	var a := global_position; var b := a + v * dt
	var h := Net.nearest(a) if dmg > 0.0 else null
	if h and h.mode != Hero.KO:
		var c := Geometry3D.get_closest_point_to_segment(h.chest() - Vector3(0, .3, 0), a, b)
		if c.distance_to(h.chest() - Vector3(0, .3, 0)) < .75:
			if h._dodge > 0.0: h.near_miss()
			else:
				if h.suited and dmg < 12.0 and randf() < .5: Game.fx.word("bullet", c, .5)
				if h.blocking: h.hurt(dmg, a); v = -v.rotated(Vector3.UP, randf_range(-.3, .3)); look_at(a + v); dmg = 0.0; return
				h.hurt(dmg, a, 1.0); queue_free(); return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 3))
	if not hit.is_empty() or b.y < Plan.ground(b.x, b.z) or age > 2.0:
		if age < 2.0: Game.fx.puff(b, 1, Color("d8cfc4"), .2, 1.5); Game.fx.sparks(b, 3, 6.0, Color("ffd23f"))
		queue_free(); return
	global_position = b
