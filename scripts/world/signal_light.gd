class_name SkySignal
extends Node3D
## At night, the Ninth Precinct throws your emblem onto the clouds above whoever needs you.

const SHAPE := [Vector2(-.52, -.45), Vector2(.52, -.45), Vector2(.52, -.22), Vector2(.36, -.22), Vector2(.36, .04), Vector2(.20, .04), Vector2(.20, .34), Vector2(.06, .34), Vector2(.06, .60), Vector2(-.06, .60), Vector2(-.06, .34), Vector2(-.20, .34), Vector2(-.20, .04), Vector2(-.36, .04), Vector2(-.36, -.22), Vector2(-.52, -.22)]
var beam: MeshInstance3D
var disc: Node3D
var _k := 0.0
var _m: Array[StandardMaterial3D] = []
var _from := Vector3.INF


func _ready() -> void:
	beam = MeshInstance3D.new(); beam.mesh = Fx.cone(.035); disc = Node3D.new(); add_child(beam); add_child(disc)
	var d := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = .01; c.radial_segments = 36; c.rings = 1; d.mesh = c; d.rotation.x = PI * .5; disc.add_child(d)
	var e := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pts := PackedVector2Array(SHAPE)
	for i in Geometry2D.triangulate_polygon(pts): st.add_vertex(Vector3(pts[i].x * 1.15, pts[i].y * 1.15 - .06, .03))
	e.mesh = st.commit(); disc.add_child(e)
	for q: Array in [[beam, Color(1.0, .94, .62, .16)], [d, Color(1.0, .95, .66, .85)], [e, Color("2b2440")]]:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = q[1]; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 121 if q[0] != e else 122; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.disable_fog = true
		(q[0] as MeshInstance3D).material_override = m; (q[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("a", m.albedo_color.a); _m.append(m)
	visible = false


func _process(dt: float) -> void:
	var d := Game.director; var h := Game.hero; if d == null or h == null: return
	var on: bool = Game.playing and Game.world.night > .55 and not h.indoors and d.now != null and not d.now.arrived and Plan.in_city(d.now.pos) and h.global_position.x > -1400.0
	_k = move_toward(_k, 1.0 if on else 0.0, dt * (1.2 if on else .8)); visible = _k > .01
	if not visible: return
	if _from == Vector3.INF: _from = Places.roof_of(Plan.block_center(Plan.block_at(Plan.PLACES.precinct.pos)))
	for m in _m: m.albedo_color.a = float(m.get_meta("a")) * _k * (.94 + .06 * sin(Time.get_ticks_msec() * .013))
	if d.now: var p := d.now.pos; disc.global_position = Vector3(p.x, 330.0, p.z)
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var at := disc.global_position; var far := maxf(cam.global_position.distance_to(at), 1.0); var s := clampf(far * .085, 26.0, 90.0)
	disc.global_basis = Basis.looking_at((at - cam.global_position) / far, Vector3.UP).scaled(Vector3.ONE * s) * Basis(Vector3.UP, PI)
	Fx.cone_to(beam, _from, (at - _from).normalized(), _from.distance_to(at), s * .98)
