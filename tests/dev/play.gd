extends Node3D
## Development harness: runs a scripted session and saves frames. Usage: -- out.png script.txt
## Script lines: "at x y z yaw pitch" "suit" "key action secs" "hold action" "free action" "wait secs" "shot" "foe kind x z" "hour h" "do <expression on hero>"
var main: Main
var out := ""
var n := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]
	Game.quiet = true
	main = Main.new(); add_child(main)
	await main.assemble(func(_p: float) -> void: pass)
	var h := main.hero; Game.playing = true; Game.paused_clock = true
	for line in FileAccess.get_file_as_string(a[1]).split("\n"):
		var w := line.strip_edges().split(" ", false)
		if w.is_empty(): continue
		match w[0]:
			"at": h.global_position = Vector3(float(w[1]), float(w[2]), float(w[3])); main.eye.yaw = deg_to_rad(float(w[4])); h.yaw = main.eye.yaw; h.rotation.y = h.yaw; main.eye.pitch = deg_to_rad(float(w[5])) if w.size() > 5 else -.14; h.velocity = Vector3.ZERO; main.eye.snap()
			"look": main.eye.yaw = deg_to_rad(float(w[1])); main.eye.pitch = deg_to_rad(float(w[2])); main.eye.dist = float(w[3]) if w.size() > 3 else 5.2
			"side":        # camera relative to the hero: right, up, back
				var b := Basis(Vector3.UP, h.yaw); var q := h.global_position + Vector3(0, 1, 0)
				main.eye.cine = [] if w[1] == "off" else [q + b * Vector3(float(w[1]), float(w[2]), float(w[3])) + h.velocity * .066, q + h.velocity * .066]
			"by":          # stand next to the nearest thing of a kind
				var best := -1; var bd := 1e9; var it: Array = main.world.scatter.items
				for i in it.size():
					var d: float = it[i].xf.origin.distance_to(h.global_position)
					if it[i].kind == w[1] and d < bd: bd = d; best = i
				h.global_position = it[best].xf.origin + Vector3(float(w[2]), .1, float(w[3])); main.eye.snap()
			"suit": h.change()
			"key": Input.action_press(w[1]); await _wait(float(w[2]) if w.size() > 2 else .05); Input.action_release(w[1])
			"hold": Input.action_press(w[1])
			"free": Input.action_release(w[1])
			"wait": await _wait(float(w[1]))
			"foe": Foe.spawn(main, w[1], Vector3(float(w[2]), Plan.ground(float(w[2]), float(w[3])), float(w[3])), float(w[4]) if w.size() > 4 else 0.0)
			"hour": Game.s.hour = float(w[1])
			"do":
				var e := Expression.new(); e.parse(line.substr(line.find("do ") + 3), ["h", "g", "m"]); print(line, " -> ", e.execute([h, Game, main], h))
			"shot":
				RenderingServer.render_loop_enabled = true
				await get_tree().process_frame; await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.replace(".png", "_%d.png" % n)); n += 1
				print("shot ", n, " pos ", h.global_position.snapped(Vector3.ONE * .1), " v ", snappedf(h.velocity.length(), .1), " mode ", h.mode, " act ", h.act, " hp ", int(h.hp), " charge ", int(h.charge), " $", Game.s.money, " foes ", Foe.left(), " fps ", Engine.get_frames_per_second(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


## Skips drawing while waiting, so a scripted session finishes quickly. Needs --fixed-fps.
func _wait(s: float) -> void:
	var f := int(roundf(s * 30.0)); RenderingServer.render_loop_enabled = false
	for i in f:
		if i >= f - 4: RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
