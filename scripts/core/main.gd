class_name Main
extends Node3D
## Puts the pieces together: world, hero, camera, crowd, traffic, incidents, rooms and interface.

var world: World
var eye: Eye
var hero: Hero
var _save_t := 60.0
var _had_mouse := false


func _init() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF        # only what moves in physics steps asks for it: cars, people, crooks, thrown things


func _ready() -> void:
	Game.main = self
	if has_meta("bare"): return        # tests drive it themselves
	var hud := Hud.new(); add_child(hud); var t := Title.new(); hud.open(t)
	await get_tree().process_frame
	await assemble(func(p: float) -> void: t.progress = p)
	hud.wire(); Options.apply(); Game.places.set_physics_process(false); hero.visible = false; hero.frozen = true; Sfx.music("title"); t.loaded(); _title(t)


func to_title() -> void:
	Net.leave(); Game.playing = false; Game.places._unroom(); hero.visible = false; hero.frozen = true; Sfx.music("title"); var t := Title.new(); Game.hud.open(t); t.loaded(); _title(t)


func _title(t: Title) -> void:
	var r: Variant = await t.done
	Game.places.set_physics_process(true)
	if r is String and r == "continue" and Game.load_save(): begin(false)
	else:
		Game.s = Game.fresh(); var c := Creator.new(); Game.hud.open(c); await c.done; await Story.play(-1); begin(true)


func begin(fresh: bool) -> void:
	hero.eye.cine = []; hero.visible = true; hero.frozen = false; hero.revive(); hero.suited = false; hero.masked = false; hero.suit_id = Game.s.suit; hero.redress(); Game.fx.warm.call_deferred(); Game.playing = true; director_reset()
	if fresh and Game.s.path == "hero": Game.s.tut = 2
	if fresh and Game.s.home == "farmhouse": hero.global_position = Vector3(-5692, Plan.ground(-5692, -58) + .1, -58); hero.yaw = PI
	elif fresh: var q: Vector3 = Plan.PLACES[Game.s.home].pos; hero.global_position = Vector3(q.x, .2, q.z + 2.0); hero.yaw = PI
	else: Game.places.wake_at_home()
	hero.rotation.y = hero.yaw
	if fresh: eye.yaw = hero.yaw; eye.pitch = -.12
	Game.hud.cool = .8        # the key that turned the last page is not a jump
	world.air.settle(); eye.snap(); Game.save(); Sfx.music("day"); Coach.reset()
	Game.grab_mouse()


func director_reset() -> void:
	var d := Game.director
	if d.now: d.now.over = true; d.now.wrap(); d.now = null
	d.recent.clear(); d.next = 40.0 if Game.s.tut >= 4 or Game.s.path == "hero" else 9999.0; d.enabled = true


func assemble(progress: Callable) -> void:
	Parts.thin_out(); world = World.new(); add_child(world); Game.world = world
	await world.build(progress)
	var fx := Fx.new(); add_child(fx); Game.fx = fx; Game.style = Style.new(); add_child(Game.style)
	hero = Hero.new(); eye = Eye.new(); hero.eye = eye; eye.target = hero
	add_child(hero); add_child(eye); eye.ink = world.attach_ink(eye); Game.hero = hero
	hero.redress()
	var cr := Crowd.new(); add_child(cr); Game.crowd = cr
	var tr := Traffic.new(); add_child(tr); Game.traffic = tr
	var di := Director.new(); add_child(di); Game.director = di
	var pl := Places.new(); add_child(pl); Game.places = pl
	hero.global_position = Vector3(110, .2, 44)


func _process(dt: float) -> void:
	if world and hero and not hero.indoors: world.set_hour(world.film_hour if world.film_hour >= 0.0 else Game.s.hour if Game.playing else 17.6)
	if not Game.playing or Game.hud == null: return
	_pace(dt); Coach.step(dt); Daily.step(dt); Medals.step(dt); Game.hud.goal = Goals.now(); _save_t -= dt
	if _save_t < 0.0: _save_t = 60.0; Game.save()
	if Game.s.way.has("x") and not hero.indoors and Vector2(Game.s.way.x - hero.global_position.x, Game.s.way.z - hero.global_position.z).length() < 14.0: Game.s.way = {}; Sfx.play("card")
	var has := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Game.hud.modal: _had_mouse = false; return
	if _had_mouse and not has: _had_mouse = false; Game.hud.open(Options.Pause.new()); return      # a browser takes the mouse back on Esc and does not say so
	_had_mouse = has
	if Game.hud.cool > 0.0: return      # the press that closed a page must not open the next one
	if Input.is_action_just_pressed("keys"): Game.hud.open(Options.Keys.new())
	elif Input.is_action_just_pressed("phone"): Game.hud.open(Phone.new())
	elif Input.is_action_just_pressed("map"): Game.hud.open(BigMap.new())
	elif Input.is_action_just_pressed("menu"): Game.hud.open(Options.Pause.new())


## Turns the graphics down a step when the machine cannot keep up, unless you chose a setting yourself.
var _slow := 0.0
func _pace(dt: float) -> void:
	if Game.quiet or not Game.opts.get("auto_q", true) or int(Game.opts.quality) == 0 or Game.hud.modal or dt > .5: return
	_slow = clampf(_slow + (dt if dt > 1.0 / 28.0 else -dt * 1.5), 0.0, 8.0)
	if _slow >= 8.0: _slow = -6.0; Game.opts.quality = int(Game.opts.quality) - 1; Options.apply(); Game.save_opts(); Game.say("Graphics turned down to keep things smooth.")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST] and Game.playing: Game.save()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Game.playing and Game.hud and not Game.quiet and not Game.hud.modal and not Net.online() and not Game.pad and not OS.has_feature("mobile"): Game.hud.open(Options.Pause.new())
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and Game.hud:
		if Game.hud.screens.is_empty() and Game.playing: Game.hud.open(Options.Pause.new())
		elif not Game.hud.screens.is_empty() and (Game.hud.screens.back() as Screen).closable: (Game.hud.screens.back() as Screen).close()
