class_name Rig
extends Node3D
## A posed character. Poses are written as easy-to-read Euler angles in the body's own space
## (x swings a limb forward, z lifts it sideways, y twists), or sampled from the kit's clips.

enum { PELVIS, SPINE1, SPINE2, SPINE3, NECK, HEAD,
	CLAV_R, ARM_R, ELBOW_R, HAND_R, GRIP1_R, GRIP2_R, THUMB_R, THIGH_R, KNEE_R, FOOT_R, BALL_R,
	CLAV_L, ARM_L, ELBOW_L, HAND_L, GRIP1_L, GRIP2_L, THUMB_L, THIGH_L, KNEE_L, FOOT_L, BALL_L }
const N := 28
const L := 11   # left side offset from the right side
const FACES := {"neutral": 0, "happy": 1, "angry": 2, "scared": 3, "closed": 4}
const HANG := 83.0

static var _clip_meta: Dictionary
static var _clips: PackedByteArray
static var _shader: Shader
static var _faces: Texture2D

var body := "cm"
var skel: Skeleton3D
var mi: MeshInstance3D
var mat: ShaderMaterial
var q: Array[Quaternion] = []
var t: Array[Quaternion] = []
var off := Vector3.ZERO
var toff := Vector3.ZERO
var face_row := 0
var fist := 0.2
var _face := ""
var _blink := 0.0
var _expr := "neutral"
var _ar: Quaternion
var _al: Quaternion
var springy := false            # spine, head and arms swing past where they are going and settle, instead of stopping dead
var _w: Array[Vector3] = []     # how fast each loose joint is turning
const SOFT := {1: 1.0, 2: .95, 3: .9, 4: .85, 5: .8, 7: .92, 8: .84, 9: .72, 18: .92, 19: .84, 20: .72}


func _init() -> void:
	q.resize(N); t.resize(N); _w.resize(N)
	for i in N:
		q[i] = Quaternion.IDENTITY; t[i] = Quaternion.IDENTITY
	_ar = Quaternion(Vector3.BACK, deg_to_rad(-HANG))
	_al = Quaternion(Vector3.BACK, deg_to_rad(HANG))
	_blink = randf() * 4.0


func setup(p_body: String, spec: Array, row := -1) -> void:
	if _shader == null:
		_shader = load("res://shaders/character.gdshader")
		_faces = load("res://assets/textures/faces.png")
		_clip_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/clips.json"))
		_clips = FileAccess.get_file_as_bytes("res://assets/characters/clips.bin")
	if skel == null or body != p_body:
		if skel: skel.queue_free()
		body = p_body
		skel = Parts.skeleton(body)
		add_child(skel)
		mi = MeshInstance3D.new()
		mat = ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("faces", _faces)
		mi.material_override = mat
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
	skel.set_bone_pose_scale(HEAD, Vector3.ONE * (1.13 if body != "big" else 1.04))
	mi.mesh = Parts.build(body, spec)
	if mi.skin == null:
		mi.skin = skel.create_skin_from_rest_transforms()
	face_row = row if row >= 0 else (1 if body in ["hf", "cf"] else 0)
	_face = ""
	expression(_expr)


func expression(e: String) -> void:
	_expr = e
	_apply_face(e)


func _apply_face(e: String) -> void:
	if e != _face and mat:
		_face = e
		mat.set_shader_parameter("face_cell", Vector2(FACES.get(e, 0), face_row))


func flash(v: float, c := Color(1, .98, .9)) -> void:
	mat.set_shader_parameter("flash", v)
	mat.set_shader_parameter("flash_color", c)


# ------------------------------------------------------------------ pose writing
static func eul(x: float, y: float, z: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))


func rest_pose() -> void:
	for i in N: t[i] = Quaternion.IDENTITY
	toff = Vector3.ZERO
	arm(0, 0, 4); arm(1, 0, 4); elbow(0, 10); elbow(1, 10)
	grip(fist)


func b(i: int, x: float, y := 0.0, z := 0.0) -> void:
	t[i] = eul(x, y, z)


## side 0 right, 1 left; z lifts away from the body on both sides, y turns inward on both.
func arm(side: int, x: float, z := 0.0, y := 0.0) -> void:
	if side == 0: t[ARM_R] = eul(x, y, z) * _ar
	else: t[ARM_L] = eul(x, -y, -z) * _al


func elbow(side: int, x: float, y := 0.0, z := 0.0) -> void:
	if side == 0: t[ELBOW_R] = _ar.inverse() * eul(x, y, z) * _ar
	else: t[ELBOW_L] = _al.inverse() * eul(x, -y, -z) * _al


func wrist(side: int, x: float, y := 0.0, z := 0.0) -> void:
	if side == 0: t[HAND_R] = _ar.inverse() * eul(x, y, z) * _ar
	else: t[HAND_L] = _al.inverse() * eul(x, -y, -z) * _al


func leg(side: int, thigh: float, knee: float, foot := 0.0, spread := 0.0, twist := 0.0) -> void:
	var o := side * L
	var sg := 1.0 if side == 0 else -1.0
	t[THIGH_R + o] = eul(thigh, -twist * sg, spread * sg)
	t[KNEE_R + o] = eul(-knee, 0, 0)
	t[FOOT_R + o] = eul(foot, 0, 0)


## Turns a joint a little further than the pose had it.
func more(i: int, x: float, y := 0.0, z := 0.0) -> void: t[i] = eul(x, y, z) * t[i]


## Sinks the hips by d metres with the feet staying where they are.
func sink(d: float) -> void:
	if d <= .002: return
	var a := rad_to_deg(acos(clampf(1.0 - d / .88, .2, 1.0)))
	for o: int in [0, L]: more(THIGH_R + o, a); more(KNEE_R + o, -2.0 * a); more(FOOT_R + o, a)
	toff.y -= d


func grip(amount: float, side := -1) -> void:
	for s in 2:
		if side >= 0 and s != side: continue
		var sg := -1.0 if s == 0 else 1.0
		var o := s * L
		t[GRIP1_R + o] = eul(0, 0, sg * 88.0 * amount)
		t[GRIP2_R + o] = eul(0, 0, sg * 104.0 * amount)
		t[THUMB_R + o] = eul(10.0 * amount, sg * -40.0 * amount, sg * 40.0 * amount)


func torso(x: float, y := 0.0, z := 0.0) -> void:
	for i in [SPINE1, SPINE2, SPINE3]: t[i] = eul(x / 3.0, y / 3.0, z / 3.0)


func head(x: float, y := 0.0, z := 0.0) -> void:
	t[NECK] = eul(x * .4, y * .4, z * .4)
	t[HEAD] = eul(x * .6, y * .6, z * .6)


# ------------------------------------------------------------------ kit clips
func clip_len(nm: String) -> float:
	return (_clip_meta.clips[nm].frames - 1) / _clip_meta.fps


func clip(nm: String, time: float, loop := true, upper_only := false) -> void:
	var m: Dictionary = _clip_meta.clips[nm]
	var frames: int = m.frames
	var f: float = time * float(_clip_meta.fps)
	f = fposmod(f, frames - 1) if loop else clampf(f, 0, frames - 1.001)
	var f0: int = int(f)
	var k: float = f - f0
	var stride: int = _clip_meta.stride
	var s: float = 1.0 / _clip_meta.scale
	var a: int = int(m.off) + f0 * stride * 2
	var c := a + stride * 2
	for i in N:
		if upper_only and (i == PELVIS or (i >= THIGH_R and i <= BALL_R) or i >= THIGH_L):
			continue
		var j := i * 8
		var qa := Quaternion(_clips.decode_s16(a + j) * s, _clips.decode_s16(a + j + 2) * s, _clips.decode_s16(a + j + 4) * s, _clips.decode_s16(a + j + 6) * s).normalized()
		var qb := Quaternion(_clips.decode_s16(c + j) * s, _clips.decode_s16(c + j + 2) * s, _clips.decode_s16(c + j + 4) * s, _clips.decode_s16(c + j + 6) * s).normalized()
		t[i] = qa.slerp(qb, k)
	if not upper_only:
		var o := a + N * 8
		toff = Vector3(_clips.decode_s16(o), _clips.decode_s16(o + 2), _clips.decode_s16(o + 4)) * s


# ------------------------------------------------------------------ output
## Eases the current pose toward the target pose and writes the skeleton.
func commit(dt: float, rate := 14.0) -> void:
	var k := 1.0 if rate <= 0.0 else 1.0 - exp(-rate * dt)
	var loose := springy and rate > 0.0 and rate < 34.0; var n := 2 if dt > .02 else 1; var h := minf(dt, .05) / n
	for i in N:
		if loose and SOFT.has(i):
			var w: float = rate * 1.5 * float(SOFT[i]); var a := q[i]; var v := _w[i]
			for s in n:
				var e := t[i] * a.inverse(); var to := Vector3(e.x, e.y, e.z) * (2.0 if e.w >= 0.0 else -2.0)
				v += (to * w * w - v * 1.30 * w) * h; var l := v.length()
				if l > .001: a = Quaternion(v / l, l * h) * a
			q[i] = a.normalized(); _w[i] = v
		else: q[i] = q[i].slerp(t[i], k); _w[i] = Vector3.ZERO
		skel.set_bone_pose_rotation(i, q[i])
	off = off.lerp(toff, k)
	skel.set_bone_pose_position(0, skel.get_bone_rest(0).origin + off)
	if _expr in ["neutral", "happy"]:
		_blink -= dt
		if _blink < 0.0:
			_blink = randf_range(2.0, 5.5)
		_apply_face("closed" if _blink < 0.12 else _expr)


func bone_global(i: int) -> Transform3D:
	return skel.global_transform * skel.get_bone_global_pose(i)
