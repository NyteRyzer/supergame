extends Node
## Watches the traffic round one crossing: godot --headless --fixed-fps 30 --path . res://tests/dev/traffic.tscn -- x z seconds

func _ready() -> void:
	Game.quiet = true; var a := OS.get_cmdline_user_args(); var at := Vector3(float(a[0]), .3, float(a[1])); var secs := float(a[2])
	var main := Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass)
	main.hero.global_position = at; var t := Game.traffic; var still := {}; var worst := {}; var was := {}; var red := 0; var gone := 0; var hits := 0; var moving := 0; var n := 0; var why := {}
	for i in int(secs * 30):
		main.hero.global_position = at; main.hero.velocity = Vector3.ZERO
		await get_tree().physics_frame
		for c: Car in t.cars:
			if not is_instance_valid(c) or c.dead: continue
			var id := c.get_instance_id(); n += 1
			if c.speed > .5: moving += 1; still[id] = 0.0
			else: still[id] = still.get(id, 0.0) + 1 / 30.0
			if still[id] > worst.get(id, 0.0):
				worst[id] = still[id]
				if still[id] > 13.0: why[id] = [c.kind, c.global_position.round(), roundi(still[id]), "held" if t.held(c) else "", "blocked" if t.blocked(c) else "", c.state]
			var f := c.fwd(); var p := c.nose(); var along := absf(f.z) > absf(f.x); var mid := Vector3((floorf(p.x / Plan.PITCH) + .5) * Plan.PITCH, 0, (floorf(p.z / Plan.PITCH) + .5) * Plan.PITCH); var gap := (mid - p).dot(f) - 9.2
			if was.has(id) and was[id] > -.6 and gap <= -.6 and maxf(absf(f.x), absf(f.z)) > .96:
				gone += 1
				if Traffic.light(t.clock, mid, along) == 0: red += 1
			was[id] = gap
		if i % 15 == 0:
			for x in t.cars.size():
				for y in range(x + 1, t.cars.size()):
					if is_instance_valid(t.cars[x]) and is_instance_valid(t.cars[y]) and t.cars[x].global_position.distance_to(t.cars[y].global_position) < 2.0: hits += 1
	var w: Array = worst.values(); w.sort()
	print("cars %d, moving %.0f%%, lines crossed %d, on red %d, overlaps %d, longest waits %s" % [worst.size(), 100.0 * moving / maxi(n, 1), gone, red, hits, w.slice(-6).map(func(q: float) -> int: return roundi(q))])
	for k: Variant in why: print("  stuck ", why[k])
	get_tree().quit()
