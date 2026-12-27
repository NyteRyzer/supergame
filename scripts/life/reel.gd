class_name Reel
## The scenes of the story, shot by shot. Distances are metres from each shot's own spot; -Z is ahead.

const GANTRY := {"body": "cm", "skin": 0, "hair": "parted", "hairc": 5, "top": "suit", "topc": "3a3340", "tiec": "f2b632", "bottom": "jeans", "bottomc": "2b2737", "shoes": "26202f", "extra": ["glasses"]}
const GOON := {"body": "cm", "skin": 2, "hair": "beanie", "hatc": "3a3340", "top": "jacket", "topc": "5a5468", "underc": "26202f", "bottom": "jeans", "bottomc": "2b2737", "shoes": "26202f", "extra": ["m_bandana"], "maskc": "c23b2e"}
const GOON2 := {"body": "big", "skin": 4, "hair": "buzz", "hairc": 0, "top": "hoodie", "topc": "7a2430", "bottom": "jeans", "bottomc": "35313f", "shoes": "26202f", "extra": []}
const HALDEN := Vector3(0, .15, 0)


## Body, parts and suit for anyone in the cast.
static func who(w: Variant) -> Array:
	var s := Game.s
	if w is int: var l := Person.random_look(w); return [l.get("body", "cm"), Parts.civilian(l), {}]
	if w is Dictionary: return [w.get("body", "cm"), Parts.civilian(w), {}]
	match w:
		"hero": var su := Game.suit_of(s.suit); return [Game.body_id(true), Parts.hero(s.look, su, true), su]
		"me": return [Game.body_id(false), Parts.civilian(s.look), {}]
		"gantry": return ["cm", Parts.civilian(GANTRY), {}]
		"goon": return ["cm", Parts.civilian(GOON), {}]
		"goon2": return ["big", Parts.civilian(GOON2), {}]
		"magpie": return ["hf", Parts.hero(Sidekick.LOOK, Sidekick.SUIT, true), Sidekick.SUIT]
	var f: Dictionary = Folk.ALL[w].look; return [f.get("body", "cm"), Parts.civilian(f), {}]


static func _crowd(n: int, at: Vector3, wide: float, pose: String, yaw: float, from := 0) -> Array:
	var a := []; var r := RandomNumberGenerator.new(); r.seed = n * 7 + from
	for i in n: a.append({"who": from + i * 13 + 5, "at": at + Vector3((i - (n - 1) * .5) * wide / n + r.randf_range(-.3, .3), 0, r.randf_range(-.9, .9)), "yaw": yaw + r.randf_range(-14, 14), "pose": pose if r.randf() < .6 else "film", "face": "happy"})
	return a


static func _fleeing(n: int, z0: float, z1: float, side: float, one := false) -> Array:
	var a := []; var r := RandomNumberGenerator.new(); r.seed = n + 3
	for i in n: var x := (r.randf_range(1.4, 1.4 + side)) * (-1.0 if i % 2 or one else 1.0); var t0 := r.randf_range(-1.6, .9); a.append({"who": i * 17 + 3, "path": [[t0, Vector3(x, 0, z0)], [t0 + absf(z1 - z0) / 6.4, Vector3(x * 1.35, 0, z1)]], "face": "scared"})
	return a


static func scene(c: int) -> Array:
	match c:
		-1: return _opening()
		0: return _card()
		1: return _docks()
		2: return _town()
		3: return _wrecker()
		4: return _ending()
	return []


# ------------------------------------------------------------------ six weeks ago
static func _opening() -> Array:
	var fall := []; for i in 9: fall.append({"kind": "slab", "size": Vector3(2.0 + (i % 3) * 1.3, .6, 1.8 + (i % 2) * .9), "at": Vector3(-9 + i * 2.3, 74 + (i % 4) * 5, 36), "t": .75 + i * .11, "vel": Vector3(-3 + i * .8, 2, 5.0 + (i % 3) * 2.4), "fall": 15.0, "spin": Vector3(1.3 + i * .2, .4, 1.0 - i * .2)})
	var rain := []; for i in 7: rain.append({"kind": "slab", "size": Vector3(.9 + (i % 3) * .4, .4, .8), "at": Vector3((3.6 + i * .8) * (-1.0 if i % 2 else 1.0), 13 + i * 1.4, -3.6 + (i % 3) * 1.5), "t": .5 + i * .42, "fall": 16.0, "spin": Vector3(2.0, 1.0, .6), "floor": .2})
	return [
		{"head": "Highrise: Double Life", "music": "m_title", "hour": 7.3, "len": 5.6, "cam": [Vector3(-120, 250, 560), Vector3(-70, 215, 430), Vector3(-26, 190, 330)], "look": [Vector3(0, 110, 0), Vector3(0, 178, 0)], "fov": [50.0, 46.0], "hand": 3.0, "cap": "Metro City. Eleven million people, nine bridges, and one very tall tower."},
		{"music": "m_action", "hour": 9.1, "len": 3.8, "cam": [Vector3(9, 1.3, 73), Vector3(7, 1.0, 69)], "look": [Vector3(0, 34, 34), Vector3(0, 62, 34)], "fov": [58.0, 52.0], "hand": 3.0, "cap": "Six weeks ago. The Halden Tower, 9:04 in the morning.", "things": fall,
			"cues": [[.7, "blast", Vector3(0, 76, 35), 9.0], [.75, "snd", "shatter"], [.8, "smoke", Vector3(-3, 74, 37), 10, 3.4], [1.0, "smoke", Vector3(5, 70, 37), 10, 3.0], [1.9, "shake", .5], [2.4, "snd", "boom", .7]]},
		{"wipe": "cut", "hour": 9.1, "at": Vector3(-10, .02, 45.5), "len": 4.4, "cam": [Vector3(.9, 1.35, -5.4), Vector3(.35, 1.62, -1.9)], "look": [Vector3(0, 1.2, 0), Vector3(0, 1.58, 0)], "fov": [50.0, 34.0], "hand": 2.4, "cast": [{"who": "me", "yaw": 0, "pose": "idle", "face": "scared", "faces": [[2.7, "angry"]]}, {"who": 71, "path": [[.0, Vector3(-1.9, 0, -4.2)], [2.4, Vector3(-3.4, 0, 14)]], "face": "scared"}] + _fleeing(10, -9.0, 24.0, 5.0),
			"say": [[1, "IT'S COMING DOWN!", .15, 2.3]], "cues": [[.1, "shake", .35], [.2, "smoke", Vector3(-7, 2, 12), 5, 1.4], [1.4, "shake", .3], [1.6, "chunks", Vector3(3, 6, 2), 8], [2.7, "snd", "breath"]]},
		{"wipe": "cut", "hour": 9.1, "at": Vector3(-9, .02, 45.5), "yaw": -90.0, "len": 2.3, "rel": 0, "cam": [Vector3(4.6, 1.1, -2.4), Vector3(4.2, .9, -1.2)], "look": Vector3(0, 1.05, -.6), "fov": 48.0, "hand": 4.0, "ease": "line", "cast": [{"who": "me", "path": [[0.0, Vector3(0, 0, 12)], [2.6, Vector3(0, 0, -9)]], "face": "angry"}] + _fleeing(9, -20.0, 22.0, 2.4, true), "cues": [[.2, "snd", "dash"], [.9, "puff", Vector3(-2, .4, 2), 5, .8], [1.3, "shake", .3]]},
		{"wipe": "cut", "hour": 9.1, "at": Vector3(-10, .02, 44), "len": 5.8, "cam": [Vector3(5.6, .8, 8.8), Vector3(3.8, .7, 7.6), Vector3(2.4, .9, 6.4)], "look": [Vector3(-.2, 2.2, 0), Vector3(0, 1.75, 0)], "fov": [56.0, 47.0], "hand": 2.0, "cast": [{"who": "me", "yaw": 180, "pose": [[0.0, "brace"], [.24, "overhead"]], "face": "angry", "strain": 1.6, "fist": .0}, {"who": 44, "path": [[1.0, Vector3(-2.6, 0, -.6)], [3.4, Vector3(-8.5, 0, 9.5)]], "face": "scared"}, {"who": 131, "scale": .66, "path": [[1.15, Vector3(-1.9, 0, -1.2)], [3.7, Vector3(-7.4, 0, 9.0)]], "face": "scared"}],
			"things": [{"kind": "slab", "size": Vector3(8.6, 1.3, 5.0), "at": Vector3.ZERO, "path": [[0.0, Vector3(0, 9.4, -.6)], [.26, Vector3(0, 2.86, -.6)], [.34, Vector3(0, 2.72, -.6)], [.5, Vector3(0, 2.86, -.6)]], "rot": Vector3(.03, .1, .035)}] + rain,
			"cues": [[.24, "quake", Vector3(0, 0, 0), 4.0], [.26, "crack", Vector3(0, .02, 0), 3.4], [.28, "dust", Vector3(0, .2, 0), 5.0], [.3, "hit"], [2.4, "shake", .25], [3.6, "shake", .25]], "say": [[0, "HRRRNNGH!", .7, 3.0]], "cap": "It stood for eleven more minutes. Long enough for everyone to walk out.", "cap_at": "bl"},
		{"hour": 9.4, "at": Vector3(-10, .02, 46), "len": 3.6, "cam": [Vector3(-3.2, 1.55, -6.0), Vector3(-1.2, 1.6, -4.8)], "look": [Vector3(-.4, 1.4, 0), Vector3(.5, 1.45, 0)], "fov": 42.0, "cast": _crowd(9, Vector3(0, 0, .4), 9.0, "point", 0.0, 20), "say": [[3, "Did you SEE that?", .4, 2.2], [6, "Who WAS that?", 1.7]], "cues": [[.5, "flash"], [1.5, "flash"], [2.6, "flash"]]},
		{"music": "m_night", "hour": 18.55, "roof": Vector3(176, 0, 0), "yaw": 74.0, "len": 5.4, "wind": Vector3(7, 0, 3), "cam": [Vector3(-1.5, .7, 3.4), Vector3(.8, 1.7, 4.6), Vector3(2.4, 2.5, 5.8)], "look": [Vector3(0, 1.5, -2), Vector3(0, 1.6, -8)], "fov": [44.0, 52.0], "cast": [{"who": "hero", "yaw": 0, "pose": "akimbo"}], "cap": "Nobody ever found out it was you. So now you have a name, a mask, and rent."},
		{"wipe": "cut", "hour": 18.6, "roof": Vector3(176, 0, 0), "yaw": 74.0, "len": 5.6, "rel": 0, "cam": [Vector3(1.6, .9, 3.4), Vector3(3.0, .3, 6.5), Vector3(3.6, -1.8, 11.0)], "look": [Vector3(0, 1.4, -2), Vector3(0, 4.6, -8), Vector3(0, 8.4, -14)], "fov": [50.0, 56.0], "ease": "line", "cast": [{"who": "hero", "yaw": 0, "fist": 1.0, "path": [[.5, Vector3(0, 0, 0)], [.8, Vector3(0, 2.4, -2.5)], [1.6, Vector3(0, 10, -26)], [5.8, Vector3(0, 74, -330)]], "pose": [[0.0, "crouch"], [.5, "launch"], [.95, "fly"]]}],
			"cues": [[.5, "snd", "takeoff"], [.5, "puff", Vector3(0, .2, 0), 10, 1.0], [1.9, "sonic", 0, Vector3(0, .2, -1)]], "title": ["HIGHRISE", "DOUBLE LIFE", 2.1, -130.0]},
	]


# ------------------------------------------------------------------ chapter one
static func _card() -> Array:
	return [
		{"head": "Chapter 1: The Card", "music": "m_night", "hour": 19.4, "sky": "cloudy", "at": Vector3(-88, .15, -51), "len": 3.6, "empty": false, "cam": [Vector3(18, 3.4, 16), Vector3(11, 2.9, 11.6)], "look": [Vector3(1, 6.5, -4), Vector3(0, 4.6, -4)], "fov": 48.0, "cap": "Ninth Precinct, end of shift."},
		{"hour": 19.4, "sky": "cloudy", "at": Vector3(-95.6, .15, -52.0), "len": 5.4, "cam": [Vector3(.6, 1.62, 4.4), Vector3(.1, 1.58, 3.1)], "look": Vector3(0, 1.32, 0), "fov": [40.0, 36.0], "cast": [{"who": "rook", "at": Vector3(-.72, 0, 0), "yaw": -118, "pose": "talk"}, {"who": "hero", "at": Vector3(.72, 0, 0), "yaw": 112, "pose": "arms"}], "say": [[0, "Every crook we booked this week had one of these.", .4, 3.4], [1, "A business card?", 3.5]]},
		{"hour": 19.4, "sky": "cloudy", "at": Vector3(-95.6, .15, -52.0), "len": 4.4, "cam": [Vector3(.2, 1.62, 1.6), Vector3(.35, 1.62, 1.2)], "look": Vector3(1.22, 1.46, 0), "fov": 46.0, "cast": [{"who": "hero", "at": Vector3(.72, 0, 0), "yaw": 150, "pose": "arms", "face": "angry"}], "art": .25, "cues": [[.3, "snd", "card"]]},
		{"hour": 21.6, "roof": Vector3(176, 0, 0), "yaw": 74.0, "len": 6.2, "wind": Vector3(1, 0, -3), "cam": [Vector3(-2.8, 1.7, 4.6), Vector3(-2.7, 1.6, .2), Vector3(-1.2, 1.5, -2.6)], "look": [Vector3(.4, 1.5, -.6), Vector3(0, 1.42, 0)], "fov": [50.0, 38.0], "cast": [{"who": "gantry", "at": Vector3(0, 0, 0), "yaw": 6, "pose": "arms", "face": "happy", "turn": [2.6, 28.0]}, {"who": "foe:drone", "at": Vector3(2.7, 2.2, 1.4), "yaw": 10}, {"who": "foe:drone", "at": Vector3(3.6, 3.1, -1.6), "yaw": 20}], "say": [[0, "Such a crowded little city.", 1.6, 4.4]], "card": ["GANTRY", "Demolition. Usually other people's.", 3.6], "cues": [[3.6, "snd", "tell"]]},
	]


# ------------------------------------------------------------------ chapter two
static func _docks() -> Array:
	return [
		{"head": "Chapter 2: Dock Nineteen", "music": "m_night", "hour": 22.4, "sky": "rain", "at": Vector3(604, .02, 566), "len": 4.6, "cam": [Vector3(9.6, 3.6, 5.4), Vector3(5.6, 2.1, 3.8)], "look": [Vector3(-1.4, 1.0, -3.4), Vector3(0, 1.1, -3.0)], "fov": 46.0, "cast": [{"who": "goon", "path": [[0.0, Vector3(5.4, 0, -4.6)], [4.6, Vector3(1.3, 0, -5.0)]]}, {"who": "goon2", "at": Vector3(-1.0, 0, -1.6), "yaw": -80, "pose": "arms", "face": "angry"}, {"who": "goon", "at": Vector3(3.4, 0, .2), "yaw": -60, "pose": "talk", "face": "angry"}], "things": [{"kind": "van", "at": Vector3(7.6, 0, -3.4), "rot": Vector3(0, .12, 0), "tint": Color("3a3340")}, {"kind": "crate", "at": Vector3(-1.6, .85, -5.2)}, {"kind": "crate", "at": Vector3(-4.2, .85, -4.4), "rot": Vector3(0, .3, 0)}, {"kind": "crate", "at": Vector3(-2.8, 2.55, -4.9), "rot": Vector3(0, -.2, 0)}], "cap": "Dock Nineteen. The crates say FARM EQUIPMENT."},
		{"hour": 22.4, "sky": "rain", "at": Vector3(604, .02, 566), "len": 4.8, "cam": [Vector3(3.6, .7, 2.2), Vector3(2.0, .6, .8)], "look": [Vector3(-1.4, 1.4, -4.6), Vector3(-1.6, 1.9, -4.8)], "fov": [50.0, 40.0], "hand": 1.8, "cast": [{"who": "foe:shell", "path": [[1.5, Vector3(-1.6, -2.6, -5.0)], [2.3, Vector3(-1.6, 0, -4.6)]], "yaw": 208, "pose": [[0.0, "anim:Idle"], [2.6, "anim:Attack"]]}, {"who": "goon", "at": Vector3(-4.3, 0, -3.0), "yaw": -59, "pose": [[0.0, "arms"], [1.7, "cower"]], "faces": [[1.6, "scared"]]}], "things": [{"kind": "crate", "at": Vector3(-1.6, .85, -5.2), "path": [[0.0, Vector3(-1.6, .85, -5.2)], [1.45, Vector3(-1.6, .85, -5.2)], [1.75, Vector3(-3.5, 4.4, -6.6)], [2.05, Vector3(-5.2, 5.0, -7.8)], [2.7, Vector3(-8.2, .85, -9.6)]]}, {"kind": "crate", "at": Vector3(1.6, .85, -5.6), "rot": Vector3(0, .3, 0)}], "cues": [[1.0, "shake", .3], [1.45, "blast", Vector3(-1.6, 1.0, -5.0), 2.4], [1.5, "chunks", Vector3(-1.6, 1.4, -4.6), 14], [2.4, "snd", "clank"], [2.6, "bolt"]], "say": [[1, "That's no tractor.", 2.5]]},
		{"hour": 22.4, "sky": "storm", "roof": Vector3(601, 0, 532), "peak": true, "yaw": 180.0, "len": 3.4, "wind": Vector3(3, 0, 6), "cam": [Vector3(-2.6, -1.2, -6.4), Vector3(-1.6, -.4, -4.0)], "look": [Vector3(0, 1.4, 0), Vector3(0, 1.2, 0)], "fov": [50.0, 40.0], "cast": [{"who": "hero", "yaw": -12, "pose": "perch", "face": "angry"}], "cues": [[.5, "bolt"], [.55, "snd", "thunder"], [1.9, "bolt"]], "cap": "Somebody is shipping machines into Metro City. Tonight it stops.", "cap_at": "bl"},
		{"wipe": "cut", "hour": 22.4, "sky": "storm", "at": Vector3(610, .02, 566), "len": 4.2, "cam": [Vector3(-6.4, .7, 2.4), Vector3(-4.6, .8, 1.9)], "look": [Vector3(0, 1.6, 0), Vector3(0, 1.1, 0)], "fov": [54.0, 44.0], "cast": [{"who": "hero", "yaw": 68, "fist": 1.0, "path": [[0.0, Vector3(3.0, 24, 0)], [.45, Vector3(0, 0, 0)]], "pose": [[0.0, "dive"], [.45, "land"]], "face": "angry"}, {"who": "goon", "at": Vector3(-3.3, 0, -1.5), "yaw": -70, "pose": [[0.0, "arms"], [.5, "hurt"], [1.0, "aim"]], "face": "angry"}, {"who": "goon2", "at": Vector3(-2.2, 0, -3.8), "yaw": -140, "pose": [[0.0, "arms"], [.6, "guard"]], "face": "angry"}], "cues": [[.45, "quake", Vector3.ZERO, 5.0], [.45, "crack", Vector3(0, .02, 0), 3.0], [.46, "hit"], [2.0, "bolt"]], "say": [[0, "Evening, gentlemen.", 1.7]]},
	]


# ------------------------------------------------------------------ chapter three
static func _town() -> Array:
	var run_ := []; for i in 7: run_.append({"who": i * 19 + 4, "path": [[-.5 + i * .16, Vector3(-9 + i * 2.6, 0, -4 + (i % 3) * 2.4)], [4.4, Vector3(-32 + i * 5.0, 0, 3.0 + (i % 2) * 3.0)]], "face": "scared"})
	return [
		{"head": "Chapter 3: Not My Town", "music": "m_night", "hour": 23.87, "roof": Vector3(-322, 0, 158), "yaw": 90.0, "len": 6.0, "wind": Vector3(3, 0, 4), "cam": [Vector3(-2.2, 1.6, -3.6), Vector3(-.9, 1.62, -1.9)], "look": [Vector3(.7, 1.45, 0), Vector3(.55, 1.55, 0)], "fov": [44.0, 36.0], "cast": [{"who": "hero", "yaw": 10, "pose": "phone", "faces": [[2.6, "angry"]]}], "inset": [{"who": "gantry", "pose": "phone", "face": "happy", "side": "r", "t": .7, "bg": ["7a68c0", "4a4780"]}], "cap": "11:52 PM. A number you don't know.", "say": [[-1, "Lovely farm. Is that where the pies come from?", 1.5]], "cues": [[.1, "snd", "ring"], [3.4, "snd", "breath"]]},
		{"wipe": "cut", "music": "m_action", "hour": 23.87, "roof": Vector3(-322, 0, 158), "yaw": 90.0, "len": 1.9, "track": 0, "cam": [Vector3(-2.4, .8, 4.4), Vector3(-3.0, .5, 5.2)], "look": Vector3(0, 1.2, 0), "fov": [50.0, 34.0], "ease": "line", "cast": [{"who": "hero", "yaw": 0, "fist": 1.0, "path": [[.45, Vector3.ZERO], [.75, Vector3(0, 3.4, -3)], [1.25, Vector3(0, 10, -11)], [2.0, Vector3(0, 27, -34)]], "pose": [[0.0, "crouch"], [.45, "launch"], [.8, "fly"]]}], "cues": [[.45, "quake", Vector3.ZERO, 4.0], [.5, "snd", "takeoff"], [.95, "sonic", 0, Vector3(0, .4, -1)]]},
		{"wipe": "cut", "hour": 23.9, "at": Vector3(-3300, 34, 60), "yaw": 90.0, "len": 4.4, "rel": 0, "cam": [Vector3(-6.0, 1.6, -5.0), Vector3(-4.0, 1.0, 1.0), Vector3(-1.4, 2.0, 7.4)], "look": [Vector3(0, .4, 0), Vector3(0, 1.0, -6)], "fov": [52.0, 74.0], "ease": "line", "rush": .55, "hand": 5.0, "cast": [{"who": "hero", "fist": 1.0, "face": "angry", "path": [[0.0, Vector3(0, 0, 0)], [5.0, Vector3(0, 6, -900)]], "pose": "fly"}], "cues": [[.1, "sonic", 0, Vector3(0, 0, -1)]], "cap": "Tamarack is five and a half kilometres away. You have done it in forty seconds.", "cap_at": "bl"},
		{"hour": 23.95, "at": Vector3(-5586, .15, 44), "len": 4.4, "cam": [Vector3(13, 1.5, 6), Vector3(9.5, 1.7, 5.4)], "look": [Vector3(-6, 5.0, 1), Vector3(-6, 3.4, 1)], "fov": 54.0, "hand": 2.0, "cast": run_ + [{"who": "foe:drone", "path": [[0.0, Vector3(-13, 17, -5)], [3.0, Vector3(-8, 5.0, 0)]], "yaw": -70}, {"who": "foe:drone", "path": [[0.0, Vector3(-20, 20, 3)], [3.4, Vector3(-12, 6.4, 4)]], "yaw": -80}, {"who": "foe:drone", "path": [[.4, Vector3(-4, 19, -9)], [3.6, Vector3(-3, 6.0, -5)]], "yaw": -60}], "say": [[2, "Drones! On Main Street!", .3, 2.4]], "cues": [[1.0, "blast", Vector3(-13, 1, 1), 2.6], [2.1, "blast", Vector3(-18, 1, 4), 3.0], [2.1, "snd", "shatter"]]},
		{"wipe": "cut", "hour": 23.95, "at": Vector3(-5600, .05, 46), "len": 4.0, "cam": [Vector3(5.6, .6, 3.2), Vector3(4.0, .8, 2.8)], "look": [Vector3(0, 2.2, 0), Vector3(0, 1.2, 0)], "fov": [56.0, 44.0], "wind": Vector3(-3, 0, 2), "cast": [{"who": "hero", "yaw": -64, "fist": 1.0, "path": [[0.0, Vector3(9, 26, -2)], [.42, Vector3.ZERO]], "pose": [[0.0, "dive"], [.42, "land"], [2.0, "guard"]], "face": "angry"}, {"who": "foe:drone", "at": Vector3(-7, 5.2, -4), "yaw": 210}, {"who": "foe:drone", "at": Vector3(-10, 6.4, 2.6), "yaw": 230}], "cues": [[.42, "quake", Vector3.ZERO, 5.0], [.43, "crack", Vector3(0, .05, 0), 3.0], [.44, "hit"]], "say": [[0, "Wrong town.", 1.8]]},
	]


# ------------------------------------------------------------------ chapter four
static func _wrecker() -> Array:
	return [
		{"head": "Chapter 4: The Wrecker", "music": "m_action", "hour": 16.6, "sky": "storm", "at": Vector3(0, .02, 44), "len": 4.8, "cam": [Vector3(-9.0, .5, 3.4), Vector3(-7.4, .6, 2.6)], "look": [Vector3(8, 2.4, 0), Vector3(4, 4.4, 0)], "fov": [50.0, 56.0], "hand": 2.0, "ease": "line", "cast": [{"who": "foe:boss", "path": [[0.0, Vector3(32, 0, 0)], [4.8, Vector3(7, 0, 0)]], "yaw": 90}] + _fleeing(6, -6.0, 26.0, 2.0), "things": [{"kind": "sedan", "at": Vector3(16, 0, 3.4), "path": [[0.0, Vector3(14, 0, 3.6)], [2.3, Vector3(14, 0, 3.6)], [3.1, Vector3(6, 5.0, 8)], [3.7, Vector3(1, .4, 13)]], "tint": Color("c23b2e")}], "cues": [[.4, "shake", .55], [.45, "snd", "thud"], [1.2, "shake", .6], [1.25, "snd", "thud"], [2.0, "shake", .7], [2.05, "snd", "thud"], [2.3, "quake", Vector3(13, 0, 2), 5.0], [2.9, "snd", "crash"], [3.6, "shake", .8]], "cap": "Gantry came for the one building that did not fall."},
		{"hour": 16.6, "sky": "storm", "at": Vector3(18, .02, 47), "len": 4.4, "cam": [Vector3(-4.6, 1.0, 3.6), Vector3(-3.2, 1.5, 2.6)], "look": [Vector3(0, 3.3, 0), Vector3(0, 3.55, 0)], "fov": [44.0, 34.0], "hand": 2.0, "cast": [{"who": "gantry", "at": Vector3(0, 2.08, 0), "yaw": 118, "pose": [[0.0, "arms"], [.7, "point"]], "face": "angry"}], "things": [{"kind": "van", "at": Vector3(0, 0, 0), "rot": Vector3(0, .5, 0), "tint": Color("3a3340")}], "cues": [[.6, "bolt"]], "say": [[0, "It was SUPPOSED to come down!", .8]]},
		{"hour": 16.6, "sky": "storm", "at": Vector3(-2, .02, 44), "len": 4.8, "wind": Vector3(-4, 0, 4), "cam": [Vector3(-3.4, .5, 4.4), Vector3(-2.7, .7, 3.4), Vector3(-1.9, 1.2, 3.0)], "look": [Vector3(.6, 1.8, 0), Vector3(1.2, 1.7, 0)], "fov": [52.0, 46.0], "cast": [{"who": "hero", "yaw": 230, "fist": 1.0, "path": [[0.0, Vector3(0, 22, 2)], [.6, Vector3.ZERO]], "pose": [[0.0, "dive"], [.6, "land"], [2.0, "akimbo"]], "face": "angry"}, {"who": "foe:boss", "at": Vector3(16, 0, -1), "yaw": 90}], "cues": [[.6, "quake", Vector3.ZERO, 6.0], [.6, "crack", Vector3(0, .02, 0), 3.4], [.61, "hit"]], "say": [[0, "Not while I'm standing.", 2.1]]},
		{"wipe": "cut", "hour": 16.6, "sky": "storm", "at": Vector3(8, .02, 44), "len": 3.6, "freeze": 1.5, "cam": [Vector3(-20, 3.4, 5.4), Vector3(-14, 3.8, 3.8)], "look": [Vector3(0, 5.4, 0), Vector3(0, 5.0, 0)], "fov": [58.0, 46.0], "ease": "out", "cast": [{"who": "foe:boss", "at": Vector3(1, 0, 0), "yaw": 90, "pose": [[0.0, "anim:Attack"]]}], "cues": [[.3, "snd", "crash"], [.35, "shake", 1.0], [1.4, "bolt"]], "card": ["THE WRECKER", "Two hundred tonnes. No manners.", 1.4]},
	]


# ------------------------------------------------------------------ after
static func _ending() -> Array:
	return [
		{"head": "The end, for now", "music": "m_title", "hour": 17.7, "at": Vector3(-10, .02, 44), "len": 5.4, "wind": Vector3(3, 0, -3), "cam": [Vector3(-4.6, 1.4, 8.7), Vector3(-3.2, 1.9, 8.3), Vector3(-1.6, 2.7, 7.9)], "look": [Vector3(0, 2.4, 0), Vector3(0, 2.2, 0)], "fov": [50.0, 46.0], "cast": [{"who": "hero", "at": Vector3(-3.4, 0, 1.4), "yaw": 176, "pose": "cheer", "face": "happy"}, {"who": "foe:boss", "at": Vector3(2.4, -1.2, -3.4), "yaw": 60, "pose": "anim:TurnOff"}] + _crowd(8, Vector3(0, 0, 5.0), 13.0, "cheer", 0.0, 60), "cues": [[.2, "smoke", Vector3(2, 4, -1), 8, 1.8], [.6, "flash"], [1.2, "smoke", Vector3(3, 4, -2), 8, 2.0], [1.5, "flash"], [2.4, "smoke", Vector3(1, 4, -2), 8, 1.8], [2.9, "flash"]], "cap": "The Wrecker is scrap."},
		{"hour": 17.9, "at": Vector3(18, .02, 46), "len": 5.2, "cam": [Vector3(-4.6, 1.5, 4.0), Vector3(-3.4, 1.55, 3.6)], "look": [Vector3(-1.4, 1.25, 0), Vector3(.6, 1.25, 0)], "fov": 42.0, "cast": [{"who": "gantry", "path": [[0.0, Vector3(-3.4, 0, .1)], [5.2, Vector3(1.4, 0, -.1)]], "face": "angry"}, {"who": "rook", "path": [[0.0, Vector3(-4.3, 0, -.3)], [5.2, Vector3(.5, 0, -.5)]], "face": "happy"}], "things": [{"kind": "police", "at": Vector3(4.6, 0, -.8), "rot": Vector3(0, .35, 0)}], "say": [[0, "I know a very good lawyer.", .4, 2.6], [1, "I know a very small cell.", 2.6]]},
		{"hour": 8.05, "at": Vector3(90, .15, 35.6), "len": 5.4, "empty": false, "cam": [Vector3(2.6, 1.55, 4.6), Vector3(1.4, 1.55, 3.7)], "look": [Vector3(.2, 1.25, 0), Vector3(0, 1.32, 0)], "fov": [42.0, 38.0], "cast": [{"who": "odette", "at": Vector3(-.8, 0, 0), "yaw": -110, "pose": "arms", "face": "angry"}, {"who": "me", "path": [[0.0, Vector3(6.5, 0, .2)], [1.5, Vector3(.75, 0, 0)]], "face": "scared", "faces": [[3.6, "happy"]], "turn": [1.6, 100.0]}], "cap": "On Monday your shift still starts at eight.", "say": [[0, "Where WERE you?", 1.7, 3.5], [1, "Traffic.", 3.6]]},
		{"hour": 18.6, "roof": Vector3(176, 0, 0), "yaw": 74.0, "len": 5.6, "rel": 0, "cam": [Vector3(3.0, .4, 7.0), Vector3(2.4, -1.0, 9.5), Vector3(.6, -2.4, 13.0)], "look": [Vector3(-1.4, 3.4, -3), Vector3(-1.6, 9.4, -14)], "fov": [50.0, 60.0], "ease": "line", "cast": [{"who": "hero", "fist": 1.0, "path": [[0.0, Vector3(0, 8, -10)], [5.8, Vector3(0, 90, -330)]], "pose": "fly"}, {"who": "magpie", "fist": 1.0, "path": [[0.0, Vector3(-3.2, 7, -6)], [5.8, Vector3(-3.6, 88.8, -327.4)]], "pose": "fly"}], "title": ["THE END", "FOR NOW", 1.4, -130.0], "cues": [[.1, "snd", "takeoff"], [1.2, "sonic", 0, Vector3(0, .25, -1)]]},
	]
