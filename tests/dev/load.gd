extends Node
## What the graphics card is asked to draw at busy spots, at each graphics setting: run with a window (xvfb is fine).
## godot --rendering-driver opengl3 --path . res://tests/dev/load.tscn

const SPOTS := [["street", Vector3(110, .1, 44), PI / 2, -.05, 11.0], ["avenue", Vector3(132, .1, 10), 0.0, -.05, 11.0], ["rooftops", Vector3(66, 60, 180), PI, -.17, 14.0], ["high", Vector3(44, 180, 44), 0.6, -.45, 14.0], ["night", Vector3(110, .1, 44), PI / 2, -.05, 21.5], ["over the river", Vector3(-400, 60, 0), -PI / 2, -.1, 14.0], ["town", Vector3(-5692, 0, -40), PI, -.05, 11.0]]

func _ready() -> void:
	Game.quiet = true; var main := Main.new(); main.set_meta("bare", true); add_child(main); var t0 := Time.get_ticks_msec(); await main.assemble(func(_p: float) -> void: pass)
	print("LOAD built in %.1f s, %d MB static" % [(Time.get_ticks_msec() - t0) / 1000.0, OS.get_static_memory_usage() / 1048576]); var h := main.hero; Game.playing = true; Game.s = Game.fresh(); h.suited = true; h.masked = true; h.redress(); h.revive()
	var vp := get_viewport(); RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	for q in ([2, 1, 0] if OS.get_cmdline_user_args().is_empty() else [int(OS.get_cmdline_user_args()[0])]):
		Game.opts.quality = q; Options.apply()
		for s: Array in SPOTS:
			h.global_position = Vector3(s[1].x, maxf(s[1].y, Plan.ground(s[1].x, s[1].z) + .1), s[1].z); h.velocity = Vector3.ZERO; h.mode = Hero.FLY if s[1].y > 5.0 else Hero.WALK; h.yaw = s[2]; main.eye.yaw = s[2]; main.eye.pitch = s[3]; main.eye.snap(); Game.s.hour = s[4]; main.world.set_hour(s[4]); main.world.city.attend(h.global_position)
			for i in 14: h.global_position.y = maxf(s[1].y, Plan.ground(s[1].x, s[1].z) + .1); await get_tree().process_frame
			var t := Time.get_ticks_usec(); var g := 0.0; var n := 5
			for i in n: await get_tree().process_frame; g += RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid())
			var V := func(ty: int, w: int) -> int: return RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), ty, w)
			print("LOAD q%d %-15s seen: %5d draws %7d tris %5d things | shadow: %5d draws %7d tris | %.0f ms cpu, %.0f ms frame here | %d MB video" % [q, s[0], V.call(0, 2), V.call(0, 1), V.call(0, 0), V.call(1, 2), V.call(1, 1), g / n, (Time.get_ticks_usec() - t) / 1000.0 / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()
