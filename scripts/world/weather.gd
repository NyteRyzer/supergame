class_name Weather
extends Node3D
## Rain, storms, fog and snow. What it does is worked out from the calendar, so a shared city has one sky and the forecast is always right.

# cloud, fog, rain, snow, wet, lying snow
const KINDS := {
	"clear": {"name": "Clear", "cloud": 0.0, "fog": 0.0, "rain": 0.0, "snow": 0.0},
	"cloudy": {"name": "Cloudy", "cloud": .75, "fog": .06, "rain": 0.0, "snow": 0.0},
	"rain": {"name": "Rain", "cloud": .95, "fog": .20, "rain": .65, "snow": 0.0},
	"storm": {"name": "Storm", "cloud": 1.0, "fog": .26, "rain": 1.0, "snow": 0.0},
	"fog": {"name": "Fog", "cloud": .6, "fog": 1.0, "rain": 0.0, "snow": 0.0},
	"snow": {"name": "Snow", "cloud": .85, "fog": .24, "rain": 0.0, "snow": 1.0},
}
static var force := ""        # a kind to hold whatever the calendar says
var cloud := 0.0
var fog := 0.0
var rain := 0.0
var snow := 0.0
var wet := 0.0
var lying := 0.0
var flash := 0.0
var _mm: MultiMeshInstance3D
var _mat: ShaderMaterial
var _bolt := 9.0
var _said := ""
var _noise: AudioStreamPlayer


## The weather for one quarter of a day. The first day stays fine until the evening.
static func on(day: int, part: int) -> String:
	if force != "": return force
	if day <= 1 and part < 3: return "clear"
	var h := absi(hash(day * 41 + part * 7 + 5)) % 100; var cold := (day / 6) % 3 == 1      # every third week or so is a cold one
	if h < 44: return "clear"
	if h < 60: return "cloudy"
	if h < 78: return "snow" if cold else "rain"
	if h < 88: return "snow" if cold else "storm"
	return "fog"


static func now() -> String: return on(int(Game.s.day), int(Game.s.hour / 6.0))
static func soon() -> String: var p := int(Game.s.hour / 6.0) + 1; return on(int(Game.s.day) + p / 4, p % 4)
static func label(k: String) -> String: return KINDS[k].name
static func forecast() -> String:
	var p := (int(Game.s.hour / 6.0) + 1) % 4
	return "%s now, %s %s" % [label(now()), label(soon()).to_lower(), ["after midnight", "in the morning", "this afternoon", "tonight"][p]]


func _ready() -> void:
	_mm = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); m.mesh = q; m.instance_count = 1400; var r := RandomNumberGenerator.new(); r.seed = 8
	for i in m.instance_count: m.set_instance_transform(i, Transform3D()); m.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	_mm.multimesh = m; _mm.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5)); _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/rain.gdshader"); _mat.render_priority = 121; _mm.material_override = _mat; _mm.visible = false; add_child(_mm)
	_noise = AudioStreamPlayer.new(); _noise.bus = "Sfx" if AudioServer.get_bus_index("Sfx") >= 0 else "Master"; _noise.volume_db = -60.0; add_child(_noise)


## Jumps straight to the weather of the hour, for waking up, loading a game or arriving somewhere.
func settle() -> void:
	var k: Dictionary = KINDS[now() if Game.playing or force != "" else "clear"]; cloud = k.cloud; fog = k.fog; rain = k.rain; snow = k.snow; wet = 1.0 if rain > 0.0 else 0.0; lying = .8 if snow > 0.0 else 0.0


func _process(dt: float) -> void:
	var id := now() if Game.playing or force != "" else "clear"; var k: Dictionary = KINDS[id]; var s := dt * .10
	if absf(cloud - k.cloud) + absf(fog - k.fog) + absf(rain - k.rain) > .001 or snow != k.snow:
		cloud = move_toward(cloud, k.cloud, s * 1.6); fog = move_toward(fog, k.fog, s); rain = move_toward(rain, k.rain if cloud > .5 else 0.0, s); snow = move_toward(snow, k.snow if cloud > .5 else 0.0, s)
	wet = move_toward(wet, 1.0 if rain > .1 else 0.0, dt * (.07 if rain > .1 else .012)); lying = move_toward(lying, .85 if snow > .1 else 0.0, dt * (.03 if snow > .1 else .006 + .03 * rain))
	flash = maxf(flash - dt * 5.0, 0.0)
	var w := Game.world; var h := Game.hero; if w == null or h == null: return
	var out := not h.indoors; RenderingServer.global_shader_parameter_set("u_air", Vector4(fog, wet, lying, cloud) if out else Vector4.ZERO)
	var falling := maxf(rain, snow); _mm.visible = out and falling > .02
	if _mm.visible:
		_mm.multimesh.visible_instance_count = int([500, 900, 1400][clampi(int(Game.opts.quality), 0, 2)]); _mat.set_shader_parameter("amount", falling); _mat.set_shader_parameter("snow", 1.0 if snow > rain else 0.0); var p := h.global_position; _mat.set_shader_parameter("floor_y", maxf(Plan.ground(p.x, p.z), Plan.SEA) if h.mode == Hero.FLY else p.y)
	_sound(dt, out)
	if id == "storm" and rain > .7 and out:
		_bolt -= dt
		if _bolt <= 0.0: _bolt = randf_range(6.0, 17.0); lightning()
	if id != _said and Game.playing and Game.hud and out:
		if _said != "" and id in ["rain", "storm", "fog", "snow"]: Game.say({"rain": "It is starting to rain.", "storm": "A storm is rolling in.", "fog": "Fog is coming up off the river.", "snow": "Snow! The whole city goes quiet."}[id])
		_said = id


func _sound(dt: float, out: bool) -> void:
	var v := rain * (.55 if out else .12)
	if v > .01 and not _noise.playing: _noise.stream = Sfx._get_stream("l_rain", true); _noise.play()
	_noise.volume_db = lerpf(_noise.volume_db, linear_to_db(maxf(v, .0004)), 1.0 - exp(-3.0 * dt))
	if v <= .01 and _noise.playing and _noise.volume_db < -50.0: _noise.stop()


## A drawn bolt somewhere on the skyline, a flash if you allow them, and thunder when it gets here.
func lightning() -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var d := randf_range(350.0, 900.0); var a := cam.global_rotation.y + randf_range(-1.0, 1.0); var p := cam.global_position + Vector3(-sin(a), 0, -cos(a)) * d; p.y = 0.0
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var side := Vector3(cos(a), 0, -sin(a)); var at := p + Vector3(0, 420.0, 0); var w := d * .012
	for i in 9:
		var to := at + side * randf_range(-34, 34) - Vector3(0, 46.0, 0); var w2 := w * .86
		for v: Vector3 in [at - side * w, at + side * w, to - side * w2, at + side * w, to + side * w2, to - side * w2]: st.add_vertex(v)
		if i in [3, 5]:
			var b := to + side * randf_range(40, 80) * (1.0 if i == 3 else -1.0) - Vector3(0, 60, 0)
			for v: Vector3 in [to - side * w2, to + side * w2, b]: st.add_vertex(v)
		at = to; w = w2
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Fx.paint(Color("fffbe6")); (m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); Game.expire(m, .22)
	if Game.opts.get("flash", true): flash = 1.0
	await get_tree().create_timer(d / 500.0).timeout
	Sfx.play("thunder", clampf(1.3 - d / 1000.0, .3, 1.0))
