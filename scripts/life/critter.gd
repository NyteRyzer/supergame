class_name Critter
extends Node3D
## A cat. Sits where it should not be, complains, and rides in your arms.

const COATS := [["e0893a", "f6e7c8"], ["2b2a3d", "f3eee0"], ["b9b2ae", "f3eee0"], ["8f5a3c", "2b2a3d"], ["f3eee0", "d98b4a"]]
var up := true                # stuck somewhere
var _tail: Node3D
var _head: Node3D
var _t := randf() * 9.0
var _next := 1.0


func _init() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var c: Array = COATS[randi() % COATS.size()]; var a := Mesher.col(c[0]); var b := Mesher.col(c[1]); var dark := Mesher.col("26202f")
	var m := Mesher.new(); m.lathe(Vector3(0, 0, .06), Mesher.ngon(9, .15), [[0.0, .95, 0.0], [.10, 1.12, 0.0], [.26, .86, 0.0], [.38, .50, 0.0]], a); m.box(Vector3(0, .02, -.09), Vector3(.13, .24, .06), b)
	for s: float in [-.07, .07]: m.box(Vector3(s, 0, -.12), Vector3(.06, .20, .07), a); m.box(Vector3(s, 0, -.14), Vector3(.07, .05, .10), b)
	add_child(m.node())
	_head = Node3D.new(); _head.position = Vector3(0, .40, -.06); add_child(_head); var h := Mesher.new(); h.lathe(Vector3(0, -.02, 0), Mesher.ngon(9, .13), [[0.0, .62, 0.0], [.07, 1.0, 0.0], [.16, .96, 0.0], [.23, .50, 0.0]], a); h.box(Vector3(0, .02, -.115), Vector3(.11, .06, .04), b); h.box(Vector3(0, .07, -.137), Vector3(.03, .02, .02), Mesher.col("e8879a"))
	for s: float in [-1.0, 1.0]:
		h.prism(Vector3(s * .075, .17, 0), Mesher.ngon(4, .05), .10, a, -1, 0, Color(0, 0, 0, 0), .1); h.box(Vector3(s * .055, .085, -.118), Vector3(.034, .046, .02), dark); h.box(Vector3(s * .055 - .006, .105, -.127), Vector3(.012, .014, .01), Mesher.col("fffaf0"))
	_head.add_child(h.node()); _tail = Node3D.new(); _tail.position = Vector3(0, .08, .18); add_child(_tail); var t := Mesher.new(); t.beam(Vector3.ZERO, Vector3(0, .06, .20), .05, a); t.beam(Vector3(0, .06, .20), Vector3(0, .26, .30), .045, a); t.beam(Vector3(0, .26, .30), Vector3(0, .34, .28), .045, b); _tail.add_child(t.node())
	scale = Vector3.ONE * 1.25


func _process(dt: float) -> void:
	_t += dt; _tail.rotation = Vector3(0, sin(_t * 2.3) * .5, sin(_t * 1.7) * .25); _head.rotation = Vector3(sin(_t * .9) * .12, sin(_t * .6) * .5, 0); _next -= dt
	if _next < 0.0 and Game.hero: _next = randf_range(3.0, 6.5); if Game.hero.center_dist(global_position) < 60.0: Sfx.at("meow", global_position, 1.0 if up else .5)


func set_down(p: Vector3) -> void: global_position = p; rotation = Vector3.ZERO; up = false
