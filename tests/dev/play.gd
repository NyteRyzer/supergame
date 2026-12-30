extends Node3D
## Development harness: runs a scripted session and saves frames. Usage: -- out.png script.txt
## Script lines: "at x y z yaw pitch" "suit" "key action secs" "hold action" "free action" "wait secs" "shot" "foe kind x z" "hour h" "do <expression on hero>"
var main: Main
var out := ""
var n := 0
var _ride: Array = []
var _aim := Vector3.ZERO


func _process(dt: float) -> void:
	if _ride.is_empty() or main == null or main.hero == null: return
	var h := main.hero; var b := Basis(Vector3.UP, h.yaw); var q := h.drawn() + Vector3(0, 1, 0); _ride[0] += _ride[1] * dt; main.eye.cine = [q + b * _ride[0], q + b * _aim]


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var text := FileAccess.get_file_as_string(a[1]); var real := text.begins_with("real")
	Game.quiet = true; seed(5)
	main = Main.new(); if not real: main.set_meta("bare", true)
	add_child(main)
	if real:
		while Game.hud == null or Game.hud.screens.is_empty() or not (Game.hud.screens[0] as Title).ready_: await get_tree().process_frame
	else:
		await main.assemble(func(_p: float) -> void: pass)
		Game.playing = true; Game.director.enabled = false; Game.paused_clock = true; Game.s.tut = 4
	var h := main.hero
	Game.director.settled.connect(func(i: Incident, ok: bool, r: Dictionary) -> void: print("push settled ", i.kind, " ok=", ok, " ", r))
	Game.toast.connect(func(t: String, _k: String) -> void: print("push toast: ", t)); Game.money_changed.connect(func(n: int, w: String) -> void: print("push money %+d %s" % [n, w]))
	for line in FileAccess.get_file_as_string(a[1]).split("\n"):
		var w := line.strip_edges().split(" ", false)
		if w.is_empty(): continue
		match w[0]:
			"at": h.global_position = Vector3(float(w[1]), float(w[2]), float(w[3])); main.eye.yaw = deg_to_rad(float(w[4])); h.yaw = main.eye.yaw; h.rotation.y = h.yaw; main.eye.pitch = deg_to_rad(float(w[5])) if w.size() > 5 else -.14; h.velocity = Vector3.ZERO; main.eye.snap()
			"look": main.eye.yaw = deg_to_rad(float(w[1])); main.eye.pitch = deg_to_rad(float(w[2])); main.eye.dist = float(w[3]) if w.size() > 3 else 5.2
			"side":        # camera relative to the hero: right, up, back
				var b := Basis(Vector3.UP, h.yaw); var q := h.global_position + Vector3(0, 1, 0)
				main.eye.cine = [] if w[1] == "off" else [q + b * Vector3(float(w[1]), float(w[2]), float(w[3])) + h.velocity * .066, q + h.velocity * .066]
			"ride": main.eye.cine = []; _ride = [] if w[1] == "off" else [Vector3(float(w[1]), float(w[2]), float(w[3])), Vector3(float(w[4]), float(w[5]), float(w[6])) if w.size() > 6 else Vector3.ZERO]      # the same, but it travels along; the last three move it per second
			"aim": _aim = Vector3(float(w[1]), float(w[2]), float(w[3]))      # look past the hero by this much
			"film":        # secs, frames a second: saves every one of them
				var every := int(30.0 / float(w[2])); var tag := out.replace(".png", "_f%d_%%04d.png" % n); n += 1
				for i in int(float(w[1]) * 30.0):
					RenderingServer.render_loop_enabled = i % every == 0; await get_tree().process_frame
					if i % every == 0: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(tag % (i / every))
				RenderingServer.render_loop_enabled = true
			"by":          # stand next to the nearest thing of a kind
				var best := -1; var bd := 1e9; var it: Array = main.world.scatter.items
				for i in it.size():
					var d: float = it[i].xf.origin.distance_to(h.global_position)
					if it[i].kind == w[1] and d < bd: bd = d; best = i
				h.global_position = it[best].xf.origin + Vector3(float(w[2]), .1, float(w[3])); main.eye.snap()
			"real": pass
			"notch": Game.hud.fit(Rect2(Vector2(80, 0), Vector2(get_window().size) - Vector2(110, 14)))
			"open":
				match w[1]:
					"map": Game.hud.open(BigMap.new())
					"texts": Mail.morning(); Game.s.day += 1; Mail.morning(); Mail.reply(Game.s.mail[1], 0); var ph := Phone.new(); Game.hud.open(ph); ph.show_app("mail")
					"pause": Game.hud.open(Options.Pause.new())
					"keys": Game.hud.open(Options.Keys.new())
					"phone": Game.hud.open(Phone.new())
					"shop": var ss := SuitShop.new(); ss.shop = true; Game.hud.open(ss)
					"camera": Game.hud.open(PhotoMode.new())
					"headline": var hl := Games.Headline.new(); hl.kind = "bus"; hl.place = "The Drum"; hl.lead = "Your photo scored 92."; Game.hud.open(hl)
					"story": Story.play(int(w[2]))
					"race": Game.places.races.start(int(w[2]))
				await _wait(.5)
			"hud": var hd := Hud.new(); main.add_child(hd); main.move_child(hd, 0)
			"clock": Game.paused_clock = w[1] == "off"
			"director": Game.director.enabled = w[1] == "on"
			"click":       # press the visible button whose text starts like this
				var want := line.strip_edges().substr(6); var hit: Button = null
				for b: Button in Game.hud.find_children("*", "Button", true, false):
					var t: String = b.text if b.text != "" else (b.id if b is AppIcon else "")
					if b.is_visible_in_tree() and not b.disabled and t.begins_with(want) and not b.is_queued_for_deletion(): hit = b
				if hit: hit.pressed.emit()
				else: print("push NO BUTTON ", want, "; there are ", Game.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).map(func(b: Button) -> String: return b.text.replace("\n", " / ").left(24)))
				await _wait(.3)
			"event":       # a real input event, for menus
				for on in [true, false]: var ev := InputEventAction.new(); ev.action = w[1]; ev.pressed = on; Input.parse_input_event(ev); await _wait(.1)
			"touch": Game.touch = true; Game.pad = false
			"pad": Game.pad = true
			"place": var q: Vector3 = Plan.PLACES[w[1]].pos; h.global_position = Vector3(q.x, Plan.ground(q.x, q.z + 1.5) + .1, q.z + 1.5); h.velocity = Vector3.ZERO; main.eye.yaw = 0; h.yaw = 0; h.rotation.y = 0; main.eye.snap()
			"spot":        # stand at something in the room
				for sp: Dictionary in Game.places.room.spots: if (sp.id as String).begins_with(w[1]): h.global_position = Room.BASE + sp.p
			"goal": print("push goal ", Goals.now(), " tut ", Game.s.tut, " prompt '", Game.hud.prompt, "' indoors ", h.indoors, " hour ", snappedf(Game.s.hour, .1), " day ", Game.s.day, " screens ", Game.hud.screens.size())
			"incident":
				var inc := Game.director.call_out(w[1]); print("push incident ", w[1], " at ", inc.pos if inc else "nowhere")
			"goto":        # beside the incident: right, up, back
				var ip: Vector3 = Game.director.now.marks()[0] if Game.director.now else h.global_position
				h.global_position = ip + Vector3(float(w[1]), float(w[2]), float(w[3])); var dd := ip - h.global_position
				main.eye.yaw = atan2(-dd.x, -dd.z); h.yaw = main.eye.yaw; h.rotation.y = h.yaw; main.eye.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length()) - .1; h.velocity = Vector3.ZERO; main.eye.snap()
			"mode": h.mode = int(w[1])
			"info": print("shot info ", Game.director.now.kind if Game.director.now else "none", " ", Game.director.now.status() if Game.director.now else "", " t ", int(Game.director.now.time) if Game.director.now else 0, " saved ", Game.director.now.saved if Game.director.now else 0, " $", Game.s.money, " bracing ", h.bracing, " saves ", Game.s.saves)
			"suit": h.change()
			"brink": h.global_position = Film.brink(Vector3(float(w[1]), 0, float(w[2])), float(w[3])) + Vector3(0, .05, 0); h.velocity = Vector3.ZERO; h.mode = Hero.WALK; h.yaw = deg_to_rad(float(w[3])); main.eye.yaw = h.yaw      # the edge of the roof there
			"key": Input.action_press(w[1]); await _wait(float(w[2]) if w.size() > 2 else .05); Input.action_release(w[1])
			"hold": Input.action_press(w[1])
			"free": Input.action_release(w[1])
			"wait": await _wait(float(w[1]))
			"foe": Foe.spawn(main, w[1], Vector3(float(w[2]), Plan.ground(float(w[2]), float(w[3])), float(w[3])), float(w[4]) if w.size() > 4 else 0.0)
			"sky": Weather.force = w[1]; Game.world.air.settle(); Game.world.air._bolt = 99.0
			"hour": Game.s.hour = float(w[1])
			"pal": Sidekick.summon()
			"reel":      # two stills from every shot of a scene
				if Game.hud == null: var hd3 := Hud.new(); main.add_child(hd3); main.move_child(hd3, 0)
				var fl := Film.new(); fl.shots = Reel.scene(int(w[1])); var seen := {}; if w.size() > 2: fl.shots = [fl.shots[int(w[2])]]
				Game.hud.open(fl)
				while is_instance_valid(fl) and not fl.is_queued_for_deletion():
					for fr: float in [.42, .82]:
						var key := "%d %.2f" % [fl.on, fr]
						if not seen.has(key) and fl.t >= fl._len * fr:
							seen[key] = 1; RenderingServer.render_loop_enabled = true; for q in 2: await get_tree().process_frame
							await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.replace(".png", "_%02d.png" % n)); n += 1; RenderingServer.render_loop_enabled = false
					await get_tree().process_frame
			"race":
				var line_ := []; var pts: Array = Races.RUNS[int(w[1])].pts; var last := h.global_position
				for q: Array in pts: var to := Races._pt(q); var steps := int(last.distance_to(to) / 4.0) + 1; for k in steps: var v := last.lerp(to, float(k) / steps); line_.append_array([v.x, v.y, v.z]); if k == steps - 1: last = to
				Game.s.ghosts[w[1]] = line_; if Game.hud == null: var hd2 := Hud.new(); main.add_child(hd2); main.move_child(hd2, 0)
				Game.places.races.start(int(w[1])); await get_tree().process_frame; Game.hud.screens.back().close(0)
			"do":
				var e := Expression.new(); e.parse(line.substr(line.find("do ") + 3), ["h", "g", "m"]); print(line, " -> ", e.execute([h, Game, main], h))
			"shot":
				RenderingServer.render_loop_enabled = true
				await get_tree().process_frame; await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.replace(".png", "_%d.png" % n)); n += 1
				print("shot ", n, " pos ", h.global_position.snapped(Vector3.ONE * .1), " v ", snappedf(h.velocity.length(), .1), " mode ", h.mode, " act ", h.act, " hp ", int(h.hp), " charge ", int(h.charge), " $", Game.s.money, " foes ", Foe.left(), " fps ", Engine.get_frames_per_second(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


## Skips drawing while waiting, so a scripted session finishes quickly. Needs --fixed-fps.
func _wait(secs: float) -> void:
	# needs --fixed-fps: frames nobody will see are not drawn, except the last few
	for i in int(secs * 30.0):
		RenderingServer.render_loop_enabled = int(secs * 30.0) - i < 4; await get_tree().process_frame
	RenderingServer.render_loop_enabled = true; await get_tree().process_frame
