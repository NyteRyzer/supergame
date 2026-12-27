extends Node
## Does everything move by the same amount on every drawn frame? Run it at speeds the physics does not share:
## godot --headless --fixed-fps 144 --path . res://tests/dev/glide.tscn
var main: Main
var _n := 0
var _was := {}
var _log := {}

func _ready() -> void:
	process_priority = 1000; set_process(false); Game.quiet = true; main = Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass); var h := main.hero; Game.playing = true; Game.s = Game.fresh(); Game.director.enabled = false; h.suited = true; h.redress(); h.revive()
	h.global_position = Vector3(-300, 90, 44); h.mode = Hero.FLY; h.yaw = -PI / 2; main.eye.yaw = -PI / 2; main.eye.pitch = 0; main.eye.snap(); Input.action_press("fwd"); Input.action_press("fast")
	for i in 400: await get_tree().process_frame
	set_process(true)

func _step(k: String, p: Vector3) -> void:
	if _was.has(k): (_log.get_or_add(k, []) as Array).append(p.distance_to(_was[k]))
	_was[k] = p

func _process(_dt: float) -> void:
	var h := main.hero; _n += 1; _step("hero, true place", h.global_position); _step("hero, as drawn", h.rig.global_position); _step("cape", h.cape.global_position); _step("camera", main.eye.global_position)
	(_log.get_or_add("camera to hero", []) as Array).append(main.eye.global_position.distance_to(h.rig.global_position))
	if _n < 240: return
	for k: String in _log: var a: Array = _log[k]; print("GLIDE %-17s %.3f to %.3f m a frame" % [k, a.min(), a.max()])
	get_tree().quit()
