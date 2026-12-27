class_name Lessons
## Quiz questions. Most are made fresh each time, so there is something to work out.

const FACTS := [
	["Which shape is the stiffest in a truss?", "Triangle", ["Square", "Pentagon", "Circle"]], ["What does a suspension bridge hang from?", "Cables", ["Arches", "Beams", "Hope"]], ["What force slows a cape in the air?", "Drag", ["Lift", "Thrust", "Fashion"]],
	["Sound cannot travel through...", "A vacuum", ["Water", "Steel", "A wall"]], ["What do we call resistance to a change in motion?", "Inertia", ["Friction", "Torque", "Mondays"]], ["Unit of force?", "Newton", ["Watt", "Joule", "Volt"]],
	["What spreads a building's weight into the soil?", "The foundation", ["The roof", "The windows", "The lobby"]], ["Which bends most before it breaks?", "Steel", ["Glass", "Brick", "Chalk"]], ["A heavier object in a vacuum falls...", "At the same rate", ["Faster", "Slower", "Sideways"]],
	["Work equals force times...", "Distance", ["Time", "Mass", "Overtime"]], ["Power is work divided by...", "Time", ["Mass", "Speed", "Coffee"]], ["What keeps a gyroscope upright?", "Angular momentum", ["Magnetism", "Air pressure", "Glue"]],
]


## {q, options, right}
static func question(hard: bool) -> Dictionary:
	var q := ""; var a := ""; var wrong: Array = []; var k := randi() % (8 if hard else 6)
	match k:
		0: var m := randi_range(2, 12) * 100; var ac := randi_range(2, 6); q = "Force needed to give %d kg an acceleration of %d m/s²?" % [m, ac]; a = "%d N" % (m * ac); wrong = ["%d N" % (m + ac), "%d N" % (m * ac / 2), "%d N" % (m * (ac + 1))]
		1: var v := randi_range(4, 12) * 10; var t := randi_range(2, 6); q = "Flying at %d m/s for %d seconds covers...?" % [v, t]; a = "%d m" % (v * t); wrong = ["%d m" % (v * (t + 1)), "%d m" % (v + t), "%d m" % (v * t / 2)]
		2: var f := randi_range(3, 9) * 100; var d := randi_range(2, 8); q = "Pushing a car with %d N over %d m is how much work?" % [f, d]; a = "%d J" % (f * d); wrong = ["%d J" % (f / d), "%d J" % (f * (d + 2)), "%d J" % (f + d)]
		6: var v := randi_range(2, 5) * 10; var m := randi_range(1, 4) * 1000; q = "Momentum of a %d kg bus at %d m/s?" % [m, v]; a = "%d kg·m/s" % (m * v); wrong = ["%d kg·m/s" % (m * v / 2), "%d kg·m/s" % (m * v * 2), "%d kg·m/s" % (m + v)]
		7: var t := randi_range(2, 5); q = "Falling from rest at 10 m/s², your speed after %d s is...?" % t; a = "%d m/s" % (10 * t); wrong = ["%d m/s" % (5 * t * t), "%d m/s" % (5 * t), "%d m/s" % (10 * t + 10)]
		_: var f: Array = FACTS[randi() % FACTS.size()]; q = f[0]; a = f[1]; wrong = f[2].duplicate()
	var o := [a]
	for w: String in wrong: if not w in o: o.append(w)
	while o.size() < 4: o.append(str(randi_range(2, 90)) + " N")
	o.shuffle(); return {"q": q, "options": o, "right": o.find(a)}


static func set_of(n: int, hard := false) -> Array:
	var out := []; var seen := {}
	while out.size() < n:
		var q := question(hard)
		if not seen.has(q.q): seen[q.q] = true; out.append(q)
	return out
