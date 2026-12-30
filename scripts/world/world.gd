class_name World
extends Node3D
## The outdoors: land, sea, sky, light and both places on the map.

# hour, sky top, sky middle, haze, sun, ambient, sunlight, cloud, night
const SKY := [
	[0.0, "141a44", "26305e", "39457c", "dfe6ff", Vector3(.36, .37, .66), Vector3(.30, .32, .40), "3f4a7c", 1.0],
	[5.2, "1b2352", "3a3f74", "5a5488", "dfe6ff", Vector3(.38, .37, .64), Vector3(.30, .30, .36), "5a5890", 1.0],
	[6.6, "4f78b4", "f0a488", "fbd3a4", "ffd98a", Vector3(.65, .56, .78), Vector3(.37, .32, .12), "ffe0cc", .35],
	[8.5, "2f82c4", "79c4d8", "c4e6e0", "ffe28a", Vector3(.66, .65, .89), Vector3(.38, .35, .13), "fffaf0", 0.0],
	[15.5, "2a7fc8", "73c3dc", "bfe6e4", "ffdf80", Vector3(.65, .65, .91), Vector3(.39, .36, .15), "fffaf0", 0.0],
	[17.6, "3f6fb0", "f2b880", "fbdca0", "ffc65a", Vector3(.63, .55, .78), Vector3(.43, .36, .10), "ffe9c8", .12],
	[19.0, "44408c", "e86f5c", "f8ac72", "ff9a4a", Vector3(.50, .40, .62), Vector3(.48, .34, .22), "f6a88a", .70],
	[20.4, "1d2150", "4a3a78", "6a4f88", "dfe6ff", Vector3(.38, .36, .64), Vector3(.30, .30, .38), "5a4a84", 1.0],
	[24.0, "141a44", "26305e", "39457c", "dfe6ff", Vector3(.36, .37, .66), Vector3(.30, .32, .40), "3f4a7c", 1.0],
]

var city: City
var town: Tamarack
var wilds: Wilds
var scatter: Scatter
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var hour := 9.0
var night := 0.0
var inside := false
var rooms: Node3D
var air: Weather


func build(progress: Callable) -> void:
	_light(); air = Weather.new(); add_child(air); add_child(SkySignal.new())
	Plan.build_heights()
	_land()
	await progress.call(.08)
	scatter = Scatter.new(); add_child(scatter)
	city = City.new(); add_child(city)
	await city.build(scatter, func(p: float) -> void: await progress.call(.08 + p * .72))
	town = Tamarack.new(); add_child(town); town.ar.sg.made = city.ar.sg.made; town.ar.names.used = city.ar.names.used      # nothing twice, there either
	town.build(scatter)
	wilds = Wilds.new(); add_child(wilds)
	wilds.build(scatter)
	await progress.call(.88)
	_forest()
	scatter.finish()
	_horizon()
	set_hour(hour)
	await progress.call(1.0)


func _light() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 150.0
	sun.directional_shadow_split_1 = .22
	sun.shadow_blur = .6
	add_child(sun)


static func _lerp_row(h: float) -> Array:
	for i in SKY.size() - 1:
		if h >= SKY[i][0] and h <= SKY[i + 1][0]:
			var a: Array = SKY[i]; var b: Array = SKY[i + 1]
			var t := smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0]))
			var out := [h]
			for k in range(1, 9):
				if a[k] is String: out.append(Color(a[k]).lerp(Color(b[k]), t))
				elif a[k] is Vector3: out.append((a[k] as Vector3).lerp(b[k], t))
				else: out.append(lerpf(a[k], b[k], t))
			return out
	return []


## Cloud takes the colour out of the day, and a flash of lightning puts it all back for a moment.
func _dull(r: Array) -> void:
	var k := air.cloud
	if k > .01:
		for i in [1, 2, 3, 7]:
			var c: Color = r[i]; var g := c.get_luminance(); r[i] = c.lerp(Color(g * .92, g * .97, g * 1.06) * lerpf(.86, .95, night), k * (.72 if i != 3 else .55))
		r[7] = (r[7] as Color).lerp((r[2] as Color).lightened(.10), k * .7); r[5] = (r[5] as Vector3) * (1.0 - .04 * k); r[6] = (r[6] as Vector3) * (1.0 - .46 * k) + Vector3(.02, .03, .06) * k
	if air.fog > .3: r[3] = (r[3] as Color).lerp(Color("c9cfd6") if night < .5 else Color("4a4f72"), (air.fog - .3) * .9)
	if air.flash > 0.0: r[5] = (r[5] as Vector3) + Vector3(.5, .5, .6) * air.flash; r[3] = (r[3] as Color).lerp(Color("dfe6ff"), air.flash * .6)


var _sent := []              # what the sky was last set for


## Called every frame; the sky, the sun and the haze are only touched when they have moved enough to see.
var film_hour := -1.0         # a scene has its own time of day

func set_hour(h: float) -> void:
	hour = fposmod(h, 24.0)
	if env == null: return
	var cast := int(Game.opts.quality) > 0
	if not _sent.is_empty() and absf(hour - _sent[0]) < .006 and _sent[1] == inside and _sent[2] == cast and absf(_sent[3] - air.cloud) < .02 and absf(_sent[4] - air.fog) < .02 and _sent[5] == air.flash: return
	_sent = [hour, inside, cast, air.cloud, air.fog, air.flash]
	var r := _lerp_row(hour)
	night = r[8]; _dull(r)
	var amb: Vector3 = r[5]; var lit: Vector3 = r[6]; var hz: Color = r[3]
	# by day the sun climbs over from the east; the moon keeps a fixed high seat
	var day := clampf((hour - 5.5) / 14.0, 0.0, 1.0)
	var az := lerpf(-55.0, 70.0, day) if night < .9 else 28.0
	var el := 34.0 + sin(day * PI) * 20.0 if night < .9 else 52.0
	sun.rotation_degrees = Vector3(-el, az, 0)
	sky_mat.set_shader_parameter("top", r[1]); sky_mat.set_shader_parameter("mid", r[2]); sky_mat.set_shader_parameter("sun", r[4])
	sky_mat.set_shader_parameter("cloud", r[7]); sky_mat.set_shader_parameter("cloud_shade", (r[7] as Color).lerp(r[2], .55))
	sky_mat.set_shader_parameter("sun_dir", sun.basis.z)
	if inside:
		RenderingServer.global_shader_parameter_set("u_night", 0.0)
		env.ambient_light_color = Color(.60, .54, .68)
		sun.light_color = Color(.44, .47, .36); sun.rotation_degrees = Vector3(-58, 24, 0); sun.shadow_enabled = false
		env.background_mode = Environment.BG_COLOR; env.background_color = Color("2b2440")
	else:
		RenderingServer.global_shader_parameter_set("u_night", night)
		env.ambient_light_color = Color(amb.x, amb.y, amb.z)
		sun.light_color = Color(lit.x, lit.y, lit.z); sun.shadow_enabled = cast
		env.background_mode = Environment.BG_SKY
	RenderingServer.global_shader_parameter_set("u_haze", Vector3(hz.r, hz.g, hz.b))


## The clouds drift by a number of our own: a sky that reads the clock is redrawn six more times every frame for reflections nobody uses.
var _drift := 0.0
func _process(dt: float) -> void:
	_drift = fposmod(_drift + dt * .004, 4000.0); RenderingServer.global_shader_parameter_set("u_drift", _drift)


func set_inside(on: bool) -> void:
	inside = on
	visible_outside(not on)
	set_hour(hour)


func visible_outside(on: bool) -> void:
	for n in [city, town, wilds, scatter, get_node_or_null("Land"), get_node_or_null("Far")]:
		if n: n.visible = on


func _land() -> void:
	var holder := Node3D.new(); holder.name = "Land"; add_child(holder)
	var m := Mesher.new()
	var g1 := Color("8fb85f"); var g2 := Color("a9c46a"); var g3 := Color("6f9f5a"); var gold := Color("d8b45a"); var rock := Color("a39a9a"); var sand := Color("e6d0a0")
	var ns := FastNoiseLite.new(); ns.seed = 3; ns.frequency = .012
	for j in Plan.hh - 1:
		if j % 40 == 39: holder.add_child(m.node()); m = Mesher.new()
		for i in Plan.hw - 1:
			if i > 0 and i % 57 == 0 and m.v.size() > 20000: holder.add_child(m.node()); m = Mesher.new()
			var x := Plan.TX0 + i * Plan.TS; var z := Plan.TZ0 + j * Plan.TS
			var a := Vector3(x, Plan.heights[j * Plan.hw + i], z); var b := Vector3(x + Plan.TS, Plan.heights[j * Plan.hw + i + 1], z)
			var c := Vector3(x, Plan.heights[(j + 1) * Plan.hw + i], z + Plan.TS); var d := Vector3(x + Plan.TS, Plan.heights[(j + 1) * Plan.hw + i + 1], z + Plan.TS)
			for t in 2:
				var p := [a, c, b] if t == 0 else [b, c, d]
				var nn: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
				var cen: Vector3 = (p[0] + p[1] + p[2]) / 3.0
				var v := ns.get_noise_2d(cen.x, cen.z)
				var k := g1 if v < .12 else g2
				if v < -.25: k = g3
				k = k.lerp(gold, smoothstep(-2800.0, -5000.0, cen.x) * (.75 if v > -.1 else .4))
				if nn.y < .80: k = rock
				if cen.y < -.7: k = sand
				k.a = 1.0
				m.tri(p[0], p[1], p[2], nn, k)
	holder.add_child(m.node())
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(22000, 22000); pm.subdivide_width = 24; pm.subdivide_depth = 24
	w.mesh = pm; w.position = Vector3(-2500, Plan.SEA, 0)
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); w.material_override = wm
	holder.add_child(w)


func _forest() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 905
	var ns := FastNoiseLite.new(); ns.seed = 44; ns.frequency = .006
	var n := 0
	while n < 7000:
		var x := rng.randf_range(-6300, -980); var z := rng.randf_range(-1150, 1150)
		if absf(z - Plan.HIGHWAY_Z) < 17.0 or ns.get_noise_2d(x, z) < -.08: 
			n += 1; continue
		if Vector2(x - Plan.TOWN.x, z - Plan.TOWN.z).length() < 205.0: n += 1; continue
		var y := Plan.ground(x, z)
		if y < .2 and Plan.in_town(Vector3(x, 0, z)): n += 1; continue
		if y < .1 and x > -1500.0: n += 1; continue
		if y < -.5: n += 1; continue
		var pad := false
		for q: Array in Plan.PADS: pad = pad or Vector2(x - q[0], z - q[1]).length() < q[2]
		if pad: n += 1; continue
		var west := clampf((-1800.0 - x) / 3000.0, 0.0, 1.0)
		var kind := "pine_a"
		var r := rng.randf()
		if r < .35: kind = "pine_b"
		elif r < .65: kind = (["maple_a", "maple_b", "maple_c"][rng.randi() % 3]) if rng.randf() < west else ["tree_a", "tree_b"][rng.randi() % 2]
		scatter.add(kind, Vector3(x, y - .3, z), rng.randf() * 360, rng.randf_range(1.0, 1.9))
		n += 1


## Mountains behind the town and other shores across the water, drawn as flat plates.
func _horizon() -> void:
	var holder := Node3D.new(); holder.name = "Far"; add_child(holder)
	var m := Mesher.new(); var rng := RandomNumberGenerator.new(); rng.seed = 12
	for i in 34:
		var a := lerpf(PI * .62, PI * 1.38, i / 33.0)
		var r := rng.randf_range(2500, 3100)
		var p := Vector3(-4400 + cos(a) * r * 1.0, -10, sin(a) * r * .82)
		var h := rng.randf_range(240, 560); var w := rng.randf_range(320, 560)
		m.prism(p, Mesher.ngon(7, w, rng.randf() * 3), h, Mesher.col("7f8fae"), -1, 0, Color(0, 0, 0, 0), .06)
		m.prism(p + Vector3(0, h * .72, 0), Mesher.ngon(7, w * .36, 0), h * .30, Mesher.col("f1f3ee"), -1, 0, Color(0, 0, 0, 0), .05)
	for s in 2:
		for i in 46:
			var t := rng.randf_range(-1, 1)
			var p := Vector3(t * 1900, -2, 2900 + absf(t) * 300) if s == 0 else Vector3(3100 + absf(t) * 260, -2, t * 1700)
			m.box(p, Vector3(rng.randf_range(40, 90), rng.randf_range(30, 60) + 170 * pow(1 - absf(t), 2) * rng.randf(), rng.randf_range(40, 90)), Mesher.col(["7f9fb8", "9fb4c0", "8a86ae", "b8a8a8"][i % 4]), 1, rng.randf())
		m.box(Vector3(0, -8, 2980) if s == 0 else Vector3(3180, -8, 0), Vector3(4600, 9, 460) if s == 0 else Vector3(460, 9, 3900), Mesher.col("7f9f7a"))
	holder.add_child(m.node())


## The ink pass sits on whichever camera is live.
func attach_ink(cam: Camera3D) -> ShaderMaterial:
	var ink := MeshInstance3D.new(); ink.name = "Ink"
	var q := QuadMesh.new(); q.size = Vector2(2, 2); ink.mesh = q
	ink.extra_cull_margin = 16000
	var im := ShaderMaterial.new(); im.shader = load("res://shaders/ink.gdshader"); im.render_priority = 120
	ink.material_override = im
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(ink); ink.position.z = -1
	return im
