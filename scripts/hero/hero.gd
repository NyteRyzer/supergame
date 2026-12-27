class_name Hero
extends CharacterBody3D
## The player, in a cape or out of one. Remote players use the same body with local = false.

enum { WALK, AIR, FLY, KO }
const STRIKES := {"jab": [.30, .38], "cross": [.32, .38], "kick": [.42, .40], "upper": [.46, .38], "heavy": [.60, .40], "clap": [.55, .40], "swing": [.62, .55], "throw": [.42, .45]}
const CHAIN := ["jab", "cross", "kick", "upper"]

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
var _heat: MeshInstance3D
var _breath: CPUParticles3D
var _near := {}              # what F would grab
var _near_t := 0.0
var _streaks: Array = []
var _cd := {}
var _load_warn := 0.0


func _ready() -> void:
	collision_layer = 4; collision_mask = 3; floor_snap_length = .3; safe_margin = .02; motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .36; c.height = 1.8; cs.shape = c; cs.position.y = .95; add_child(cs)
	tilt = Node3D.new(); tilt.position.y = .95; add_child(tilt)
	rig = Rig.new(); rig.position.y = -.95; tilt.add_child(rig)
	cape = Cape.new(); add_child(cape); cape.process_mode = Node.PROCESS_MODE_DISABLED
	if local: _powers_fx()


## Rebuilds the body to match what is being worn.
func dress(p_look: Dictionary, body: String, suit: String, p_suited: bool, p_masked: bool) -> void:
	look = p_look; suit_id = suit; suited = p_suited; masked = p_masked
	var st: Dictionary = Rules.suits().suits[suit]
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
		Game.s.fines += 1
		Game.pay(-due, "Fine: powers without a mask")
		Game.say("Somebody saw that. $%d fine for using powers without a mask." % due, "bad")
		Sfx.play("fine")
		Game.crowd.gasp(w)


# ------------------------------------------------------------------ frame
func _physics_process(dt: float) -> void:
	_t += dt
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
	blocking = not busy_now and Input.is_action_pressed("block") and not (Game.pad and mode == FLY) and held == null and carrying == null and mode != KO and not indoors
	match mode:
		WALK, AIR: _on_foot(dt, mv, busy_now)
		FLY: _in_air(dt, mv, busy_now)
		KO:
			velocity.x = move_toward(velocity.x, 0, 12 * dt); velocity.z = move_toward(velocity.z, 0, 12 * dt); velocity.y -= 24 * dt; move_and_slide(); _floor()
	_sustain(dt, busy_now)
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
	if Input.is_action_just_pressed("cruise"):
		cruise = not cruise
		if not cruise: fast = down
		Sfx.play("tick")
	elif cruise and (Input.is_action_just_pressed("back") or Input.is_action_just_pressed("fwd")): cruise = false; fast = down
	if cruise: mv = Vector2(mv.x, -1.0).limit_length(1.0)
	return mv


func _buttons(dt: float) -> void:
	if _jump_t > 9.0: _jump_t = 9.0
	if indoors:
		return
	_hop_t -= dt
	if Input.is_action_just_pressed("jump") or (_hop_t > 0.0 and mode == WALK):
		if mode == WALK and _coyote > 0.0:
			velocity.y = 7.6; mode = AIR; _jump_t = 0.0; _hop_t = 0.0; Sfx.play("hop"); emote = ""
		elif mode == AIR:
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
	if Input.is_action_just_pressed("cast"):
		if pick == "wave": shockfront()
		elif pick == "slam": cornerstone()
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
	var have := ["wave", "slam", "heat", "frost"].filter(func(id: String) -> bool: return Game.tier(id) > 0)
	pick = have[posmod(have.find(pick) + d, have.size())]; Sfx.play("tick")


func ready_for(id: String, wait: float) -> bool:
	if _cd.get(id, 0.0) > 0.0: return false
	_cd[id] = wait
	return true


func spend(n: float) -> bool:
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


func _on_foot(dt: float, mv: Vector2, busy_now: bool) -> void:
	var h: Dictionary = Rules.bal().hero
	var bs := eye.flat() if eye else Basis()
	var dir := bs * Vector3(mv.x, 0, mv.y)
	var super_ := not busy_now and fast and dir.length() > .1 and not indoors and carrying == null and (held == null or not held.is_car())
	var top: float = h.superspeed * Game.stat("flight", "speed") if super_ else (6.6 if not indoors else 3.8)
	if held or carrying or gripped: top = minf(top, 5.5)
	if blocking: top = 2.2
	if act != "" and act != "throw": top *= .12
	if bracing > .1: top = 0.0
	if super_: power("speed", true)
	var target := dir * top
	var acc := 60.0 if mode == WALK else 18.0
	if super_: acc = 90.0
	if _dodge > 0.0: target = _dodge_dir * 22.0; acc = 400.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(target, acc * dt)
	velocity.x = flat.x; velocity.z = flat.z
	if act in ["jab", "cross", "kick", "upper", "heavy"] and is_instance_valid(_target): _lunge(dt, 1.35)
	velocity.y -= 22.0 * dt
	move_and_slide()
	var was := mode
	if _floor():
		if was == AIR: _touch_down(0.0)
		mode = WALK; _coyote = .12
		velocity.y = minf(velocity.y, 0.0)
	else:
		_coyote -= dt
		if _coyote <= 0.0: mode = AIR
	if dir.length() > .1 and act == "" and not frozen: _face(dir, dt, 14.0)
	elif act != "" and is_instance_valid(_target): _face(_target.global_position - global_position, dt, 24.0)
	elif blocking and eye: _face(eye.forward(), dt, 14.0)
	tilt.rotation.x = lerp_angle(tilt.rotation.x, 0.0, 1.0 - exp(-14.0 * dt)); tilt.rotation.z = lerpf(tilt.rotation.z, 0.0, 1.0 - exp(-14.0 * dt)); bank = 0.0; boost_k = move_toward(boost_k, 0, dt * 3)
	if super_:
		_streak(dt)
		if Plan.is_water(global_position.x, global_position.z) and flat.length() > 18.0:
			global_position.y = maxf(global_position.y, Plan.SEA + .05); velocity.y = 0; mode = WALK       # fast enough to run on it
			if randf() < dt * 24: Game.fx.spray(global_position, .8)
		elif randf() < dt * 20: Game.fx.puff(global_position + Vector3(0, .1, 0), 2, Color("efe6d6"), .5, 2.0)
	if global_position.y < Plan.SEA - .5 and not indoors and Plan.is_water(global_position.x, global_position.z) and velocity.y < -4: velocity.y = -4


func take_off() -> void:
	if indoors or mode == KO: return
	mode = FLY; power("flight"); boost_k = 0.0
	if velocity.y < 6.0: velocity.y = 9.0
	Game.fx.ring(global_position + Vector3(0, .1, 0), 3.0); Game.fx.puff(global_position, 8, Color("efe6d6"), .6, 5.0); Sfx.play("takeoff")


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
	var mul := Game.stat("flight", "speed")
	var top: float = (h.fly_fast if fast else h.fly) * mul
	if held and held.is_car(): top = minf(top, 46.0 * mul)
	if carrying: top = minf(top, 40.0)
	if blocking: top *= .3
	if act != "" and act != "throw": top *= .2
	if bracing > .1: top = 0.0
	var boosting := not busy_now and (Input.is_action_pressed("dodge") or _rush) and mv.y < -.3 and carrying == null and held == null and _dodge <= 0.0 and act == ""
	if boosting and boost_k < .05 and charge < 8.0: boosting = false
	if boosting and charge > 0.0:
		if boost_k < .05:
			Game.fx.ring(global_position + Vector3(0, 1, 0), 9.0, Color("fffaf0"), f, .5, .14); Game.fx.word("sonic", global_position - f * 3.0, 1.5); Sfx.play("sonic"); shake(.6); Game.crowd_look(global_position)
		boost_k = move_toward(boost_k, 1.0, dt * 3.5); charge -= h.boost_cost * dt * (.7 if Game.tier("flight") >= 3 else 1.0)
	else: boost_k = move_toward(boost_k, 0.0, dt * 1.6)
	top = lerpf(top, h.boost * mul, boost_k)
	if boost_k > .3: dir = (f + right * mv.x * .35).normalized()
	power("flight", true)
	var acc := 70.0 if fast else 46.0
	if boost_k > .1: acc = 260.0
	if dir.length() < .1: acc = 58.0 + velocity.length() * .9
	if _dodge > 0.0: velocity = velocity.move_toward(_dodge_dir * 46.0, 700.0 * dt)
	else: velocity = velocity.move_toward(dir * top, acc * dt)
	if act != "" and is_instance_valid(_target): _lunge(dt, 1.35)
	var before := velocity
	move_and_slide()
	# smacking a wall at speed is a story for the paper
	if get_slide_collision_count() > 0 and before.length() > 60.0:
		var n := get_slide_collision(0).get_normal()
		if before.normalized().dot(n) < -.6:
			Game.fx.puff(global_position + Vector3(0, 1, 0), 14, Color("d8cfc4"), 1.0, 7.0); Game.fx.word("land", global_position + n * 2, 1.4); shake(.8); Sfx.play("crash"); velocity = n * 9.0; boost_k = 0.0; charge = minf(charge + 10, h.load_max)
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
		bank = lerpf(bank, clampf(wrapf(yaw - y0, -PI, PI) / maxf(dt, .001) * .55, -1, 1), 1.0 - exp(-5.0 * dt))
	else: _face(f, dt, 5.0); bank = lerpf(bank, 0.0, 1.0 - exp(-5.0 * dt))
	# lean into it: upright when hovering, flat out when fast
	var lean := smoothstep(5.0, 32.0, sp)
	if act != "" or (held and held.is_car() and sp < 30.0) or blocking: lean *= .25
	if carrying: lean *= .45
	var climb := asin(clampf(vd.y / maxf(sp, .1), -1, 1))
	tilt.rotation.x = lerp_angle(tilt.rotation.x, lerpf(0.0, -PI * .5 + climb, lean) if lean > .02 else 0.0, 1.0 - exp(-8.0 * dt))
	tilt.rotation.z = lerpf(tilt.rotation.z, bank * .75 * lean, 1.0 - exp(-8.0 * dt))
	_streak(dt)
	_wind = clampf(sp / 170.0, 0, 1)


func _touch_down(speed: float) -> void:
	tilt.rotation.x = 0; tilt.rotation.z = 0; boost_k = 0.0; bank = 0.0
	if _slam: _slam_hit(); return
	if speed > 26.0:
		_land_t = 0.0; shake(.6); Sfx.play("land"); Game.fx.word("land", global_position + Vector3(0, 1.8, 0) + fwd(), 1.0)
		Game.fx.ring(global_position + Vector3(0, .15, 0), 6.0); Game.fx.puff(global_position, 14, Color("efe6d6"), .9, 7.0)
		if Plan.in_city(global_position) and global_position.y < 1.0: Game.fx.crack(global_position, 2.6)
		velocity = Vector3.ZERO; act = ""
	elif speed > 6.0: Game.fx.puff(global_position, 5, Color("efe6d6"), .45, 3.0); _land_t = .25; Sfx.play("step")
	Game.bump("landings")


func _face(d: Vector3, dt: float, rate: float) -> void:
	if Vector2(d.x, d.z).length() < .01: return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt)); rotation.y = yaw


func dodge() -> void:
	if not ready_for("dodge", .55) or carrying: return
	var mv := Input.get_vector("left", "right", "fwd", "back")
	var d := eye.flat() * Vector3(mv.x, 0, mv.y)
	if d.length() < .2: d = eye.flat() * Vector3(1 if randf() < .5 else -1, 0, 0)
	_dodge_dir = d.normalized(); _dodge = .24; act = ""; Sfx.play("dash"); Game.fx.puff(global_position + Vector3(0, .4, 0), 5, Color("efe6d6"), .45, 3.0)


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
	return Rules.damage(base, Game.level()) * Game.stat("strength", "damage")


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
		if f.hit(dmg(Rules.bal().hero["heavy" if act == "heavy" else "light"]) * (1.5 if act == "upper" else 1.0) * (1.0 + sp), push, heavy, "punch"):
			_landed(f.center(), heavy, f.metal)
		return
	var c: Node = _target if is_instance_valid(_target) and not _target is Foe else (Game.traffic.smashable(chest(), fwd(), 3.0) if Game.traffic else null)
	if c and heavy:
		c.smash(fwd() * 14.0 + Vector3(0, 6, 0), Game.stat("strength", "damage")); _landed(p, true, true)


func _landed(p: Vector3, heavy: bool, metal := false) -> void:
	charge = minf(charge + (9.0 if heavy else 5.0), Rules.bal().hero.load_max)
	if heavy:
		Game.fx.word("metal" if metal else "heavy", p + Vector3(0, .7, 0), 1.25); Game.fx.ring(p, 2.6, Color("fff3c0"), fwd()); Game.fx.puff(p, 6, Color("fff3dc"), .4, 6.0); shake(.55); eye.impact(); Game.hitstop(.085); Sfx.play("hit_heavy")
	else:
		Game.fx.word("metal" if metal else "light", p + Vector3(randf_range(-.4, .4), .7, 0), .8); shake(.2); Game.hitstop(.035); Sfx.play("clank" if metal else "hit")


func shockfront() -> void:
	if carrying or held or gripped or act == "clap": return
	if not ready_for("wave", 1.1) or not spend(Rules.bal().hero.wave_cost): return
	_start("clap"); power("wave"); Sfx.play("clap")
	var f := eye.forward()
	if mode != FLY: f.y = clampf(f.y, -.05, .5)
	f = f.normalized(); yaw = atan2(-f.x, -f.z); rotation.y = yaw
	await get_tree().create_timer(.2).timeout
	var o := chest() + f * .8; var reach := Game.stat("wave", "reach"); var pw := Game.stat("wave", "power")
	shake(.5); Game.fx.word("KRA-WOOM!", o + f * 3.0, 1.4)
	for i in 4:
		Game.fx.ring(o + f * (1.5 + i * reach * .22), 2.0 + i * 1.7, Color("fffaf0") if i % 2 == 0 else Color("8fdbe0"), f, .30 + i * .07, .16)
	Game.fx.puff(o + f * 4.0, 12, Color("e6fbf6"), .8, 12.0)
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
	mode = AIR; velocity = Vector3(velocity.x * .2, -78.0, velocity.z * .2) + fwd() * 6.0; Sfx.play("dive")


func _slam_hit() -> void:
	_slam = false; _land_t = 0.0; velocity = Vector3.ZERO
	var reach := Game.stat("slam", "reach"); var pw := Game.stat("slam", "power"); var p := global_position
	Game.fx.word("GA-THOOM!", p + Vector3(0, 2.4, 0), 1.8); Game.fx.ring(p + Vector3(0, .2, 0), reach, Color("fffaf0"), Vector3.UP, .5); Game.fx.ring(p + Vector3(0, .3, 0), reach * .7, Color("ffd23f"), Vector3.UP, .4)
	Game.fx.crack(p, reach * .6); Game.fx.puff(p, 20, Color("d8cfc4"), 1.3, 11.0); Game.fx.chunks(p, 18, Color("8d8794"), .35, 14.0); shake(1.0); eye.impact(); Sfx.play("slam")
	for e: Foe in Foe.all.duplicate():
		var to := e.global_position - p; var d := to.length()
		if e.down or d > reach + e.reach: continue
		to.y = 0
		e.hit(dmg(Rules.bal().hero.slam) * pw * lerpf(1.0, .5, d / reach), to.normalized() * 11.0 + Vector3(0, 9, 0), true, "slam")
	if Game.traffic: Game.traffic.quake(p, reach, pw)
	if Game.crowd: Game.crowd.scare(p, reach + 14.0)


# ------------------------------------------------------------------ eyes, breath, x-ray
func _powers_fx() -> void:
	_heat = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.07, .07, 1); _heat.mesh = b; _heat.material_override = Fx.paint(Color("ff5a2a")); _heat.top_level = true; _heat.visible = false; _heat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_heat)
	var h2 := _heat.duplicate() as MeshInstance3D; h2.name = "Heat2"; h2.top_level = true; add_child(h2)
	var core := MeshInstance3D.new(); core.name = "Core"; var b2 := BoxMesh.new(); b2.size = Vector3(.18, .18, 1); core.mesh = b2; core.material_override = Fx.paint(Color(1, .82, .25, .5), false); core.top_level = true; core.visible = false; core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(core)
	_breath = CPUParticles3D.new(); _breath.emitting = false; _breath.amount = 70; _breath.lifetime = .55; _breath.local_coords = false; _breath.top_level = true
	var s := SphereMesh.new(); s.radius = .5; s.height = 1; s.radial_segments = 7; s.rings = 4; _breath.mesh = s; _breath.material_override = Fx.paint(Color("dff6fb")); _breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_breath.direction = Vector3.FORWARD; _breath.spread = 13; _breath.gravity = Vector3.ZERO; _breath.scale_amount_min = .3; _breath.scale_amount_max = .8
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
	if not hit.is_empty(): return {"p": hit.position, "body": hit.collider}
	var p := o + f * reach
	if f.y < -.01:
		var g := Plan.ground(p.x, p.z); var k := (g - o.y) / (f.y * reach)
		if k > 0.0 and k < 1.0: p = o + f * reach * k
	return {"p": p}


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
		charge -= Game.stat(beam, "drain") * dt; power(beam, true)
		if was != beam: Sfx.play("beam" if beam == "heat" else "breath"); power(beam)
		if mode == WALK or velocity.length() < 12.0: _face(eye.forward(), dt, 16.0)
	var hz := beam == "heat"
	for n: Node3D in [_heat, get_node("Heat2"), get_node("Core")]: n.visible = hz
	_breath.emitting = beam == "frost"
	if hz:
		var a := _aim_point(90.0); var p: Vector3 = a.p; var hd := rig.bone_global(Rig.HEAD); var eyes := hd * Vector3(0, .13, -.15)
		var i := 0
		for n: Node3D in [_heat, get_node("Heat2"), get_node("Core")]:
			var o: Vector3 = eyes + hd.basis.x * float([-.045, .045, 0.0][i]); var l := maxf(o.distance_to(p), .1)
			n.global_transform = Transform3D(Basis.looking_at((p - o) / l, Vector3.UP if absf((p - o).normalized().y) < .99 else Vector3.RIGHT).scaled_local(Vector3(1 + sin(_t * 60) * .25, 1 + sin(_t * 60) * .25, l)), (o + p) * .5); i += 1
		if randf() < dt * 22: Game.fx.puff(p, 2, Color(["ffd23f", "ff8a3c", "5a5468"][randi() % 3]), .28, 2.5, 2.0)
		if a.has("foe"): a.foe.burn(Game.stat("heat", "dps") * dt)
		elif a.has("body") and a.body is Car: a.body.cook(Game.stat("heat", "dps") * dt)
		if Game.director: Game.director.heat(p, dt)
	if beam == "frost":
		var f := eye.forward(); var reach := Game.stat("frost", "reach"); var o := rig.bone_global(Rig.HEAD) * Vector3(0, .02, -.2)
		_breath.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP if absf(f.y) < .99 else Vector3.RIGHT), o); _breath.initial_velocity_min = reach * 1.6; _breath.initial_velocity_max = reach * 2.1
		for e: Foe in Foe.all:
			var to := e.center() - o; var d := to.length()
			if not e.down and d < reach and to.normalized().dot(f) > .86: e.freeze(Game.stat("frost", "rate") * dt)
		if Game.traffic: Game.traffic.chill(o, f, reach, Game.stat("frost", "rate") * dt)
		if Game.director: Game.director.chill(o, f, reach, Game.stat("frost", "rate") * dt)


func blueprint() -> void:
	if Game.tier("sight") == 0: Game.say("Blueprint is not unlocked yet. Learn it on your phone under Powers.", "note"); return
	sight = not sight; power("sight"); Sfx.play("sight")
	create_tween().tween_property(eye, "blue", 1.0 if sight else 0.0, .25)


# ------------------------------------------------------------------ hands
## Works out what the grab button would do right now.
func _look_for_grab() -> Dictionary:
	if indoors or mode == KO: return {}
	if held: return {"do": "down", "label": "Set it down"}
	if carrying: return {"do": "release", "label": "Set them down"}
	if gripped: return {"do": "drop", "label": "Let go"}
	var p := global_position; var f := fwd()
	if Game.director:
		var d: Dictionary = Game.director.grab_point(p)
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
	Game.fx.word("grab", h.global_position + Vector3(0, 2.0, 0), .9); Game.fx.puff(Vector3(h.global_position.x, global_position.y, h.global_position.z), 8, Color("d8cfc4"), .6, 4.0); shake(.3); Sfx.play("lift"); Game.bump("lifted")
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
	Sfx.play("throw"); shake(.3); Game.bump("thrown")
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
	if _heat == null: _powers_fx()
	for n: Node3D in [_heat, get_node("Heat2"), get_node("Core")]: n.visible = hz
	_breath.emitting = beam == "frost"
	var f := Vector3(-sin(yaw) * cos(aim_pitch), sin(aim_pitch), -cos(yaw) * cos(aim_pitch))
	if hz:
		var hd := rig.bone_global(Rig.HEAD); var i := 0
		for n: Node3D in [_heat, get_node("Heat2"), get_node("Core")]:
			var o: Vector3 = hd * Vector3(0, .13, -.15) + hd.basis.x * float([-.045, .045, 0.0][i]); n.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP).scaled_local(Vector3(1, 1, 60)), o + f * 30.0); i += 1
	if beam == "frost": _breath.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), rig.bone_global(Rig.HEAD) * Vector3(0, .02, -.2))


func show_held(k: String) -> void:
	if k == _show or (k != "" and not k in Heavy.LONG and not k in Scatter.CARS and not k in Scatter.LOOSE and k != "bus"): return
	_show = k
	if held: held.queue_free(); held = null
	if k != "": held = Heavy.make(k, Color.WHITE); get_parent().add_child(held); _t_lift = 1.0


# ------------------------------------------------------------------ taking it
func hurt(n: float, from: Vector3, push := 4.0) -> void:
	if not local: Net.hurt(self, n, from, push); return
	if mode == KO or indoors or _dodge > 0.0: return
	var to := from - global_position; to.y = 0
	var front := to.normalized().dot(fwd()) > .1
	if blocking and front:
		charge = minf(charge + n * 1.1, Rules.bal().hero.load_max); Game.fx.word("bullet" if n < 12 else "metal", chest() + to.normalized() * .7, .6); Sfx.play("ping"); return
	_since_hit = 0.0; _hurt_t = .28; _hurt_side = 1.0 if randf() < .5 else -1.0
	charge = minf(charge + n * .5, Rules.bal().hero.load_max)
	hp -= n; hp_changed.emit(); shake(clampf(n / 30.0, .15, .8)); Sfx.play("oof" if n > 14 else "ping")
	rig.flash(.8, Color("ff6a4a")); create_tween().tween_method(func(v: float) -> void: rig.flash(v, Color("ff6a4a")), .8, 0.0, .18)
	if n > 14: velocity += -to.normalized() * push + Vector3(0, 2, 0); Game.fx.word("light", chest(), .7)
	if suited:
		var before := Game.wear()
		Game.set_wear(before + n * Rules.bal().suit.wear_per_damage * Game.stat("tough", "wear")); set_wear(Game.wear())
		if Game.wear() >= 1.0 and before < 1.0 and masked:
			masked = false; redress(); Game.say("Your mask is torn off! Every power use a pedestrian sees now costs you $20.", "bad"); Sfx.play("rip")
	if hp <= 0.0: _go_down()


func _go_down() -> void:
	mode = KO; hp = 0; act = ""; beam = ""; boost_k = 0; tilt.rotation = Vector3.ZERO
	if held: held.throw(velocity, .4); held = null
	if gripped: gripped.let_go(Vector3.ZERO); gripped = null
	if carrying: carrying.set_down(global_position); carrying = null
	Sfx.play("ko")
	Game.knocked_out()


func revive() -> void:
	mode = WALK; hp = max_hp(); velocity = Vector3.ZERO; charge = 40.0; hp_changed.emit()


# ------------------------------------------------------------------ clothes
func change() -> void:
	if act != "" or mode == KO or indoors or not ready_for("suit", 1.0): return
	Sfx.play("change"); var c := Color(Rules.suits().suits[Game.s.suit].main)
	Game.fx.puff(chest(), 16, Color("fffaf0"), .9, 4.0); Game.fx.puff(chest(), 8, c, .7, 5.0); Game.fx.ring(global_position + Vector3(0, .2, 0), 2.4, c.lightened(.3))
	suited = not suited
	masked = suited and Game.wear() < 1.0
	redress()
	if suited: Game.fx.say_burst("%s!" % Game.s.hero_name.to_upper(), chest() + Vector3(0, 1.4, 0), 1.0); emote = "akimbo"; Game.bump("suitups")
	if suited and not masked: Game.say("This mask is torn. Repair the suit or wear another.", "bad")


func toggle_mask() -> void:
	if mode == KO: return
	if suited and Game.wear() >= 1.0 and not masked: Game.say("This mask is torn. Repair the suit first.", "bad"); return
	masked = not masked; Sfx.play("mask"); redress()
	Game.say("Mask on." if masked else "Mask off. Powers cost $20 each time a pedestrian sees them.", "note")


# ------------------------------------------------------------------ looks
func _streak(dt: float) -> void:
	if not local or velocity.length() < 40.0 or randf() > dt * 26.0: return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.045, .045, velocity.length() * .10); m.mesh = b; m.material_override = Game.fx._mat(Color("fffaf0")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Game.fx.add_child(m)
	var d := velocity.normalized(); m.global_position = chest() - Vector3(0, .4, 0) - d * 1.4 + Vector3(randf_range(-.7, .7), randf_range(-.6, .6), randf_range(-.7, .7)); m.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
	var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3(.05, .05, .5), .28); tw.tween_callback(m.queue_free)


func _process(dt: float) -> void:
	_pose(dt)
	if cape.visible: cape.step(dt, velocity)
	_hold(dt)


## Keeps whatever is in hand where the hands are.
func _hold(dt: float) -> void:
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
			if sp < 9.0 or carrying: Poses.hover(rig, _t, Vector2(0, clampf(sp / 24.0, 0, 1)))
			elif velocity.y < -sp * .82 and boost_k < .2: Poses.dive(rig, _t)
			else: Poses.fly(rig, _t, maxf(boost_k, smoothstep(44.0, 66.0, sp)), clampf(bank, -1, 1))
			if held: Poses.overhead(rig, false)
		AIR:
			if _slam: Poses.strike(rig, "slam", .22 if velocity.y > 0 else .5)
			elif velocity.y < -16: Poses.tumble(rig, _t)
			else: Poses.jump(rig, velocity.y)
		WALK:
			if pose_hint != "": _hinted()
			elif _land_t < .42: Poses.land(rig, smoothstep(.12, .42, _land_t)); rate = 30.0
			elif flat > 14.0: _gait += dt * 19.0; Poses.speed(rig, _gait); rate = 30.0
			elif flat > 4.2: _gait += dt * flat * 1.62; Poses.run(rig, _gait, clampf(flat / 7.0, .6, 1)); rate = 24.0
			elif flat > .35: _gait += dt * (2.2 + flat * 2.0); Poses.walk(rig, _gait, clampf(flat / 3.0, .4, 1)); rate = 20.0
			elif blocking: Poses.block(rig, _t)
			elif fight: Poses.guard(rig, _t); face = "angry"
			elif emote != "": _emote()
			else: Poses.idle(rig, _t, suited)
	if held and mode != KO:
		if held.is_long(): rig.arm(0, 34, 16, 6); rig.elbow(0, 104, 8); rig.grip(1.0, 0)
		else: Poses.overhead(rig, flat < .4 and mode == WALK); face = "angry"
	if gripped: rig.arm(0, 122, 8); rig.elbow(0, 12); rig.grip(1.0, 0); face = "angry"
	if carrying: Poses.cradle(rig)
	if bracing > .1: Poses.brace(rig, _t, bracing); face = "angry"; rate = 22.0
	if beam != "" and act == "": rig.head(-4 if mode != FLY else 40); rig.torso(-9 if beam == "frost" else 4); face = "angry"
	if act != "":
		rate = 40.0; face = "angry"
		if act == "throw": _throw_pose()
		elif act == "swing": Poses.swing(rig, act_t)
		else: Poses.strike(rig, act, clampf(act_t, 0, 1))
	elif _hurt_t > 0.0 and mode != KO: Poses.hurt(rig, 1.0 - _hurt_t / .28, _hurt_side); face = "closed"; rate = 30.0
	if _dodge > 0.0: Poses.speed(rig, 1.0); rate = 40.0
	rig.expression(face)
	rig.commit(dt, rate)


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
