extends Node
## Autoload "Sfx": sounds, ambience and the band.

const STATIONS := [["auto", "Follow the day", "Funk by day, jazz by night, brass when it kicks off."], ["m_day", "WMTR 44 Funk", "Bass lines and rush hour."], ["m_night", "Lantern Row Late", "Brushes, vibes, rain optional."], ["m_action", "Radio Haymaker", "All brass, no brakes."], ["m_home", "Porch Light FM", "From Tamarack, mostly crickets."], ["off", "Radio off", "Just the city."]]
var station := "auto"
var _pool: Array[AudioStreamPlayer] = []
var _pool3: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _cache := {}
var _last := {}
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _song := ""
var _want := ""
var _loops := {}
var _mute := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _mute = DisplayServer.get_name() == "headless"
	for n in ["Music", "Sound"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Sound"; add_child(p); _pool.append(p)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.bus = "Sound"; p.unit_size = 14.0; p.max_distance = 260.0; add_child(p); _pool3.append(p)
	_a = AudioStreamPlayer.new(); _a.bus = "Music"; add_child(_a); _b = AudioStreamPlayer.new(); _b.bus = "Music"; add_child(_b)
	for n in ["wind", "city", "country"]:
		var p := AudioStreamPlayer.new(); p.bus = "Sound"; p.volume_db = -80; add_child(p); _loops[n] = p
	volumes.call_deferred()


func volumes() -> void:
	for q: Array in [["Music", "music"], ["Sound", "sfx"]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(q[0]), linear_to_db(maxf(float(Game.opts.get(q[1], .7)), .0001)))


func _get_stream(n: String, loop := false) -> AudioStream:
	if not _cache.has(n):
		var p := "res://assets/audio/%s.ogg" % n; _cache[n] = load(p) if ResourceLoader.exists(p) else null
		if _cache[n] == null: push_warning("no sound named " + n)
		elif loop: (_cache[n] as AudioStreamOggVorbis).loop = true
	return _cache[n]


## Reads every sound in now, so none has to come off the disk in the middle of a fight.
func ready_all() -> void:
	for f in ResourceLoader.list_directory("res://assets/audio"):
		var n := f.get_basename(); if not n.begins_with("m_"): _get_stream(n)


func play(n: String, v := 1.0) -> void:
	var now := Time.get_ticks_msec(); if now - int(_last.get(n, -999)) < 40: return
	_last[n] = now; var s := _get_stream(n); if s == null or _mute: return
	_i = (_i + 1) % _pool.size(); var p := _pool[_i]; p.stream = s; p.volume_db = linear_to_db(maxf(v, .001)) - 4.0; p.pitch_scale = randf_range(.95, 1.06); p.play()


func at(n: String, pos: Vector3, v := 1.0) -> void:
	var now := Time.get_ticks_msec(); if now - int(_last.get(n + "3", -999)) < 40: return
	_last[n + "3"] = now; var s := _get_stream(n); if s == null or _mute: return
	_j = (_j + 1) % _pool3.size(); var p := _pool3[_j]; p.global_position = pos; p.stream = s; p.volume_db = linear_to_db(maxf(v, .001)); p.pitch_scale = randf_range(.92, 1.08); p.play()


func tune(id: String) -> void: station = id; _want = ""


## title, or anything else to let the station decide.
## Plays one tune whatever the station, until told "".
func score(id: String) -> void: _want = id
func music(id: String) -> void: _want = "m_title" if id == "title" else ""


func _pick() -> String:
	if _want != "": return _want
	if station == "off": return ""
	if station != "auto": return station
	var d := Game.director
	if d and d.now and d.now.arrived: return "m_action"
	if Game.places and Game.places.races and Game.places.races.on >= 0: return "m_action"
	if Game.hero and Game.hero.indoors and Game.hero.room and (Game.hero.room as Room).kind == "home": return "m_home"
	if Game.hero and Plan.in_town(Game.hero.global_position): return "m_home"
	return "m_day" if Game.s.hour > 6.0 and Game.s.hour < 19.0 else "m_night"


func _process(dt: float) -> void:
	if _mute: return
	var w := _pick()
	if w != _song:
		_song = w; var t := _a; _a = _b; _b = t
		if w != "": _a.stream = _get_stream(w, true); _a.volume_db = -30; _a.play()
	_a.volume_db = move_toward(_a.volume_db, -3.0 if _song != "" else -60.0, dt * 34.0); _b.volume_db = move_toward(_b.volume_db, -60.0, dt * 26.0)
	if _b.volume_db < -55.0 and _b.playing: _b.stop()
	var h := Game.hero; if h == null: return
	var sp := h.velocity.length() if Game.playing else 0.0; var out := not h.indoors; var town := h.global_position.x < -925.0
	var lv := {"wind": clampf((sp - 14.0) / 90.0, 0, 1) * .8 + clampf(h.global_position.y / 500.0, 0, .25) * float(out), "city": .30 * float(out and not town) * clampf(1.2 - h.global_position.y / 160.0, .1, 1), "country": .4 * float(out and town) * clampf(1.2 - h.global_position.y / 120.0, 0, 1)}
	for n: String in _loops:
		var p: AudioStreamPlayer = _loops[n]
		if not p.playing: p.stream = _get_stream("l_" + n, true); p.play()
		p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(lv[n], .0004)), 1.0 - exp(-5.0 * dt))
	_loops.wind.pitch_scale = .8 + clampf(sp / 170.0, 0, 1) * .8
