extends Node3D
## Development stage: renders characters and poses to a PNG. Not shipped.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8fd0d8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(.52, .47, .68); env.environment.ambient_light_energy = 1.0
	add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 38, 0); l.shadow_enabled = true; l.light_energy = 1.0; l.light_color = Color(.52, .54, .38); add_child(l)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(40, 40); fl.material_override = StandardMaterial3D.new(); fl.material_override.albedo_color = Color("b98a5a"); add_child(fl); fl.visible = a.size() < 7
	var cam := Camera3D.new(); add_child(cam)
	var ink := MeshInstance3D.new(); ink.mesh = QuadMesh.new(); ink.mesh.size = Vector2(2, 2); ink.extra_cull_margin = 16000
	var im := ShaderMaterial.new(); im.shader = load("res://shaders/ink.gdshader"); im.render_priority = 120; ink.material_override = im; cam.add_child(ink); ink.position.z = -1
	var suits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/suits.json"))
	var capes := []; var rigs := []
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	for i in list.size():
		var d: Dictionary = list[i]
		var r := Rig.new(); add_child(r)
		r.position = Vector3((i - (list.size() - 1) * .5) * float(d.get("gap", 1.25)), float(d.get("y", 0)), 0); r.rotation_degrees = Vector3(d.get("pitch", 0), d.get("yaw", 180), 0)
		var suit: Dictionary = suits.suits.get(d.get("suit", ""), {})
		r.setup(d.body, Parts.hero(d, suit, d.get("mask", true)) if suit else Parts.civilian(d), int(d.get("row", 2 if suit and d.get("mask", true) else -1)))
		r.expression(d.get("expr", "neutral")); r.mat.set_shader_parameter("wear", d.get("wear", 0.0))
		rigs.append([r, d])
		if suit and suit.get("cape", "none") != "none":
			var c := Cape.new(); add_child(c); c.setup(r, suit); capes.append([c, d])
	for f in 40:
		for e in rigs:
			var args: Array = [e[0]]; args.append_array(e[1].get("args", [1.0]))
			if e[1].has("clip"): e[0].clip(e[1].clip, e[1].get("t", 0.0))
			else:
				for ai in args.size():
					if args[ai] is Array: args[ai] = Vector2(args[ai][0], args[ai][1])
				Callable(Poses, e[1].get("pose", "idle")).callv(args)
			e[0].commit(.016, 0)
		for c in capes: c[0].step(.016, Vector3(0, 0, 0) if not c[1].has("vel") else Vector3(c[1].vel[0], c[1].vel[1], c[1].vel[2]))
	var tgt := Vector3(float(a[2]), float(a[3]), 0)
	cam.fov = 30; cam.position = tgt + Vector3(float(a[5]) if a.size() > 5 else 0.0, .35, float(a[4])); cam.look_at(tgt)
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0]); get_tree().quit()
