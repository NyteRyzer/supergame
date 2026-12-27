class_name Races
extends Node3D
## Sky runs: fly the rings, beat the clock, take the medal money. Best times are kept.

const RUNS := [
	{"name": "Downtown Slalom", "at": Vector3(44, 0, -44), "par": [30.0, 40.0, 55.0], "pts": [[44, 40, -44], [44, 45, -150], [90, 60, -220], [176, 75, -220], [220, 60, -132], [220, 45, 0], [176, 40, 44], [44, 50, 44], [-44, 65, 0], [-44, 40, -120]]},
	{"name": "Five Bridges", "at": Vector3(440, 0, 700), "par": [34.0, 44.0, 60.0], "pts": [[440, 30, 640], [440, 22, 572], [440, 34, 440], [440, 24, 308], [440, 36, 176], [440, 24, 44], [440, 36, -100], [440, 24, -220], [440, 36, -350], [440, 24, -484], [440, 60, -620]]},
	{"name": "Harbor Loop", "at": Vector3(880, 0, 570), "par": [42.0, 54.0, 72.0], "pts": [[900, 40, 616], [1050, 30, 760], [1150, 20, 560], [1250, 60, 380], [1120, 30, 180], [960, 45, 20], [960, 25, -200], [1000, 90, -420], [836, 160, -500], [748, 120, -300], [748, 70, -88]]},
	{"name": "The Long Way Home", "at": Vector3(-900, 0, 60), "par": [75.0, 95.0, 125.0], "pts": [[-1000, 60, 44], [-1400, 90, 200], [-1850, 60, 470], [-2300, 120, 260], [-2900, 170, -300], [-3000, 60, 75], [-3650, 80, 430], [-4150, 260, -760], [-4650, 70, 330], [-5200, 60, 100], [-5522, 70, 140]]},
]
const PRIZE := [250, 150, 80]
var on := -1
var i := 0
var t := 0.0
var rings: Array[Node3D] = []
var _gates: Array[Node3D] = []
var _path: Array = []         # where you were, ten times a second
var _ghost: Rig
var _best: Array = []
var _gt := 0.0


func _ready() -> void:
	for k in RUNS.size():
		var g := _ring(3.2, Color("8fdbe0")); add_child(g); var p: Vector3 = RUNS[k].at; g.position = Vector3(p.x, Plan.ground(p.x, p.z) + 3.6, p.z); _gates.append(g)


static func _ring(r: float, k: Color) -> Node3D:
	var m := Mesher.new(); k.a = Mesher.GLOW
	for a in 20: var u := a * TAU / 20; var w := (a + 1) * TAU / 20; m.beam(Vector3(cos(u) * r, sin(u) * r, 0), Vector3(cos(w) * r, sin(w) * r, 0), r * .09, k)
	return m.node()


func near(p: Vector3) -> Dictionary:
	if on >= 0: return {}
	for k in RUNS.size():
		if Vector2(p.x - RUNS[k].at.x, p.z - RUNS[k].at.z).length() < 5.0: return {"label": "Sky run: " + RUNS[k].name, "id": "race:%d" % k}
	return {}


func start(k: int) -> void:
	var best: float = Game.s.runs.get(str(k), 0.0); var par: Array = RUNS[k].par
	if await Screen.ask(RUNS[k].name, "Fly through every ring. Gold %ds, silver %ds, bronze %ds. %s" % [par[0], par[1], par[2], "Your best: %.1fs." % best if best > 0.0 else "No time set yet."], ["Fly it", "Not now"]) != 0: return
	var h := Game.hero; on = k; i = 0; t = -.01; Game.director.enabled = false
	if not h.suited: h.change()
	for q: Array in RUNS[k].pts: var g := _ring(11.0, Color("ffd23f")); add_child(g); g.position = _pt(q); rings.append(g)
	for a in rings.size(): var to: Vector3 = (rings[mini(a + 1, rings.size() - 1)].position - (rings[a].position if a < rings.size() - 1 else rings[a - 1].position)); rings[a].rotation.y = atan2(to.x, to.z)
	_path = []; _best = Game.s.ghosts.get(str(k), [])
	if _best.size() > 30: _ghost = Rig.new(); add_child(_ghost); _ghost.setup(Game.body_id(true), Parts.hero(Game.s.look, Game.suit_of(Game.s.suit), true)); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ghost.gdshader"); m.render_priority = 121; m.set_shader_parameter("tint", Color("fffaf0")); m.set_shader_parameter("k", .30); _ghost.mi.material_override = m; _ghost.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.take_off(); Sfx.play("go"); Game.say("%s to boost. %s" % [Game.key("dodge"), "The ghost is your best run. Beat it!" if _ghost else "Go!"])


static func _pt(q: Array) -> Vector3: return Vector3(q[0], q[1] + (Plan.ground(q[0], q[2]) if q[0] < -925 else 0.0), q[2])


func goal() -> Dictionary: return {"text": "%s  %.1fs  ring %d of %d" % [RUNS[on].name, maxf(t, 0), i + 1, rings.size()], "pos": rings[i].position} if on >= 0 and i < rings.size() else {}


func _physics_process(dt: float) -> void:
	for g in _gates: g.rotation.y += dt * .8; g.visible = on < 0
	if on < 0: return
	t += dt; var h := Game.hero; _shadow(dt, h); var r := rings[i]; r.scale = Vector3.ONE * (1.0 + .08 * sin(t * 9))
	var v := h.chest() - r.position
	if v.length() < 13.0 + h.velocity.length() * dt * .5:
		Game.fx.ring(r.position, 9.0, Color("ffd23f")); r.visible = false; i += 1; Sfx.play("ring"); h.charge = minf(h.charge + 12.0, 100.0)
		if i >= rings.size(): _finish()
	elif t > RUNS[on].par[2] * 2.0 or h.mode == Hero.KO or h.indoors: Game.say("Run over. The rings will be here.", "bad"); _clear()


func _finish() -> void:
	var k := str(on); var par: Array = RUNS[on].par; var medal := 3
	for m in 3: if t <= par[m]: medal = m; break
	var had := int(Game.s.log.get("medal" + k, 3)); var best: float = Game.s.runs.get(k, 999.0)
	if t < best: Game.s.runs[k] = snappedf(t, .01); Game.s.ghosts[k] = _path.duplicate()
	Game.bump("races")
	var cash := 0
	for m in range(medal, had): cash += PRIZE[m]
	if medal < had: Game.s.log["medal" + k] = medal
	Game.pay(cash if cash > 0 else 15, "Sky run: " + ["gold", "silver", "bronze", "finished"][medal]); Game.gain("hero", 60); Sfx.play("win"); Game.hud.banner = "%s  %.1fs" % [["Gold!", "Silver!", "Bronze!", "Finished"][medal], t]; Game.hud.banner_t = 0.0; _clear(); Game.save()


## Writes down this run and flies the best one beside it.
func _shadow(dt: float, h: Hero) -> void:
	while _path.size() / 3 <= int(t * 10.0) and _path.size() < 4500: var p := h.global_position; _path.append_array([snappedf(p.x, .1), snappedf(p.y, .1), snappedf(p.z, .1)])
	if _ghost == null: return
	var f := maxf(t, 0.0) * 10.0; var a := int(f); var n := _best.size() / 3
	if a >= n - 1: _ghost.visible = false; return
	var at := func(j: int) -> Vector3: j = clampi(j, 0, n - 1) * 3; return Vector3(_best[j], _best[j + 1], _best[j + 2])
	var p0: Vector3 = at.call(a); var p1: Vector3 = at.call(a + 1); _ghost.global_position = p0.lerp(p1, f - a); var v: Vector3 = at.call(a + 3) - at.call(a - 1)
	if v.length() > 2.0: _ghost.global_basis = _ghost.global_basis.slerp(Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < .97 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI * .5), 1.0 - exp(-8.0 * dt)).orthonormalized()
	_gt += dt; Poses.fly(_ghost, _gt, .6, 0.0); _ghost.commit(dt, 14.0)


func _clear() -> void:
	if _ghost: _ghost.queue_free(); _ghost = null
	for r in rings: r.queue_free()
	rings.clear(); on = -1; Game.director.enabled = true
