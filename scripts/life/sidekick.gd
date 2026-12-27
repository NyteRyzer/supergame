class_name Sidekick
extends Node3D
## Magpie: sixteen, from Tamarack, faster than they should be. Comes when called, fights next to you, leaves before curfew.

const LOOK := {"skin": 4, "hair": "locs", "hairc": 6, "extra": []}
const SUIT := {"name": "Magpie", "main": "22242f", "second": "f3f1ea", "accent": "2f9fd0", "panels": ["p_yoke", "p_side"], "cape": "split", "capec": "22242f", "capein": "2f9fd0", "mask": ["m_domino", "m_fins"], "maskc": "f3f1ea", "buckle": "f3f1ea"}
const STAY := 90.0
const WAIT := 200.0
const UNLOCK := 5             # calls answered before they say hello
const HI := ["Magpie is here! Did you bring snacks?", "Homework's done. Mostly.", "Say the word, boss.", "I told my moms it was chess club."]
const WHOOP := ["Got one!", "On your left!", "Did you SEE that?", "That's going on my wall.", "Timber!"]
const BYE := ["Curfew. Don't have too much fun.", "Chess club's over. See you!", "Text me when there's a robot!"]
static var here: Sidekick
static var ready_at := 0      # clock time in milliseconds

var rig: Rig
var cape: Cape
var vel := Vector3.ZERO
var left := STAY
var mark: Foe
var act := 0.0
var _kind := "cross"
var _wait := 0.0
var _t := 0.0
var _ph := 0.0
var _yaw := 0.0
var _hit := false
var _says: Label3D


static func wait_left() -> int: return maxi(0, (ready_at - Time.get_ticks_msec()) / 1000)


static func summon() -> void:
	if is_instance_valid(here): return
	var h := Game.hero; here = Sidekick.new(); Game.main.add_child(here); var a := h.eye.yaw + 2.4; here.global_position = h.global_position + Vector3(-sin(a) * 60.0, 46.0, -cos(a) * 60.0); here._say(HI[randi() % HI.size()]); Sfx.play("takeoff"); Game.bump("teamups")


func _ready() -> void:
	rig = Rig.new(); add_child(rig); rig.springy = true; rig.setup("hf", Parts.hero(LOOK, SUIT, true)); rig.fist = .7; rig.scale = Vector3.ONE * .93; cape = Cape.new(); add_child(cape); cape.process_mode = Node.PROCESS_MODE_DISABLED; cape.setup(rig, SUIT); rig.expression("happy")


func _say(t: String) -> void:
	if _says == null: _says = Label3D.new(); _says.font = load("res://assets/fonts/comic-neue-bold.woff2"); _says.font_size = 44; _says.outline_size = 18; _says.pixel_size = .0066; _says.modulate = Color("26202f"); _says.outline_modulate = Color("bfeaf5"); _says.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _says.position.y = 2.3; _says.alpha_cut = Label3D.ALPHA_CUT_DISCARD; add_child(_says)
	_says.text = t; _says.visible = true; get_tree().create_timer(3.2).timeout.connect(func() -> void: if is_instance_valid(_says) and _says.text == t: _says.visible = false)


func _process(dt: float) -> void:
	var h := Game.hero; if h == null: return
	_t += dt; left -= dt; act -= dt; _wait -= dt
	var p := global_position; var flying: bool = h.mode != Hero.WALK or p.y > Plan.ground(p.x, p.z) + 3.0
	if left <= 0.0 or h.indoors or not Game.playing:
		if left > -90.0 and left <= 0.0: left = -100.0; _say(BYE[randi() % BYE.size()]); Game.expire(self, 4.0); ready_at = Time.get_ticks_msec() + int(WAIT * 1000)
		elif left > 0.0: left = 0.0
		vel = vel.lerp(Vector3(sin(_yaw) * -30.0, 38.0, cos(_yaw) * -30.0), 1.0 - exp(-1.6 * dt)); _move(dt, true); return
	if mark == null or not is_instance_valid(mark) or mark.down or mark.center().distance_to(h.chest()) > 38.0: mark = _pick(h)
	var goal := h.global_position + h.fwd().rotated(Vector3.UP, 2.2) * 2.6 + Vector3(0, .8 if h.mode != Hero.WALK else 0.0, 0); var top := maxf(h.velocity.length() + 16.0, 26.0)
	if mark: goal = mark.center() - Vector3(0, 1.1, 0) + (p - mark.center()).normalized() * (1.2 + mark.reach); goal.y = maxf(goal.y, Plan.ground(goal.x, goal.z)); flying = flying or absf(goal.y - p.y) > 1.5
	var to := goal - p; var d := to.length()
	if d > 260.0: global_position = h.global_position + Vector3(-h.fwd().x * 40.0, 24.0, -h.fwd().z * 40.0); vel = h.velocity; cape.setup(rig, SUIT); return
	vel = vel.lerp(to.limit_length(1.0) * minf(top, d * 3.4) if d > .5 else Vector3.ZERO, 1.0 - exp(-6.0 * dt))
	if mark and d < 1.7 and act <= 0.0 and _wait <= 0.0: act = .42; _hit = false; _wait = randf_range(.62, 1.0); _kind = ["jab", "cross", "kick", "upper"][randi() % 4]
	if act > 0.0 and act < .27 and not _hit and mark and is_instance_valid(mark):
		_hit = true; var push := (mark.center() - p).normalized(); push.y = .1; var big := _kind in ["kick", "upper"]
		if mark.hit((9.0 + Game.level() * .6) * Rules.bal().get("pal", 1.0), push * (12.0 if big else 4.0) + Vector3(0, 4.0 if big else 0.0, 0), big, "pal"): Game.fx.hit(mark.center(), .9, Fx.COLD); Sfx.at("hit", p); if mark.down and randf() < .6: _say(WHOOP[randi() % WHOOP.size()])
	_move(dt, flying)


func _pick(h: Hero) -> Foe:
	var b: Foe = null; var r := 34.0
	for f in Foe.all:
		if f.down or f.c.has("inert") or f.state == Foe.HELD or (f.state == Foe.IDLE and h.center_dist(f.center()) > 18.0): continue
		var d := f.center().distance_to(h.chest()) + (4.0 if f == h.gripped else 0.0); if d < r: r = d; b = f
	return b


func _move(dt: float, flying: bool) -> void:
	var p := global_position + vel * dt; var g := maxf(Plan.ground(p.x, p.z), Plan.SEA); p.y = maxf(p.y, g)
	if vel.length() > 1.0:      # no walking through walls
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1, 0), p + Vector3(0, 1, 0) + vel.normalized() * .4, 1))
		if not hit.is_empty(): vel = vel.slide(hit.normal) + Vector3(0, 9.0, 0) * (1.0 if absf(hit.normal.y) < .5 else 0.0); p = global_position + vel * dt
	if not flying: p.y = lerpf(p.y, g if p.y < g + 1.2 else p.y - 14.0 * dt, 1.0 - exp(-10.0 * dt))
	global_position = p; var sp := vel.length(); var f := mark.center() - p if mark and is_instance_valid(mark) else vel if sp > 1.0 else Game.hero.fwd() if Game.hero else Vector3.FORWARD
	_yaw = lerp_angle(_yaw, atan2(-f.x, -f.z), 1.0 - exp(-9.0 * dt)); var lean := smoothstep(9.0, 30.0, sp) if flying and act <= 0.0 else 0.0
	rotation = Vector3((-PI * .5 + asin(clampf(vel.y / maxf(sp, .1), -1, 1))) * lean, _yaw, 0); rig.position.y = lerpf(rig.position.y, -1.0 * lean, 1.0 - exp(-8.0 * dt))
	if act > 0.0: Poses.strike(rig, _kind, 1.0 - act / .42)
	elif flying and lean > .3: Poses.fly(rig, _t, .4, 0.0)
	elif flying: Poses.hover(rig, _t, Vector2(0, clampf(sp / 20.0, 0, 1)))
	elif sp > 1.2: _ph += dt * sp * 1.5; Poses.gait(rig, _ph, clampf((sp - 2.0) / 5.0, 0.0, 1.4))
	elif mark: Poses.guard(rig, _t)
	else: Poses.idle(rig, _t, true)
	rig.commit(dt, 30.0 if act > 0.0 else 14.0); cape.step(dt, vel)


func _exit_tree() -> void: if here == self: here = null
