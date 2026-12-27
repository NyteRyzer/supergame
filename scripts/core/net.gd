extends Node
## Autoload "Net": a shared city for up to four. The host owns the clock, the calls and the crooks;
## everyone moves their own hero and reports their own hits.

signal changed

const PORT := 44144
const MAX_FRIENDS := 3
var peers := {}               # id -> {hero, tag, p, yaw, v, ...}
var _t := 0.0
var _slow := 0.0
var _on := false


func online() -> bool: return _on
func guest() -> bool: return _on and not multiplayer.is_server()
func hosting() -> bool: return _on and multiplayer.is_server()


static func address() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.split(".")[1]) in range(16, 32)): return a
	return "127.0.0.1"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(func(id: int) -> void: _hello.rpc_id(id, _card()); if hosting(): _clock.rpc_id(id, Game.s.day, Game.s.hour))
	multiplayer.peer_disconnected.connect(_bye)
	multiplayer.connected_to_server.connect(func() -> void: Game.say("You are in. Say hello.", "good"); changed.emit())
	multiplayer.connection_failed.connect(func() -> void: Game.say("Could not reach that address.", "bad"); leave())
	multiplayer.server_disconnected.connect(func() -> void: Game.say("The host left. You are back in your own city.", "bad"); leave())


func host() -> bool:
	leave(); var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX_FRIENDS) != OK: Game.say("Could not open a shared city on this network.", "bad"); return false
	multiplayer.multiplayer_peer = p; _on = true; Game.say("Your city is open. Friends join with %s." % address(), "good"); return true


func join(where: String) -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); where = where.strip_edges()
	if where == "" or p.create_client(where, PORT) != OK: Game.say("Type the address the host sees on their phone.", "bad"); return false
	multiplayer.multiplayer_peer = p; _on = true; Game.director.drop(); Game.say("Knocking..."); return true


func leave() -> void:
	if not _on: return
	_on = false; for id: int in peers.keys(): _bye(id)
	if multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	if Game.director: Game.director.drop()


func _card() -> Dictionary:
	return {"name": Game.s.name, "hero_name": Game.s.hero_name, "look": Game.s.look, "body": Game.s.body, "suit": Game.s.suit, "suited": Game.hero.suited, "masked": Game.hero.masked}


@rpc("any_peer", "call_remote", "reliable")
func _hello(c: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id(); var first := not peers.has(id)
	if not Rules.suits().suits.has(c.get("suit", "")) or not c.get("look") is Dictionary or not str(c.get("body", "")) in ["m", "f"]: return
	if first:
		var h := Hero.new(); h.local = false; Game.main.add_child(h); var l := Label3D.new(); l.font = Ink.loud(); l.font_size = 48; l.outline_size = 16; l.modulate = Ink.SUN; l.outline_modulate = Ink.LINE; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.pixel_size = .006; l.position.y = 2.5; h.add_child(l)
		peers[id] = {"hero": h, "tag": l, "p": Vector3(0, -900, 0), "v": Vector3.ZERO, "yaw": 0.0}; h.global_position = Vector3(0, -900, 0)
	var q: Dictionary = peers[id]; q["card"] = c; q.hero.dress(_look(c.look), c.body, c.suit, bool(c.suited), bool(c.masked)); q.tag.text = str(c.hero_name if c.suited else c.name).left(18)
	if first: Game.say("%s is in the city." % str(c.name).left(18), "good"); changed.emit()


## Only the parts of a look this version knows, so a stranger's data cannot break the wardrobe.
static func _look(l: Dictionary) -> Dictionary:
	var d: Dictionary = Game.fresh().look
	for k: String in d:
		var v: Variant = l.get(k)
		if d[k] is int and (v is int or v is float): d[k] = clampi(int(v), 0, 20)
		elif d[k] is String and v is String and (v as String).length() < 20: d[k] = v
		elif d[k] is Array and v is Array: d[k] = (v as Array).filter(func(x: Variant) -> bool: return x in ["glasses", "backpack", "beard", "m_domino", "m_bandana"])
	for k: String in ["topc", "bottomc"]: if not Color.html_is_valid(d[k]): d[k] = "2f8f8a"
	return d


## Clothes changed: tell everyone.
func redressed() -> void:
	if _on and Game.hero: _hello.rpc(_card())


func _bye(id: int) -> void:
	if not peers.has(id): return
	peers[id].hero.queue_free(); if peers[id].has("card"): Game.say("%s left." % str(peers[id].card.name).left(18))
	peers.erase(id); changed.emit()


func _physics_process(dt: float) -> void:
	if not _on or Game.hero == null: return
	_t -= dt; _slow -= dt
	if _t <= 0.0 and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_t = 1.0 / 18.0; var h := Game.hero
		_state.rpc(h.global_position, h.velocity, h.yaw, [h.mode, h.boost_k, h.bank, h.blocking, h.bracing, h.beam, h.held.kind if h.held else "", h.pose_hint, h.eye.pitch])
		if hosting() and _slow <= 0.0: _slow = 1.0; _clock.rpc(Game.s.day, Game.s.hour)
		if hosting() and Game.director.now: _foes.rpc(Game.director.now.snapshot())
	for id: int in peers:
		var q: Dictionary = peers[id]; var r: Hero = q.hero; q.p += q.v * dt; r.global_position = q.p if r.global_position.distance_to(q.p) > 40.0 else r.global_position.lerp(q.p, 1.0 - exp(-14.0 * dt)); r.velocity = q.v; r.yaw = lerp_angle(r.yaw, q.yaw, 1.0 - exp(-14.0 * dt)); r.rotation.y = r.yaw


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _state(p: Vector3, v: Vector3, yaw: float, x: Array) -> void:
	var q: Variant = peers.get(multiplayer.get_remote_sender_id()); if q == null or x.size() < 9: return
	q.p = p; q.v = v; q.yaw = yaw; var r: Hero = q.hero; r.mode = int(x[0]); r.boost_k = x[1]; r.bank = x[2]; r.blocking = x[3]; r.bracing = x[4]; r.beam = x[5]; r.pose_hint = x[7]; r.show_held(x[6]); r.aim_pitch = x[8]


## A strike or gesture, so friends see the punch and not just the result.
func acted(a: String) -> void: if _on: _act.rpc(a)
@rpc("any_peer", "call_remote", "reliable")
func _act(a: String) -> void:
	var q: Variant = peers.get(multiplayer.get_remote_sender_id()); if q == null: return
	if Hero.STRIKES.has(a): q.hero._start(a)
	elif a == "whirl": q.hero._whirl = 1.5
	elif a == "burst": q.hero._sunburst()


@rpc("authority", "call_remote", "reliable")
func _clock(day: int, hour: float) -> void:
	if day > Game.s.day and Game.s.hour > 12.0: Game.new_day()
	Game.s.hour = hour


## A crook run by the host connected with a friend's hero: that friend takes the hit on their side.
func hurt(h: Hero, n: float, from: Vector3, push: float) -> void:
	for id: int in peers: if peers[id].hero == h: _hurt.rpc_id(id, n, from, push)
@rpc("authority", "call_remote", "reliable")
func _hurt(n: float, from: Vector3, push: float) -> void: Game.hero.hurt(clampf(n, 0, 60), from, push)


func shot(p: Vector3, v: Vector3, energy: bool) -> void: if hosting(): _shot.rpc(p, v, energy)
@rpc("authority", "call_remote", "unreliable")
func _shot(p: Vector3, v: Vector3, energy: bool) -> void: Shot.fire(p, v, 0.0, energy)


## The nearest hero to a point, friends included.
func nearest(p: Vector3) -> Hero:
	var best := Game.hero
	if not _on: return best
	var bd := best.center_dist(p) if best.mode != Hero.KO and not best.indoors else 1e9
	for id: int in peers: var h: Hero = peers[id].hero; var d := h.center_dist(p); if h.mode != Hero.KO and d < bd: bd = d; best = h
	return best


# ------------------------------------------------------------------ calls
func called(i: Incident, sd: int) -> void: if hosting(): _call.rpc(i.kind, i.pos, sd, i.limit)
@rpc("authority", "call_remote", "reliable")
func _call(kind: String, p: Vector3, sd: int, limit: float) -> void: Game.director.mirror(kind, p, sd, limit)


@rpc("authority", "call_remote", "unreliable_ordered")
func _foes(s: Array) -> void: if Game.director.now: Game.director.now.follow(s)


## Something happened at the emergency: a hit landed, a person is safe, a fire is out.
func event(e: Array) -> void: if _on: _event.rpc(e)
@rpc("any_peer", "call_remote", "reliable")
func _event(e: Array) -> void: if Game.director.now and not e.is_empty(): Game.director.now.told(e)


func settled(ok: bool, saved: int) -> void: if hosting(): _settled.rpc(ok, saved)
@rpc("authority", "call_remote", "reliable")
func _settled(ok: bool, saved: int) -> void:
	if Game.director.now: Game.director.now.saved = saved; Game.director.now.over = true; Game.director.settle(Game.director.now, ok)
