class_name Glyphs
## Sign lettering. Every typeface and trade picture comes out of one texture, and all the signs of a
## block are gathered into one mesh, so a street full of signs is a single thing to draw.

const FX := {"": 0, "drop": 1, "block": 2, "inline": 3, "split": 4, "fade": 5, "neon": 6, "chase": 7, "dots": 8, "bars": 9, "shine": 10, "worn": 11, "flat": 12}

static var _faces := {}
static var _mat: ShaderMaterial
static var _w := 1.0
static var _h := 1.0
static var _pad := 7.0

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var c0 := PackedFloat32Array()     # outline colour, second colour, outline width, effect
var ix := PackedInt32Array()
var _step := 0.0
var lines: Array = []          # what was written: [text, typeface], for the tests


## How lettering is painted: colour, outline and its width in capital heights, second colour, effect, light after dark, depth in metres.
class Coat:
	var fill: Color
	var rim: Color
	var w: float
	var two: Color
	var fx: int
	var glow: float
	var deep: float

	func _init(f: String, r := "26202f", width := .0, second := "26202f", effect := "", lit := .45, thick := .0) -> void:
		fill = Color(f); rim = Color(r); w = width; two = Color(second if second != "" else "26202f"); fx = FX[effect]; glow = lit; deep = thick


static func _load() -> void:
	var j: Dictionary = (load("res://assets/signs/letters.json") as JSON).data
	_w = j["w"]; _h = j["h"]; _pad = j["pad"]
	for nm: String in j["fonts"]:
		var f: Dictionary = j["fonts"][nm]; var g := {}
		for ch: String in f["g"]:
			var q: Array = f["g"][ch]; var x: float = q[0]; var y: float = q[1]; var rw: float = q[2]; var rh: float = q[3]
			g[ch] = PackedFloat32Array([x / _w, y / _h, (x + rw) / _w, (y + rh) / _h, q[4], q[5], q[6], q[7], q[8]])
		_faces[nm] = {"caps": f["caps"], "px": float(f["px"]), "space": float(f["space"]), "g": g, "k": f["k"]}


static func face(nm: String) -> Dictionary:
	if _faces.is_empty(): _load()
	return _faces[nm]


## Is there a picture of this?
static func has(icon_: String) -> bool: return (face("icons")["g"] as Dictionary).has(icon_)


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/sign.gdshader")
		_mat.set_shader_parameter("letters", load("res://assets/signs/letters.png"))
	return _mat


static func say(t: String, font: String) -> String:
	return t.to_upper() if face(font)["caps"] else t


## Length of a line in capital heights.
static func width(t: String, font: String, track := 0.0) -> float:
	var f := face(font); var g: Dictionary = f["g"]; var k: Dictionary = f["k"]; var x := 0.0; t = say(t, font)
	for i in t.length():
		var ch := t[i]
		if g.has(ch): x += (g[ch] as PackedFloat32Array)[8] + track
		else: x += float(f["space"]) + track
		if i + 1 < t.length(): x += float(k.get(t.substr(i, 2), 0.0))
	return x - track


## Lowest and highest ink of a line, in capital heights above the foot of the capitals.
static func reach(t: String, font: String) -> Vector2:
	var f := face(font); var g: Dictionary = f["g"]; var p: float = _pad / float(f["px"]); var o := Vector2(0, 1); t = say(t, font)
	for ch in t:
		if g.has(ch) and ch != ",":
			var q: PackedFloat32Array = g[ch]; o.y = maxf(o.y, q[5] - p); o.x = minf(o.x, q[5] - q[7] + p)
	return o


## Biggest capital height at which a line fits a space.
static func fit(t: String, font: String, w: float, h: float, track := 0.0) -> float:
	var r := reach(t, font)
	return minf(w / maxf(width(t, font, track), .1), h / (r.y - r.x))


func glyph(font: String, ch: String, xf: Transform3D, s: float, ink: Coat, along := 0.0) -> void:
	## One letter or picture, its foot centred on xf (x right, y up, z out of the sign).
	var f := face(font); var g: Dictionary = f["g"]
	if not g.has(ch): return
	var q: PackedFloat32Array = g[ch]
	var x0 := (q[4] - q[8] * .5) * s; var x1 := x0 + q[6] * s; var y1 := q[5] * s; var y0 := y1 - q[7] * s
	var rim := clampf(ink.w * float(f["px"]) / 6.0, 0.0, 1.0)
	var steps := 0 if ink.deep <= 0.0 else clampi(int(ink.deep / .07) + 1, 2, 5)
	xf.origin += xf.basis.z.normalized() * _step; _step = .004 - _step
	var nn := xf.basis.z.normalized(); var bx := x1 / s + along; var ax := x0 / s + along; var ay := y0 / s; var by := y1 / s; var tt := float(ink.two.r8 * 65536 + ink.two.g8 * 256 + ink.two.b8); var rf := float(ink.rim.r8 * 65536 + ink.rim.g8 * 256 + ink.rim.b8)
	for i in steps + 1:
		var front := i == steps; var z: float = ink.deep * float(i) / maxf(steps, 1.0); var k: Color = ink.fill if front else ink.two; k.a = ink.glow if front else ink.glow * .4
		var rr := rf if front else tt; var fx: float = ink.fx if front else 0
		var a := v.size(); var x := ix.size(); var e := a + 4; v.resize(e); n.resize(e); c.resize(e); uv.resize(e); uv2.resize(e); c0.resize(e * 4); ix.resize(x + 6)
		v[a] = xf * Vector3(x0, y0, z); v[a + 1] = xf * Vector3(x1, y0, z); v[a + 2] = xf * Vector3(x1, y1, z); v[a + 3] = xf * Vector3(x0, y1, z)
		for j in 4: n[a + j] = nn; c[a + j] = k; var w := (a + j) * 4; c0[w] = rr; c0[w + 1] = tt; c0[w + 2] = rim; c0[w + 3] = fx
		uv[a] = Vector2(q[0], q[3]); uv[a + 1] = Vector2(q[2], q[3]); uv[a + 2] = Vector2(q[2], q[1]); uv[a + 3] = Vector2(q[0], q[1])
		uv2[a] = Vector2(ax, ay); uv2[a + 1] = Vector2(bx, ay); uv2[a + 2] = Vector2(bx, by); uv2[a + 3] = Vector2(ax, by)
		ix[x] = a; ix[x + 1] = a + 2; ix[x + 2] = a + 1; ix[x + 3] = a; ix[x + 4] = a + 3; ix[x + 5] = a + 2


## A line of lettering centred on xf, s metres to the height of a capital.
## bend: arc (amount = sweep in radians), bounce, swell (bigger in the middle), fan (bigger at the start), wave, big (large first letter),
## wrap (round a drum of radius amount metres).
func line(t: String, font: String, xf: Transform3D, s: float, ink: Coat, bend := "", amount := 0.0, track := 0.0) -> void:
	lines.append([t, font]); t = say(t, font)
	var f := face(font); var g: Dictionary = f["g"]; var kern: Dictionary = f["k"]; var wide := maxf(width(t, font, track), .01)
	var x := -wide * .5; var grown := 1.0
	if bend == "swell": grown = 1.0 / (1.0 + amount * .667)
	for i in t.length():
		var ch := t[i]; var has := g.has(ch); var adv: float = (g[ch] as PackedFloat32Array)[8] if has else float(f["space"])
		var mid := x + adv * .5; var p := Vector2(mid, 0); var rot := 0.0; var k := 1.0
		x += adv + track
		if i + 1 < t.length(): x += float(kern.get(t.substr(i, 2), 0.0))
		if not has: continue
		var u := mid / wide * 2.0
		match bend:
			"arc":
				var r := wide / amount; var a := mid / r
				p = Vector2(sin(a) * r, cos(a) * r - r); rot = -a
			"bounce": p.y = amount * (.5 if i % 2 == 0 else -.5); rot = amount * (.45 if i % 2 == 0 else -.45)
			"swell":   # the line keeps its length: letters shrink at the ends
				k = (1.0 + amount * (1.0 - u * u)) * grown; p.x = grown * (mid + amount * (mid - pow(u, 3) * wide / 6.0)); p.y = .5 - .5 * k
			"fan": k = 1.0 - amount * (u * .5 + .5); p.x = mid * (1.0 - amount * .5) - amount * wide * .125 * (u * u - 1.0) ; p.y = .5 - .5 * k
			"wave": p.y = sin(mid * 1.15) * amount; rot = cos(mid * 1.15) * amount * 1.15
			"big":
				if i == 0: k = 1.0 + amount; p.y = -amount * .5; p.x -= adv * amount * .5
			"wrap":
				var a := mid * s / amount; glyph(font, ch, xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * amount, 0, cos(a) * amount - amount)), s, ink, mid); continue
		glyph(font, ch, xf * Transform3D(Basis(Vector3.BACK, rot), Vector3(p.x * s, p.y * s, 0)), s * k, ink, mid)


## Glyphs one above the other, the middle of the stack on xf.
func stack(t: String, font: String, xf: Transform3D, s: float, step: float, ink: Coat) -> void:
	lines.append([t, font]); t = say(t, font)
	for i in t.length(): glyph(font, t[i], xf * Transform3D(Basis(), Vector3(0, ((t.length() - 1) * .5 - i) * step - s * .5, 0)), s, ink, i)


func icon(nm: String, xf: Transform3D, s: float, ink: Coat, along := 0.0) -> void:
	## A trade picture s metres across, centred on xf.
	glyph("icons", nm, xf * Transform3D(Basis(), Vector3(0, -s * .5, 0)), s, ink, along)


var _baked: ArrayMesh

func bake() -> void:
	if _baked: return
	_baked = ArrayMesh.new()
	if not v.is_empty():
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = c0; a[Mesh.ARRAY_INDEX] = ix
		_baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


func node(far := 0.0) -> MeshInstance3D:
	bake(); var mi := MeshInstance3D.new()
	mi.mesh = _baked; _baked = null; mi.material_override = material(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0.0: mi.visibility_range_end = far
	return mi
