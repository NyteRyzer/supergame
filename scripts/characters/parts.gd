class_name Parts
## Assembles a character mesh out of generated parts and palette colours.

const BODIES := ["hm", "hf", "cm", "cf", "big"]
const HAIR := ["short", "swoop", "parted", "buzz", "afro", "curls", "locs", "mohawk", "bob", "long", "ponytail", "buns", "beanie", "cap"]
const SKIN := ["f7d3b5", "eab98f", "d29a6c", "b0764a", "8a5736", "5f3a26"]
const HAIRC := ["1f1a24", "4a2c1f", "8a4b25", "d9a441", "b5402a", "c9c4c0", "2f6f8f", "a8407a"]

static var _rigs: Dictionary
static var _lib := {}
static var _mesh_cache := {}
static var _lock := Mutex.new()
static var _early := -1          # the background task that stitches bodies together ahead of time
static var _thin := {}          # body to part to its simplified index lists, one for each step of COARSE
static var _jobs := {}          # body to the background task working them out

## How far off, in metres on the body, each simpler version of a person may be. The engine picks one by size on screen.
const COARSE := [.011, .024, .05, .1]


static func rigs() -> Dictionary:
	if _rigs.is_empty():
		_rigs = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/rigs.json"))
	return _rigs


static func _load(body: String) -> Dictionary:
	if not _lib.has(body):
		var d := {}
		var scn: Node = (load("res://assets/characters/%s.glb" % body) as PackedScene).instantiate()
		for m: MeshInstance3D in scn.find_children("*", "MeshInstance3D", true, false):
			d[String(m.name)] = m.mesh.surface_get_arrays(0)
		scn.free()
		_lib[body] = d
	return _lib[body]


## Works out the simpler versions of every part, a body on each spare core, while the city is being built.
static func thin_out() -> void:
	for b: String in BODIES:
		if _thin.has(b) or _jobs.has(b): continue
		var lib := _load(b); _jobs[b] = WorkerThreadPool.add_task(_thin_body.bind(b, lib), false, "simpler people")


static func _thin_body(b: String, lib: Dictionary) -> void:
	var out := {}
	for nm: String in lib: out[nm] = _thin_part(lib[nm])
	_thin[b] = out


static func _thin_part(a: Array) -> Array:
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, []); var out := []
	for most: float in COARSE:
		var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in im.get_surface_lod_count(0): if im.get_surface_lod_size(0, i) <= most: best = im.get_surface_lod_indices(0, i)
		out.append(best)
	return out


static func _thinned(b: String) -> Dictionary:
	if _jobs.has(b): WorkerThreadPool.wait_for_task_completion(_jobs[b]); _jobs.erase(b)
	return _thin.get(b, {})


## spec: [[part, Color], ...]. A colour with alpha below 0.5 glows.
static func build(body: String, spec: Array) -> ArrayMesh:
	var key := body + str(spec); _lock.lock(); var had: ArrayMesh = _mesh_cache.get(key); _lock.unlock()
	if had: return had
	var lib := _load(body)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
	var col := PackedColorArray(); var bones := PackedInt32Array(); var w := PackedFloat32Array(); var idx := PackedInt32Array()
	var thin := _thinned(body); var less := []; for i in COARSE.size(): less.append(PackedInt32Array())
	for s: Array in spec:
		if not lib.has(s[0]):
			push_warning("no part " + str(s[0]))
			continue
		var a: Array = lib[s[0]]
		var base := v.size()
		var cnt: int = a[Mesh.ARRAY_VERTEX].size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
		var c := PackedColorArray()
		c.resize(cnt)
		c.fill(s[1])
		col.append_array(c)
		bones.append_array(a[Mesh.ARRAY_BONES])
		w.append_array(a[Mesh.ARRAY_WEIGHTS])
		idx.append_array(_shifted(a[Mesh.ARRAY_INDEX], base))
		if not thin.is_empty():
			for i in COARSE.size(): var q: PackedInt32Array = less[i]; q.append_array(_shifted(thin[s[0]][i], base)); less[i] = q
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v; out[Mesh.ARRAY_NORMAL] = n; out[Mesh.ARRAY_TEX_UV] = uv; out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_COLOR] = col; out[Mesh.ARRAY_BONES] = bones; out[Mesh.ARRAY_WEIGHTS] = w; out[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	var lods := {}
	if not thin.is_empty(): for i in COARSE.size(): if less[i].size() < (idx.size() if lods.is_empty() else (lods.values().back() as PackedInt32Array).size()): lods[COARSE[i]] = less[i]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lods)
	m.custom_aabb = AABB(Vector3(-1.4, -.6, -1.4), Vector3(2.8, 3.2, 2.8))
	_lock.lock(); _mesh_cache[key] = m; _lock.unlock()
	return m


## Puts these together while nobody is waiting. list: [[body, spec], ...]
static func ahead(list: Array) -> void:
	settle()
	for q: Array in list: _load(q[0]); _thinned(q[0])
	_early = WorkerThreadPool.add_task(func() -> void: for q: Array in list: build(q[0], q[1]), false, "people ahead of time")


static func settle() -> void: if _early >= 0: WorkerThreadPool.wait_for_task_completion(_early); _early = -1


static func _shifted(ii: PackedInt32Array, base: int) -> PackedInt32Array:
	var o := ii.duplicate()
	for i in o.size(): o[i] += base
	return o


static func drop_cached(body: String, spec: Array) -> void:
	_lock.lock(); _mesh_cache.erase(body + str(spec)); _lock.unlock()


static func skeleton(body: String) -> Skeleton3D:
	var r := rigs()
	var sk := Skeleton3D.new()
	var pos: Dictionary = r[body]
	for b: String in r._bones:
		var i := sk.add_bone(b)
		var par: String = r._parent[b]
		var p := _v(pos[b])
		if par != "":
			sk.set_bone_parent(i, sk.find_bone(par))
			p -= _v(pos[par])
		sk.set_bone_rest(i, Transform3D(Basis(), p))
	sk.reset_bone_poses()
	return sk


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# ------------------------------------------------------------------ outfits
## Everyday look: {body, skin, hair, hairc, top, topc, bottom, bottomc, shoes, extra: []}
static func civilian(look: Dictionary) -> Array:
	var skin := Color(SKIN[look.get("skin", 1)])
	var top: String = look.get("top", "tee")
	var tc := Color(look.get("topc", "e8553d"))
	var bc := Color(look.get("bottomc", "35507a"))
	var tc2 := tc.darkened(.28)
	var s := [["head", skin], ["hands", skin]]
	match top:
		"tee", "tank": s += [["arms", skin], [top, tc]]
		"shirt": s += [["shirt", tc], ["collar", tc.lightened(.15)]]
		"tie": s += [["shirt", Color("f4efe2")], ["collar", Color("fffaf0")], ["tie", tc]]
		"hoodie": s += [["hoodie", tc], ["hoodie_trim", tc2]]
		"blazer": s += [["shirt", Color("f4efe2")], ["collar", Color("fffaf0")], ["blazer", tc], ["lapels", tc2]]
		"suit": s += [["shirt", Color("f4efe2")], ["collar", Color("fffaf0")], ["tie", Color(look.get("tiec", "c8402f"))], ["blazer", tc], ["lapels", tc2]]
		"jacket": s += [["tee", Color(look.get("underc", "f1ead8"))], ["jacket", tc], ["jacket_trim", tc2]]
	match look.get("bottom", "jeans"):
		"jeans": s += [["jeans", bc]]
		"shorts": s += [["legs", skin], ["shorts", bc]]
		"skirt": s += [["legs", skin], ["skirt", bc]]
	s += [["shoes", Color(look.get("shoes", "f0eee6"))], ["soles", Color("fbf7ee") if look.get("shoes", "") != "fbf7ee" else Color("3a3442")]]
	s += _hair(look)
	for e: String in look.get("extra", []):
		match e:
			"glasses": s += [["glasses", Color("241d2e")]]
			"backpack": s += [["backpack", Color("d8662f")], ["straps", Color("a8481f")]]
			"camera": s += [["camera", Color("2a2533")], ["camstrap", Color("c43f2c")]]
			"beard": s += [["h_beard", Color(HAIRC[look.get("hairc", 0)])]]
			"m_bandana": s += [["m_bandana", Color(look.get("maskc", "b8332a"))]]
			"m_balaclava": s += [["m_balaclava", Color(look.get("maskc", "2c2738"))]]
	return s


static func _hair(look: Dictionary) -> Array:
	var h: String = look.get("hair", "short")
	if h == "" or h == "none":
		return []
	var c := Color(HAIRC[look.get("hairc", 0)])
	if h in ["beanie", "cap"]:
		c = Color(look.get("hatc", "3f8f7a"))
	return [["h_" + h, c]]


## Hero look from data/suits.json. mask_on hides or shows the mask pieces.
static func hero(look: Dictionary, suit: Dictionary, mask_on: bool) -> Array:
	var skin := Color(SKIN[look.get("skin", 1)])
	var c := func(k: String, d: String) -> Color:
		var col := Color(suit.get(k, d))
		if k in suit.get("glow", []):
			col.a = 0.3
		return col
	var s := [["head", skin]]
	if suit.get("style", "tight") == "street":
		s += civilian({"skin": look.skin, "hair": "none", "top": suit.top, "topc": suit.main, "bottom": "jeans", "bottomc": suit.second, "shoes": suit.accent}).slice(1)
		for p: String in suit.get("panels", []):
			s += [[p, c.call("accent", "f0c040")]]
	else:
		s += [["hands", c.call("glove", suit.get("accent", "f2703a"))], ["suit", c.call("main", "0f5c63")]]
		for p: String in suit.get("panels", []):
			s += [[p, c.call("second", "f6e7c8")]]
		if suit.get("emblem", "") is String: s += [["emblem", c.call("emblem", suit.get("accent", "f2703a"))]]
		s += [["gauntlets", c.call("glove", suit.get("accent", "f2703a"))], ["boots", c.call("boot", suit.get("accent", "f2703a"))], ["belt", c.call("belt", suit.get("accent", "f2703a"))], ["buckle", c.call("buckle", "f6e7c8")], ["soles", Color(suit.get("boot", suit.get("accent", "f2703a"))).darkened(.45)]]
		if suit.get("collar", false): s += [["high_collar", c.call("collarc", suit.get("main", "0f5c63"))]]
	if suit.get("cape", "none") != "none":
		s += [["clasps", c.call("buckle", "f6e7c8")]]
	var cover := false
	if mask_on:
		for m: String in suit.get("mask", ["m_domino"]):
			s += [[m, c.call("lens" if m == "m_lenses" else "maskc", suit.get("second", "f6e7c8"))]]
			cover = cover or m in ["m_cowl", "m_balaclava"]
	if mask_on and suit.has("hat"): s += [["h_cap", c.call("hat", "ffd23f")]]
	elif not cover:
		s += _hair(look)
	return s
