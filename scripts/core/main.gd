class_name Main
extends Node3D
## Puts the pieces together: world, hero, camera, crowd, traffic, incidents, rooms and interface.

var world: World
var eye: Eye
var hero: Hero


func assemble(progress: Callable) -> void:
	world = World.new(); add_child(world); Game.world = world
	await world.build(progress)
	var fx := Fx.new(); add_child(fx); Game.fx = fx
	hero = Hero.new(); eye = Eye.new(); hero.eye = eye; eye.target = hero
	add_child(hero); add_child(eye); eye.ink = world.attach_ink(eye); Game.hero = hero
	hero.redress()
	var cr := Crowd.new(); add_child(cr); Game.crowd = cr
	var tr := Traffic.new(); add_child(tr); Game.traffic = tr
	hero.global_position = Vector3(110, .2, 44)


func _process(_dt: float) -> void:
	if world and not hero.indoors: world.set_hour(Game.s.hour)
