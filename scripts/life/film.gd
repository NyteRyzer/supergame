class_name Film
extends Screen
## A scene played out in the city itself, one framed panel at a time: actors, a moving camera, captions, balloons.
## Shots are plain data (see Reel). A tap moves on, Esc leaves.

var shots: Array = []
var on := -1
var t := 0.0
var cast: Array[Extra] = []
var things: Array = []        # [node, how it moves]
var stage: Node3D
var _cover := 1.0             # 1: the page hides the picture. 0: open
var _shut := false            # on the way to the next panel
var _quit := false
var _cues: Array = []
var _keep := {}
var _boxes: Array = []        # inset panels: [control, rig, data]
var _top: Control
var _len := 1.0
var _frame := Rect2()
var _clean := false           # the last cut was a straight one


static func run(list: Array) -> void: var f := Film.new(); f.shots = list; Game.hud.open(f); await f.done


func build() -> void:
	dim = 0.0; closable = false; var h := Game.hero; stage = Node3D.new(); Game.main.add_child(stage)
	_keep = {"pos": h.global_position, "yaw": h.eye.yaw, "frozen": h.frozen, "visible": h.visible, "calls": Game.director.enabled, "sky": Weather.force}
	h.frozen = true; h.visible = false; Game.director.enabled = false; h.velocity = Vector3.ZERO
	_top = Page.new(); _top.film = self; _top.set_anchors_preset(Control.PRESET_FULL_RECT); _top.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_top); _start(0)


func _start(i: int) -> void:
	on = i; t = 0.0; _shut = false; _clear(); var d: Dictionary = shots[i]; var h := Game.hero; var at: Vector3 = d.get("at", Vector3.ZERO)
	if d.has("roof"): at = peak(d.roof, d.get("yaw", 0.0)) if d.get("peak", false) else brink(d.roof, d.get("yaw", 0.0))
	stage.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(d.get("yaw", 0.0))), at)
	h.global_position = at if at.distance_to(h.global_position) > 1.0 else h.global_position; Game.world.film_hour = d.get("hour", Game.world.film_hour); Weather.force = d.get("sky", "clear"); Game.world.air.settle()
	for q: Node3D in [Game.crowd, Game.traffic]: q.visible = not d.get("empty", true); q.set_physics_process(q.visible)
	if d.has("music"): Sfx.score(d.music)
	for a: Dictionary in d.get("cast", []): var e := Extra.new(); e.d = a; e.film = self; stage.add_child(e); e.build(); cast.append(e)
	for a: Dictionary in d.get("things", []): var n := _thing(a); stage.add_child(n); things.append([n, a, false])
	_cues = d.get("cues", []).duplicate(); _len = d.get("len", 4.0)
	for a: Array in d.get("say", []): _len = maxf(_len, float(a[2]) + 1.5 + (a[1] as String).length() * .045)
	if d.has("cap"): _len = maxf(_len, 1.5 + (d.cap as String).length() * .048)
	for a: Dictionary in d.get("inset", []): _box(a)
	_move(0.0); _look(); Game.world.city.attend(h.eye.cine[0])


## The outer edge of the roof over a spot, looking the way a scene faces.
static func brink(p: Vector3, yaw: float) -> Vector3:
	var sp := Game.world.get_world_3d().direct_space_state; var dir := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.FORWARD
	var top := func(q: Vector3) -> float: var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, 700, q.z), Vector3(q.x, -10, q.z), 1)); return r.position.y if not r.is_empty() else 0.0
	var y: float = top.call(p); var at := p
	for i in 60:
		var q := p + dir * i * .5
		if absf(float(top.call(q)) - y) > .6: break
		at = q
	return Vector3(at.x, y, at.z) - dir * .45


## The highest line of a sloped roof, a few metres ahead of a spot.
static func peak(p: Vector3, yaw: float) -> Vector3:
	var sp := Game.world.get_world_3d().direct_space_state; var dir := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.FORWARD; var best := p
	for i in 40:
		var q := p + dir * i * .2; var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, 700, q.z), Vector3(q.x, -10, q.z), 1))
		if not r.is_empty() and r.position.y > best.y + .02: best = r.position
	return best


func _clear() -> void:
	for e in cast: e.queue_free()
	for q: Array in things: q[0].queue_free()
	for q: Array in _boxes: q[0].queue_free()
	cast.clear(); things.clear(); _boxes.clear()


func _finish() -> void:
	_clear(); stage.queue_free(); var h := Game.hero; h.eye.cine = []; h.frozen = _keep.frozen; h.visible = _keep.visible; h.global_position = _keep.pos; Game.director.enabled = _keep.calls; Weather.force = _keep.sky; Game.world.film_hour = -1.0; Game.world.air.settle()
	for q: Node3D in [Game.crowd, Game.traffic]: q.visible = true; q.set_physics_process(true)
	Sfx.score(""); h.eye.snap(); close()


func _process(dt: float) -> void:
	super(dt); dt = minf(dt, .1); var sf := Game.hud.safe; var l := maxf(20.0, sf.offset_left); var r := maxf(20.0, -sf.offset_right); _frame = Rect2(l, 20, size.x - l - r, size.y - 82)
	if _shut:
		_cover += dt / .17
		if _cover >= 1.0:
			_cover = 1.0
			if _quit or on + 1 >= shots.size(): _finish(); return
			_start(on + 1); return
	else: _cover = maxf(_cover - dt / .24, 0.0)
	t += dt; _move(dt); _look()
	while not _cues.is_empty() and _cues[0][0] <= t: _cue(_cues.pop_front())
	for q: Array in _boxes: var b: Control = q[0]; var a: Dictionary = q[2]; var k := _pop(t - float(a.get("t", .3)), .3); var w := b.size.x; var right: bool = a.get("side", "r") == "r"; b.position = Vector2(size.x - 44 - w * k + (1.0 - k) * 60.0 if right else 44 - (w + 80) * (1.0 - k), a.get("y", 96.0)); b.visible = k > .01
	if t >= _len and not _shut: next()


func next() -> void:
	if _shut: return
	_shut = true; if not _quit and on + 1 < shots.size() and shots[on + 1].get("wipe", "page") == "cut": _cover = 1.0      # a straight cut
	else: Sfx.play("swish")


func skip() -> void: _quit = true; next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(_frame.end.x - 150, _frame.end.y, 170, 80).has_point(e.position): skip()
		elif t > .35: next()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("menu"): get_viewport().set_input_as_handled(); skip()
	elif t > .35 and (e.is_action_pressed("ui_accept") or e.is_action_pressed("jump") or e.is_action_pressed("use")): get_viewport().set_input_as_handled(); next()


static func _pop(x: float, secs: float) -> float:
	x = clampf(x / secs, 0.0, 1.0); return 1.0 - pow(1.0 - x, 3) * (1.0 - 1.6 * x)


# ------------------------------------------------------------------ camera
static func _along(a: Variant, k: float) -> Vector3:
	if a is Vector3: return a
	var n: int = a.size() - 1; if n < 1: return a[0]
	if n == 1: return (a[0] as Vector3).lerp(a[1], k)
	var f := clampf(k * n, 0.0, n - .0001); var i := int(f); return (a[i] as Vector3).cubic_interpolate(a[i + 1], a[maxi(i - 1, 0)], a[mini(i + 2, n)], f - i)


func _look() -> void:
	var d: Dictionary = shots[on]; var at := minf(t, d.get("freeze", INF)); var k := clampf(at / _len, 0.0, 1.0)
	match d.get("ease", "both"):
		"both": k = lerpf(k, smoothstep(0.0, 1.0, k), .7)
		"out": k = 1.0 - pow(1.0 - k, 2.4)
		"in": k = pow(k, 2.2)
	var p := _along(d.cam, k); var q := _along(d.look, k)
	if d.has("rel"): var c: Vector3 = cast[d.rel].position; p += c; q += c
	elif d.has("track"): q += cast[d.track].position
	var a: float = d.get("hand", 1.0); var v := at * 1.3
	p += Vector3(sin(v * 1.1) + sin(v * 2.3 + 1.0) * .5, sin(v * 1.7 + 2.0) + sin(v * 2.9) * .4, 0) * .018 * a; q += Vector3(sin(v * .9 + 4.0), sin(v * 1.4 + 1.0), 0) * .03 * a
	var f: Variant = d.get("fov", 46.0); Game.hero.eye.cine = [stage.to_global(p), stage.to_global(q), lerpf(f[0], f[1], k) if f is Array else float(f), deg_to_rad(d.get("roll", 0.0)), d.get("rush", 0.0)]


# ------------------------------------------------------------------ what moves
func _move(dt: float) -> void:
	var stop: float = shots[on].get("freeze", INF); var at := minf(t, stop); if t > stop + .02: return
	for e in cast: e.step(at, dt)
	for q: Array in things:
		var n: Node3D = q[0]; var d: Dictionary = q[1]; var u := maxf(at - float(d.get("t", 0.0)), 0.0); var p: Vector3 = d.at
		if d.has("path"): p = way(d.path, at)
		else: p += (d.get("vel", Vector3.ZERO) as Vector3) * u + Vector3(0, -float(d.get("fall", 0.0)) * .5 * u * u, 0)
		var low: float = d.get("floor", -INF)
		if p.y <= low and d.has("floor"):
			p.y = low
			if not q[2]: q[2] = true; var g := stage.to_global(p); Game.fx.puff(g + Vector3(0, .4, 0), 7, Color("d9cbb4"), 1.1, 3.5); Game.fx.chunks(g, 5); Game.hero.eye.shake(.35); Sfx.at("crash", g, .7)
		elif d.has("spin"): n.rotation = (d.get("rot", Vector3.ZERO) as Vector3) + (d.spin as Vector3) * u
		n.position = p; n.visible = at >= float(d.get("t", 0.0))


## Where a path [[time, place], ...] has got to.
static func way(a: Array, at: float) -> Vector3:
	if at <= a[0][0]: return a[0][1]
	for i in a.size() - 1:
		if at < a[i + 1][0]: var k := (at - float(a[i][0])) / (float(a[i + 1][0]) - float(a[i][0])); return (a[i][1] as Vector3).lerp(a[i + 1][1], k)
	return a[-1][1]


static func _thing(d: Dictionary) -> Node3D:
	var n: Node3D; var k: String = d.kind; var m := Mesher.new()
	match k:
		"slab":
			var s: Vector3 = d.get("size", Vector3(3, .7, 2.4)); var a := Mesher.col("d8cdb8"); var b := Mesher.col("a89f92"); var r := RandomNumberGenerator.new(); r.seed = int(s.x * 100 + d.at.x * 7); m.box(Vector3(0, -s.y * .5, 0), s, a, -1, 0, b); var hx := s.x * .5; var hz := s.z * .5; var hy := -s.y * .5; m.quad(Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3.DOWN, b)
			for i in int(s.x * 1.5): var e := Vector3(r.randf_range(-.5, .5) * s.x, r.randf_range(-.7, -.2) * s.y, (.5 if i % 2 else -.5) * s.z); m.box(e, Vector3(r.randf_range(.5, 1.3), r.randf_range(.4, 1.0) * s.y, r.randf_range(.3, .8)), b if i % 3 else a)
			for i in int(s.x): var z := r.randf_range(-.4, .4) * s.z; m.beam(Vector3(s.x * .5, r.randf_range(-.2, .2) * s.y, z), Vector3(s.x * .5 + r.randf_range(.5, 1.2), r.randf_range(-.6, .3), z), .06, Mesher.col("8a4b35"))
			n = m.node()
		"crate": 
			m.box(Vector3(0, -.85, 0), Vector3(2.2, 1.7, 2.2), Mesher.col("b98a5a")); m.box(Vector3(0, -.1, 0), Vector3(2.3, .2, 2.32), Mesher.col("8a5f3a"))
			for x: float in [-1.0, 0.0, 1.0]: m.box(Vector3(x, -.87, 0), Vector3(.18, 1.76, 2.3), Mesher.col("8a5f3a"))
			n = m.node()
		_: n = Mesher.prop_node(k, d.get("tint", Color.WHITE))
	n.rotation = d.get("rot", Vector3.ZERO); n.scale = Vector3.ONE * d.get("scale", 1.0); return n


func _cue(c: Array) -> void:
	var fx := Game.fx; var p: Vector3 = stage.to_global(c[2]) if c.size() > 2 and c[2] is Vector3 else stage.global_position
	match c[1]:
		"snd": Sfx.play(c[2], c[3] if c.size() > 3 else 1.0)
		"shake": Game.hero.eye.shake(c[2])
		"puff": fx.puff(p, c[3], Color("d9cbb4"), c[4], c[4] * 2.6)
		"smoke": fx.puff(p, c[3], Color("4a4458"), c[4], c[4] * 1.6)
		"dust": fx.dust(p, c[3])
		"chunks": fx.chunks(p, c[3], Color("b9ad9c"), .4, 9.0)
		"crack": fx.crack(p, c[3])
		"quake": fx.quake(p, c[3], ["f2703a", "ffd23f", "fff8d8"], false); Sfx.play("slam"); Game.hero.eye.shake(.8)
		"blast": fx.blast(p, c[3]); Sfx.play("boom"); Game.hero.eye.shake(.7)
		"word": fx.word(c[3], p, c[4])
		"burst": fx.say_burst(c[3], p, c[4])
		"sonic": fx.sonic(cast[c[2]], cast[c[2]].global_position, stage.global_basis * (c[3] as Vector3), ["fffaf0", "ffffff"]); Sfx.play("sonic"); Game.hero.eye.shake(.7)
		"bolt": Game.world.air.lightning()
		"flash": _top.flash = 1.0; Sfx.play("shutter")
		"hit": Game.hero.eye.impact(1.0)
		"face": cast[c[2]].rig.expression(c[3])


## A smaller panel sliding over the big one.
func _box(a: Dictionary) -> void:
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.clip_contents = false; c.size = a.get("size", Vector2(330, 400)); var hold := Control.new(); hold.clip_contents = true; hold.size = c.size; hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(hold)
	var back := Rays.new(); back.k = a.get("bg", ["f2b632", "d98b2a"]); back.size = c.size; hold.add_child(back); var st := Stage3.new(Vector2i(int(c.size.x * 1.5), int(c.size.y * 1.5))); st.stretch = true; st.custom_minimum_size = Vector2.ZERO; st.size = c.size; hold.add_child(st); st.shot(a.get("cam", Vector3(.25, 1.62, -1.75)), a.get("look", Vector3(0, 1.5, 0)), a.get("fov", 34.0)); var w := Reel.who(a.who); var r := st.add_actor(w[0], w[1], a.get("pose", "talk"), Vector3.ZERO, a.get("yaw", 0.0), a.get("face", "neutral"))
	var rim := Rim.new(); rim.size = c.size; rim.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(rim); add_child(c); move_child(_top, -1); c.visible = false; _boxes.append([c, r, a, st])


class Rays extends Control:
	var k: Array
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(k[0])); var m := size * Vector2(.5, .45)
		for i in 18: var a := i * TAU / 18; draw_colored_polygon(PackedVector2Array([m, m + Vector2.from_angle(a) * 600, m + Vector2.from_angle(a + TAU / 36) * 600]), Color(Color(k[1]), .7))


class Rim extends Control:
	func _draw() -> void: draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Ink.PAPER, false, 14); draw_rect(Rect2(Vector2(-8, -8), size + Vector2(16, 16)), Ink.LINE, false, 5); draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Ink.LINE, false, 4)


# ------------------------------------------------------------------ the page round the picture
class Page extends Control:
	var film: Film
	var flash := 0.0

	func _process(dt: float) -> void: flash = maxf(flash - dt * 3.5, 0.0); queue_redraw()

	func _draw() -> void:
		if film.on < 0 or not film.stage or film.stage.is_queued_for_deletion(): return
		var d: Dictionary = film.shots[film.on]; var r := film._frame; var P := Color("fbf3dd"); var t := film.t; if r.size.x < 10: return
		if flash > 0.0 and Game.opts.get("flash", true): draw_rect(r, Color(1, 1, .96, flash * .9))
		if d.has("title"): _title(d.title, t, r)
		if d.has("card"): card(self, d.card[0], d.card[1], t - float(d.card[2]), r)
		if d.has("art"): _art(t - float(d.art), r)
		for q: Array in d.get("say", []): _say(q, t, r)
		if d.has("cap"): _cap(d.cap, t, r, d.get("cap_at", "tl"))
		var c := film._cover
		if c > 0.0:      # the page sweeps across
			var w := r.size.x + 320.0; var x := r.position.x - 160.0; var a := x if film._shut else x + w * (1.0 - c); var b := x + w * c if film._shut else x + w; var k := 90.0
			for e: Array in [[26.0, Ink.LINE], [16.0, Ink.RED], [0.0, P]]:
				var o: float = e[0]; draw_colored_polygon(PackedVector2Array([Vector2(a - o + k - 70, r.position.y), Vector2(b + o + k, r.position.y), Vector2(b + o - k, r.end.y), Vector2(a - o - k - 70 * float(c >= .99), r.end.y)]), e[1])
		draw_rect(Rect2(0, 0, size.x, r.position.y), P); draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), P); draw_rect(Rect2(0, 0, r.position.x, size.y), P); draw_rect(Rect2(r.end.x, 0, size.x - r.end.x, size.y), P); draw_rect(r, Ink.LINE, false, 7)
		var tail := "Tap: next" if Game.touch else "%s: next   %s: skip" % [Game.key("jump"), "START" if Game.pad else "Esc"]; var edge := r.end.x - 4
		if Game.touch: Ink.panel(self, Rect2(r.end.x - 124, r.end.y + 11, 124, 42), Ink.SUN, 3, 3, 4); Ink.text(self, Vector2(r.end.x - 62, r.end.y + 40), "SKIP", 25, Ink.LINE, true, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_CENTER); edge -= 142.0
		Ink.text(self, Vector2(edge, size.y - 22), tail, 19, Ink.DIM, false, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_RIGHT); if d.has("head") or film.shots[0].has("head"): Ink.text(self, Vector2(r.position.x + 4, size.y - 20), (d.get("head", film.shots[0].get("head", "")) as String).to_upper(), 28, Ink.RED, true)
		for i in film.shots.size(): draw_circle(Vector2(size.x * .5 + (i - (film.shots.size() - 1) * .5) * 20.0, size.y - 30), 6.0, Ink.LINE); draw_circle(Vector2(size.x * .5 + (i - (film.shots.size() - 1) * .5) * 20.0, size.y - 30), 3.6, Ink.RED if i == film.on else Ink.PAPER)

	func _cap(s: String, t: float, r: Rect2, at: String) -> void:
		var ls: Array = Ink.wrap(s, 23, minf(560.0, r.size.x * .56)); var w := 0.0; for q: String in ls: w = maxf(w, Ink.width(q, 23))
		var h := ls.size() * 29.0 + 18.0; var k := Film._pop(t - .15, .28); if k < .02: return
		var p := Vector2(r.position.x + 18 if at.ends_with("l") else r.end.x - w - 46, r.position.y + 18 if at.begins_with("t") else r.end.y - h - 22); p.x += (k - 1.0) * (220.0 if at.ends_with("l") else -220.0)
		Ink.panel(self, Rect2(p, Vector2(w + 28, h)), Ink.SUN, 4, 4, 5); var left := int((t - .3) * 52.0)
		for i in ls.size(): var q: String = ls[i]; Ink.text(self, p + Vector2(15, 31 + i * 29), q.substr(0, maxi(left, 0)), 23); left -= q.length()

	func _say(q: Array, t: float, r: Rect2) -> void:
		var u := t - float(q[2]); if u < 0.0 or (q.size() > 3 and t > float(q[3])): return
		var k := Film._pop(u, .24); var cam := get_viewport().get_camera_3d(); var a: Vector2; var i: int = q[0]
		if i < 0: var b: Array = film._boxes[-i - 1]; a = (b[0] as Control).position + (b[0] as Control).size * Vector2(.5, .42)
		else:
			var hd := film.cast[i].mouth(); if cam.is_position_behind(hd): return
			a = cam.unproject_position(hd) - global_position
		var loud: bool = q[1] == (q[1] as String).to_upper(); var sz := 30 if loud else 25; var ls: Array = Ink.wrap(q[1], sz, 300.0); var w := 0.0; for s: String in ls: w = maxf(w, Ink.width(s, sz, loud))
		var e := Vector2(w * .5 + (52 if loud else 36), ls.size() * sz * .62 + (44 if loud else 26)); var side := -1.0 if a.x > r.get_center().x else 1.0; var c := a + Vector2(side * (e.x * .55 + 60.0), -e.y - 74.0); if i < 0: c = a + Vector2(-60.0, (film._boxes[-i - 1][0] as Control).size.y * .58 + e.y * .4)
		c.x = clampf(c.x, r.position.x + e.x + 14, r.end.x - e.x - 14); c.y = clampf(c.y, r.position.y + e.y + 14 + (70.0 if c.x < r.size.x * .6 and film.shots[film.on].has("cap") and film.shots[film.on].get("cap_at", "tl") == "tl" else 0.0), r.end.y - e.y - 14)
		var tip := c.lerp(a, .80) if c.distance_to(a) > 40.0 else a; var n := (tip - c).normalized().orthogonal() * (17.0 if not loud else 22.0); draw_set_transform(c, 0.0, Vector2.ONE * k); var root := (tip - c).limit_length(minf(e.x, e.y) * .55)
		for g: Array in [[5.0, Ink.LINE], [0.0, Color("fffdf4")]]:
			var o: float = g[0]; var pts := PackedVector2Array(); var m := 36 if not loud else 26
			for j in m: var an := j * TAU / m; var z := 1.0 if not loud else (1.16 if j % 2 else .88) + sin(j * 2.7) * .05; pts.append(Vector2(cos(an), sin(an)) * (e * z + Vector2(o, o)))
			draw_colored_polygon(pts, g[1]); var tl := (tip - c); draw_colored_polygon(PackedVector2Array([root + n * (1.0 + o * .07), tl + tl.normalized() * o * 2.0, root - n * (1.0 + o * .07)]), g[1])
		for j in ls.size(): Ink.text(self, Vector2(0, sz * .36 + (j - (ls.size() - 1) * .5) * sz * 1.18), ls[j], sz, Ink.LINE if not loud else Ink.RED, loud, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2.ZERO)

	func _title(q: Array, t: float, r: Rect2) -> void:
		var u := t - float(q[2]); if u < 0.0: return
		var k := Film._pop(u, .35); var c := r.get_center() + Vector2(0, float(q[3]) if q.size() > 3 else 0.0); var sz := 190 if Ink.width(q[0], 190, true) < r.size.x - 120 else 120
		draw_set_transform(c, -.05, Vector2.ONE * (2.2 - 1.2 * k)); var al := clampf(u * 6.0, 0, 1)
		Ink.text(self, Vector2(9, 9 + sz * .3), q[0], sz, Color(Ink.LINE, al), true, 34, Color(Ink.LINE, al), HORIZONTAL_ALIGNMENT_CENTER); Ink.text(self, Vector2(0, sz * .3), q[0], sz, Color(Ink.SUN, al), true, 26, Color(Ink.RED, al), HORIZONTAL_ALIGNMENT_CENTER)
		var v := Film._pop(u - .45, .3); if v > 0.0: draw_set_transform(c + Vector2(40, sz * .62), -.05, Vector2(v, 1)); var w := Ink.width(q[1], 54, true) + 60; draw_colored_polygon(PackedVector2Array([Vector2(-w * .5 + 16, -44), Vector2(w * .5 + 16, -44), Vector2(w * .5 - 16, 22), Vector2(-w * .5 - 16, 22)]), Ink.LINE); Ink.text(self, Vector2(0, 8), q[1], 54, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2.ZERO)

	## A name and a warning, slashed across a picture.
	static func card(c: Control, nm: String, words: String, u: float, r: Rect2) -> void:
		if u < 0.0: return
		var k := Film._pop(u, .26); var y := r.end.y - 150.0; var w := maxf(Ink.width(nm, 92, true), Ink.width(words, 27)) + 130.0; var x := r.position.x - w * (1.0 - k)
		for e: Array in [[Vector2(10, 10), Ink.LINE], [Vector2.ZERO, Ink.RED]]: var o: Vector2 = e[0]; c.draw_colored_polygon(PackedVector2Array([Vector2(x, y) + o, Vector2(x + w, y - 26) + o, Vector2(x + w - 44, y + 112) + o, Vector2(x, y + 124) + o]), e[1])
		c.draw_set_transform(Vector2(x + 34, y + 74), -.024); Ink.text(c, Vector2(5, 5), nm, 92, Ink.LINE, true); Ink.text(c, Vector2.ZERO, nm, 92, Color("fffaf0"), true); Ink.text(c, Vector2(4, 36), words, 27, Ink.SUN); c.draw_set_transform(Vector2.ZERO)

	## Gantry's business card.
	func _art(u: float, r: Rect2) -> void:
		if u < 0.0: return
		var k := Film._pop(u, .4); draw_set_transform(r.get_center() + Vector2(r.size.x * .19, (1.0 - k) * 500.0 + 30), -.09 + (1.0 - k) * .9, Vector2.ONE * 1.12); var c := Rect2(-280, -160, 560, 320); draw_rect(Rect2(c.position + Vector2(12, 14), c.size), Color(Ink.LINE, .5)); draw_rect(c, Color("201c2b")); draw_rect(c.grow(-14), Color("f2b632"), false, 4)
		for i in 5: draw_rect(Rect2(-246 + i * 17, -40 - i * 18, 13, 60 + i * 18), Color("f2b632")); draw_line(Vector2(-250, 30), Vector2(-120, -124), Color("d9342b"), 9)
		Ink.text(self, Vector2(-126, -14), "GANTRY & DAUGHTERS", 42, Color("f2b632"), true); Ink.text(self, Vector2(-126, 24), "Demolition since 1961", 25, Color("fbf3dd")); Ink.text(self, Vector2(0, 112), "We clear the way.", 34, Color("fbf3dd"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER); draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ somebody in the scene
class Extra extends Node3D:
	var d := {}
	var film: Film
	var rig: Rig
	var cape: Cape
	var beast: Foe
	var tilt: Node3D
	var _ph := randf() * 6.0
	var _yaw := 0.0
	var _was := Vector3.INF
	var _face := ""
	var _first := true

	func build() -> void:
		physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		if d.who is String and (d.who as String).begins_with("foe:"): beast = Foe.dummy((d.who as String).trim_prefix("foe:")); add_child(beast); beast.dress_up(); return
		tilt = Node3D.new(); tilt.position.y = .95; add_child(tilt); rig = Rig.new(); tilt.add_child(rig); rig.position.y = -.95; rig.springy = true; var w := Reel.who(d.who); rig.setup(w[0], w[1]); rig.fist = d.get("fist", .2); rig.scale = Vector3.ONE * d.get("scale", 1.0); rig.expression(d.get("face", "neutral"))
		if w[2].get("cape", "none") != "none": cape = Cape.new(); add_child(cape); cape.process_mode = Node.PROCESS_MODE_DISABLED; cape.setup(rig, w[2])

	func mouth() -> Vector3: return rig.bone_global(Rig.HEAD).origin + Vector3(0, .10, 0) if rig else beast.center() + Vector3(0, beast.reach, 0)

	func step(at: float, dt: float) -> void:
		var p: Vector3 = Film.way(d.path, at) if d.has("path") else d.get("at", Vector3.ZERO); var v := Vector3.ZERO
		if d.has("path"): v = (Film.way(d.path, at + .05) - Film.way(d.path, at - .05)) / .1
		position = p; var sp := v.length()
		if d.has("yaw"): _yaw = deg_to_rad(float(d.yaw))
		elif Vector2(v.x, v.z).length() > .3: var want := atan2(-v.x, -v.z); _yaw = want if _first else lerp_angle(_yaw, want, 1.0 - exp(-10.0 * dt))
		if d.has("turn") and at > float(d.turn[0]): _yaw = lerp_angle(_yaw if not d.has("yaw") else deg_to_rad(float(d.yaw)), deg_to_rad(float(d.turn[1])), smoothstep(0.0, .35, at - float(d.turn[0])))
		rotation.y = _yaw; var name_ := "idle"; var u := at; var ps: Variant = d.get("pose", "go" if d.has("path") else "idle")
		if ps is String: name_ = ps
		else:
			for q: Array in ps:
				if at >= float(q[0]): name_ = q[1]; u = at - float(q[0])
		if beast:
			var an := name_.trim_prefix("anim:") if name_.begins_with("anim:") else "Run" if sp > 1.0 else "Idle"; if beast.anim.has_animation(an) and beast.anim.current_animation != an: beast.anim.play(an, .15)
			_first = false; return
		var fn := ""
		for q: Array in d.get("faces", []):
			if at >= float(q[0]): fn = q[1]
		if fn != "" and fn != _face: _face = fn; rig.expression(fn)
		var lean := 0.0; var rate := 13.0
		match name_:
			"go": _ph += dt * maxf(sp, .1) * 1.5; Poses.gait(rig, _ph, clampf((sp - 2.0) / 5.0, 0.0, 1.4)) if sp > .4 else Poses.idle(rig, at + _ph)
			"fly": lean = 1.0; Poses.fly(rig, at, clampf(sp / 90.0, 0, 1), 0.0)
			"launch": Poses.launch(rig, clampf(u / .4, 0, 1)); rate = 24.0
			"crouch": Poses.land(rig, .1); rate = 20.0
			"land": Poses.land(rig, clampf((u - .7) / .7, 0, 1)); rate = 30.0
			"perch": Poses.perch(rig, at)
			"guard": Poses.guard(rig, at)
			"hurt": Poses.hurt(rig, clampf(u / .5, 0, 1), 1.0)
			"tumble": Poses.tumble(rig, at)
			"lying": Poses.lying(rig, at)
			_:
				if name_.begins_with("hit:"): Poses.strike(rig, name_.trim_prefix("hit:"), clampf(u / .6, 0, 1)); rate = 28.0
				else: Stage3.strike_pose(rig, name_, at + _ph)
		if d.has("strain"): rig.position.x = sin(at * 61.0) * .008 * float(d.strain); rig.rotation.z = sin(at * 47.0) * .010 * float(d.strain)
		tilt.rotation.x = lerpf(tilt.rotation.x, (-PI * .5 + asin(clampf(v.y / maxf(sp, .1), -1, 1))) * lean, 1.0 if _first else 1.0 - exp(-9.0 * dt)); rig.commit(dt, 99.0 if _first else rate)
		if cape: for i in 24 if _first else 1: cape.step(.016 if _first else dt, film.stage.global_basis * (v - (film.shots[film.on].get("wind", Vector3.ZERO) as Vector3)))
		_first = false
