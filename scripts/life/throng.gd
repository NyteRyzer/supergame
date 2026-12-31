class_name Throng
extends Node3D
## The rest of the city's people, one draw to a block, so the blocks behind you cost nothing and the far ones use simpler figures. The nearest are lent to the Crowd, which gives them bones, opinions and phones,
## and takes them back when you have gone.

const WIDE := 5               # blocks each way
const EACH := 18              # people to a block
const LOOKS := 26             # as many looks as the Crowd has people
const N := WIDE * WIDE * EACH

var clock := 0.0
var lent := {}                # number to the Person standing in for them
var _block: Array[Vector2i] = []
var _s := PackedFloat32Array()      # where they would be at clock zero
var _v := PackedFloat32Array()      # metres a second, minus for the other way round
var _w := PackedFloat32Array()      # how far out from the middle of the block they walk
var _look := PackedInt32Array()
var _tired := {}              # number to the time they stop running
var _mat: ShaderMaterial
var _at := Vector2i(9999, 9999)
var _cells: Array[MultiMeshInstance3D] = []
var _near: ArrayMesh
var _far: ArrayMesh
var _out := 0                 # how many of them are about at this hour


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; _near = _body(); _far = _plain()
	_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/throng.gdshader"); _mat.set_shader_parameter("pal", _palette())
	for c in WIDE * WIDE:
		var g := MultiMeshInstance3D.new(); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.material_override = _mat; g.custom_aabb = AABB(Vector3(-Plan.PITCH * .5, -1, -Plan.PITCH * .5), Vector3(Plan.PITCH, 4, Plan.PITCH))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _far; mm.instance_count = EACH; for k in EACH: mm.set_instance_transform(k, Transform3D())
		g.multimesh = mm; add_child(g); _cells.append(g)
	var r := RandomNumberGenerator.new(); r.seed = 77; _s.resize(N); _v.resize(N); _w.resize(N); _look.resize(N)
	for i in N:      # the card packs these in sixteen bits, so they are kept to numbers it can hold exactly
		_block.append(Vector2i(9999, 9999)); _s[i] = snappedf(r.randf() * 280.0, .25); _v[i] = snappedf(r.randf_range(1.1, 1.75), 1.0 / 32.0) * (1.0 if r.randf() < .5 else -1.0); _w[i] = snappedf(Plan.WALK - .7 + r.randi_range(0, 6) * .28, 1.0 / 32.0); _look[i] = r.randi() % LOOKS
		if i >= WIDE * WIDE and r.randf() < .34: var o := i - WIDE * WIDE; _s[i] = _s[o]; _v[i] = _v[o]; _w[i] = _w[o] - .75 if _w[o] > Plan.WALK else _w[o] + .75      # out with a friend


## Keeps a square of blocks round the hero full. n is how many of them are out at this hour, 0 to 1.
func follow(f: Vector3, n: float, dt: float) -> void:
	clock += dt; _mat.set_shader_parameter("clock", clock); visible = n > 0.0
	if int(N * n) != _out: _out = int(N * n); for k in _cells.size(): _cells[k].multimesh.visible_instance_count = (_out - k + _cells.size() - 1) / _cells.size()
	var c := Plan.block_at(f); if c != _at: _at = c; _shift(c)
	for i: int in _tired.keys(): if clock > _tired[i]: _tired.erase(i); _pace(i, snappedf(1.1 + (i % 7) * .09, 1.0 / 32.0) * signf(_v[i]))


## Blocks that fell behind become the ones ahead. People are numbered across the blocks, so a quiet hour thins them out evenly.
func _shift(c: Vector2i) -> void:
	for i in N:
		var a := i % WIDE; var b := (i / WIDE) % WIDE; var lo := c - Vector2i(WIDE / 2, WIDE / 2); var at := Vector2i(lo.x + posmod(a - lo.x, WIDE), lo.y + posmod(b - lo.y, WIDE))
		if i < _cells.size():
			var g := _cells[i]; g.position = Plan.block_center(at) * Vector3(1, 0, 1); g.visible = _city(at); var m := _near if maxi(absi(at.x - c.x), absi(at.y - c.y)) < 2 else _far
			if g.multimesh.mesh != m: g.multimesh.mesh = m
		if at == _block[i]: continue
		_block[i] = at; if lent.has(i): (lent[i] as Person).number = -1; lent.erase(i)
		_send(i)


static func _city(b: Vector2i) -> bool: return absi(b.x) <= Plan.NX and absi(b.y) <= Plan.NZ and b.x != Plan.RIVER


func _send(i: int) -> void: _cells[i % _cells.size()].multimesh.set_instance_custom_data(i / _cells.size(), Color(_s[i], _v[i], _w[i], -1.0 if lent.has(i) else float(_look[i])))


func _pace(i: int, v: float) -> void: var l := _w[i] * 8.0; _s[i] = snappedf(fposmod(_s[i] + (_v[i] - v) * clock, l), .25); _v[i] = v; _send(i)


## Where somebody is: the same sum as the shader.
func place(i: int) -> Vector3:
	var w := _w[i]; var l := w * 2.0; var q := fposmod(_s[i] + _v[i] * clock, l * 4.0); var k := int(q / l); var a := q - k * l - w; var o := Plan.block_center(_block[i])
	return Vector3(o.x, Plan.CURB, o.z) + [Vector3(a, 0, -w), Vector3(w, 0, a), Vector3(-a, 0, w), Vector3(-w, 0, -a)][k % 4]


func out(i: int) -> bool: return _city(_block[i]) and not lent.has(i)


## Puts the nearest walker within r metres on a real pair of legs, somebody who looks like them if one is free.
func lend(f: Vector3, r: float, free: Array[Person]) -> bool:
	var best := -1; var who: Person = null; var far := r
	for i in _out:
		if not out(i): continue
		var d := place(i).distance_to(f); if d >= far: continue
		var alike := free.filter(func(p: Person) -> bool: return p.who == _look[i]); if alike.is_empty() and d > r * .55: continue
		best = i; far = d; who = alike[0] if not alike.is_empty() else free[0]
	if best < 0: return false
	lent[best] = who; who.number = best; var w := _w[best]; var q := fposmod(_s[best] + _v[best] * clock, w * 8.0); var k := int(q / (w * 2.0)) % 4
	who.join(_block[best], k + 1 if _v[best] > 0.0 else k, 1 if _v[best] > 0.0 else -1, absf(_v[best]), w, place(best)); _send(best); return true


## Takes somebody back, from wherever they have got to.
func take(p: Person) -> void:
	var i := p.number; p.number = -1; p.visible = false; if i < 0 or lent.get(i) != p: return
	lent.erase(i); var l := _w[i] * 2.0; var d := minf(p.global_position.distance_to(p.goal), l); _v[i] = snappedf(clampf(p.speed, 1.0, 1.75), 1.0 / 32.0) * p.turn
	_s[i] = snappedf(fposmod((posmod(p.corner - 1, 4) * l + l - d if p.turn > 0 else p.corner * l + d) - _v[i] * clock, l * 4.0), .25); _send(i)


## Everybody within r of p runs the other way for a while.
func scare(p: Vector3, r: float) -> void:
	if not visible: return
	for i in _out:
		if not out(i) or _tired.has(i): continue
		var a := place(i); if a.distance_to(p) > r: continue
		var was := _s[i]; _s[i] = fposmod(was + signf(_v[i]), _w[i] * 8.0); var ahead := place(i).distance_to(p); _s[i] = was; _tired[i] = clock + 9.0 + (i % 5)
		_pace(i, 4.5 * (signf(_v[i]) if ahead > a.distance_to(p) else -signf(_v[i])))


# ------------------------------------------------------------------ what they are made of
func _palette() -> ImageTexture:
	var im := Image.create(LOOKS, 8, false, Image.FORMAT_RGBA8)
	for i in LOOKS:
		var l := Person.random_look(i); var skin := Color(Parts.SKIN[l.skin]); var top := Color(l.topc) if not l.top in ["tie"] else Color("f4efe2"); var hat: bool = l.hair in ["beanie", "cap"]
		var rows := [skin, top, Color(l.bottomc), Color(l.hatc) if hat else Color(Parts.HAIRC[l.hairc]), Color(l.shoes), skin if l.top in ["tee", "tank"] else top, skin if l.bottom in ["shorts", "skirt"] else Color(l.bottomc), Color(float(l.hair in ["long", "bob", "locs", "ponytail"]), float(l.bottom == "skirt"), float("backpack" in l.extra), fmod(i * .37, 1.0))]
		for k in 8: im.set_pixel(i, k, rows[k])
	return ImageTexture.create_from_image(im)


## About two hundred triangles, with nothing spent where one piece meets the next, drawn facing -Z. Parts: 0 skin, 1 top, 2 upper leg, 3 hair, 4 shoe, 5 arm, 6 lower leg, 7 hand, 8 long hair, 9 skirt, 10 backpack.
func _body() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		_lump(st, Vector3(s * .095, .48, 0), .42, Vector2(.075, .085), Vector2(.09, .10), 4, 2, s, false); _lump(st, Vector3(s * .095, .07, 0), .43, Vector2(.055, .062), Vector2(.073, .083), 4, 6, s, false); _lump(st, Vector3(s * .095, 0, -.045), .10, Vector2(.062, .15), Vector2(.052, .11), 4, 4, s)
		_lump(st, Vector3(s * .255, .86, 0), .54, Vector2(.042, .047), Vector2(.066, .07), 4, 5, s); _lump(st, Vector3(s * .255, .74, 0), .13, Vector2(.036, .05), Vector2(.043, .05), 4, 7, s, false)
	_lump(st, Vector3(0, .84, 0), .34, Vector2(.17, .115), Vector2(.165, .11), 6, 1, 0.0, false); _lump(st, Vector3(0, 1.18, 0), .26, Vector2(.165, .11), Vector2(.225, .125), 6, 1, 0.0, false); _lump(st, Vector3(0, 1.44, 0), .06, Vector2(.225, .125), Vector2(.09, .08), 6, 1, 0.0, false)
	_lump(st, Vector3(0, 1.46, 0), .10, Vector2(.055, .055), Vector2(.055, .055), 4, 0, 0.0, false); _lump(st, Vector3(0, 1.53, -.005), .10, Vector2(.07, .08), Vector2(.10, .115), 6, 0, 0.0, false); _lump(st, Vector3(0, 1.63, -.005), .10, Vector2(.10, .115), Vector2(.098, .11), 6, 0, 0.0, false)
	_lump(st, Vector3(0, 1.70, .012), .07, Vector2(.118, .135), Vector2(.112, .125), 6, 3, 0.0, false); _lump(st, Vector3(0, 1.77, .012), .05, Vector2(.112, .125), Vector2(.06, .07), 6, 3); _lump(st, Vector3(0, 1.56, .065), .15, Vector2(.09, .055), Vector2(.112, .075), 6, 3, 0.0, false)
	_lump(st, Vector3(0, 1.32, .085), .42, Vector2(.12, .045), Vector2(.12, .07), 6, 8); _lump(st, Vector3(0, .56, 0), .34, Vector2(.23, .19), Vector2(.168, .115), 6, 9, 0.0, false); _lump(st, Vector3(0, 1.0, .18), .40, Vector2(.14, .075), Vector2(.12, .06), 4, 10)
	return st.commit()


## The same person from a hundred metres off: a quarter of the triangles.
func _plain() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]: _lump(st, Vector3(s * .095, 0, 0), .90, Vector2(.055, .07), Vector2(.085, .09), 4, 2, s, false); _lump(st, Vector3(s * .245, .76, 0), .64, Vector2(.038, .045), Vector2(.06, .06), 4, 5, s, false)
	_lump(st, Vector3(0, .84, 0), .64, Vector2(.15, .10), Vector2(.20, .11), 4, 1); _lump(st, Vector3(0, 1.48, -.005), .24, Vector2(.07, .08), Vector2(.09, .10), 4, 0, 0.0, false); _lump(st, Vector3(0, 1.66, .012), .16, Vector2(.105, .12), Vector2(.08, .09), 4, 3)
	_lump(st, Vector3(0, 1.32, .085), .42, Vector2(.10, .04), Vector2(.10, .06), 4, 8, 0.0, false); _lump(st, Vector3(0, .56, 0), .34, Vector2(.20, .17), Vector2(.15, .10), 4, 9, 0.0, false)
	return st.commit()


func _lump(st: SurfaceTool, p: Vector3, h: float, lo: Vector2, hi: Vector2, n: int, part: int, side := 0.0, lid := true) -> void:
	var a := []; var b := []
	for i in n: var t := (i + .5) * TAU / n; var k := 1.0 / cos(PI / n); a.append(p + Vector3(cos(t) * lo.x * k, 0, sin(t) * lo.y * k)); b.append(p + Vector3(cos(t) * hi.x * k, h, sin(t) * hi.y * k))
	st.set_uv(Vector2(part, side))
	var tri := func(x: Vector3, y: Vector3, z: Vector3) -> void: st.set_normal((z - x).cross(y - x).normalized()); st.add_vertex(x); st.add_vertex(y); st.add_vertex(z)
	for i in n: var j := (i + 1) % n; tri.call(a[i], b[j], a[j]); tri.call(a[i], b[i], b[j])
	if lid: for i in range(1, n - 1): tri.call(b[0], b[i + 1], b[i])
