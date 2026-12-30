class_name Eye
extends Camera3D
## The camera: orbits the hero, pulls back with speed, and draws the ink, speed lines and hit frames.

var yaw := 0.0
var pitch := -.14
var ink: ShaderMaterial
var target: Hero
var dist := 4.7
var _d := 4.7
var _shake := 0.0
var _kick := 0.0
var _wide := 66.0
var _hit := 0.0
var _impact := 0.0
var _print := 0.0
var blue := 0.0              # Blueprint view, 0..1
var cine: Array = []         # fixed shot [position, look at, lens, tilt, speed lines] used by scenes
var _last: Array = []        # the finishing shot: [who, real seconds so far, which side]
var _p := Vector3.ZERO
var _head := Vector3.INF     # where the hero's head was drawn last frame
var _roll := 0.0
var _soft := 20.0
var _turn := Vector2.ZERO    # how fast the arrow keys are turning the view
var _keys := false           # steering by keys: the view swings round behind you
var _hid := false            # the hero is out of the picture because there is no room for them in it
var _still := 0.0            # since the view was last turned by hand


func _ready() -> void:
	far = 7000; fov = 66; near = .12; current = true
	process_priority = 10


func look(dx: float, dy: float) -> void:
	var s: float = .0028 * Game.opts.sens * (.7 if target and target.beam != "" else 1.0)
	yaw = wrapf(yaw - dx * s, -PI, PI)
	pitch = clampf(pitch - dy * s * (-1.0 if Game.opts.invert else 1.0), -1.35, 1.25)


func shake(v: float) -> void:
	if Game.opts.shake: _shake = minf(maxf(_shake, v), 1.0)


## The mouse. Counted in real screen movement, so the feel does not change with the size of the window.
func mouse(d: Vector2) -> void:
	d = d.limit_length(400.0) * .68; look(d.x, d.y)
	if d.length() > 1.0: _keys = false


## Arrow keys turn the view, gently at first so a tap is a small nudge. With no mouse in use it also drifts round behind you as you walk.
func _by_keys(dt: float) -> void:
	var k := Input.get_vector("look_left", "look_right", "look_up", "look_down") if not target.busy() else Vector2.ZERO
	_still = 0.0 if k.length() > .1 else _still + dt
	if k.length() > .1: _keys = true
	_turn = _turn.lerp(k, 1.0 - exp((-7.0 if k.length() > .1 else -16.0) * dt))
	if _turn.length() > .01:
		var s := float(Game.opts.get("k_sens", 1.0)) * (.55 if target.beam != "" else 1.0)
		yaw = wrapf(yaw - _turn.x * 2.9 * s * dt, -PI, PI); pitch = clampf(pitch - _turn.y * 1.7 * s * dt * (-1.0 if Game.opts.invert else 1.0), -1.35, 1.25)
	if not _keys or Game.pad or Game.touch or _still < .35 or not Game.opts.get("k_follow", true) or target.busy() or target.act != "" or target.beam != "": return
	var v := target.velocity; var off := wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI)
	if Vector2(v.x, v.z).length() > 2.0 and absf(off) < 2.3: yaw = wrapf(yaw + off * (1.0 - exp(-1.5 * dt)), -PI, PI)


## Two-tone frame on a heavy hit, with the whole page drawn toward the place it landed.
func impact(v := 1.0, at := Vector3.INF) -> void:
	_print = 6.0; _kick = maxf(_kick, v); _hit = 1.0
	if Game.opts.get("flash", true): _impact = v
	if ink: ink.set_shader_parameter("hit_seed", randf()); ink.set_shader_parameter("hit_at", Vector2(.5, .5) if at == Vector3.INF or is_position_behind(at) else (unproject_position(at) / get_viewport().get_visible_rect().size).clamp(Vector2(.2, .2), Vector2(.8, .8)))


## A quick push in, for hits that matter.
func kick(v: float) -> void: _kick = maxf(_kick, v)


## Watches the last one fall from the side, then hands the view back.
func last_look(f: Foe) -> void:
	var h := target.chest(); var d := f.center() - h; d.y = 0; d = d.normalized() if d.length() > .3 else -flat().z; var side := d.cross(Vector3.UP)
	_last = [f, 0.0, side if side.dot(flat().x) > 0.0 else -side]


func _finish(dt: float) -> void:
	_last[1] += dt / maxf(Engine.time_scale, .02); var t: float = _last[1]
	if t > 1.35 or not is_instance_valid(_last[0]) or not cine.is_empty(): _last = []; return
	var a := target.drawn() + Vector3(0, 1.1, 0); var b: Vector3 = (_last[0] as Foe).center(); b = a + (b - a).limit_length(7.0); var mid := a.lerp(b, .55)
	var out: Vector3 = (_last[2] as Vector3).rotated(Vector3.UP, -.35 + t * .5); var far := 3.0 + a.distance_to(b) * .62; var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + out * far + Vector3(0, .5, 0), 1))
	if not hit.is_empty(): far = maxf(mid.distance_to(hit.position) - .4, 1.2)
	var at := mid + out * far + Vector3(0, .5 - t * .2, 0); at.y = maxf(at.y, Plan.ground(at.x, at.z) + .3)
	var k := smoothstep(0.0, .16, t) * (1.0 - smoothstep(1.0, 1.35, t)); global_transform = global_transform.interpolate_with(Transform3D(Basis.looking_at(mid - at), at), k); _kick = maxf(_kick, .55 * k)


func forward() -> Vector3:
	return -Basis.from_euler(Vector3(pitch, yaw, 0)).z


func flat() -> Basis:
	return Basis(Vector3.UP, yaw)


func snap() -> void:
	_p = target.global_position; _d = dist; _head = Vector3.INF


func _process(dt: float) -> void:
	if target == null: return
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > .16 and not target.busy(): look(stick.x * dt * 1100.0, stick.y * dt * 800.0)
	_by_keys(dt)
	var sp := target.velocity.length()
	var bo := target.boost_k
	var want := dist + clampf(sp * .035, 0, 3.2) + bo * 1.6 + (3.2 if target.held and target.held.is_car() else 0.0) + (Game.director.now.view() if target.local and Game.director and Game.director.holding() else 0.0)
	if target.indoors: want = 4.4
	if target.mode == Hero.KO: pitch = lerpf(pitch, -1.2, 1.0 - exp(-3.0 * dt)); yaw += dt * .35; want = 3.4      # the picture rises off you and turns
	var head := target.drawn() + Vector3(0, 1.62 if not target.indoors else 1.35, 0)
	# trails the head by the same distance however long the last frame took, or uneven frames would shake the picture at speed
	_soft = lerpf(_soft, 26.0 if target.indoors else maxf(11.0, sp * 1.15), 1.0 - exp(-4.0 * dt))      # some give at a run, none to speak of when flying flat out
	var trail := (head - _head) / maxf(dt, .001) / _soft if _head != Vector3.INF and _head.distance_to(head) < 30.0 else Vector3.ZERO
	_p = head if _p.distance_to(head) > 30.0 or _head == Vector3.INF else head - trail + (_p - _head + trail) * exp(-_soft * dt)
	_head = head
	var bs := Basis.from_euler(Vector3(pitch, yaw, 0))
	var side := bs.x * (.62 if target.mode == Hero.WALK and not target.indoors else 0.0)
	if not cine.is_empty():
		global_position = cine[0]; look_at(cine[1]); if cine.size() > 3: rotate_object_local(Vector3.BACK, cine[3])
	else:
		var from := _p + side; var sh := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_p, from + bs.x * .35, 1)) if side.length() > .1 and not target.indoors else {}
		if not sh.is_empty(): from = _p + side.normalized() * maxf(_p.distance_to(sh.position) - .4, 0.0)
		var to := from + bs.z * want
		if not target.indoors:
			var q := PhysicsRayQueryParameters3D.create(from, to + bs.z * .3, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty(): want = maxf(from.distance_to(hit.position) - .35, .7)
		_d = want if want < _d else lerpf(_d, want, 1.0 - exp(-5.0 * dt))
		var tight := smoothstep(2.6, 1.2, _d) if not target.indoors else 0.0; var at := from + bs.z * _d
		if tight > .01:      # no room behind: look over the shoulder from a little higher up
			var lift := tight * .55; var top := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(0, lift + .3, 0), 1)); at.y += lift if top.is_empty() else maxf(at.distance_to(top.position) - .3, 0.0)
		if not target.indoors: at.y = maxf(at.y, Plan.ground(at.x, at.z) + .3)
		elif target.room: at = target.room.camera_fit(at, _p)
		global_position = at; global_basis = bs
		if not _last.is_empty(): _finish(dt)
	var hide := cine.is_empty() and _last.is_empty() and not target.indoors and _d < (1.0 if _hid else .85)
	if hide != _hid: _hid = hide; target.tilt.visible = not hide
	_roll = lerpf(_roll, target.bank * .15, 1.0 - exp(-5.0 * dt)); rotate_object_local(Vector3.BACK, _roll)
	_shake = maxf(_shake - dt * 2.2, 0.0)
	if _shake > 0.0:
		var t := Time.get_ticks_msec() * .001; var a := _shake * _shake
		rotate_object_local(Vector3.RIGHT, sin(t * 71.0) * .035 * a); rotate_object_local(Vector3.BACK, sin(t * 57.0 + 1) * .05 * a); global_position += bs.x * sin(t * 83.0) * .16 * a
	_wide = lerpf(_wide, 66.0 + clampf(sp * .16, 0, 15.0) + bo * 12.0 if cine.is_empty() else 50.0, 1.0 - exp(-6.0 * dt))
	if cine.size() > 2: _wide = cine[2]
	fov = _wide - _kick * _kick * (7.0 if Game.opts.shake else 0.0)
	_kick = maxf(_kick - dt * 5.0, 0.0); _hit = maxf(_hit - dt * 4.5, 0.0)
	_impact = maxf(_impact - dt * 13.0, 0.0); _print = maxf(_print - dt * 22.0, 0.0)
	if ink:
		ink.set_shader_parameter("impact", 1.0 if _impact > .25 else 0.0); ink.set_shader_parameter("misprint", _print); ink.set_shader_parameter("hit", _hit)
		ink.set_shader_parameter("speed", clampf((sp - 58.0) / 150.0, 0, .55) + bo * .45 if cine.size() < 5 else cine[4]); ink.set_shader_parameter("blue", blue)
