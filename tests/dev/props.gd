extends Node3D
## Development sheet of every prop. Not shipped.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader"); sky.sky_material = sm
	env.environment.background_mode = Environment.BG_SKY; env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(.52, .47, .68)
	add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 38, 0); l.shadow_enabled = true; l.light_color = Color(.52, .54, .38); add_child(l)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(400, 400); var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/ground.gdshader"); fl.material_override = fm; add_child(fl)
	var cam := Camera3D.new(); add_child(cam)
	var ink := MeshInstance3D.new(); ink.mesh = QuadMesh.new(); ink.mesh.size = Vector2(2, 2); ink.extra_cull_margin = 16000
	var im := ShaderMaterial.new(); im.shader = load("res://shaders/ink.gdshader"); im.render_priority = 120; ink.material_override = im; cam.add_child(ink); ink.position.z = -1
	var x := 0.0; var z := 0.0
	var tints := [Color("d9483b"), Color("3a7ca5"), Color("f2b632"), Color("f1ead8")]
	var i := 0
	for f in ["props", "kit"]:
		var s: Node = (load("res://assets/props/%s.glb" % f) as PackedScene).instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if a[1] != "" and not String(m.name) in a[1].split(","): continue
			var c := MeshInstance3D.new(); c.mesh = m.mesh
			var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/world.gdshader"); mt.set_shader_parameter("tint", tints[i % 4]); c.material_override = mt; i += 1
			var bb := m.mesh.get_aabb(); var sz := maxf(bb.size.x, bb.size.z * .7) + .8
			if x + sz > float(a[2]): x = 0; z -= float(a[3])
			add_child(c); c.position = Vector3(x + sz * .5 - bb.get_center().x - float(a[2]) * .5, 0, z); c.rotation_degrees.y = float(a[6]); x += sz
	cam.fov = 32; cam.position = Vector3(0, float(a[4]), float(a[5])); cam.look_at(Vector3(0, .4, z * .45))
	for k in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0]); get_tree().quit()
