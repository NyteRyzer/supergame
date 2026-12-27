class_name Stage3
extends SubViewportContainer
## A little lit stage for showing characters inside the interface: creator, wardrobe, comic panels.

var vp: SubViewport
var cam: Camera3D
var rigs: Array[Rig] = []
var poses: Array = []
var capes: Array[Cape] = []
var turn := 0.0
var auto := .0
var frozen := false
var _t := 0.0


func _init(px := Vector2i(360, 480)) -> void:
	stretch = false; mouse_filter = Control.MOUSE_FILTER_IGNORE; custom_minimum_size = px
	vp = SubViewport.new(); vp.size = px; vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.62, .56, .72)
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 200, 0); l.light_color = Color(.44, .42, .34); vp.add_child(l)
	cam = Camera3D.new(); cam.fov = 32; vp.add_child(cam); shot(Vector3(0, 1.05, -4.6), Vector3(0, .95, 0))


func shot(at: Vector3, to: Vector3, fov := 32.0) -> void:
	cam.fov = fov; cam.look_at_from_position(at, to)


func clear() -> void:
	for r in rigs: r.queue_free()
	for c in capes: c.queue_free()
	rigs.clear(); poses.clear(); capes.clear()


## Hangs a suit's cape on an actor.
func add_cape(r: Rig, suit: Dictionary) -> void:
	if suit.get("cape", "none") == "none": return
	var c := Cape.new(); vp.add_child(c); c.process_mode = Node.PROCESS_MODE_DISABLED; c.setup(r, suit); capes.append(c)


## parts from Parts.civilian or Parts.hero; pose names a function in Poses, or "clip:Name".
func add_actor(body: String, parts: Array, pose: String, p := Vector3.ZERO, yaw := 0.0, face := "neutral") -> Rig:
	var r := Rig.new(); vp.add_child(r); r.setup(body, parts); r.position = p; r.rotation.y = deg_to_rad(yaw); r.expression(face); rigs.append(r); poses.append([pose, yaw]); return r


func add_prop(nm: String, p: Vector3, rot := Vector3.ZERO, sc := 1.0) -> MeshInstance3D:
	var m := Mesher.prop_node(nm); vp.add_child(m); m.position = p; m.rotation_degrees = rot; m.scale = Vector3.ONE * sc; return m


func _process(dt: float) -> void:
	if frozen and _t > .3: vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	_t += dt; turn += auto * dt
	for i in rigs.size():
		var r := rigs[i]; var p: String = poses[i][0]; r.rotation.y = deg_to_rad(poses[i][1]) + turn
		match p:
			"walk": Poses.walk(r, _t * 5.0)
			"run": Poses.run(r, _t * 9.0)
			"fly": Poses.fly(r, _t, 1.0, 0.0)
			"hover": Poses.hover(r, _t, Vector2.ZERO)
			"brace": Poses.brace(r, _t)
			"overhead": Poses.overhead(r)
			"heavy": Poses.strike(r, "heavy", .42)
			"hero": Poses.idle(r, _t, true)
			"akimbo": Poses.akimbo(r, _t)
			"cheer": Poses.cheer(r, _t)
			"film": Poses.film(r, _t)
			"cower": Poses.cower(r, _t)
			"talk": Poses.talk(r, _t)
			"point": Poses.point_up(r, _t)
			"sit": Poses.sit(r, _t)
			"type": Poses.sit(r, _t, true)
			"phone": Poses.phone(r, _t)
			"photo": Poses.photo(r, _t)
			"aim": Poses.aim(r, _t)
			"hands": Poses.hands_up(r, _t)
			"land": Poses.land(r, .25)
			"arms": r.clip("Idle_FoldArms_Loop", _t)
			_: Poses.idle(r, _t)
		r.commit(dt, 99.0 if _t < .2 else 12.0)
	for c in capes: c.step(dt, Vector3.ZERO)
