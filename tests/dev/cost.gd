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
	# a brawl, far busier than any real one: ten hits and a slam every second, with both rays going
	var b := Time.get_ticks_usec(); var most := 0; var worst := 0.0
	for i in 400:
		var a := Time.get_ticks_usec()
		if i % 6 == 0: Game.fx.word("heavy", h.chest() + h.fwd() * 2.0, 1.2); Game.fx.hit(h.chest() + h.fwd(), 1.9, Fx.HOT, true)
		if i % 60 == 0: Game.fx.quake(h.global_position, 10.0, Fx.HOT); Game.fx.blast(h.chest() + h.fwd() * 5.0, 3.0)
		if i % 12 == 0: Game.fx.ghost(h.rig, Color.WHITE)
		h._draw_heat(h.global_position + h.fwd() * 9.0, Vector3.UP, 1.0 / 60.0); worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
		await get_tree().process_frame; most = maxi(most, Game.fx.get_child_count())
	print("COST effects %.2f ms a frame in a wild brawl, worst single frame %.1f, %d shapes at once" % [(Time.get_ticks_usec() - b) / 400000.0, worst, most])
	# crossing the city at the speed of sound
	h.global_position = Vector3(-702, 40, 44)
	for i in 240: h.velocity = Vector3.ZERO; await get_tree().process_frame
	var t := Time.get_ticks_usec(); var all := []; var last := t; var gaps := 0; var idle := 0
	for i in 600:
		h.global_position = Vector3(-700 + i * 2.2, 40, 44); h.velocity = Vector3.ZERO; var spare := 16667 - (Time.get_ticks_usec() - last); if spare > 0: OS.delay_usec(spare); last += spare; idle += spare      # real frames, so other threads get their time
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); all.append((now - last) / 1000.0); last = now
		if main.world.city._missing(h.global_position, 150.0) != null: gaps += 1
	all.sort(); print("COST flying at 132 m/s %.2f ms a frame, 99%% under %.1f, worst %.1f; %d of 600 frames had a bare shopfront within 150 m" % [(Time.get_ticks_usec() - t - idle) / 600000.0, all[594], all[-1], gaps])
	get_tree().quit()
