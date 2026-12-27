extends Node3D
## Development camera over the world: args are out.png, then x y z  tx ty tz [hour] per shot. Not shipped.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var w := World.new(); add_child(w)
	await w.build(func(_p: float) -> void: pass)
	print("world built in ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new(); add_child(cam); cam.far = 6000; cam.fov = 62; cam.current = true; w.attach_ink(cam)
	var i := 1; var k := 0
	while i + 6 < a.size() + 0:
		w.set_hour(float(a[i + 6]))
		cam.position = Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2])); cam.look_at(Vector3(float(a[i + 3]), float(a[i + 4]), float(a[i + 5])))
		w.city.attend(cam.position, 330.0)
		for f in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%d.png" % k)); k += 1; i += 7
		print("shot ", k, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
