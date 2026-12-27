extends Node
## Script time per frame with each part of the game switched off in turn: godot --headless --fixed-fps 60 --path . res://tests/dev/cost.tscn

func _ready() -> void:
	Game.quiet = true; var main := Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass)
	var h := main.hero; h.global_position = Vector3(31, .3, 31)
	for i in 300: await get_tree().process_frame
	var off := {"nothing": null, "city": main.world.city, "traffic": Game.traffic, "crowd": Game.crowd, "director": Game.director, "hero": h}
	for k: String in off:
		var n: Node = off[k]; var mode := n.process_mode if n else 0
		if n: n.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame; var t := Time.get_ticks_usec()
		for i in 400: await get_tree().process_frame
		print("COST without %-9s %.2f ms a frame" % [k, (Time.get_ticks_usec() - t) / 400000.0])
		if n: n.process_mode = mode
	# crossing the city at the speed of sound
	h.global_position = Vector3(-702, 40, 44)
	for i in 240: h.velocity = Vector3.ZERO; await get_tree().process_frame
	var t := Time.get_ticks_usec(); var all := []; var last := t; var gaps := 0
	for i in 600:
		h.global_position = Vector3(-700 + i * 2.2, 40, 44); h.velocity = Vector3.ZERO; await get_tree().process_frame
		var now := Time.get_ticks_usec(); all.append((now - last) / 1000.0); last = now
		if main.world.city._missing(h.global_position, 150.0) != null: gaps += 1
	all.sort(); print("COST flying at 132 m/s %.2f ms a frame, 99%% under %.1f, worst %.1f; %d of 600 frames had a bare shopfront within 150 m" % [(Time.get_ticks_usec() - t) / 600000.0, all[594], all[-1], gaps])
	get_tree().quit()
