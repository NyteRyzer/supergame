class_name Hero
extends CharacterBody3D
## The player, in a cape or out of one. Remote players use the same body with local = false.

enum { WALK, AIR, FLY, KO }
const STRIKES := {"jab": [.30, .38], "cross": [.32, .38], "kick": [.42, .40], "upper": [.46, .38], "heavy": [.60, .40], "clap": [.55, .40], "swing": [.62, .55], "throw": [.42, .45], "flare": [.66, .45]}
const CHAIN := ["jab", "cross", "kick", "upper"]
const CYCLE := ["wave", "slam", "whirl", "flare", "heat", "frost"]

signal hp_changed
signal used(power: String)

var local := true
var mode := WALK
var rig: Rig
var tilt: Node3D
var cape: Cape
var eye: Eye
var suited := false
var masked := false
var look := {}
var suit_id := "keystone"
var yaw := 0.0
var hp := 100.0
var charge := 40.0
var boost_k := 0.0           # 0..1 how supersonic
var bank := 0.0
var act := ""                # current strike or gesture
var act_t := 0.0
var held: Heavy
var carrying: Node3D         # a person in your arms
var gripped: Foe             # a crook by the collar
var blocking := false
var bracing := 0.0           # holding something enormous up or back
var beam := ""               # "heat" or "frost" while held
var sight := false
var indoors := false
var room: Node               # the current interior
var frozen := false          # cut scenes, menus, desks
var pick := "wave"           # the power on the controller's cast button
var pose_hint := ""          # sit, type, phone, photo...
var emote := ""
var cruise := false          # keeps going forward by itself
var fast := false            # running, or flying hard

var _want := ""              # a press that came a little early, kept until it can happen
var _want_t := 0.0
var _hop_t := 0.0            # jump pressed just before landing
var _punch_t := 0.0          # how long the punch button has been down
var _fast_t := 9.0           # since the run key last went down
var _rush := false           # run key tapped twice and held: supersonic
var _act_hit := false
var _target: Node3D
var _chain := 0
var _chain_t := 0.0
var _jump_t := 9.0
var _gait := 0.0
var _t := 0.0
var _hurt_t := 0.0
var _hurt_side := 1.0
var _since_hit := 99.0
var _land_t := 9.0
var _dodge := 0.0
var _dodge_dir := Vector3.ZERO
var _slam := false
var _seen_t := 99.0          # since the last citation
var _use_t := 0.0            # since sustained power use was last noticed
var _wind := 0.0
var _coyote := 0.0
var _fx_t := 0.0
var _breath: CPUParticles3D
var _near := {}              # what F would grab
var _near_t := 0.0
var _streaks: Array = []
var _trails := {}            # limb: the ribbon behind it
var _ghost_t := 0.0
var _beams: Array = []
var _glare: Array = []
var _cold: MeshInstance3D
var _cd := {}
var _load_warn := 0.0
var slip := Vector3.ZERO      # from where the hero really is to where the body is drawn, between two physics steps
var _from := Vector3.ZERO
var _cur := Vector3.ZERO
var _perch_t := 0.0
var _km := 0.0                # metres flown since the last whole kilometre
var auto := {}               # flying itself somewhere: {name, pos, call}
var _lift := 0.0             # extra height the autopilot has taken to clear what is ahead
var _whirl := 0.0            # seconds of spinning left
var _whirl_t := 0.0
var _guard_t := 9.0          # how long the guard has been up
var _crit := 0.0             # the next blow after a close call lands twice as hard
var climb := Vector3.ZERO    # running up a wall: the way that wall faces
var _acc := Vector3.ZERO     # how hard the body is being pushed about, smoothed, in its own directions
var _v0 := Vector3.ZERO
var _tv := Vector2.ZERO      # how fast the body is tipping
var _dip := 0.0              # how far the knees have given
var _dipv := 0.0
var _plant := 1.0            # 1 on the ground: the body tips about its feet; 0 in the air: about its middle
var _fly_t := 9.0            # since taking off
var _skid := 0.0
var _edge := false           # standing at the brink of a roof
var _calm := 0.0             # how long since anything happened
var _u := 0.0                # which stride: 0 walk, 1 run, 2 blur
var _lit: Array = []         # where the heat lands: [point, normal]


func _ready() -> void:
	collision_layer = 4; collision_mask = 3; floor_snap_length = .3; safe_margin = .02; motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .36; c.height = 1.8; cs.shape = c; cs.position.y = .95; add_child(cs)
	tilt = Node3D.new(); tilt.position.y = .95; add_child(tilt)
	rig = Rig.new(); rig.springy = true; rig.position.y = -.95; tilt.add_child(rig)
	cape = Cape.new(); add_child(cape); cape.process_mode = Node.PROCESS_MODE_DISABLED
	if local: _powers_fx()


## Rebuilds the body to match what is being worn.
func dress(p_look: Dictionary, body: String, suit: String, p_suited: bool, p_masked: bool) -> void:
	look = p_look; suit_id = suit; suited = p_suited; masked = p_masked
	var st := Rules.dyed(suit, p_look)
	if suited:
		rig.setup("h" + body, Parts.hero(look, st, masked)); rig.fist = .8
		cape.visible = st.get("cape", "none") != "none"
		if cape.visible: cape.setup(rig, st)
	else:
		var l := look.duplicate(true); l.extra = l.get("extra", []).duplicate()
		var spec := Parts.civilian(l)
		if masked: spec.append(["m_domino", Color(st.get("maskc", "123f4a"))])
		rig.setup("c" + body, spec); rig.fist = .2; cape.visible = false
	set_wear(Game.wear() if local and suited else 0.0)


func redress() -> void:
	dress(Game.s.look, Game.s.body, Game.s.suit, suited, masked)
	Net.redressed()
	Game.look_changed.emit()


func set_wear(v: float) -> void:
	rig.mat.set_shader_parameter("wear", v)


func max_hp() -> float: return Rules.max_hp(Game.level()) * Game.stat("tough", "hp")
func busy() -> bool: return frozen or (Game.hud != null and (Game.hud.modal or Game.hud.cool > 0.0))
func set_mode_walk() -> void: mode = WALK
func center_dist(p: Vector3) -> float: return chest().distance_to(p)
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func chest() -> Vector3: return global_position + Vector3(0, 1.3, 0)
func flying() -> bool: return mode == FLY
func shake(v: float) -> void:
	if eye and local: eye.shake(v); Game.rumble(v * .5, v, .12 + v * .15)


# ------------------------------------------------------------------ the mask rule
## Every use of a power goes through here. A pedestrian has to see it for the $20 to stick.
func power(id: String, sustained := false) -> void:
	used.emit(id)
	if not local or masked or indoors: return
	if sustained:
		if _use_t < float(Rules.bal().fine.recheck): return
	_use_t = 0.0
	if Game.crowd == null: return
	var w: Node3D = Game.crowd.witness(global_position + Vector3(0, 1.2, 0))
	var due := Rules.fine_due(false, 1 if w else 0, _seen_t)
	if due > 0:
		_seen_t = 0.0
		if Friends.forgives(): Game.say("Somebody saw that. Sgt. Rook tore up the ticket. Mask on!", "bad"); Sfx.play("fine"); Game.crowd.gasp(w); return
		Game.s.fines += 1
		Game.pay(-due, "Fine: powers without a mask")
		Game.say("Somebody saw that. $%d fine for using powers without a mask." % due, "bad")
		Sfx.play("fine")
		Game.crowd.gasp(w)


# ------------------------------------------------------------------ frame
func _physics_process(dt: float) -> void:
	_t += dt; slip = Vector3.ZERO; tilt.position = Vector3(0, .95, 0)
	_from = global_position if local else _cur; _cur = global_position; _fly_t += dt
	if mode != AIR or indoors: climb = Vector3.ZERO
	var a := (velocity - _v0) / maxf(dt, .001); _v0 = velocity; _acc = _acc.lerp((a * Basis(Vector3.UP, yaw)).limit_length(120.0), 1.0 - exp(-11.0 * dt))
	if not local: _puppet(dt); return
	for k: String in _cd.keys(): _cd[k] = maxf(_cd[k] - dt, 0.0)
	_seen_t += dt; _use_t += dt; _since_hit += dt; _hurt_t = maxf(_hurt_t - dt, 0.0); _land_t += dt; _jump_t += dt; _chain_t += dt; _dodge = maxf(_dodge - dt, 0.0)
	var h: Dictionary = Rules.bal().hero
	if mode != KO:
		if _since_hit > h.regen_delay and hp < max_hp(): hp = minf(hp + h.regen * dt, max_hp()); hp_changed.emit()
		if boost_k < .1 and beam == "": charge = minf(charge + 5.0 * dt, h.load_max)
	if act != "":
		act_t += dt / STRIKES[act][0] if STRIKES.has(act) else dt
		_strike_frame()
	var busy_now := busy()
	var mv := Vector2.ZERO
	if not busy_now and mode != KO:
		mv = Input.get_vector("left", "right", "fwd", "back")
		_buttons(dt)
		mv = _pace(dt, mv)
	else:
		_want = ""; _rush = false
		if not cruise: fast = false
	if frozen or indoors or mode == KO: cruise = false
	if indoors or mode == KO or (mode != FLY and _fly_t > .5): auto = {}
	blocking = not busy_now and Input.is_action_pressed("block") and not (Game.pad and mode == FLY) and held == null and carrying == null and mode != KO and not indoors
	_guard_t = _guard_t + dt if blocking else 0.0; _crit = maxf(_crit - dt, 0.0)
	match mode:
		WALK, AIR: _on_foot(dt, mv, busy_now)
		FLY: _in_air(dt, mv, busy_now)
		KO:
			velocity.x = move_toward(velocity.x, 0, 12 * dt); velocity.z = move_toward(velocity.z, 0, 12 * dt); velocity.y -= 24 * dt; move_and_slide(); _floor()
	_sustain(dt, busy_now)
	if _whirl > 0.0: _spin(dt)
	_near_t -= dt
	if _near_t < 0.0: _near_t = .12; _near = _look_for_grab()


## Run, supersonic and cruise, worked out from what is held, tapped twice or switched on.
func _pace(dt: float, mv: Vector2) -> Vector2:
	var down := Input.is_action_pressed("fast"); var tap := Input.is_action_just_pressed("fast"); var keys := not Game.pad and not Game.touch
	_fast_t += dt
	if tap:
		_rush = keys and _fast_t < .32; _fast_t = 0.0
	if not down: _rush = false
	if keys and Game.opts.get("run_toggle", false):
		if tap: fast = not fast or _rush
		if mv.length() < .1 and not cruise: fast = false
	elif cruise:
		if tap: fast = not fast or _rush
	else: fast = down
	if indoors: return mv
	if Input.is_action_just_pressed("cruise") and (not auto.is_empty() or (mode == FLY and not cruise and _ahead())): Sfx.play("tick")
	elif Input.is_action_just_pressed("cruise"):
		cruise = not cruise
		if not cruise: fast = down
		Sfx.play("tick")
	elif cruise and (Input.is_action_just_pressed("back") or Input.is_action_just_pressed("fwd")): cruise = false; fast = down
	if cruise: mv = Vector2(mv.x, -1.0).limit_length(1.0)
	return mv


## Somewhere marked and roughly in front of you: the cruise key flies there. Pressed again, it stops.
func _ahead() -> bool:
	var to := {}
	if Game.director.now and Game.director.tracking: to = {"name": Game.director.now.title(), "pos": Game.director.now.pos, "call": true}
	elif Game.s.way.has("x"): to = {"name": Game.s.way.name, "pos": Vector3(Game.s.way.x, 0, Game.s.way.z), "call": false}
	if to.is_empty() or (to.pos - global_position).normalized().dot(eye.forward()) < .5 or center_dist(to.pos) < 120.0: return false
	autopilot(to.name, to.pos, to.call); return true


func autopilot(nm: String, p: Vector3, call_ := false) -> void:
	if indoors or mode == KO: return
	if not suited: change()
	cruise = false; auto = {"name": nm, "pos": p, "call": call_}; _lift = 0.0
	if mode != FLY: take_off()
	if Game.bump("autopilots") == 1: Game.say("Autopilot to %s. Steer at any time to take over." % nm, "good")


## Up, over whatever is in the way, and down again near the end.
func _steer_home(dt: float) -> Vector3:
	if auto.call:
		if Game.director.now == null: auto = {}; return Vector3.ZERO
		auto.pos = Game.director.now.pos
	var p := global_position; var to: Vector3 = auto.pos - p; to.y = 0; var d := to.length()
	if d < 16.0: auto = {}; Sfx.play("good"); return Vector3.ZERO
	var f := to / d; var o := chest(); var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * minf(130.0, d) - Vector3(0, 4, 0), 1)); var near := 999.0
	if not hit.is_empty(): near = o.distance_to(hit.position); _lift += dt * 130.0
	else: _lift = maxf(_lift - dt * 22.0, 0.0)
	var high := Plan.ground(p.x, p.z) + clampf(d * .35, 12.0, 160.0) + _lift; var up := clampf((high - p.y) / 30.0, -.7, 1.0)
	eye.yaw = lerp_angle(eye.yaw, atan2(-f.x, -f.z), 1.0 - exp(-1.4 * dt)); eye.pitch = lerpf(eye.pitch, -.24, 1.0 - exp(-1.0 * dt))
	return (f * (minf(d / 110.0 + .15, 1.0) * clampf((near - 12.0) / 60.0, 0.0, 1.0)) + Vector3.UP * up).limit_length(1.0)


func _buttons(dt: float) -> void:
	if _jump_t > 9.0: _jump_t = 9.0
	if indoors:
		return
	_hop_t -= dt
	if Input.is_action_just_pressed("jump") or (_hop_t > 0.0 and mode == WALK):
		if mode == WALK and _coyote > 0.0:
			velocity.y = 7.6; mode = AIR; _jump_t = 0.0; _hop_t = 0.0; Sfx.play("hop"); emote = ""
		elif mode == AIR and climb == Vector3.ZERO:
			# at the end of a hop this is the next hop, pressed a moment early, and not a wish to fly
			var near := test_move(global_transform, Vector3(0, -.9, 0)) or global_position.y - Plan.ground(global_position.x, global_position.z) < .9
			if near and velocity.y < -2.0 and velocity.y > -11.0: _hop_t = .22
			else: take_off()
	if Input.is_action_just_pressed("fly"):
		if mode == FLY: mode = AIR; boost_k = 0.0
		else: take_off()
	_moves(dt)
	for q in ["next_power", "prev_power"]:
		if Input.is_action_just_pressed(q): _cycle(1 if q == "next_power" else -1)
	if Input.is_action_just_pressed("wave"): pick = "wave"; shockfront()
	if Input.is_action_just_pressed("slam"): pick = "slam"; cornerstone()
	if Input.is_action_just_pressed("whirl"): pick = "whirl"; whirlwind()
	if Input.is_action_just_pressed("flare"): pick = "flare"; sunflare()
	if Input.is_action_just_pressed("cast"):
		match pick:
			"wave": shockfront()
			"slam": cornerstone()
			"whirl": whirlwind()
			"flare": sunflare()
	if Input.is_action_just_pressed("sight"): blueprint()
	if Input.is_action_just_pressed("suit"): change()
	if Input.is_action_just_pressed("mask"): toggle_mask()


## Hits, grabs and dodges. A press during another move waits its turn for a moment instead of being lost.
func _moves(dt: float) -> void:
	for a: String in ["light", "heavy", "grab", "dodge"]:
		if not Input.is_action_just_pressed(a): continue
		if a == "dodge" and mode == FLY and Input.is_action_pressed("fwd") and Foe.nearest(global_position, 14.0) == null: continue      # that one breaks the sound barrier
		_want = a; _want_t = .32
	_punch_t = _punch_t + dt if Input.is_action_pressed("light") else 0.0
	if _want == "" and _punch_t > .4 and _chain_t < 1.2 and held == null and gripped == null and Foe.best(global_position, eye.forward(), 6.0) != null: _want = "light"; _want_t = .1      # hold to keep punching
	if _want == "": return
	_want_t -= dt; var now := false
	match _want:
		"light", "heavy": now = act == "" or act_t >= .72
		"grab": now = act == "" or act_t >= .6
		"dodge": now = _cd.get("dodge", 0.0) <= 0.0
	if now:
		var w := _want; _want = ""
		match w:
			"light": attack(false)
			"heavy": attack(true)
			"grab": grab()
			"dodge": dodge()
	elif _want_t <= 0.0: _want = ""


func _cycle(d: int) -> void:
	var have := CYCLE.filter(func(id: String) -> bool: return Game.tier(id) > 0)
	pick = have[posmod(have.find(pick) + d, have.size())]; Sfx.play("tick")


func ready_for(id: String, wait: float) -> bool:
	if _cd.get(id, 0.0) > 0.0: return false
	_cd[id] = wait
	return true


func spend(n: float) -> bool:
	if Game.style.over > 0.0: return true
	if charge < n:
		if _t > _load_warn: _load_warn = _t + 2.5; Game.say("Not enough Load. Land hits or keep moving to build it.", "note")
		return false
	charge -= n
	return true


# ------------------------------------------------------------------ moving
func _floor() -> bool:
	if indoors:
		velocity.y = maxf(velocity.y, 0.0)
		if room: global_position = room.keep_in(global_position)
		return true
	var g := Plan.ground(global_position.x, global_position.z)
	if global_position.y <= g + .02:
		global_position.y = g; velocity.y = maxf(velocity.y, 0.0)
		return true
	return is_on_floor() and velocity.y <= .1


## Speeds up quickly and settles gently: a push that shrinks as the wanted speed gets near.
static func toward(v: Vector3, want: Vector3, base: float, k: float, dt: float) -> Vector3: return v.move_toward(want, (base + k * v.distance_to(want)) * dt)


## Swings the way you are going round toward the way you want to go, without losing speed. rate is in radians a second.
static func steer(v: Vector3, want: Vector3, rate: float, dt: float) -> Vector3:
	var l := v.length(); var w := want.length()
	if l < 4.0 or w < .5: return v
	var a := v.angle_to(want)
	if a < .004 or a > 1.95: return v
	var ax := v.cross(want); if ax.length_squared() < .000001: return v
	return v.rotated(ax.normalized(), minf(a, rate * dt))


## Tips the body toward a pitch and a roll on a soft spring, so it overshoots a touch and settles.
func _sway(dt: float, x: float, z: float, w := 10.5) -> void:
	var at := Vector2(tilt.rotation.x, tilt.rotation.z); var to := Vector2(x, z); var n := clampi(ceili(dt * 60.0), 1, 6); var h := minf(dt, .1) / n
	for i in n: _tv += ((to - at) * w * w - _tv * 1.45 * w) * h; at += _tv * h
	tilt.rotation = Vector3(at.x, 0, at.y)


func _on_foot(dt: float, mv: Vector2, busy_now: bool) -> void:
	var h: Dictionary = Rules.bal().hero
	var bs := eye.flat() if eye else Basis()
	var dir := bs * Vector3(mv.x, 0, mv.y)
	var quick := not busy_now and fast and dir.length() > .1 and not indoors and carrying == null and (held == null or not held.is_car())
	var super_ := quick and (masked or suited or _rush)      # with your face showing it is an ordinary run, unless you tap twice and mean it
	if climb != Vector3.ZERO and _climb(dt, mv, super_): return
	var top: float = h.superspeed * Game.stat("flight", "speed") if super_ else 10.4 if quick else (6.6 if not indoors else 3.8)
	if held or carrying or gripped: top = minf(top, 5.5)
	if blocking: top = 2.2
	if act != "" and act != "throw": top *= .12
	if bracing > .1: top = 0.0
	if super_: power("speed", true)
	var target := dir * top; var flat := Vector3(velocity.x, 0, velocity.z); var sp0 := flat.length()
	if _dodge > 0.0: flat = flat.move_toward(_dodge_dir * 22.0, 400.0 * dt)
	elif mode == AIR: flat = toward(flat, target, 5.0, 3.0, dt)
	else:
		if super_: flat = steer(flat, target, 5.2, dt); flat = toward(flat, target, 26.0, 2.6, dt)
		elif sp0 > 11.0: flat = toward(flat, target, 30.0, 2.4, dt)                         # coming down out of a super run takes a few strides
		else: flat = toward(flat, target, 16.0, 17.0 if act != "" or indoors else 9.5, dt)
	velocity.x = flat.x; velocity.z = flat.z
	_skid = move_toward(_skid, 1.0 if mode == WALK and sp0 > 12.0 and target.length() < sp0 * .4 and _dodge <= 0.0 and act == "" else 0.0, dt * (9.0 if sp0 > 9.0 else 5.0))
	if _skid > .5 and randf() < dt * 30.0: Game.fx.puff(global_position + flat.normalized() * .5, 1, Color("efe6d6"), .45, 2.4)
	if act in ["jab", "cross", "kick", "upper", "heavy"] and is_instance_valid(_target): _lunge(dt, 1.35)
	if mode == AIR and velocity.y > 2.8 and _jump_t < .5 and not Input.is_action_pressed("jump") and local and not _slam: velocity.y = move_toward(velocity.y, 2.8, 60.0 * dt)      # let go early for a small hop
	velocity.y -= (22.0 if velocity.y > 0.0 or _slam else 27.0) * dt
	var fell := -velocity.y; var into := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	var was := mode
	if _floor():
		if was == AIR: _touch_down(fell if not Plan.is_water(global_position.x, global_position.z) else 0.0)
		mode = WALK; _coyote = .12
		velocity.y = minf(velocity.y, 0.0)
	else:
		_coyote -= dt
		if _coyote <= 0.0: mode = AIR
	if super_ and into.length() > 14.0 and is_on_wall() and absf(get_wall_normal().y) < .25 and into.normalized().dot(-get_wall_normal()) > .55 and act == "" and _start_climb(get_wall_normal()): return
	if dir.length() > .1 and act == "" and not frozen: _face(dir, dt, lerpf(13.0, 8.0, clampf(sp0 / 30.0, 0, 1)))
	elif act != "" and is_instance_valid(_target): _face(_target.global_position - global_position, dt, 24.0)
	elif blocking and eye: _face(eye.forward(), dt, 14.0)
	_sway(dt, clampf(_acc.z * .0052, -.30, .24) if mode == WALK else clampf(-velocity.y * .006, -.12, .14), clampf(-_acc.x * .0065, -.34, .34)); bank = 0.0; boost_k = move_toward(boost_k, 0, dt * 3)
	if super_:
		_streak(dt)
		if Plan.is_water(global_position.x, global_position.z) and flat.length() > 18.0:
			global_position.y = maxf(global_position.y, Plan.SEA + .05); velocity.y = 0; mode = WALK       # fast enough to run on it
			if randf() < dt * 24: Game.fx.spray(global_position, .8)
		elif randf() < dt * 20: Game.fx.puff(global_position + Vector3(0, .1, 0), 2, Color("efe6d6"), .5, 2.0)
	if global_position.y < Plan.SEA - .5 and not indoors and Plan.is_water(global_position.x, global_position.z) and velocity.y < -4: velocity.y = -4
	_shove = _shove + dt if mode == WALK and dir.length() > .3 and act == "" and not super_ and is_on_wall() and dir.dot(-get_wall_normal()) > .5 else 0.0
	if _shove > .10: _shove = 0.0; _vault(dir)
	_wedge = _wedge + dt if mode == AIR and velocity.y < -5.0 and global_position.distance_squared_to(_from) < .0004 else 0.0
	if _wedge > .25: _wedge = 0.0; _pop_out()
	_look_down(dt, dir.length() > .1)


## Walking into something waist high means over it, not stopped by it.
var _shove := 0.0
func _vault(dir: Vector3) -> void:
	var f := Vector3(dir.x, 0, dir.z).normalized(); var p := global_position; var sp := get_world_3d().direct_space_state
	if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.3, 0), p + Vector3(0, 2.3, 0) + f * 1.5, 1)).is_empty(): return
	var top := 0.0
	for d: float in [.55, .8, 1.1]: var q := p + f * d + Vector3(0, 2.3, 0); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q, q - Vector3(0, 2.2, 0), 1)); if not hit.is_empty(): top = maxf(top, hit.position.y - p.y)
	if top < .2 or top > 1.75: return
	velocity = f * 6.5 + Vector3(0, sqrt(44.0 * (top + .3)), 0); mode = AIR; _jump_t = 1.0; _coyote = 0.0; Sfx.play("hop"); emote = ""


## Caught between things with nothing underfoot: put back on the nearest bit of open floor.
var _wedge := 0.0
func _pop_out() -> void:
	velocity = Vector3.ZERO; var sp := get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = .4; s.height = 1.8; q.shape = s; q.collision_mask = 3
	for r: float in [.5, 1.0, 1.7, 2.6, 4.0]:
		for i in 12:
			for up: float in [.1, 1.4, 2.6]:
				var p := global_position + Vector3(r, up, 0).rotated(Vector3.UP, i * TAU / 12.0); q.transform = Transform3D(Basis(), p + Vector3(0, .98, 0))
				if sp.intersect_shape(q, 1).is_empty() and sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.6, 0), p + Vector3(0, 1.6, 0), 1)).is_empty(): global_position = p; reset_physics_interpolation(); return
	global_position = Director.street(global_position) + Vector3(0, .1, 0)


# ------------------------------------------------------------------ straight up the side of a building
func _start_climb(n: Vector3) -> bool:
	n = Vector3(n.x, 0, n.z).normalized(); var o := global_position + Vector3(0, 3.2, 0)
	if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - n * 1.6, 1)).is_empty(): return false       # a kerb, a bench, a low wall
	climb = n; mode = AIR; velocity = Vector3(0, 26.0, 0); _acc = Vector3.ZERO; Game.fx.puff(global_position - n * .3, 6, Color("efe6d6"), .6, 3.0); Sfx.play("dash"); if Game.bump("wallruns") == 1: Game.say("Running up a wall! Keep holding run. Jump to leap off.", "note")
	return true


## Returns false once the wall has been let go of.
func _climb(dt: float, mv: Vector2, going: bool) -> bool:
	var n := climb; var sp := get_world_3d().direct_space_state; var o := chest(); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - n * 1.7, 1))
	if Input.is_action_just_pressed("jump") and local and not busy():
		climb = Vector3.ZERO; velocity = n * 11.0 + Vector3(0, 12.0, 0); yaw = atan2(-n.x, -n.z); rotation.y = yaw; _jump_t = 0.0; Sfx.play("hop"); Game.fx.ring(o - n * .5, 2.2, Color("fffaf0"), n, .3); return false
	if hit.is_empty():
		climb = Vector3.ZERO; velocity = -n * 8.0 + Vector3(0, 7.5, 0); _jump_t = 9.0; Sfx.play("hop"); return false                       # over the top
	if not going or mv.y > -.2 or act != "" or mode == KO: climb = Vector3.ZERO; velocity = n * 2.0 + Vector3(0, maxf(velocity.y * .4, 0), 0); return false
	if absf(hit.normal.y) < .3: climb = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
	var top: float = float(Rules.bal().hero.superspeed) * Game.stat("flight", "speed"); var side := climb.cross(Vector3.UP)
	velocity = toward(velocity, Vector3(0, top, 0) + side * -mv.x * top * .5 - climb * 5.0, 20.0, 3.0, dt); power("speed", true); move_and_slide()
	yaw = lerp_angle(yaw, atan2(climb.x, climb.z), 1.0 - exp(-16.0 * dt)); rotation.y = yaw; _sway(dt, PI * .5, clampf(mv.x * .35, -.4, .4), 15.0); mode = AIR; _streak(dt)
	if randf() < dt * 24.0: Game.fx.puff(global_position - climb * .3, 1, Color("efe6d6"), .45, 2.0)
	return true


## Is this the edge of a roof? Checked now and then, and only while standing still.
var _look_t := 0.0
func _look_down(dt: float, moving: bool) -> void:
	_calm = 0.0 if moving or mode != WALK or act != "" or blocking or beam != "" or held or carrying or gripped else _calm + dt; _look_t -= dt
	if _calm < .45: _edge = false; _perch_t = 0.0; return
	if _look_t > 0.0: return
	_look_t = .3; _edge = false
	if indoors or global_position.y - Plan.ground(global_position.x, global_position.z) < 8.0: return
	var o := global_position + fwd() * 1.25 + Vector3(0, 1.4, 0); var sp := get_world_3d().direct_space_state
	_edge = sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), o, 1)).is_empty() and sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3(0, 6.0, 0), 1)).is_empty()


func take_off() -> void:
	if indoors or mode == KO: return
	mode = FLY; power("flight"); boost_k = 0.0; _fly_t = 0.0; climb = Vector3.ZERO
	if velocity.y < 6.0: velocity.y = 9.0
	Game.fx.ring(global_position + Vector3(0, .1, 0), 3.0); Game.fx.flare(global_position, Vector3.UP, 4.5, 1.4, .5, ["fffaf0", "fffaf0", "ffffff"], .4); Sfx.play("takeoff")
	if global_position.y - Plan.ground(global_position.x, global_position.z) < 3.0: Game.fx.dust(global_position, 3.0)


var _brake := 0.0            # pulling up out of fast flight
func _in_air(dt: float, mv: Vector2, busy_now: bool) -> void:
	var h: Dictionary = Rules.bal().hero
	var f := eye.forward(); var right := eye.flat().x
	var ahead := f
	if f.y < 0.0 and mv.y < 0.0 and not (busy_now or Input.is_action_pressed("sink")):
		# looking slightly down near the street skims along it; look well down, or sink, to land
		var up := global_position.y - Plan.ground(global_position.x, global_position.z)
		ahead.y *= lerpf(smoothstep(1.5, 11.0, up), 1.0, smoothstep(.34, .56, -f.y))
	var dir := ahead * -mv.y + right * mv.x
	if not busy_now:
		dir.y += (1.0 if Input.is_action_pressed("jump") else 0.0) - Input.get_action_strength("sink")
	dir = dir.limit_length(1.0)
	if not auto.is_empty():
		if dir.length() > .3 or act != "" or blocking or bracing > .1 or Input.is_action_pressed("dodge"): auto = {}
		else: dir = _steer_home(dt)
	var quick := fast or not auto.is_empty()
	var mul := Game.stat("flight", "speed")
	var top: float = (h.fly_fast if quick else h.fly) * mul
	if held and held.is_car(): top = minf(top, 46.0 * mul)
	if carrying: top = minf(top, 40.0)
	if blocking: top *= .3
	if act != "" and act != "throw": top *= .2
	if bracing > .1: top = 0.0
	var boosting := not busy_now and (Input.is_action_pressed("dodge") or _rush) and mv.y < -.3 and carrying == null and held == null and _dodge <= 0.0 and act == ""
	if boosting and boost_k < .05 and charge < 8.0: boosting = false
	if boosting and charge > 0.0:
		if boost_k < .05:
			Game.fx.sonic(self, chest(), f, colours()); Game.fx.word("sonic", global_position - f * 3.0, 1.5); Sfx.play("sonic"); shake(.6); Game.crowd_look(global_position); if eye: eye.kick(.9)
		boost_k = move_toward(boost_k, 1.0, dt * 3.5); charge -= h.boost_cost * dt * (.7 if Game.tier("flight") >= 3 else 1.0)
	else: boost_k = move_toward(boost_k, 0.0, dt * 1.6)
	top = lerpf(top, h.boost * mul, boost_k)
	if boost_k > .3: dir = (f + right * mv.x * .35).normalized()
	power("flight", true); _km += velocity.length() * dt
	if _km > 1000.0: _km -= 1000.0; if local: Game.bump("km")
	if _dodge > 0.0: velocity = velocity.move_toward(_dodge_dir * 46.0, 700.0 * dt)
	elif boost_k > .1: velocity = steer(velocity, dir, 2.6, dt).move_toward(dir * top, 260.0 * dt)
	elif dir.length() < .1: velocity = toward(velocity, Vector3.ZERO, 12.0, 2.7, dt)
	else: velocity = toward(steer(velocity, dir, lerpf(6.0, 3.2, clampf(velocity.length() / 80.0, 0, 1)), dt), dir * top, 14.0, 1.9 if quick else 3.0, dt)
	if act != "" and is_instance_valid(_target): _lunge(dt, 1.35)
	var before := velocity
	move_and_slide()
	# smacking a wall at speed is a story for the paper
	if get_slide_collision_count() > 0 and before.length() > 60.0:
		var n := get_slide_collision(0).get_normal()
		if before.normalized().dot(n) < -.6:
			Game.fx.puff(global_position + Vector3(0, 1, 0), 14, Color("d8cfc4"), 1.0, 7.0); Game.fx.word("land", global_position + n * 2, 1.4); Game.fx.mark(global_position + Vector3(0, 1, 0) - n * .36, n, 2.4, ["6a6280", "2b2440"], 14.0); Game.fx.ring(chest(), 5.0, Color("fffaf0"), n); Game.fx.chunks(chest() + n, Fx.much(14), Color("b9ad9c"), .24, 9.0); shake(.8); Sfx.play("crash"); velocity = n * 9.0; boost_k = 0.0; charge = minf(charge + 10, h.load_max)
	var g := Plan.ground(global_position.x, global_position.z)
	var water := Plan.is_water(global_position.x, global_position.z)
	if water and global_position.y < Plan.SEA + .6: global_position.y = Plan.SEA + .6; velocity.y = maxf(velocity.y, 0)
	if water and global_position.y < Plan.SEA + 7 and velocity.length() > 30.0 and randf() < dt * 30: Game.fx.spray(global_position - velocity * .02, clampf(velocity.length() / 60.0, .7, 2.0))
	var down := before.y
	if _floor() and (dir.y < -.2 or velocity.length() < 5.0) and not water:
		mode = WALK; cruise = false; _touch_down(-down); return
	var sp := velocity.length(); var vd := velocity
	if act != "" and is_instance_valid(_target): _face(_target.global_position - global_position, dt, 24.0)
	elif sp > 3.0 and Vector2(vd.x, vd.z).length() > 1.5:
		var y0 := yaw; _face(vd, dt, 9.0)
		bank = lerpf(bank, clampf(wrapf(yaw - y0, -PI, PI) / maxf(dt, .001) * .62, -1.25, 1.25), 1.0 - exp(-4.5 * dt))
	else: _face(f, dt, 5.0); bank = lerpf(bank, 0.0, 1.0 - exp(-5.0 * dt))
	# lean into it: upright when hovering, flat out when fast
	var lean := smoothstep(5.0, 32.0, sp)
	if act != "" or (held and held.is_car() and sp < 30.0) or blocking: lean *= .25
	if carrying: lean *= .45
	var rise := asin(clampf(vd.y / maxf(sp, .1), -1, 1))
	_brake = lerpf(_brake, clampf((_acc.z - 22.0) / 46.0, 0, 1) * smoothstep(7.0, 16.0, sp) * (1.0 - boost_k), 1.0 - exp(-9.0 * dt)); lean *= 1.0 - _brake * .85
	_sway(dt, (lerpf(0.0, -PI * .5 + rise, lean) if lean > .02 else 0.0) + _brake * .42 + clampf(_acc.z * .003, -.14, .16) * (1.0 - lean), bank * .85 * lean + clampf(-_acc.x * .006, -.30, .30) * (1.0 - lean), 8.5)
	_streak(dt)
	_wind = clampf(sp / 170.0, 0, 1)


func _touch_down(speed: float) -> void:
	_tv = Vector2(-clampf(speed * .10, 0, 3.0), 0); boost_k = 0.0; bank = 0.0; _dipv = -clampf(speed * .17, 0, 3.4)
	if _slam: tilt.rotation = Vector3.ZERO; _tv = Vector2.ZERO; _slam_hit(); return
	if speed > 26.0:
		_land_t = 0.0; shake(.6); Sfx.play("land"); Game.fx.word("land", global_position + Vector3(0, 1.8, 0) + fwd(), 1.0)
		Game.fx.quake(global_position, 6.0 + clampf(speed - 26.0, 0, 60) * .05, ["8d7fa8", "e6dccb", "fffaf0"], Plan.in_city(global_position) and global_position.y < 1.0); if eye: eye.kick(.6)
		velocity *= .15; act = ""; tilt.rotation = Vector3.ZERO; _tv = Vector2.ZERO
	elif speed > 6.0: Game.fx.dust(global_position, 1.6, Color("efe6d6"), 12); Sfx.play("step")
	Game.bump("landings")


func _face(d: Vector3, dt: float, rate: float) -> void:
	if Vector2(d.x, d.z).length() < .01: return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt)); rotation.y = yaw


func dodge() -> void:
	if not ready_for("dodge", .55) or carrying: return
	var mv := Input.get_vector("left", "right", "fwd", "back")
	var d := eye.flat() * Vector3(mv.x, 0, mv.y)
	if d.length() < .2: d = eye.flat() * Vector3(1 if randf() < .5 else -1, 0, 0)
	_dodge_dir = d.normalized(); _dodge = .24; act = ""; Sfx.play("dash"); Game.fx.puff(global_position + Vector3(0, .4, 0), 5, Color("efe6d6"), .45, 3.0); _ghost_t = 0.0; var side := _dodge_dir * Basis(Vector3.UP, yaw); _tv += Vector2(side.z * 5.0, -side.x * 7.0)


# ------------------------------------------------------------------ fighting
func attack(heavy: bool) -> void:
	if carrying: Game.say("Your hands are full. Set them down somewhere safe first.", "note"); return
	if act != "" and act_t < .72: return
	if gripped or (held and (heavy or not held.is_long())): _start("throw"); power("strength"); return
	if held: _start("swing"); power("strength"); Sfx.play("swing"); return
	var aim := eye.forward(); var mv := Input.get_vector("left", "right", "fwd", "back")
	if mv.length() > .3 and mode != FLY: aim = eye.flat() * Vector3(mv.x, 0, mv.y)
	_target = Foe.best(global_position, aim, 15.0 if mode == FLY or suited else 6.0)
	if Game.traffic and suited and _target == null: _target = Game.traffic.fleeing(chest(), 16.0)
	if _target == null: _target = Game.traffic.smashable(chest(), fwd(), 3.0) if Game.traffic else null
	if heavy: _start("heavy"); power("strength")
	else:
		if _chain_t > 1.0: _chain = 0
		_start(CHAIN[_chain % 4]); _chain += 1
		if _target: power("strength")
	_chain_t = 0.0


func _start(a: String) -> void:
	act = a; act_t = 0.0; _act_hit = false; emote = ""
	if local: Net.acted(a)
	if a in CHAIN or a == "heavy": Sfx.play("swish")


## Slides into punching range.
func _lunge(dt: float, gap: float) -> void:
	if act_t > .5: return
	var tp: Vector3 = _target.center() if _target is Foe else _target.global_position
	if _target is Foe: gap += _target.reach - .45
	var to := tp - Vector3(0, 1.0 if mode != FLY else 1.0, 0) - global_position
	if mode != FLY: to.y = 0.0
	var d := to.length()
	var drift := Vector3.ZERO
	if _target is Car: gap += _target.size.z * .28; drift = _target.fwd() * _target.speed      # keeps pace with a moving car
	if d > gap: velocity = to / d * minf((d - gap) / maxf(dt, .001), 48.0) + drift
	else: velocity = Vector3.ZERO if mode == FLY else Vector3(0, velocity.y, 0)


func _strike_frame() -> void:
	if not STRIKES.has(act): return
	if not _act_hit and act_t >= STRIKES[act][1]:
		_act_hit = true
		match act:
			"throw": _let_fly()
			"swing": _swing_hit()
			"clap": pass
			_: _punch()
	if act_t >= 1.0: act = ""; _target = null


func dmg(base: float) -> float:
	return Rules.damage(base, Game.level()) * Game.stat("strength", "damage") * (1.6 if Game.style.over > 0.0 else 1.0)


func _punch() -> void:
	var heavy := act == "heavy" or act == "upper"
	var p := chest() + fwd() * 1.0
	var f: Foe = _target if is_instance_valid(_target) and _target is Foe and not _target.down else null
	if f and f.center().distance_to(chest()) > 2.6 + f.reach: f = null
	if f == null: f = Foe.best(global_position, fwd(), 2.6)
	if f:
		var push := (f.global_position - global_position); push.y = 0; push = push.normalized()
		push = push * (17.0 if act == "heavy" else 7.0 if act == "upper" else 2.6) + Vector3(0, 5.0 if act == "heavy" else 8.5 if act == "upper" else .6, 0)
		var sp := clampf(velocity.length() / 60.0, 0, 1)
		if _crit > 0.0: _crit = 0.0; sp += 1.0; heavy = true; push = push * 1.6 + Vector3(0, 3, 0)
		if f.hit(dmg(Rules.bal().hero["heavy" if act == "heavy" else "light"]) * (1.5 if act == "upper" else 1.0) * (1.0 + sp), push, heavy, "punch"):
			_landed(f.center(), heavy, f.metal)
		return
	var c: Node = _target if is_instance_valid(_target) and not _target is Foe else (Game.traffic.smashable(chest(), fwd(), 3.0) if Game.traffic else null)
	if c and heavy:
		c.smash(fwd() * 14.0 + Vector3(0, 6, 0), Game.stat("strength", "damage")); _landed(p, true, true)


func _landed(p: Vector3, heavy: bool, metal := false) -> void:
	charge = minf(charge + (9.0 if heavy else 5.0), Rules.bal().hero.load_max)
	if heavy:
		Game.fx.word("metal" if metal else "heavy", p + Vector3(0, 1.35, 0), 1.25, true); Game.fx.hit(p, 1.9, Fx.STEEL if metal else Fx.HOT, metal); Game.fx.puff(p, Fx.much(6), Color("fff3dc"), .4, 6.0); shake(.55); eye.impact(1.0, p); Game.hitstop(.085); Sfx.play("hit_heavy")
	else:
		Game.fx.word("metal" if metal else "light", p + Vector3(randf_range(-.5, .5), 1.1, 0), .8, true); Game.fx.hit(p, 1.0, Fx.STEEL if metal else Fx.HOT, metal); eye.kick(.3); shake(.2); Game.hitstop(.035); Sfx.play("clank" if metal else "hit")


func _locked(id: String) -> bool:
	if Game.tier(id) > 0: return false
	Game.say("%s is not unlocked yet. Learn it on your phone under Powers." % Rules.bal().powers[id].name, "note"); return true


## The guard went up at the very last moment: whatever came in goes back out.
func _parry(from: Vector3) -> void:
	_guard_t = 0.0; charge = minf(charge + 22.0, Rules.bal().hero.load_max); var d := (from - chest()).normalized(); var p := chest() + d * .8
	var f := Foe.best(global_position, d, 45.0); Game.fx.say_burst("DENIED!", p + Vector3(0, 1.0, 0), 1.0); Game.fx.hit(p, 1.6, Fx.STEEL, true); Game.fx.ring(p, 3.0, Color("fffaf0"), d, .35); shake(.35); eye.kick(.5); Sfx.play("clank"); Game.rumble(.4, .7, .15); Game.slowmo(.25, .28)
	if f:
		var close_ := f.center().distance_to(chest()) < 5.0 + f.reach
		if not close_: Game.fx.flare(p, (f.center() - p).normalized(), p.distance_to(f.center()), .08, .2, Fx.STEEL, .18)
		f.hit(dmg(16.0), Vector3(d.x, 0, d.z).normalized() * (15.0 if close_ else 4.0) + Vector3(0, 6.0 if close_ else 1.0, 0), close_, "parry")
	if Game.bump("parries") == 1: Game.say("Perfect guard! Raise your guard just as a blow lands and it goes back to them.", "good")


## Something went through the space you were in a moment ago.
func near_miss() -> void:
	if not local or _cd.get("ace", 0.0) > 0.0: return
	_cd["ace"] = 1.4; _crit = 1.8; charge = minf(charge + 18.0, Rules.bal().hero.load_max); Game.fx.say_burst(["TOO SLOW!", "MISSED!", "NOPE!"][randi() % 3], chest() + Vector3(0, 1.4, 0), .9); Game.fx.bubble(chest(), 3.2, "c88ad0", .4); eye.kick(.4); Sfx.play("dash"); Game.slowmo(.3, .7)
	if Game.bump("aces") == 1: Game.say("Perfect dodge! Time slows, and your next blow lands twice as hard.", "good")


## The last one goes down in slow motion, seen from the side.
func finisher(f: Foe) -> void:
	if not local or indoors or mode == KO or f.center().distance_to(chest()) > 16.0 or Net.online() or Game.quiet or not Game.opts.get("slowmo", true): return
	eye.last_look(f); Game.slowmo(.2, 1.1)


func whirlwind() -> void:
	if indoors or carrying or held or gripped or _whirl > 0.0 or _locked("whirl"): return
	if not ready_for("whirl", 1.2) or not spend(Rules.bal().hero.whirl_cost): return
	_whirl = Game.stat("whirl", "time"); _whirl_t = 0.0; act = ""; emote = ""; power("whirl"); Net.acted("whirl"); Sfx.play("takeoff"); shake(.3); if Game.crowd: Game.crowd.scare(global_position, 14.0)


func _spin(dt: float) -> void:
	_whirl -= dt; _whirl_t -= dt; rig.rotation.y = wrapf(rig.rotation.y + dt * 27.0, -PI, PI) if _whirl > 0.0 else 0.0
	if _whirl_t > 0.0 and _whirl > 0.0: return
	var last := _whirl <= 0.0; _whirl_t = .15; var p := global_position; var reach := Game.stat("whirl", "reach") if local else 8.0; var low := p.y - Plan.ground(p.x, p.z) < 2.0
	Game.fx.flare(p - Vector3(0, .6, 0), Vector3.UP, 4.2 + reach * .35, .8, reach * (.7 if last else .34), ["8fdbe0", "c8f0f4", "ffffff"], .34); Game.fx.ring(p + Vector3(0, randf_range(.2, 4.8), 0), reach * randf_range(.35, .8), Color("fffaf0") if randf() < .5 else Color("8fdbe0"), Vector3.UP, .3, .10)
	if low and randf() < .6: Game.fx.puff(p + Vector3(randf_range(-2, 2), .2, randf_range(-2, 2)), 2, Color("e6dccb"), .7, 5.0)
	if low and randf() < .35: Game.fx.chunks(p, 3, Color("8d8794"), .16, 9.0)
	if last: Game.fx.ring(p + Vector3(0, .6, 0), reach * 1.3, Color("fffaf0"), Vector3.UP, .4, .16); Game.fx.word("WHOOOSH!", p + Vector3(0, 3.0, 0), 1.4); Sfx.play("clap"); shake(.6)
	if not local: return
	var pw := Game.stat("whirl", "power")
	for e: Foe in Foe.all.duplicate():
		var to := e.center() - chest(); var d := to.length(); var out := Vector3(to.x, 0, to.z).normalized()
		if e.down or d > reach + e.reach: continue
		if last: e.hit(dmg(Rules.bal().hero.whirl) * pw * 2.5, out * (17.0 + 3.0 * pw) + Vector3(0, 7, 0), true, "whirl")
		else: e.hit(dmg(Rules.bal().hero.whirl) * pw * .42, Vector3.UP.cross(out) * 11.0 - out * clampf(d - 2.0, 0.0, 6.0) * 1.9 + Vector3(0, 4.6, 0), true, "spin")
	if last:
		if Game.traffic and Game.tier("whirl") >= 3: Game.traffic.quake(p, reach * .8, pw * .8)
		if Game.director: Game.director.gust(chest(), fwd(), reach)


func sunflare() -> void:
	if indoors or carrying or held or gripped or act == "flare" or _locked("flare"): return
	if not ready_for("flare", 1.8) or not spend(Rules.bal().hero.flare_cost): return
	_start("flare"); power("flare"); Sfx.play("sight"); Game.fx.facing(Fx.LINES, chest(), 5.0, ["ffd23f", "fffaf0"], .3, true, 0.0)
	await get_tree().create_timer(.28).timeout
	if mode == KO: return
	_sunburst(); Net.acted("burst"); var reach := Game.stat("flare", "reach"); var pw := Game.stat("flare", "power"); var secs := Game.stat("flare", "stun"); shake(.6); eye.impact(1.0, chest())
	for e: Foe in Foe.all.duplicate():
		if e.down or e.center().distance_to(chest()) > reach + e.reach: continue
		var to := e.center() - chest(); to.y = 0
		e.hit(dmg(Rules.bal().hero.flare) * pw * (2.4 if e.metal else 1.0), to.normalized() * 3.0, false, "flare"); e.daze(secs)
	if Game.crowd: Game.crowd.wow(global_position, 30.0)


func _sunburst() -> void:
	var p := chest(); var reach := Game.stat("flare", "reach") if local else 16.0; Sfx.at("sonic", p); Game.fx.word("FWA-SHOOM!", p + Vector3(0, 2.4, 0), 1.5)
	Game.fx.bubble(p, reach * .9, "fff3b0", .5); Game.fx.bubble(p, reach * .45, "ffd23f", .35); Game.fx.facing(Fx.STAR, p, 6.5, ["ff9a2a", "ffd23f", "fffbe6"], .34, true, 0.0); Game.fx.facing(Fx.LINES, p, 13.0, ["fffbe6", "ffd23f"], .5, true, 0.0); Game.fx.glints(p, 14, 5.0, ["ffd23f", "fff3b0", "ffffff"], .6); Game.fx.ring(p, reach, Color("ffd23f"), Vector3.UP, .5, .12)


func shockfront() -> void:
	if carrying or held or gripped or act == "clap": return
	if not ready_for("wave", 1.1) or not spend(Rules.bal().hero.wave_cost): return
	_start("clap"); power("wave"); Sfx.play("clap")
	var f := eye.forward()
	if mode != FLY: f.y = clampf(f.y, -.05, .5)
	f = f.normalized(); yaw = atan2(-f.x, -f.z); rotation.y = yaw
	await get_tree().create_timer(.2).timeout
	var o := chest() + f * .8; var reach := Game.stat("wave", "reach"); var pw := Game.stat("wave", "power")
	shake(.5); Game.fx.word("KRA-WOOM!", o + f * 3.0 + Vector3(0, 2.2, 0), 1.3)
	for i in 4:
		Game.fx.ring(o + f * (1.5 + i * reach * .22), 2.0 + i * 1.7, Color("fffaf0") if i % 2 == 0 else Color("8fdbe0"), f, .30 + i * .07, .16)
	Game.fx.flare(o, f, reach * .95, .5, reach * .36, ["8fdbe0", "c8f0f4", "ffffff"], .55); Game.fx.facing(Fx.STAR, o, 1.9, ["3f9fd0", "a6e4f4", "ffffff"], .22); Game.fx.bubble(o + f * 1.5, 5.0, "dff6fb", .4)
	Game.fx.sparks(o, Fx.much(22), reach * 2.2, Color("fffaf0"), f, 24.0); if o.y - Plan.ground(o.x, o.z) < 3.0: Game.fx.dust(global_position + Vector3(f.x, 0, f.z) * 3.0, 4.5)
	eye.kick(.7)
	for e: Foe in Foe.all.duplicate():
		var to := e.center() - o; var d := to.length()
		if e.down or d > reach or (d > 2.0 and to.normalized().dot(f) < .72): continue
		e.hit(dmg(Rules.bal().hero.wave) * pw * lerpf(1.0, .55, d / reach), f * (15.0 + 5.0 * pw) + Vector3(0, 6, 0), true, "wave")
	if Game.traffic: Game.traffic.gust(o, f, reach, pw)
	if Game.director: Game.director.gust(o, f, reach)


func cornerstone() -> void:
	if indoors or carrying or held or gripped: return
	if not ready_for("slam", 1.4) or not spend(Rules.bal().hero.slam_cost): return
	power("slam"); _slam = true; act = ""
	if mode == WALK: velocity.y = 15.0; mode = AIR; _coyote = 0; Sfx.play("takeoff"); await get_tree().create_timer(.42).timeout
	if mode == KO: return
	mode = AIR; velocity = Vector3(velocity.x * .2, -78.0, velocity.z * .2) + fwd() * 6.0; Sfx.play("dive"); Game.fx.bubble(chest(), 3.5, "fffaf0", .3); Game.fx.ring(chest(), 4.0, Color("ffd23f"), Vector3.UP, .35)


func _slam_hit() -> void:
	_slam = false; _land_t = 0.0; velocity = Vector3.ZERO
	var reach := Game.stat("slam", "reach"); var pw := Game.stat("slam", "power"); var p := global_position
	Game.fx.word("GA-THOOM!", p + Vector3(0, 2.4, 0), 1.8); Game.fx.quake(p, reach, ["f2703a", "ffd23f", "fff8d8"])
	Game.fx.facing(Fx.STAR, p + Vector3(0, 1, 0), 4.0, Fx.HOT, .3, false, 0.0); Game.fx.bubble(p, reach * .7, "ffd23f", .4); shake(1.0); eye.impact(1.0, p + Vector3(0, 1, 0)); Sfx.play("slam")
	for e: Foe in Foe.all.duplicate():
		var to := e.global_position - p; var d := to.length()
		if e.down or d > reach + e.reach: continue
		to.y = 0
		e.hit(dmg(Rules.bal().hero.slam) * pw * lerpf(1.0, .5, d / reach), to.normalized() * 11.0 + Vector3(0, 9, 0), true, "slam")
	if Game.traffic: Game.traffic.quake(p, reach, pw)
	if Game.crowd: Game.crowd.scare(p, reach + 14.0)


# ------------------------------------------------------------------ eyes, breath, x-ray
func _powers_fx() -> void:
	for i in 2:
		var b := Fx.Beam.new(Fx.HOT); add_child(b); _beams.append(b)
		var g := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); g.mesh = q; var m := Fx.ink_of(["ff5a2a", "ff9a2a", "fffbe6"]); m.set_shader_parameter("kind", Fx.GLINT); m.set_shader_parameter("k", .5); g.material_override = m; g.top_level = true; g.visible = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); _glare.append(g)
	_cold = MeshInstance3D.new(); _cold.mesh = Fx.cone(.03); var cm := Fx.ink_of(["8fd3ea", "bfeaf6", "ffffff"], true); cm.set_shader_parameter("kind", Fx.FLARE); _cold.material_override = cm; _cold.top_level = true; _cold.visible = false; _cold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_cold)
	_breath = CPUParticles3D.new(); _breath.emitting = false; _breath.amount = 60; _breath.lifetime = .55; _breath.local_coords = false; _breath.top_level = true
	var s := SphereMesh.new(); s.radius = .5; s.height = 1; s.radial_segments = 7; s.rings = 4; _breath.mesh = s; _breath.material_override = Fx.paint(Color("dff6fb")); _breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_breath.direction = Vector3.FORWARD; _breath.spread = 13; _breath.gravity = Vector3.ZERO; _breath.scale_amount_min = .06; _breath.scale_amount_max = .34
	var cv := Curve.new(); cv.add_point(Vector2(0, .25)); cv.add_point(Vector2(.7, 1.3)); cv.add_point(Vector2(1, 0)); _breath.scale_amount_curve = cv; add_child(_breath)


func _aim_point(reach: float) -> Dictionary:
	var f := eye.forward(); var o := eye.global_position + f * maxf(eye.global_position.distance_to(chest()) - .5, 0.0)
	var best: Foe = null; var bs := .985
	for e: Foe in Foe.all:
		if e.down: continue
		var to := e.center() - o; var d := to.length()
		if d < reach and to.normalized().dot(f) > bs - .06 * clampf(4.0 / maxf(d, 1.0), 0, 1): best = e; bs = to.normalized().dot(f)
	if best: return {"p": best.center(), "foe": best}
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * reach, 3))
	if not hit.is_empty(): return {"p": hit.position, "body": hit.collider, "n": hit.normal}
	var p := o + f * reach; var out := {}
	if f.y < -.01:
		var g := Plan.ground(p.x, p.z); var k := (g - o.y) / (f.y * reach)
		if k > 0.0 and k < 1.0: p = o + f * reach * k; out.n = Vector3.UP
	out.p = p; return out


func _show_powers() -> void:
	for n: Node3D in _beams + _glare: n.visible = beam == "heat"
	_breath.emitting = beam == "frost"; _cold.visible = beam == "frost"


## Two ragged rays from the eyes, and what they do to whatever they land on. n is the way that surface faces, if it can be scorched.
func _draw_heat(p: Vector3, n: Vector3, dt: float) -> void:
	var c3 := get_viewport().get_camera_3d()
	if c3 == null: return
	var cam := c3.global_basis; var hd := rig.bone_global(Rig.HEAD); var eyes := hd * Vector3(0, .13, -.15); var far := chest().distance_to(p)
	for i in 2:
		var o: Vector3 = eyes + hd.basis.x * (.045 if i else -.045); _beams[i].aim(o, p + cam.x * (.05 if i else -.05), .05, .08 + far * .014)
		_glare[i].global_transform = Transform3D(cam.scaled_local(Vector3.ONE * randf_range(.14, .24)), o - hd.basis.z.normalized() * .03)
	_fx_t -= dt
	if _fx_t > 0.0: return
	_fx_t = .055; var on := n if n != Vector3.ZERO else (chest() - p).normalized()
	Game.fx.facing(Fx.STAR, p, (.42 + far * .022) * randf_range(.8, 1.25), Fx.HOT, .12, far > 12.0, .3); Game.fx.sparks(p + on * .1, Fx.much(5), 9.0, Color("ffd23f" if randf() < .5 else "ff8a1f"), on, 55.0)
	if randf() < .35: Game.fx.puff(p, 1, Color("5a5468"), .3, 1.5, 3.0)
	if randf() < .3: Game.fx.facing(Fx.DOTS, p, 1.3 + far * .03, ["ff9a2a"], .22, true, 0.0)
	if n != Vector3.ZERO: Game.fx.mark(p, n, .55, ["ff8a1f", "17121f"], 7.0)


func _sustain(dt: float, busy_now: bool) -> void:
	var was := beam
	beam = ""
	if not busy_now and not indoors and mode != KO and carrying == null:
		for id: String in ["heat", "frost"]:
			if Input.is_action_pressed(id) or (pick == id and Input.is_action_pressed("cast")):
				if Input.is_action_just_pressed(id): pick = id
				if Game.tier(id) == 0:
					if Input.is_action_just_pressed(id): Game.say("%s is not unlocked yet. Learn it on your phone under Powers." % Rules.bal().powers[id].name, "note")
				elif charge > 1.0 or (was == id and charge > 0.0): beam = id
	if beam != "":
		emote = ""
		if Game.style.over <= 0.0: charge -= Game.stat(beam, "drain") * dt
		power(beam, true)
		if was != beam: Sfx.play("beam" if beam == "heat" else "breath"); power(beam)
		if mode == WALK or velocity.length() < 12.0: _face(eye.forward(), dt, 16.0)
	var hz := beam == "heat"
	_show_powers()
	if hz:
		var a := _aim_point(90.0); var p: Vector3 = a.p
		_lit = [p, a.get("n", Vector3.ZERO) if not a.get("body") is Car else Vector3.ZERO]
		if a.has("foe"): a.foe.burn(Game.stat("heat", "dps") * dt)
		elif a.has("body") and a.body is Car: a.body.cook(Game.stat("heat", "dps") * dt)
		if Game.director: Game.director.heat(p, dt)
	if beam == "frost":
		_fx_t -= dt; if _fx_t < 0.0: _fx_t = .11; _rime()
		var f := eye.forward(); var reach := Game.stat("frost", "reach"); var o := rig.bone_global(Rig.HEAD) * Vector3(0, .02, -.2)
		_breath.initial_velocity_min = reach * 1.6; _breath.initial_velocity_max = reach * 2.1
		for e: Foe in Foe.all:
			var to := e.center() - o; var d := to.length()
			if not e.down and d < reach and to.normalized().dot(f) > .86: e.freeze(Game.stat("frost", "rate") * dt)
		if Game.traffic: Game.traffic.chill(o, f, reach, Game.stat("frost", "rate") * dt)
		if Game.director: Game.director.chill(o, f, reach, Game.stat("frost", "rate") * dt)


func _draw_cold() -> void:
	var f := eye.forward() if local else Vector3(-sin(yaw) * cos(aim_pitch), sin(aim_pitch), -cos(yaw) * cos(aim_pitch)); var o := rig.bone_global(Rig.HEAD) * Vector3(0, .02, -.2); var reach := Game.stat("frost", "reach") if local else 12.0
	_breath.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP if absf(f.y) < .99 else Vector3.RIGHT), o); Fx.cone_to(_cold, o + f * .1, f, reach, reach * .2)


## Frost settles wherever the breath lands.
func _rime() -> void:
	var a := _aim_point(Game.stat("frost", "reach")); var p: Vector3 = a.p
	Game.fx.facing(Fx.GLINT, p + Vector3(randf_range(-1, 1), randf_range(0, 1.4), randf_range(-1, 1)), randf_range(.2, .5), Fx.COLD, .4)
	if a.has("n") and not a.get("body") is Car:
		Game.fx.mark(p, a.n, randf_range(1.0, 1.7), ["dff6fb", "8fd3ea"], 8.0)
		if a.n.y > .7 and randf() < .4: Game.fx.spikes(p, randf_range(.7, 1.2), 7, Color("ffffff"), Color("6fb7dd"), 4.0)


func blueprint() -> void:
	if Game.tier("sight") == 0: Game.say("Blueprint is not unlocked yet. Learn it on your phone under Powers.", "note"); return
	sight = not sight; power("sight"); Sfx.play("sight")
	create_tween().tween_property(eye, "blue", 1.0 if sight else 0.0, .25)


# ------------------------------------------------------------------ hands
## Works out what the grab button would do right now.
func _look_for_grab() -> Dictionary:
	if indoors or mode == KO: return {}
	if held: return {"do": "down", "label": "Set it down"}
	if carrying: return {"do": "release", "label": "Set the cat down" if carrying is Critter else "Set them down"}
	if gripped: return {"do": "drop", "label": "Let go"}
	var p := global_position; var f := fwd()
	if Game.director:
		var d: Dictionary = Game.director.grab_point(p)
		if d.is_empty() and local and Game.places: d = Game.places.fav.grab_point(p)
		if not d.is_empty(): return d
	var foe := Foe.best(p, f, 2.6)
	if foe and foe.can_grip(): return {"do": "collar", "node": foe, "label": "Grab by the collar"}
	if Game.world == null: return {}
	var id := Game.world.scatter.near(p + f * 1.2, 3.0, false)
	var close := id >= 0 and Vector2(Game.world.scatter.items[id].xf.origin.x - p.x - f.x * .8, Game.world.scatter.items[id].xf.origin.z - p.z - f.z * .8).length() < 1.6
	var c: Node3D = Game.traffic.nearest(p + f * 1.5, 4.2) if Game.traffic and not close else null
	if c: return {"do": "car", "node": c, "label": "Lift the %s" % c.kind}
	for h: Heavy in Heavy.all:
		if h.state == Heavy.REST and h.global_position.distance_to(p) < 3.0 + (h.r * .5 if h.is_car() else 0.0): return {"do": "again", "node": h, "label": "Pick it back up"}
	if id >= 0:
		var k: String = Game.world.scatter.items[id].kind
		return {"do": "scenery", "id": id, "kind": k, "label": {"lamp": "Rip out the street light", "signal": "Rip out the signal"}.get(k, "Uproot the tree" if k.begins_with("tree") or k.begins_with("maple") or k.begins_with("pine") else "Pick up the %s" % k)}
	return {}


func grab() -> void:
	if act != "" and act_t < .6: return
	var t := _look_for_grab()
	if t.is_empty(): return
	match t.do:
		"down": put_down()
		"release": release()
		"drop": gripped.let_go(Vector3.ZERO); gripped = null
		"collar": gripped = t.node; gripped.collar(self); power("strength"); Sfx.play("grab")
		"brace", "person": Game.director.grabbed(t)
		"favour": Game.places.fav.grabbed()
		"again": _take_up(t.node)
		"car":
			if not _strong_enough(t.node.kind): return
			_take_up(t.node.rip())
		"scenery":
			if not _strong_enough(t.kind): return
			var it: Dictionary = Game.world.scatter.take(t.id)
			var h := Heavy.make(it.kind, it.tint, t.id); Game.world.add_child(h); h.global_position = it.xf.origin
			_take_up(h)


func _strong_enough(kind: String) -> bool:
	if Rules.can_lift(kind, Game.tier("strength")): return true
	Game.say("Too heavy for now. Upgrade Strength to lift a %s." % kind, "note"); _start("heavy"); act_t = .2; shake(.2)
	return false


func _take_up(h: Heavy) -> void:
	held = h; h.state = Heavy.HELD; h.age = 0.0; power("strength"); act = ""; _t_lift = 0.0; _lift_from = h.global_position
	Game.fx.word("grab", h.global_position + Vector3(0, 2.0, 0), .9); Game.fx.dust(Vector3(h.global_position.x, global_position.y, h.global_position.z), 3.4 if h.is_car() else 1.6); if h.is_car(): Game.fx.facing(Fx.LINES, h.global_position, 4.5, ["fffaf0", "ffd23f"], .3, true, 0.0)
	if h.is_long() or not h.is_car(): Game.fx.chunks(Vector3(h.global_position.x, global_position.y + .2, h.global_position.z), Fx.much(8), Color("8d8794"), .16, 5.0)
	shake(.3); Sfx.play("lift"); Game.bump("lifted")
	if Game.crowd: Game.crowd.scare(global_position, 7.0) if h.is_car() and not suited else Game.crowd.wow(global_position, 26.0)


var _t_lift := 0.0
var _lift_from := Vector3.ZERO


func put_down() -> void:
	if held == null: return
	var p := global_position + fwd() * (1.4 + held.r * (.5 if held.is_car() else .3))
	p.y = Plan.ground(p.x, p.z) if global_position.y < Plan.ground(p.x, p.z) + 3.0 else global_position.y
	if mode == FLY and global_position.y > Plan.ground(p.x, p.z) + 3.0: held.throw(velocity * .8, 1.0)
	else: held.set_down(p, yaw + PI * .5); Sfx.play("thud"); Game.fx.puff(p, 6)
	held = null


func _let_fly() -> void:
	var f := eye.forward(); var o := chest() + Vector3(0, 1.2, 0); var tgt := _aim_point(120.0); var p: Vector3 = tgt.p
	var pw := Game.stat("strength", "damage")
	var sp := (34.0 if held and held.is_car() else 44.0) * (.85 + pw * .2) + maxf(velocity.dot(f), 0.0)
	var d := o.distance_to(p); var v := (p - o).normalized() * sp + Vector3(0, minf(d / sp * 10.0, 14.0), 0)
	Sfx.play("throw"); shake(.3); Game.bump("thrown"); eye.kick(.5)
	Game.fx.facing(Fx.LINES, o + f * 1.5, 3.4, ["fffaf0", "ffd23f"], .26, true, 0.0); Game.fx.ring(o + f * 1.5, 2.6, Color("fffaf0"), f, .3, .14)
	if gripped: gripped.let_go(v * .7 + Vector3(0, 3, 0)); gripped = null; return
	if held == null: return
	held.throw(v, pw); held = null


## Swinging a street light clears a wide arc in front.
func _swing_hit() -> void:
	var n := 0; var arc := 5.6
	Game.fx.ring(chest() + fwd() * 2.0, 4.6, Color("fffaf0"), Vector3.UP, .25, .10)
	for e: Foe in Foe.all.duplicate():
		var to := e.center() - chest()
		if e.down or to.length() > arc + e.reach or Vector3(to.x, 0, to.z).normalized().dot(fwd()) < .05: continue
		e.hit(dmg(30.0), (Vector3(to.x, 0, to.z).normalized() + fwd().rotated(Vector3.UP, .8)).normalized() * 16.0 + Vector3(0, 7, 0), true, "swing"); n += 1
		_landed(e.center(), true, true)
	if Game.traffic: Game.traffic.gust(chest(), fwd(), 5.0, 1.0)
	if n == 0: Sfx.play("swish")


func _perched(dt: float) -> void: _perch_t += dt; if _perch_t >= .8 and _perch_t - dt < .8 and local: Game.bump("perches")


func carry(p: Node3D) -> void:
	carrying = p; power("strength")


func release() -> void:
	var c := carrying; carrying = null
	if c == null: return
	var p := global_position + fwd() * .9; p.y = maxf(Plan.ground(p.x, p.z), global_position.y if mode != FLY else -50.0)
	if mode == FLY and global_position.y > Plan.ground(p.x, p.z) + 2.5 and not is_on_floor(): carrying = c; Game.say("Not from up here. Land first.", "note"); return
	c.set_down(p)
	if Game.director: Game.director.delivered(c, p)


# ------------------------------------------------------------------ a friend's hero, driven from their machine
var aim_pitch := 0.0
var _show := ""

func _puppet(dt: float) -> void:
	if act != "":
		act_t += dt / STRIKES[act][0]
		if act_t >= 1.0: act = ""
	var hz := beam == "heat"
	if _cold == null: _powers_fx()
	_show_powers()
	var f := Vector3(-sin(yaw) * cos(aim_pitch), sin(aim_pitch), -cos(yaw) * cos(aim_pitch))
	if hz:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest(), chest() + f * 90.0, 3)); _lit = [hit.get("position", chest() + f * 90.0), Vector3.ZERO]


func show_held(k: String) -> void:
	if k == _show or (k != "" and not k in Heavy.LONG and not k in Scatter.CARS and not k in Scatter.LOOSE and k != "bus"): return
	_show = k
	if held: held.queue_free(); held = null
	if k != "": held = Heavy.make(k, Color.WHITE); get_parent().add_child(held); _t_lift = 1.0


# ------------------------------------------------------------------ taking it
func hurt(n: float, from: Vector3, push := 4.0) -> void:
	if not local: Net.hurt(self, n, from, push); return
	if mode == KO or indoors: return
	if _dodge > 0.0: near_miss(); return
	if _whirl > 0.0: Game.fx.word("bullet", chest(), .6); Sfx.play("ping"); return
	n *= Game.hard("take")
	var to := from - global_position; to.y = 0
	var front := to.normalized().dot(fwd()) > .1
	if blocking and front and _guard_t < .26: _parry(from); return
	if blocking and front:
		charge = minf(charge + n * 1.1, Rules.bal().hero.load_max); Game.fx.word("bullet" if n < 12 else "metal", chest() + to.normalized() * .7, .6); Sfx.play("ping"); return
	_since_hit = 0.0; _hurt_t = .28; _hurt_side = 1.0 if randf() < .5 else -1.0
	charge = minf(charge + n * .5, Rules.bal().hero.load_max)
	hp -= n; hp_changed.emit(); shake(clampf(n / 30.0, .15, .8)); Sfx.play("oof" if n > 14 else "ping")
	if n > 14 and eye: eye.kick(.6)
	rig.flash(.8, Color("ff6a4a")); create_tween().tween_method(func(v: float) -> void: rig.flash(v, Color("ff6a4a")), .8, 0.0, .18)
	if n > 14: velocity += -to.normalized() * push + Vector3(0, 2, 0); Game.fx.word("light", chest(), .7)
	if suited:
		var before := Game.wear()
		Game.set_wear(before + n * Rules.bal().suit.wear_per_damage * Game.stat("tough", "wear")); set_wear(Game.wear())
		if Game.wear() >= 1.0 and before < 1.0 and masked:
			masked = false; redress(); Game.say("Your mask is torn off! Every power use a pedestrian sees now costs you $20.", "bad"); Sfx.play("rip")
	if hp <= 0.0: _go_down()


func _go_down() -> void:
	mode = KO; hp = 0; act = ""; _whirl = 0.0; rig.rotation.y = 0.0; beam = ""; boost_k = 0; tilt.rotation = Vector3.ZERO
	if held: held.throw(velocity, .4); held = null
	if gripped: gripped.let_go(Vector3.ZERO); gripped = null
	if carrying: carrying.set_down(global_position); carrying = null
	Sfx.play("ko")
	if local and Game.hud: Game.hud.banner = "Down, but not out"; Game.hud.banner_t = 0.0; Game.hud.hint_t = 0.0
	if local: eye.impact(1.0); eye.shake(.9); if not Net.online() and not Game.quiet: Game.slowmo(.3, .9)
	Game.knocked_out()


func revive() -> void:
	mode = WALK; hp = max_hp(); velocity = Vector3.ZERO; charge = 40.0; hp_changed.emit()


# ------------------------------------------------------------------ clothes
func change() -> void:
	if act != "" or mode == KO or indoors or not ready_for("suit", 1.0): return
	Sfx.play("change"); var c := Color(Game.suit_of(Game.s.suit).main)
	var cs := colours(); var at := chest() - Vector3(0, .3, 0)
	Game.fx.ring(global_position + Vector3(0, .2, 0), 3.2, c.lightened(.3));
	Game.fx.facing(Fx.DOTS, at, 3.4, [cs[1]], .6, true, -.8); Game.fx.facing(Fx.LINES, at, 4.6, ["fffaf0", cs[1]], .5, true, -.8); Game.fx.facing(Fx.STAR, at, 2.7, [cs[0], cs[1], "fffaf0"], .42, false, .9); Game.fx.glints(at, 9, 1.1, [cs[1], cs[1], "fffaf0"], .42)
	suited = not suited
	masked = suited and Game.wear() < 1.0
	redress()
	if suited: Game.fx.say_burst("%s!" % Game.s.hero_name.to_upper(), chest() + Vector3(0, 1.4, 0), 1.0); emote = "akimbo"; Game.bump("suitups"); if local and Game.director and Game.director.now: Game.director.tracking = true
	if suited and not masked: Game.say("This mask is torn. Repair the suit or wear another.", "bad")


func toggle_mask() -> void:
	if mode == KO: return
	if suited and Game.wear() >= 1.0 and not masked: Game.say("This mask is torn. Repair the suit first.", "bad"); return
	masked = not masked; Sfx.play("mask"); redress()
	Game.say("Mask on." if masked else "Mask off. Powers cost $20 each time a pedestrian sees them.", "note")


# ------------------------------------------------------------------ looks
## Your suit's colours, for anything drawn in your honour. Outer, middle.
func colours() -> Array:
	var su: Dictionary = Rules.dyed(suit_id, look) if suited else {}
	return [su.get("main", "2b2440"), su.get("capec", su.get("accent", "ffd23f"))]


const REACH := {"jab": [Rig.HAND_L], "cross": [Rig.HAND_R], "kick": [Rig.FOOT_R], "upper": [Rig.HAND_R], "heavy": [Rig.HAND_R]}


## Ribbons behind fists and boots, afterimages when dodging or going very fast.
func _flair(dt: float) -> void:
	if Game.fx == null or indoors: return
	var sp := velocity.length(); var hot: Array = REACH.get(act, []) if act_t > .12 and act_t < .62 else []
	var soar := mode == FLY and sp > 45.0 or mode == AIR and _slam and sp > 40.0
	for limb: int in [Rig.HAND_L, Rig.HAND_R, Rig.FOOT_R, Rig.FOOT_L]:
		var on := limb in hot or soar and limb in ([Rig.FOOT_L, Rig.FOOT_R] if not _slam else [Rig.HAND_R])
		if not on and not _trails.has(limb): continue
		if not _trails.has(limb): var n := Fx.Trail.new(); add_child(n); _trails[limb] = n
		var tr: Fx.Trail = _trails[limb]
		if on and not tr.on: var cs := colours(); tr.ink = Color(cs[1]) if soar else Color("f2703a"); tr.life = .30 if soar else .15; tr.wide = .10 if soar else .19; tr.long = 3.6 if soar and not _slam else 30.0
		tr.on = on; tr.feed(rig.bone_global(limb).origin, dt)
	_ghost_t -= dt
	var cam := get_viewport().get_camera_3d()
	if _ghost_t < 0.0 and cam and absf(velocity.normalized().dot(cam.global_basis.z)) < .8 and (_dodge > 0.0 or (act != "" and act_t < .4 and sp > 26.0) or (mode == WALK and sp > 34.0)):
		_ghost_t = .06; Game.fx.ghost(rig, Color(colours()[0 if mode == WALK and _dodge <= 0.0 else 1]), .3)


func _streak(dt: float) -> void:
	if not local or velocity.length() < 40.0 or randf() > dt * 26.0: return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.035, .035, minf(velocity.length() * .10, 7.0)); m.mesh = b; m.material_override = Game.fx._mat(Color("fffaf0")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Game.fx.add_child(m)
	var d := velocity.normalized(); m.global_position = chest() + slip - Vector3(0, .4, 0) - d * 1.4 + Vector3(randf_range(-.7, .7), randf_range(-.6, .6), randf_range(-.7, .7)); m.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
	var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3(.05, .05, .5), .28); tw.tween_callback(m.queue_free)


## The body is drawn between the last two physics steps, so it glides at any screen speed. Everything hung on the bones follows along.
func _glide() -> void:
	var gone := global_position - _from
	slip = gone * (Engine.get_physics_interpolation_fraction() - 1.0) if gone.length() < 1.0 + velocity.length() * .05 else Vector3.ZERO      # farther than that is a jump to somewhere else
	var hip := Vector3(0, .95, 0); var b := tilt.basis
	tilt.position = hip.lerp(b * hip, _plant) + slip * global_basis + (Vector3(0, .9, -.30) if climb != Vector3.ZERO else Vector3.ZERO)


## Where the hero is on screen right now.
func drawn() -> Vector3: return global_position + slip


func _process(dt: float) -> void:
	_plant = move_toward(_plant, 1.0 if mode == WALK or climb != Vector3.ZERO else 0.0, dt * 5.0)
	var h := minf(dt, .04); _dipv += (-_dip * 300.0 - _dipv * 21.0) * h; _dip += _dipv * h
	_glide()
	_pose(dt)
	if beam == "heat" and not _lit.is_empty(): _draw_heat(_lit[0], _lit[1], dt)
	elif beam == "frost" and _cold: _draw_cold()
	if cape.visible: cape.step(dt, velocity)
	_flair(dt)
	_hold(dt)


## Keeps whatever is in hand where the hands are.
func _hold(dt: float) -> void:
	for n: Variant in [held, gripped, carrying]:      # placed by hand on every drawn frame, so the engine must not smooth it as well
		if is_instance_valid(n) and (n as Node).physics_interpolation_mode != PHYSICS_INTERPOLATION_MODE_OFF: (n as Node).physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if held:
		_t_lift = minf(_t_lift + dt * 3.4, 1.0)
		var h := held; var up := tilt.global_basis.y
		if h.is_long():
			var hand := rig.bone_global(Rig.HAND_R).origin; var d := Vector3(.30, .72, .62)
			if act == "swing":
				var k := act_t
				d = Vector3(.30, .72, .62).slerp(Vector3(.95, .25, .55), clampf(k / .45, 0, 1)) if k < .45 else Vector3(.95, .05, .45).lerp(Vector3(-.15, 0, -1.2), clampf((k - .45) / .12, 0, 1)) if k < .57 else Vector3(-.1, 0, -1.0).lerp(Vector3(-.95, .12, -.35), clampf((k - .57) / .2, 0, 1))
			d = (tilt.global_basis * d).normalized()
			var side := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized()
			h.global_transform = Transform3D(Basis(side, d, side.cross(d)), hand - d * .55); h.mid.transform = Transform3D()
		else:
			var c := (rig.bone_global(Rig.HAND_R).origin + rig.bone_global(Rig.HAND_L).origin) * .5
			var at := c + up * (h.size.y * .5 + .02)
			h.global_position = _lift_from.lerp(at, ease(_t_lift, .4)) if _t_lift < 1.0 else at
			h.global_basis = tilt.global_basis; h.mid.rotation = Vector3(0, PI * .5 if h.is_car() else 0.0, 0)
	if gripped:
		if not is_instance_valid(gripped): gripped = null
		else: gripped.global_position = rig.bone_global(Rig.HAND_R).origin - Vector3(0, 1.42, 0) + fwd() * .12; gripped.rotation.y = yaw + PI
	if carrying:
		if not is_instance_valid(carrying): carrying = null
		elif carrying is Critter: carrying.global_transform = Transform3D(tilt.global_basis * Basis(Vector3.UP, PI * .5) * Basis(Vector3.FORWARD, .25), rig.bone_global(Rig.SPINE2).origin + tilt.global_basis * Vector3(.02, -.16, -.40)).scaled_local(Vector3.ONE * 1.25)
		else: carrying.global_transform = Transform3D(tilt.global_basis * Basis(Vector3.UP, PI * .5), rig.bone_global(Rig.SPINE2).origin + tilt.global_basis * Vector3(.10, -.78, -.42))


func _pose(dt: float) -> void:
	if rig == null or rig.skel == null: return
	var flat := Vector2(velocity.x, velocity.z).length(); var rate := 14.0
	var face := "neutral"
	var fight := local and mode != FLY and suited and Foe.nearest(global_position, 11.0) != null
	match mode:
		KO: Poses.lying(rig, _t); face = "closed"; rate = 8.0
		FLY:
			var sp := velocity.length()
			if _fly_t < .42 and velocity.y > 3.0 and not held and not carrying: Poses.launch(rig, smoothstep(.12, .42, _fly_t)); rate = 20.0
			elif _brake > .3 and not carrying: Poses.flare(rig, _t)
			elif sp < 9.0 or carrying: Poses.hover(rig, _t, Vector2(0, clampf(sp / 24.0, 0, 1)))
			elif velocity.y < -sp * .82 and boost_k < .2: Poses.dive(rig, _t)
			else: Poses.fly(rig, _t, maxf(boost_k, smoothstep(44.0, 66.0, sp)), clampf(bank, -1, 1))
			if held: Poses.overhead(rig, false)
		AIR:
			if climb != Vector3.ZERO: _gait += dt * 20.0; Poses.scale(rig, _gait); rate = 30.0
			elif _slam: Poses.strike(rig, "slam", .22 if velocity.y > 0 else .5)
			elif velocity.y < -16: Poses.tumble(rig, _t)
			else: Poses.jump(rig, velocity.y)
		WALK:
			if pose_hint != "": _hinted()
			elif _land_t < .42 and (flat < 1.0 or _land_t < .2): Poses.land(rig, smoothstep(.12, .42, _land_t)); rate = 30.0
			elif _skid > .35 and flat > 2.0: Poses.skid(rig, _skid); rate = 26.0
			elif flat > .35:
				# one stride that grows from a stroll to a blur, longer steps first and only then quicker ones
				_u = lerpf(_u, smoothstep(2.2, 5.4, flat) + smoothstep(9.0, 26.0, flat), 1.0 - exp(-12.0 * dt)); _gait += dt * minf(flat * TAU / lerpf(1.62, 3.5, minf(_u, 1.0)), 21.0)
				Poses.gait(rig, _gait, _u, clampf(flat / 2.0, .35, 1)); rate = 31.0
			elif _edge and suited and not fight and emote == "": Poses.perch(rig, _t); rate = 9.0; _perched(dt)
			elif blocking: Poses.block(rig, _t)
			elif fight: Poses.guard(rig, _t); face = "angry"
			elif emote != "": _emote()
			else: Poses.idle(rig, _t, suited)
	if mode == WALK and pose_hint == "" and _land_t >= .42: rig.sink(clampf(-_dip, 0.0, .34))
	_glance()
	if held and mode != KO:
		if held.is_long(): rig.arm(0, 34, 16, 6); rig.elbow(0, 104, 8); rig.grip(1.0, 0)
		else: Poses.overhead(rig, flat < .4 and mode == WALK); face = "angry"
	if gripped: rig.arm(0, 122, 8); rig.elbow(0, 12); rig.grip(1.0, 0); face = "angry"
	if carrying: Poses.cradle(rig)
	if bracing > 1.5: Poses.overhead(rig, mode != FLY); rig.torso(6 + sin(_t * 38.0) * .6); face = "angry"; rate = 22.0
	elif bracing > .1: Poses.brace(rig, _t, bracing); face = "angry"; rate = 22.0
	if beam != "" and act == "": rig.head(-4 if mode != FLY else 40); rig.torso(-9 if beam == "frost" else 4); face = "angry"
	if act != "":
		rate = 40.0; face = "angry"
		if act == "throw": _throw_pose()
		elif act == "swing": Poses.swing(rig, act_t)
		else: Poses.strike(rig, act, clampf(act_t, 0, 1))
	elif _hurt_t > 0.0 and mode != KO: Poses.hurt(rig, 1.0 - _hurt_t / .28, _hurt_side); face = "closed"; rate = 30.0
	if _dodge > 0.0: Poses.speed(rig, 1.0); rate = 40.0
	if _whirl > 0.0 and mode != KO: Poses.whirl(rig, _t); rate = 24.0; face = "angry"
	rig.expression(face)
	rig.commit(dt, rate)


## The head turns toward whatever you are looking at, as far as a neck goes.
func _glance() -> void:
	if not local or eye == null or indoors or mode == KO or (mode == FLY and velocity.length() > 9.0) or act != "" or pose_hint != "" or climb != Vector3.ZERO or not eye.cine.is_empty(): return
	var a := wrapf(eye.yaw - yaw, -PI, PI); _look = lerpf(_look, 0.0 if absf(a) > 2.1 else clampf(a, -1.05, 1.05), .12); var d := rad_to_deg(_look)
	rig.more(Rig.NECK, 0, d * .35); rig.more(Rig.HEAD, 0, d * .5); rig.more(Rig.SPINE3, 0, d * .12)


var _look := 0.0
func _throw_pose() -> void:
	var k := act_t; var w := clampf(k / .35, 0, 1) * (1.0 - clampf((k - .35) / .14, 0, 1)); var s := clampf((k - .35) / .14, 0, 1) * (1.0 - smoothstep(.7, 1.0, k))
	rig.torso(20 * w - 34 * s); rig.head(6 * s)
	for i in 2: rig.arm(i, 164 + 14 * w - 92 * s, 20); rig.elbow(i, 24 + 36 * w - 16 * s)
	rig.grip(.1); rig.leg(0, -20 * s - 8, 18, -10, 8); rig.leg(1, 30 * s + 14, 36, 8, 8); rig.toff.y = -.08 * (w + s)


func _emote() -> void:
	match emote:
		"akimbo": Poses.akimbo(rig, _t)
		"cheer": Poses.cheer(rig, _t)
		"point": Poses.point_up(rig, _t)
		"arms": rig.clip("Idle_FoldArms_Loop", _t)
		"fly": Poses.fly(rig, _t, .6, 0.0)


func _hinted() -> void:
	match pose_hint:
		"sit": Poses.sit(rig, _t)
		"type": Poses.sit(rig, _t, true)
		"phone": Poses.phone(rig, _t)
		"photo": Poses.photo(rig, _t)
		"talk": Poses.talk(rig, _t)
		"lie": Poses.lying(rig, _t)
		_: Poses.idle(rig, _t, suited)
