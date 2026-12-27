class_name Crooks
extends Incident
## Muggings, bank robberies and rogue machines: find them and put them down.

func begin() -> void:
	var lv := Game.level(); var b := Plan.block_center(Plan.block_at(pos)); var out := pos - b; out = Vector3(signf(out.x) if absf(out.x) > absf(out.z) else 0.0, 0, signf(out.z) if absf(out.z) >= absf(out.x) else 0.0); var yaw := atan2(out.x, out.z)
	match kind:
		"mugging":
			note = "Stop the muggers"
			var v := person(pos, "hands", yaw + PI); v.say("Take the wallet! Not the sandwich!", 6.0)
			for i in 2 + int(lv > 3) + int(lv > 8): var f := foe("thug", pos + out.rotated(Vector3.UP, (i - 1) * .9) * 2.4, yaw); f.look_at(pos); f._yaw = f.rotation.y; f.post = "rob" if i == 0 else "guard"
		"robbery":
			note = "Take down the robbers"
			total = 3
			for i in 3: person(pos + Vector3((i - 1) * 1.8, 0, -1.4), "hands" if i % 2 else "cower", PI)
			var set_ := ["gun", "thug", "gun", "thug", "big", "gun", "thug"]
			for i in mini(4 + lv / 3, 7): var f := foe(set_[i], pos + Vector3((i % 4 - 1.5) * 3.0, 0, 3.0 + (i / 4) * 2.6), PI + randf_range(-.5, .5)); f.post = "guard"
			for i in 5: Game.fx.puff(pos + Vector3(0, .3, 1), 2, Color("7fae62"), .2, 2.0)
		"jets":
			note = "Crooks with jetpacks. Meet them in the air"; total = 12
			for i in 4: person(pos + Vector3(i * 1.7 - 2.5, 0, 0), "point")
			var r: Vector3 = Plan.road_near(pos)[0]
			for i in clampi(3 + lv / 3, 3, 6): var f := foe("jet", r + Vector3(cos(i * 1.4) * 9.0, 0, sin(i * 1.4) * 9.0)); f.global_position.y += 13.0 + i * 2.0; f.reset_physics_interpolation(); f.home = f.global_position
			pos = r
		"machine":
			var boss: bool = (int(Game.s.saves) / 4) % 3 == 2; total = 1
			note = "Shut it down before it reaches the crowds" if not boss else "It's a big one. Throw things. Large things."
			var r: Vector3 = Plan.road_near(pos)[0]
			if boss: foe("boss", r)
			else: foe("shell", r); if lv > 5: foe("shell", r + Vector3(6, 0, 6))
			for i in (2 if boss else 2 + lv / 6): foe("drone", r + Vector3(i * 6 - 5, 0, 5))
			for i in 3: person(pos + Vector3(i * 1.6, 0, 0), "cower")
			pos = r
	for f in foes: f.home = f.global_position


func holds_clock() -> bool: return arrived
func last_one() -> bool: return arrived and foes.size() > 1 and foes_left() == 0


func status() -> String:
	return "%d left" % foes_left() if arrived else ""


func marks() -> Array:
	if not arrived: return [pos]
	var a := []
	for f: Variant in foes:
		if is_instance_valid(f) and not f.down: a.append(f.center() + Vector3(0, 1.4, 0))
	return a


func step(_dt: float) -> void:
	if foes_left() == 0:
		saved = total
		if kind == "mugging": cast[0].say("You kept the sandwich safe too!", 4.0)
		close(true)
