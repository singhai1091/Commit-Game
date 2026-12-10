extends Node3D
## COMMIT 3D preview: a third-person walk around a Pune street corner.
## WASD to walk (Shift to run, Space to jump), mouse or Q/E to turn the camera, E to talk or interact.
## Walk into Spice Route restaurant and order, get chai from Raju, play football at the box turf
## with Rohan in goal, dodge the traffic, and see TechNova IT Park and your PG.

const SKINS := ["skin_man.png", "skin_woman.png", "skin_manAlternative.png", "skin_womanAlternative.png", "skin_adventurer.png"]
const ROAD_W := 10.0
const WALK := 4.2
const RUN := 7.5

var player: CharacterBody3D
var player_body: Node3D
var limbs := {}
var cam_yaw := 0.0
var cam_pitch := -0.32
var spring: SpringArm3D
var cam: Camera3D
var walk_t := 0.0
var npcs: Array = []
var cars: Array = []
var interactables: Array = []
var near: Dictionary = {}
var ball: RigidBody3D
var goals := 0
var turf_timer := 0.0
var restaurant_roof: Node3D
var keeper: Node3D
var ui: CanvasLayer
var prompt: Label
var hud: Label
var dialog: Panel
var dialog_title: Label
var dialog_text: Label
var dialog_box: VBoxContainer
var dialog_calls: Array = []
var toast: Label
var font: SystemFont
var bold: SystemFont
var auto := false
var shot := ""
var shot_path := ""
var plate: Node3D
var encounters: Array = []
var markers := {}
var goals_label: Label
var scene_time := 0.0
var current_enc := {}
var auto_t := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	auto = args.has("--autorun")
	for a in args:
		if a.begins_with("--shot="):
			var p := a.trim_prefix("--shot=").split(":", true, 1)
			shot = p[0]
			shot_path = p[1]
	if GameState.player_name == "":
		GameState.new_life("You", "Computer Science / IT")
	_environment()
	_build_city()
	_spawn_player()
	_spawn_people()
	_spawn_cars()
	_atm(Vector3(-10.5, 0, -10.0))
	var f := FileAccess.open("res://data/encounters.json", FileAccess.READ)
	encounters = JSON.parse_string(f.get_as_text())
	if not GameState.flags.has("answered"):
		GameState.flags["answered"] = []
	_build_ui()
	_life_ready()
	_refresh_markers()
	_toast("WASD walk · Shift run · mouse or Q/R turn · E talk · Tab journal · Esc frees the mouse", 6.0)
	if shot != "":
		_take_shot.call_deferred()


# ================================================================ helpers

func _mat(c: String, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, color: String, solid := true, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	(parent if parent else self).add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _model(path: String, pos: Vector3, scl: float, rot_y := 0.0, parent: Node = null) -> Node3D:
	var s: PackedScene = load(path)
	var n: Node3D = s.instantiate()
	n.position = pos
	n.scale = Vector3.ONE * scl
	n.rotation.y = rot_y
	(parent if parent else self).add_child(n)
	return n


func _solid_model(path: String, pos: Vector3, scl: float, rot_y: float, size: Vector3, parent: Node = null) -> Node3D:
	var n := _model(path, pos, scl, rot_y, parent)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector3(0, size.y / 2.0, 0)
	sb.add_child(cs)
	sb.position = pos
	sb.rotation.y = rot_y
	(parent if parent else self).add_child(sb)
	return n


func _sign(text: String, pos: Vector3, rot_y: float, color := "fbf7ef", size := 160) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.006
	l.outline_size = 24
	l.modulate = Color(color)
	l.outline_modulate = Color("1b2233")
	l.position = pos
	l.rotation.y = rot_y
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_tag3d(l, 1)
	add_child(l)
	return l


# Keep floating 3D text readable: no giant text next to the camera,
# nothing far away, and when two labels would overlap on screen only the
# more important (then nearer) one is shown.
func _tag3d(l: Label3D, prio: int) -> void:
	l.add_to_group("tag3d")
	l.set_meta("prio", prio)
	if prio >= 2:
		# names and "!" draw on top, so roofs and awnings never slice them in half
		l.no_depth_test = true
		l.render_priority = 10 + prio


var declutter_t := 0.0

func _declutter(delta: float) -> void:
	declutter_t -= delta
	if cam == null:
		return
	var items: Array = []
	var vp := get_viewport().get_visible_rect().size
	var focal := vp.y / (2.0 * tan(deg_to_rad(cam.fov) / 2.0))
	if declutter_t <= 0.0:
		declutter_t = 0.12
		for n in get_tree().get_nodes_in_group("tag3d"):
			var l := n as Label3D
			if l == null or not l.is_visible_in_tree():
				continue
			var pos := l.global_position
			var target := 1.0
			var prio := int(l.get_meta("prio", 1))
			var d := cam.global_position.distance_to(pos)
			if cam.is_position_behind(pos) or d > (60.0 if prio == 1 else 32.0):
				target = 0.0
			elif (prio < 3 and d < 5.0) or d < 3.0:
				target = 0.0
			var c := cam.unproject_position(pos)
			var h := float(l.font_size) * l.pixel_size * focal / maxf(d, 0.1)
			var longest := 0
			for line in l.text.split("\n"):
				longest = maxi(longest, line.length())
			var w := maxf(h * 0.6, float(longest) * h * 0.56)
			var rect := Rect2(c - Vector2(w / 2.0, h / 2.0), Vector2(w, h)).grow(6)
			items.append({"l": l, "prio": prio, "d": d, "rect": rect, "target": target})
		items.sort_custom(func(a, b): return a["prio"] > b["prio"] or (a["prio"] == b["prio"] and a["d"] < b["d"]))
		var kept: Array = []
		for it in items:
			if float(it["target"]) <= 0.0:
				continue
			var clash := false
			for r in kept:
				if (r as Rect2).intersects(it["rect"]):
					clash = true
					break
			if clash:
				it["target"] = 0.0
			else:
				kept.append(it["rect"])
		for it in items:
			(it["l"] as Label3D).set_meta("alpha_target", it["target"])
	for n in get_tree().get_nodes_in_group("tag3d"):
		var l := n as Label3D
		if l == null:
			continue
		var a := lerpf(l.modulate.a, float(l.get_meta("alpha_target", 1.0)), minf(1.0, delta * 10.0))
		l.modulate.a = a
		l.outline_modulate.a = a


# ================================================================ world

func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f8fd6")
	sm.sky_horizon_color = Color("bcd8f0")
	sm.ground_horizon_color = Color("bcd8f0")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.74)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.82
	# high-quality effects (used by the Forward+ renderer; ignored on the OpenGL fallback)
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	e.sdfgi_enabled = false
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	e.fog_enabled = true
	e.fog_light_color = Color("c8dcef")
	e.fog_density = 0.0005
	env.environment = e
	env_res = e
	sky_mat = sm
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 0.8
	sun.light_color = Color("fff2dd")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


const KK := 4.8              # KayKit scale: one 2-unit tile becomes 9.6 m
const TILE := 9.6
const ROADS := [-5, 0, 5]   # road rows/columns in tile units
const LANDMARKS := [[12, 32, -28, -12], [-33, -15, -32, -14], [-19, -9, -17, -9], [15, 37, 19, 37], [-45, -11, 15, 37]]


func _kk(name: String, pos: Vector3, rot_y := 0.0, scl := KK) -> Node3D:
	var n := _model("res://assets/3d/city/%s.gltf" % name, pos, scl, rot_y)
	if name == "base" or name.begins_with("road_"):
		n.scale.y = 0.4   # keep ground tiles thin so you walk on them, not into them
	return n


func _free_tile(cx: float, cz: float) -> bool:
	for r in LANDMARKS:
		if cx + 4.8 > r[0] and cx - 4.8 < r[1] and cz + 4.8 > r[2] and cz - 4.8 < r[3]:
			return false
	return true


func _build_city() -> void:
	_box(Vector3(260, 1, 260), Vector3(0, -0.5, 0), "6f9a4f")
	var n := 6
	var buildings := ["building_A", "building_B", "building_C", "building_D", "building_E", "building_F", "building_G", "building_H"]
	var k := 0
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var pos := Vector3(i * TILE, 0, j * TILE)
			var road_i := ROADS.has(i)
			var road_j := ROADS.has(j)
			if road_i and road_j:
				_kk("road_junction", pos)
			elif road_i:
				# road runs along Z at this column
				var cross := ROADS.has(j - 1) or ROADS.has(j + 1)
				_kk("road_straight_crossing" if cross else "road_straight", pos, 0.0)
			elif road_j:
				var cross2 := ROADS.has(i - 1) or ROADS.has(i + 1)
				_kk("road_straight_crossing" if cross2 else "road_straight", pos, PI / 2.0)
			else:
				var on_turf := pos.x > -45 and pos.x < -11 and pos.z > 15 and pos.z < 37
				if not on_turf:
					_kk("base", pos)
				if not _free_tile(pos.x, pos.z):
					continue
				# face the nearest road
				var face := 0.0
				if ROADS.has(j + 1):
					face = 0.0
				elif ROADS.has(j - 1):
					face = PI
				elif ROADS.has(i + 1):
					face = PI / 2.0
				elif ROADS.has(i - 1):
					face = -PI / 2.0
				var b: String = buildings[(k * 5 + i * 3 + j * 7 + 100) % buildings.size()]
				k += 1
				_kk(b + "_withoutBase", pos, face)
				var sb := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = Vector3(TILE - 1.0, 18, TILE - 1.0)
				cs.shape = sh
				cs.position = Vector3(0, 9, 0)
				sb.add_child(cs)
				sb.position = pos
				add_child(sb)
				if (i + j) % 3 == 0:
					_kk("watertower", pos + Vector3(1.5, 14.6 if b in ["building_D", "building_H", "building_G"] else 8.0, 1.5))
	# street furniture along the roads
	for r in ROADS:
		for t in range(-n, n + 1):
			if ROADS.has(t):
				continue
			var along := t * TILE
			if t % 2 == 0:
				_kk("streetlight", Vector3(along, 0.1, r * TILE + 4.3), PI)
				_kk("streetlight", Vector3(r * TILE - 4.3, 0.1, along), PI / 2.0)
			elif t % 3 == 0:
				_kk("firehydrant", Vector3(along + 2.0, 0.1, r * TILE - 4.2))
				_kk("trash_A", Vector3(r * TILE + 4.2, 0.1, along - 2.0))
			else:
				_kk("bush", Vector3(along, 0.1, r * TILE - 4.4))
	for ri in ROADS:
		for rj in ROADS:
			_kk("trafficlight_A", Vector3(ri * TILE + 4.4, 0.1, rj * TILE + 4.4), PI)
			_kk("trafficlight_A", Vector3(ri * TILE - 4.4, 0.1, rj * TILE - 4.4), 0.0)
	# landmarks
	_restaurant(Vector3(22, 0, -20))
	_pg(Vector3(-24, 0, -23))
	_chai_stall(Vector3(-14, 0, -13))
	_office(Vector3(26, 0, 28))
	_turf(Vector3(-28, 0, 26))


func _tower(pos: Vector3, size: Vector3, color: String) -> void:
	_box(size, pos + Vector3(0, size.y / 2.0, 0), color)
	_box(Vector3(size.x + 0.4, 0.4, size.z + 0.4), pos + Vector3(0, size.y + 0.2, 0), "8a8378", false)
	_windows(pos, size)


func _windows(pos: Vector3, size: Vector3, start_floor := 1) -> void:
	var floors := int(size.y / 3.2)
	var glass := _mat("2f4f6f", 0.2, 0.3)
	var lit := _mat("f2d58a", 0.4)
	for f in range(start_floor, floors):
		var y := pos.y + f * 3.2 + 1.6
		for face in 4:
			var along := size.x if face < 2 else size.z
			var n := int(along / 2.6)
			for k in n:
				var off := -along / 2.0 + (k + 0.5) * along / n
				var w := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(1.4, 1.6, 0.08) if face < 2 else Vector3(0.08, 1.6, 1.4)
				w.mesh = bm
				w.material_override = lit if (f * 7 + k * 3 + face) % 9 == 0 else glass
				match face:
					0: w.position = pos + Vector3(off, y - pos.y, size.z / 2.0 + 0.04)
					1: w.position = pos + Vector3(off, y - pos.y, -size.z / 2.0 - 0.04)
					2: w.position = pos + Vector3(size.x / 2.0 + 0.04, y - pos.y, off)
					3: w.position = pos + Vector3(-size.x / 2.0 - 0.04, y - pos.y, off)
				w.position.y = y
				add_child(w)


func _lamp(pos: Vector3) -> void:
	_box(Vector3(0.18, 5, 0.18), pos + Vector3(0, 2.5, 0), "4a4f5a")
	_box(Vector3(0.9, 0.2, 0.4), pos + Vector3(0, 5, 0), "4a4f5a", false)


func _restaurant(o: Vector3) -> void:
	# a shell with a doorway facing the road (south side, -Z towards the main road at z=0 → door faces +Z)
	var w := 16.0
	var d := 12.0
	var h := 4.2
	var wall := "c2483d"
	_box(Vector3(w, 0.14, d), o + Vector3(0, 0.07, 0), "d9c7a8", false)
	_box(Vector3(w, h, 0.3), o + Vector3(0, h / 2.0, -d / 2.0), wall)
	_box(Vector3(0.3, h, d), o + Vector3(-w / 2.0, h / 2.0, 0), wall)
	_box(Vector3(0.3, h, d), o + Vector3(w / 2.0, h / 2.0, 0), wall)
	# front wall with a wide doorway and windows
	_box(Vector3(5.5, h, 0.3), o + Vector3(-w / 2.0 + 2.75, h / 2.0, d / 2.0), wall)
	_box(Vector3(5.5, h, 0.3), o + Vector3(w / 2.0 - 2.75, h / 2.0, d / 2.0), wall)
	_box(Vector3(5, 1.2, 0.3), o + Vector3(0, h - 0.6, d / 2.0), wall)
	for x in [-5.0, 5.0]:
		_box(Vector3(3, 1.6, 0.34), o + Vector3(x, 2.0, d / 2.0), "9fd3f0", false)
	# awning and sign
	var awn := _box(Vector3(w + 0.6, 0.25, 1.8), o + Vector3(0, h - 0.2, d / 2.0 + 0.9), "2f8f4e", false)
	awn.rotation.x = 0.12
	_sign("Spice Route Restaurant", o + Vector3(0, h + 0.9, d / 2.0 + 0.2), 0.0, "f2d58a", 190)
	restaurant_roof = _box(Vector3(w + 0.4, 0.3, d + 0.4), o + Vector3(0, h + 0.15, 0), "7a3e3e", false)
	# inside: tables, chairs, kitchen counter, lamps
	var f := "res://assets/3d/furniture/"
	for tx in [-4.5, 0.0, 4.5]:
		for tz in [-0.5, 2.8]:
			var tp := o + Vector3(tx, 0.1, tz)
			_solid_model(f + "tableCloth.glb", tp + Vector3(0.8, 0, 0.4), 2.0, PI, Vector3(1.5, 0.8, 0.8))
			_model(f + "chairCushion.glb", tp + Vector3(-0.1, 0, -0.9), 2.0, 0.0)
			_model(f + "chairCushion.glb", tp + Vector3(0.6, 0, 1.3), 2.0, PI)
	for kx in range(-6, 7, 1):
		pass
	_solid_model(f + "kitchenBar.glb", o + Vector3(-3, 0.1, -4.6), 2.2, 0.0, Vector3(0.9, 1.0, 0.9))
	_solid_model(f + "kitchenBar.glb", o + Vector3(-1, 0.1, -4.6), 2.2, 0.0, Vector3(0.9, 1.0, 0.9))
	_solid_model(f + "kitchenBar.glb", o + Vector3(1, 0.1, -4.6), 2.2, 0.0, Vector3(0.9, 1.0, 0.9))
	_solid_model(f + "kitchenStove.glb", o + Vector3(3.2, 0.1, -5.4), 2.2, 0.0, Vector3(0.9, 1.0, 0.9))
	_solid_model(f + "kitchenFridge.glb", o + Vector3(5.5, 0.1, -5.4), 2.2, 0.0, Vector3(0.9, 2.0, 0.7))
	_model(f + "pottedPlant.glb", o + Vector3(-7, 0.1, 5), 2.2)
	_model(f + "pottedPlant.glb", o + Vector3(7, 0.1, -5), 2.2)
	for lx in [-4.5, 0.0, 4.5]:
		var lamp := OmniLight3D.new()
		lamp.position = o + Vector3(lx, h - 0.6, 1)
		lamp.light_color = Color("ffd59a")
		lamp.light_energy = 1.6
		lamp.omni_range = 7.0
		add_child(lamp)
	interactables.append({"id": "restaurant", "pos": o + Vector3(0, 0, d / 2.0 + 0.5), "label": "Spice Route Restaurant", "radius": 3.0, "kind": "door"})


func _pg(o: Vector3) -> void:
	var size := Vector3(14, 15, 12)
	_box(size, o + Vector3(0, size.y / 2.0, 0), "e3a96b")
	_windows(o, size)
	_box(Vector3(2.2, 2.6, 0.3), o + Vector3(0, 1.3, size.z / 2.0 + 0.1), "6b4e3a", false)
	_sign("Sai Krupa PG (your home)", o + Vector3(0, 3.6, size.z / 2.0 + 0.3), 0.0, "fbf7ef", 150)
	interactables.append({"id": "home", "pos": o + Vector3(0, 0, size.z / 2.0 + 1.2), "label": "Your PG", "radius": 2.6, "kind": "door"})


func _chai_stall(o: Vector3) -> void:
	_box(Vector3(3.2, 1.1, 1.4), o + Vector3(0, 0.55, 0), "7a5a40")
	_box(Vector3(3.6, 0.15, 2.4), o + Vector3(0, 2.6, 0.3), "e3613b", false)
	for x in [-1.5, 1.5]:
		_box(Vector3(0.12, 2.6, 0.12), o + Vector3(x, 1.3, 1.3), "4a3a2a", false)
	_box(Vector3(0.5, 0.5, 0.5), o + Vector3(-0.8, 1.35, 0), "b0b8c0", false)
	_sign("Raju's Cutting Chai · ₹20", o + Vector3(0, 3.1, 1.2), 0.0, "f2d58a", 120)
	for bx in [-2.6, 2.6]:
		_model("res://assets/3d/furniture/bench.glb", o + Vector3(bx, 0.3, 2.2), 2.2, 0.0)


func _office(o: Vector3) -> void:
	var size := Vector3(18, 30, 14)
	_box(size, o + Vector3(0, size.y / 2.0, 0), "5a7ea6")
	var glass := _mat("8fc1e8", 0.08, 0.6)
	for f in range(0, 9):
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x + 0.1, 1.9, size.z + 0.1)
		band.mesh = bm
		band.material_override = glass
		band.position = o + Vector3(0, 1.6 + f * 3.2, 0)
		add_child(band)
	_sign("TechNova IT Park", o + Vector3(0, 6, -size.z / 2.0 - 0.3), PI, "e8ecf4", 260)
	interactables.append({"id": "office", "pos": o + Vector3(0, 0, -size.z / 2.0 - 1.2), "label": "TechNova IT Park", "radius": 3.0, "kind": "door"})


func _turf(o: Vector3) -> void:
	var w := 30.0
	var d := 18.0
	_box(Vector3(w, 0.16, d), o + Vector3(0, 0.08, 0), "2f7a38", false)
	for i in 6:
		_box(Vector3(w / 6.0, 0.13, d), o + Vector3(-w / 2.0 + w / 12.0 + i * w / 6.0, 0.09, 0), "38883f" if i % 2 == 0 else "2f7a38", false)
	_box(Vector3(0.15, 0.18, d), o + Vector3(0, 0.1, 0), "f2f2f2", false)
	# goal at the far end (−X), net fence all around with a gap to walk in
	_box(Vector3(0.2, 2.2, 0.2), o + Vector3(-w / 2.0 + 0.6, 1.1, -2.5), "f2f2f2")
	_box(Vector3(0.2, 2.2, 0.2), o + Vector3(-w / 2.0 + 0.6, 1.1, 2.5), "f2f2f2")
	_box(Vector3(0.2, 0.2, 5.2), o + Vector3(-w / 2.0 + 0.6, 2.2, 0), "f2f2f2", false)
	var net := _mat("e8ecf4")
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.albedo_color = Color(0.9, 0.9, 0.95, 0.25)
	for side in [[Vector3(w, 4, 0.1), Vector3(0, 2, d / 2.0)], [Vector3(0.1, 4, d), Vector3(-w / 2.0, 2, 0)], [Vector3(0.1, 4, d), Vector3(w / 2.0, 2, 0)], [Vector3(w / 2.0 - 2, 4, 0.1), Vector3(-w / 4.0 - 1, 2, -d / 2.0)], [Vector3(w / 2.0 - 2, 4, 0.1), Vector3(w / 4.0 + 1, 2, -d / 2.0)]]:
		var m := _box(side[0], o + side[1], "e8ecf4")
		m.material_override = net
	_sign("Hit-Wicket Box Turf · ₹600/hr", o + Vector3(0, 5, -d / 2.0 - 0.2), 0.0, "7ee0a1", 200)
	_sign("Hit-Wicket Box Turf", o + Vector3(0, 5, d / 2.0 + 0.2), PI, "7ee0a1", 200)
	# the ball
	ball = RigidBody3D.new()
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.25
	cs.shape = sp
	ball.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	mi.mesh = sm
	mi.material_override = _mat("fbf7ef", 0.5)
	ball.add_child(mi)
	ball.mass = 0.45
	ball.linear_damp = 0.6
	ball.angular_damp = 0.8
	ball.position = o + Vector3(4, 0.5, 0)
	ball.set_meta("home", o + Vector3(4, 0.5, 0))
	ball.set_meta("goal_x", o.x - w / 2.0 + 0.6)
	ball.set_meta("turf", o)
	add_child(ball)
	interactables.append({"id": "turf", "pos": o + Vector3(0, 0, -d / 2.0 - 1), "label": "Hit-Wicket Box Turf", "radius": 3.0, "kind": "door"})


# ================================================================ people

func _character(skin: String) -> Node3D:
	var root := Node3D.new()
	var s: PackedScene = load("res://assets/3d/people/basicCharacter.gltf")
	var model: Node3D = s.instantiate()
	model.scale = Vector3.ONE * 0.11
	root.add_child(model)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/3d/people/" + skin)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var parts := {}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.material_override = mat
		var n := String(m.name)
		if n.begins_with("Arm") or n.begins_with("Leg"):
			# give each limb a pivot at its top so it can swing
			var a := m.get_aabb()
			var pivot := Node3D.new()
			pivot.name = n + "Pivot"
			var top := Vector3(a.get_center().x, a.position.y + a.size.y, a.get_center().z)
			pivot.position = m.position + top
			m.get_parent().add_child(pivot)
			m.get_parent().remove_child(m)
			pivot.add_child(m)
			m.position = -top
			parts[n] = pivot
	root.set_meta("parts", parts)
	return root


func _animate(ch: Node3D, t: float, amount: float) -> void:
	var parts: Dictionary = ch.get_meta("parts", {})
	var sw := sin(t) * amount
	for n in parts:
		var p: Node3D = parts[n]
		var k := 1.0 if (String(n).ends_with("Left1") == String(n).begins_with("Arm")) else -1.0
		p.rotation.x = sw * k


func _spawn_player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	player.add_child(cs)
	player_body = _character(SKINS[clampi(GameState.look, 0, 3)])
	player.add_child(player_body)
	add_child(player)
	player.position = Vector3(-24, 0.3, -15)
	spring = SpringArm3D.new()
	spring.spring_length = 6.5
	spring.margin = 0.3
	spring.position = Vector3(0, 1.6, 0)
	player.add_child(spring)
	cam = Camera3D.new()
	cam.fov = 62
	spring.add_child(cam)
	cam_yaw = PI
	spring.add_excluded_object(player.get_rid())


func _spawn_people() -> void:
	var people := [
		{"id": "raju", "name": "Raju (chai wala)", "skin": "skin_manAlternative.png", "pos": Vector3(-14, 0.3, -14.2), "face": 0.0},
		{"id": "rohan", "name": "Rohan", "skin": "skin_adventurer.png", "pos": Vector3(-41, 0.15, 26), "face": PI / 2.0},
		{"id": "meera", "name": "Meera", "skin": "skin_woman.png", "pos": Vector3(23, 0.3, 19.5), "face": 0.0},
		{"id": "waiter", "name": "Waiter", "skin": "skin_man.png", "pos": Vector3(20, 0.1, -16), "face": 0.0},
		{"id": "landlord", "name": "Mr. Deshmukh (PG owner)", "skin": "skin_manAlternative.png", "pos": Vector3(-21.5, 0.3, -16.0), "face": 0.0},
		{"id": "hr", "name": "Ms. Kapoor (HR)", "skin": "skin_womanAlternative.png", "pos": Vector3(29.5, 0.3, 19.6), "face": PI},
		{"id": "rao", "name": "Mrs. Rao (counsellor)", "skin": "skin_woman.png", "pos": Vector3(16.5, 0.3, -9.0), "face": 0.0},
		{"id": "walker1", "name": "", "skin": "skin_womanAlternative.png", "pos": Vector3(-40, 0.3, 4.0), "walk": Vector3(1, 0, 0)},
		{"id": "walker2", "name": "", "skin": "skin_man.png", "pos": Vector3(30, 0.3, -4.0), "walk": Vector3(-1, 0, 0)},
		{"id": "walker3", "name": "", "skin": "skin_woman.png", "pos": Vector3(4.0, 0.3, 40), "walk": Vector3(0, 0, -1)},
	]
	for p in people:
		var ch := _character(String(p["skin"]))
		ch.position = p["pos"]
		ch.rotation.y = float(p.get("face", 0.0))
		add_child(ch)
		if String(p["name"]) != "":
			var l := Label3D.new()
			l.text = p["name"]
			l.font_size = 64
			l.pixel_size = 0.006
			l.outline_size = 14
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = Vector3(0, 2.2, 0)
			_tag3d(l, 2)
			ch.add_child(l)
			interactables.append({"id": p["id"], "node": ch, "label": p["name"], "radius": 2.2, "kind": "npc"})
		ch.set_meta("walk", p.get("walk", Vector3.ZERO))
		ch.set_meta("id", p["id"])
		npcs.append(ch)
		if p["id"] == "rohan":
			keeper = ch


func _spawn_cars() -> void:
	var models := ["car_sedan", "car_taxi", "car_hatchback", "car_stationwagon", "car_police", "car_taxi", "car_sedan", "car_hatchback"]
	var c := 0
	for r in ROADS:
		for dir_sign in [1, -1]:
			var z: float = r * TILE + 2.3 * dir_sign
			var x: float = r * TILE - 2.3 * dir_sign
			for lane in [[Vector3(-60.0 * dir_sign, 0.1, z), Vector3(dir_sign, 0, 0)], [Vector3(x, 0.1, -60.0 * dir_sign), Vector3(0, 0, dir_sign)]]:
				var car := _kk(models[c % models.size()], lane[0] + lane[1] * float(c % 3) * 30.0)
				var dir: Vector3 = lane[1]
				car.rotation.y = atan2(dir.x, dir.z)
				car.set_meta("dir", dir)
				car.set_meta("speed", randf_range(7.0, 11.0))
				cars.append(car)
				c += 1



# ================================================================ questions in the world (encounters)

func _atm(o: Vector3) -> void:
	_box(Vector3(1.4, 2.4, 1.0), o + Vector3(0, 1.2, 0), "1f4f7a")
	_box(Vector3(1.0, 0.7, 0.06), o + Vector3(0, 1.6, 0.53), "7ee0a1", false)
	_sign("Bank ATM", o + Vector3(0, 2.9, 0.4), 0.0, "79c0ff", 120)
	interactables.append({"id": "atm", "pos": o + Vector3(0, 0, 1.2), "label": "Bank ATM", "radius": 2.4, "kind": "door"})


func _answered() -> Array:
	return GameState.flags["answered"]


func _pending_for(who: String) -> Dictionary:
	var best := {}
	for e in encounters:
		var ed: Dictionary = e
		if String(ed["who"]) != who or _answered().has(ed["id"]):
			continue
		var ok := true
		for req in ed.get("requires", []):
			if not _answered().has(req):
				ok = false
		if ok and (best.is_empty() or int(ed["order"]) < int(best["order"])):
			best = ed
	return best


func _refresh_markers() -> void:
	for n in npcs:
		var id := String(n.get_meta("id", ""))
		var has := not _pending_for(id).is_empty()
		if has and not markers.has(id):
			var m := Label3D.new()
			m.text = "!"
			m.font_size = 220
			m.pixel_size = 0.006
			m.outline_size = 30
			m.modulate = Color("f2a65a")
			m.outline_modulate = Color("1b2233")
			m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			m.position = Vector3(0, 2.9, 0)
			_tag3d(m, 3)
			n.add_child(m)
			markers[id] = m
		elif not has and markers.has(id):
			(markers[id] as Node).queue_free()
			markers.erase(id)
	if not _pending_for("atm").is_empty() and not markers.has("atm"):
		var am := Label3D.new()
		am.text = "!"
		am.font_size = 220
		am.pixel_size = 0.006
		am.outline_size = 30
		am.modulate = Color("f2a65a")
		am.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		am.position = Vector3(-10.5, 3.9, -10.0)
		_tag3d(am, 3)
		add_child(am)
		markers["atm"] = am
	elif _pending_for("atm").is_empty() and markers.has("atm"):
		(markers["atm"] as Node).queue_free()
		markers.erase("atm")
	_refresh_goals()


func _refresh_goals() -> void:
	if goals_label == null:
		return
	var lines: Array = []
	var shown := 0
	var all_done := true
	for e in encounters:
		var ed: Dictionary = e
		if _answered().has(ed["id"]):
			continue
		all_done = false
		var ok := true
		for req in ed.get("requires", []):
			if not _answered().has(req):
				ok = false
		if ok and shown < 4:
			lines.append("•  " + String(ed["goal"]))
			shown += 1
	if overlay != null:
		for g in _daily_goals():
			lines.push_front("•  " + String(g))
	var done := _answered().size()
	goals_label.text = "TODAY  (%d/%d)\n%s" % [done, encounters.size(), "\n".join(PackedStringArray(lines)) if not all_done else "•  You're all set up in Pune! Explore, play, eat."]
	goals_label.reset_size()
	goals_label.position = Vector2(1280 - goals_label.size.x - 20, 16)


func _encounter(e: Dictionary) -> void:
	current_enc = e
	var opts: Array = []
	for o in e["options"]:
		var od: Dictionary = o
		var eff := ""
		var effects: Dictionary = od.get("effects", {})
		for key in ["money", "career", "family", "health", "peace"]:
			if effects.has(key) and int(effects[key]) != 0:
				eff += "  %s%s" % [String(key).capitalize(), "↑" if int(effects[key]) > 0 else "↓"]
		opts.append([String(od["label"]) + eff, _answer.bind(e, od)])
	_open(String(e["title"]), String(e["text"]), opts)


func _answer(e: Dictionary, o: Dictionary) -> void:
	var prof: Dictionary = o.get("profile", {})
	for k in prof:
		GameState.profile[k] = prof[k]
	var parts := GameState.apply_effects(o.get("effects", {}))
	for fl in o.get("flags", []):
		GameState.flags[fl] = true
	_record_flag_days(o.get("flags", []))
	_answered().append(e["id"])
	_update_pay()
	GameState.commit(String(o["label"]).to_lower())
	_close()
	_toast("%s   (%s)" % [String(o.get("reply", "")), ", ".join(PackedStringArray(parts))], 5.0)
	current_enc = {}
	_refresh_hud()
	_refresh_markers()
	if auto:
		print("  ANSWER %s -> %s %s" % [e["id"], o["label"], parts])
	if _answered().size() == encounters.size():
		_unlock("settled")
		_toast("Your life in Pune is set up! Every answer you gave will come back later. Now explore.", 6.0)


func _check_phone(delta: float) -> void:
	scene_time += delta
	if dialog.visible:
		return
	var e := _pending_for("phone")
	if not e.is_empty() and scene_time > float(e.get("after_seconds", 30)) * (0.05 if auto else 1.0):
		_toast("Phone ringing...", 1.5)
		_encounter(e)



# ================================================================ 1. the day clock

const WEEKDAY_SLOTS := ["morning", "work", "evening", "night"]
const WEEKEND_SLOTS := ["morning", "afternoon", "evening", "night"]
const SLOT_TIME := {"morning": "7:30 am", "work": "9:00 am", "afternoon": "1:00 pm", "evening": "6:30 pm", "night": "10:00 pm"}
const DAY_NAMES := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
# sun pitch, sun colour, sun energy, sky top, sky horizon, ambient energy
const SLOT_LOOK := {
	"morning": [-22.0, "ffd9a8", 0.75, "6fa6dc", "f3d6b4", 0.45],
	"work": [-58.0, "fff2dd", 0.85, "4f8fd6", "bcd8f0", 0.45],
	"afternoon": [-62.0, "fff6e8", 0.9, "4f8fd6", "bcd8f0", 0.45],
	"evening": [-10.0, "ff9a5a", 0.65, "52507e", "f0a070", 0.38],
	"night": [-35.0, "8fa8ff", 0.12, "0b1430", "1b2a4e", 0.18],
}
const STAMPS := {"home": "Sai Krupa PG", "chai": "Raju's chai stall", "restaurant": "Spice Route", "turf": "Hit-Wicket turf", "office": "TechNova IT Park", "atm": "Bank ATM", "bikes": "Sunny's Used Bikes"}
const ACH := {
	"first_day": "First day at work",
	"bug_hunter": "Bug hunter: 12 bugs in one workday",
	"chai_master": "Chai master: 12 perfect orders in a rush",
	"hat_trick": "Hat-trick past Rohan",
	"fifty": "Half-century at the nets",
	"best_friend": "Best friends: 5 hearts with someone",
	"bhidu": "Adopted Bhidu the street dog",
	"bike": "Got your own wheels",
	"explorer": "Explorer: all 7 Pune stamps",
	"festival": "Danced in the Ganpati procession",
	"week": "Survived your first week",
	"settled": "Settled in: answered every big question",
	"rainy_day": "Emergency fund full: 6 months covered",
	"first_lakh": "Net worth crossed ₹1 lakh",
	"nri": "NRI: first salary abroad",
	"remote": "Opened NRE and NRO accounts",
	"homecoming": "Homecoming: moved back to India",
}
const FRIEND_INFO := {"rohan": ["Rohan", "college friend"], "meera": ["Meera", "teammate"], "raju": ["Raju", "chai wala"]}

var day := 0
var slot := 0
var wallet := 8000.0
var weekly_pay := 0.0
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env_res: Environment
var night_lights: Array = []
var people := {}
var consequences: Array = []
var overlay: Control
var minigame := ""
var mg := {}
var surprise := ""
var rain: CPUParticles3D
var procession: Node3D
var dog: Node3D
var dog_follow := false
var bike := false
var riding := false
var bike_node: Node3D
var journal: Panel
var busy_auto := 0.0


func _life_ready() -> void:
	var f := FileAccess.open("res://data/consequences.json", FileAccess.READ)
	consequences = JSON.parse_string(f.get_as_text())
	for k in ["stamps3d", "ach3d", "conseq_done"]:
		if not GameState.flags.has(k):
			GameState.flags[k] = []
	if not GameState.flags.has("flag_day"):
		GameState.flags["flag_day"] = {}
	if not GameState.flags.has("friends3d"):
		var fr := {}
		for id in FRIEND_INFO:
			fr[id] = {"pts": 10, "last": -9, "met": false}
		GameState.flags["friends3d"] = fr
	_money_ready()
	_nri_ready()
	_update_pay()
	_bike_stall(Vector3(33, 0, 16.5))
	_night_lamps()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	_start_day()


func _slots() -> Array:
	return WEEKEND_SLOTS if day % 7 >= 5 else WEEKDAY_SLOTS


func _slot() -> String:
	var s: Array = _slots()
	return String(s[mini(slot, s.size() - 1)])


func _update_pay() -> void:
	var sal := float(GameState.profile.get("salary", 0))
	weekly_pay = round(sal * 0.85 / 4.33 / 100.0) * 100.0 if sal > 0 else 0.0


func _start_day() -> void:
	slot = 0
	player.position = Vector3(-21.5, 0.3, -15.0)
	player.velocity = Vector3.ZERO
	var fr: Dictionary = GameState.flags["friends3d"]
	for id in fr:
		if bool(fr[id]["met"]) and day - int(fr[id]["last"]) > 3:
			fr[id]["pts"] = maxi(0, int(fr[id]["pts"]) - 3)
	_pick_surprise()
	_slot_changed()
	if day > 0 and day % 7 == 5:
		_month_end()


func _advance(n := 1) -> void:
	var before := _slot()
	slot = mini(slot + n, _slots().size() - 1)
	var weekday := day % 7 < 5
	var employed := GameState.flags.has("employed")
	if weekday and employed and before == "morning" and _slot() == "work" and not GameState.flags.has("worked_%d" % day):
		_toast("It's 9 am! Head to TechNova IT Park for work.", 4.0)
	if weekday and employed and _slot() in ["evening", "night"] and not GameState.flags.has("worked_%d" % day):
		GameState.flags["worked_%d" % day] = "skipped"
		GameState.apply_effects({"career": -3})
		_toast("You skipped work today. Vikram noticed. Career -3", 4.0)
	_slot_changed()
	if _slot() == "night":
		_boss_call()


func _slot_changed() -> void:
	_apply_light()
	_place_people()
	_refresh_hud()
	_refresh_markers()
	_check_consequences.call_deferred()


func _apply_light() -> void:
	var l: Array = SLOT_LOOK[_slot()]
	var tw := create_tween().set_parallel(true)
	var dur := 0.01 if shot != "" else 1.2
	tw.tween_property(sun, "rotation_degrees:x", float(l[0]), dur)
	tw.tween_property(sun, "light_color", Color(String(l[1])),dur)
	tw.tween_property(sun, "light_energy", float(l[2]) * (0.6 if surprise == "rain" else 1.0),dur)
	tw.tween_property(sky_mat, "sky_top_color", Color(String(l[3])).darkened(0.35 if surprise == "rain" else 0.0),dur)
	tw.tween_property(sky_mat, "sky_horizon_color", Color(String(l[4])).darkened(0.25 if surprise == "rain" else 0.0),dur)
	tw.tween_property(env_res, "ambient_light_energy", float(l[5]),dur)
	for nl in night_lights:
		(nl as OmniLight3D).visible = _slot() in ["evening", "night"]


func _night_lamps() -> void:
	for ri in ROADS:
		for rj in ROADS:
			for off in [Vector3(4.4, 4.6, 4.4), Vector3(-4.4, 4.6, -4.4)]:
				var ol := OmniLight3D.new()
				ol.position = Vector3(ri * TILE, 0, rj * TILE) + off
				ol.light_color = Color("ffcf8a")
				ol.light_energy = 2.2
				ol.omni_range = 12.0
				ol.visible = false
				add_child(ol)
				night_lights.append(ol)


func _sleep() -> void:
	_close()
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(fade)
	var l := _label("%s is over. Good night." % DAY_NAMES[day % 7], 28, "e8ecf4", true)
	l.position = Vector2(0, 370)
	l.size = Vector2(1280, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade.add_child(l)
	if day % 7 == 6:
		_unlock("week")
	GameState.apply_effects({"health": 2})
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.02 if auto else 0.5)
	tw.tween_callback(func():
		day += 1
		if day % 2 == 0:
			GameState.advance_year()
		_start_day())
	tw.tween_interval(0.02 if auto else 0.8)
	tw.tween_property(fade, "color:a", 0.0, 0.02 if auto else 0.5)
	tw.tween_callback(fade.queue_free)


## Where people are at each time of day.
func _place_people() -> void:
	var s := _slot()
	var spots := {
		"raju": {"night": null, "*": Vector3(-14, 0.3, -14.2)},
		"rohan": {"morning": Vector3(-12.2, 0.3, -11.6), "work": Vector3(-12.2, 0.3, -11.6), "afternoon": Vector3(-41, 0.15, 26), "evening": Vector3(-41, 0.15, 26), "night": null},
		"meera": {"work": Vector3(23, 0.3, 19.5), "morning": Vector3(23, 0.3, 19.5), "evening": Vector3(18.5, 0.15, -17.5), "afternoon": Vector3(18.5, 0.15, -17.5), "night": null},
		"hr": {"night": null, "*": Vector3(29.5, 0.3, 19.6)},
		"rao": {"night": null, "*": Vector3(16.5, 0.3, -9.0)},
		"landlord": {"*": Vector3(-21.5, 0.3, -16.0)},
		"waiter": {"*": Vector3(20, 0.1, -16)},
	}
	if surprise == "rain":
		spots["rohan"]["afternoon"] = Vector3(-12.2, 0.3, -11.6)
		spots["rohan"]["evening"] = Vector3(-12.2, 0.3, -11.6)
	for n: Node3D in npcs:
		var id := String(n.get_meta("id", ""))
		if not spots.has(id):
			continue
		var sp: Dictionary = spots[id]
		var where = sp.get(s, sp.get("*", null))
		n.visible = where != null
		if where != null:
			n.position = where
	if keeper:
		keeper.set_meta("active", keeper.visible and keeper.position.x < -30)
	if dog:
		dog.visible = surprise == "dog" or dog_follow
	if procession:
		procession.visible = surprise == "festival" and s in ["afternoon", "evening"]
	if rain:
		rain.emitting = surprise == "rain"


func _hud_text() -> String:
	return "Day %d · %s · %s%s     ₹%s%s     Money %d · Career %d · Family %d · Health %d · Peace %d" % [day + 1, DAY_NAMES[day % 7], SLOT_TIME[_slot()], (" · ✈ " + String(_cty()["city"])) if not abroad.is_empty() and _nri() else "", _num(wallet), "  · bike" if bike else "", GameState.meters["money"], GameState.meters["career"], GameState.meters["family"], GameState.meters["health"], GameState.meters["peace"]]


func _num(v: float) -> String:
	var n := int(round(v))
	var digits := str(absi(n))
	var out := ""
	if digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3)
		digits = digits.substr(0, digits.length() - 3)
		while digits.length() > 2:
			out = "," + digits.substr(digits.length() - 2) + out
			digits = digits.substr(0, digits.length() - 2)
	return ("-" if n < 0 else "") + digits + out


func _spend(amount: float) -> bool:
	if amount > wallet:
		_toast("Not enough money (₹%s in your wallet). Payday is Saturday." % _num(wallet))
		return false
	wallet -= amount
	return true


func _daily_goals() -> Array:
	var out: Array = []
	var s := _slot()
	var weekday := day % 7 < 5
	if weekday and GameState.flags.has("employed") and s in ["morning", "work"] and not GameState.flags.has("worked_%d" % day):
		out.append("Get to work at TechNova IT Park")
	if s in ["evening", "night"]:
		out.append("Go home to your PG and sleep")
	if surprise == "festival" and s in ["afternoon", "evening"]:
		out.append("Join the Ganpati procession on the main road")
	if surprise == "dog" and not dog_follow:
		out.append("A stray dog is near Raju's stall")
	if bike == false and wallet >= 12000:
		out.append("You can afford a bike at Sunny's Used Bikes")
	return out


# ================================================================ 2. mini-games

func _ui_panel(pos: Vector2, size: Vector2, bg: String, border: String) -> Panel:
	var p := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.set_corner_radius_all(18)
	st.border_color = Color(border)
	st.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", st)
	p.position = pos
	p.size = size
	overlay.add_child(p)
	return p


func _ui_btn(text: String, size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	return b


func _mg_start(kind: String) -> void:
	minigame = kind
	_close()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _mg_end() -> void:
	minigame = ""
	for c in overlay.get_children():
		overlay.remove_child(c)
		c.queue_free()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- cricket nets (turf)
func _start_nets() -> void:
	_mg_start("nets")
	mg = {"ball": 0, "runs": 0, "outs": 0, "t": 0.0, "speed": randf_range(1.0, 1.3), "live": true, "msg": "Press SPACE when the ball reaches the bat"}
	var p := _ui_panel(Vector2(290, 110), Vector2(700, 540), "2f6b3a", "fbf7ef")
	var c := Control.new()
	c.name = "Pitch"
	c.size = Vector2(700, 540)
	c.draw.connect(_draw_nets.bind(c))
	p.add_child(c)
	var hit := _ui_btn("HIT  (Space)")
	hit.position = Vector2(270, 476)
	hit.size = Vector2(160, 46)
	hit.pressed.connect(_swing)
	p.add_child(hit)


func _ball_y() -> float:
	return 80.0 + float(mg["t"]) / float(mg["speed"]) * 340.0


func _draw_nets(c: Control) -> void:
	c.draw_rect(Rect2(300, 50, 100, 400), Color("c9b48a"))
	c.draw_rect(Rect2(300, 344, 100, 46), Color(1, 1, 1, 0.14))
	c.draw_rect(Rect2(300, 344, 100, 3), Color("fbf7ef"))
	for x in [335, 350, 365]:
		c.draw_rect(Rect2(x, 412, 4, 34), Color("fbf7ef"))
	c.draw_circle(Vector2(350, 68), 14, Color("e3613b"))
	c.draw_rect(Rect2(372, 360, 8, 40), Color("8a6a4f"))
	c.draw_circle(Vector2(390, 382), 14, Color("1f6feb"))
	if mg.get("live", false):
		c.draw_circle(Vector2(350 + sin(float(mg["t"]) * 5.0) * 6.0, _ball_y()), 8, Color("b62324"))
	c.draw_string(bold, Vector2(24, 40), "CRICKET NETS with Rohan bowling", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("fbf7ef"))
	c.draw_string(bold, Vector2(24, 74), "Runs %d   Ball %d/6   Out %d/2" % [mg["runs"], mini(int(mg["ball"]) + 1, 6), mg["outs"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("fbf7ef"))
	c.draw_string(font, Vector2(24, 104), String(mg["msg"]), HORIZONTAL_ALIGNMENT_LEFT, 650, 16, Color("f2d58a"))


func _swing() -> void:
	if minigame != "nets" or not mg.get("live", false):
		return
	var d := absf(_ball_y() - 367.0)
	var runs := 0
	if d < 10:
		runs = 6
		mg["msg"] = "SIX! Over the turf net and onto the road!"
	elif d < 24:
		runs = 4
		mg["msg"] = "FOUR! Cracking cover drive."
	elif d < 44:
		runs = 1
		mg["msg"] = "Edged it for a quick single."
	else:
		mg["outs"] = int(mg["outs"]) + 1
		mg["msg"] = "Too early! Bowled." if _ball_y() < 367.0 else "Too late! Bowled."
	mg["runs"] = int(mg["runs"]) + runs
	_next_ball()


func _next_ball() -> void:
	mg["live"] = false
	mg["ball"] = int(mg["ball"]) + 1
	var tw := create_tween()
	tw.tween_interval(0.02 if auto else 0.9)
	tw.tween_callback(func():
		if int(mg["ball"]) >= 6 or int(mg["outs"]) >= 2:
			_end_nets()
		else:
			mg["t"] = 0.0
			mg["speed"] = randf_range(0.8, 1.25)
			mg["live"] = true)


func _end_nets() -> void:
	var runs := int(mg["runs"])
	_mg_end()
	GameState.apply_effects({"health": 3, "peace": 2 + runs / 10})
	_friend("rohan", 6)
	GameState.flags["best_nets"] = maxi(int(GameState.flags.get("best_nets", 0)), runs)
	if runs >= 50:
		_unlock("fifty")
	if runs >= 24:
		GameState.flags["beat_rohan"] = true
	if auto:
		print("  NETS %d runs" % runs)
	_open("Cricket nets", "You scored %d runs off 6 balls. %s" % [runs, "Rohan: \"Okay okay, you can bat.\"" if runs >= 24 else "Rohan: \"My grandmother bats better, bhai.\""], [["Back to the city", func():
		_close()
		_advance()]])


# --- bug squash (office)
func _start_bugs() -> void:
	_mg_start("bugs")
	mg = {"time": 4.0 if auto else 20.0, "score": 0, "wrong": 0, "cell": -1, "kind": "bug", "next": 0.4}
	var p := _ui_panel(Vector2(240, 80), Vector2(800, 610), "1b2233", "58a6ff")
	var t := _label("YOUR DESK · squash the bugs, don't touch working features", 18, "e8ecf4", true)
	t.position = Vector2(24, 16)
	p.add_child(t)
	var info := _label("", 16, "79c0ff", true)
	info.name = "Info"
	info.position = Vector2(24, 48)
	p.add_child(info)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 4
	grid.position = Vector2(40, 90)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	p.add_child(grid)
	for i in 12:
		var b := _ui_btn("", 20)
		b.custom_minimum_size = Vector2(166, 140)
		b.pressed.connect(_squash.bind(i))
		grid.add_child(b)
	p.name = "Bugs"


func _squash(i: int) -> void:
	if minigame != "bugs" or i != int(mg["cell"]):
		return
	if String(mg["kind"]) == "bug":
		mg["score"] = int(mg["score"]) + 1
	else:
		mg["wrong"] = int(mg["wrong"]) + 1
	mg["cell"] = -1
	mg["next"] = 0.15


func _bugs_tick(delta: float) -> void:
	mg["time"] = float(mg["time"]) - delta
	mg["next"] = float(mg["next"]) - delta
	var p := overlay.get_node_or_null("Bugs")
	if p == null:
		if auto:
			print("  [dbg] bugs panel missing; overlay children: ", overlay.get_children())
		if float(mg["time"]) <= 0:
			_end_bugs()
		return
	if float(mg["next"]) <= 0:
		mg["cell"] = randi() % 12
		mg["kind"] = "bug" if randf() < 0.78 else "feature"
		mg["next"] = randf_range(0.65, 1.0)
	var grid: GridContainer = p.get_node("Grid")
	for k in 12:
		var b: Button = grid.get_child(k)
		if k == int(mg["cell"]):
			b.text = ("BUG #%d\n(click!)" % (100 + k * 7 + int(mg["score"]))) if String(mg["kind"]) == "bug" else "WORKS\n(leave it)"
			b.add_theme_color_override("font_color", Color("ff7b72" if String(mg["kind"]) == "bug" else "7ee0a1"))
		else:
			b.text = ""
	(p.get_node("Info") as Label).text = "Time %d s   ·   Bugs fixed %d   ·   Features broken %d" % [ceili(maxf(float(mg["time"]), 0)), mg["score"], mg["wrong"]]
	if auto and int(mg["cell"]) >= 0 and String(mg["kind"]) == "bug" and randf() < 0.5:
		_squash(int(mg["cell"]))
	if float(mg["time"]) <= 0:
		_end_bugs()


func _end_bugs() -> void:
	var score := int(mg["score"])
	var wrong := int(mg["wrong"])
	_mg_end()
	GameState.flags["worked_%d" % day] = "yes"
	var career := 1 + score / 4 - wrong
	GameState.apply_effects({"career": career, "health": -1, "peace": -1 if wrong > 1 else 0})
	_unlock("first_day")
	if score >= 12:
		_unlock("bug_hunter")
	_friend("meera", 3)
	if auto:
		print("  WORK %d bugs, %d broken" % [score, wrong])
	var line := "You fixed %d bugs%s. Career %+d." % [score, " and broke %d working features" % wrong if wrong > 0 else "", career]
	if score >= 12:
		line += " Vikram: \"Who is this fresher? Impressive.\""
	_open("Workday done · 6:00 pm", line, [["Head out for the evening", func():
		_close()
		_advance()]])


# --- chai rush (Raju's stall)
const CHAIS := ["Cutting", "Adrak", "Masala", "Elaichi"]

func _start_rush() -> void:
	_mg_start("rush")
	mg = {"time": 5.0 if auto else 30.0, "served": 0, "wrong": 0, "order": randi() % 4, "patience": 3.0, "tips": 0}
	var p := _ui_panel(Vector2(290, 120), Vector2(700, 500), "5a3a24", "f2d58a")
	p.name = "Rush"
	var t := _label("CHAI RUSH · help Raju with the evening crowd", 20, "fbf7ef", true)
	t.position = Vector2(24, 18)
	p.add_child(t)
	var cust := _label("", 26, "f2d58a", true)
	cust.name = "Order"
	cust.position = Vector2(24, 90)
	cust.size = Vector2(650, 80)
	cust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(cust)
	var info := _label("", 16, "fbf7ef", false)
	info.name = "Info"
	info.position = Vector2(24, 52)
	p.add_child(info)
	var bar := ProgressBar.new()
	bar.name = "Patience"
	bar.max_value = 3.0
	bar.show_percentage = false
	bar.position = Vector2(150, 190)
	bar.size = Vector2(400, 14)
	p.add_child(bar)
	for i in 4:
		var b := _ui_btn("%d  %s chai" % [i + 1, CHAIS[i]], 18)
		b.position = Vector2(40 + (i % 2) * 320, 250 + (i / 2) * 90)
		b.size = Vector2(300, 70)
		b.pressed.connect(_pour.bind(i))
		p.add_child(b)
	var hint := _label("Press 1-4 or click. Quick and correct = bigger tips.", 14, "e8d9c0", false)
	hint.position = Vector2(24, 450)
	p.add_child(hint)


func _pour(i: int) -> void:
	if minigame != "rush":
		return
	if i == int(mg["order"]):
		mg["served"] = int(mg["served"]) + 1
		mg["tips"] = int(mg["tips"]) + (10 if float(mg["patience"]) > 1.5 else 5)
	else:
		mg["wrong"] = int(mg["wrong"]) + 1
	mg["order"] = randi() % 4
	mg["patience"] = maxf(1.6, 3.0 - int(mg["served"]) * 0.08)


func _rush_tick(delta: float) -> void:
	mg["time"] = float(mg["time"]) - delta
	mg["patience"] = float(mg["patience"]) - delta
	if float(mg["patience"]) <= 0:
		mg["wrong"] = int(mg["wrong"]) + 1
		mg["order"] = randi() % 4
		mg["patience"] = 3.0
	var p := overlay.get_node_or_null("Rush")
	if p == null:
		return
	var names := ["Auto driver", "College student", "Office uncle", "Delivery boy", "Aunty with shopping bags", "Security guard"]
	(p.get_node("Order") as Label).text = "%s: \"One %s chai, jaldi!\"" % [names[(int(mg["served"]) + int(mg["wrong"])) % names.size()], CHAIS[int(mg["order"])]]
	(p.get_node("Info") as Label).text = "Time %d s · Served %d · Mistakes %d · Tips ₹%d" % [ceili(maxf(float(mg["time"]), 0)), mg["served"], mg["wrong"], mg["tips"]]
	(p.get_node("Patience") as ProgressBar).value = float(mg["patience"])
	if auto and randf() < 0.5:
		_pour(int(mg["order"]) if randf() < 0.85 else (int(mg["order"]) + 1) % 4)
	if float(mg["time"]) <= 0:
		_end_rush()


func _end_rush() -> void:
	var served := int(mg["served"])
	var tips := int(mg["tips"])
	_mg_end()
	wallet += tips
	GameState.flags["chai_count"] = int(GameState.flags.get("chai_count", 0)) + 1
	GameState.apply_effects({"peace": 2, "network": 2})
	_friend("raju", 8)
	if served >= 12:
		_unlock("chai_master")
	if auto:
		print("  RUSH served %d, tips %d" % [served, tips])
	_open("Chai rush", "You served %d customers and made ₹%d in tips. Raju: \"Saheb, quit IT and join me!\"" % [served, tips], [["Back to the city", func():
		_close()
		_advance()]])


# ================================================================ 3. friends and surprises

func _friend(id: String, d: int) -> void:
	var fr: Dictionary = GameState.flags["friends3d"]
	if not fr.has(id):
		return
	var before := _hearts(id)
	fr[id]["pts"] = clampi(int(fr[id]["pts"]) + d, 0, 100)
	fr[id]["last"] = day
	fr[id]["met"] = true
	if _hearts(id) > before:
		_toast("♥ %s likes you more (%d/5)" % [FRIEND_INFO[id][0], _hearts(id)])
		if _hearts(id) >= 5:
			_unlock("best_friend")


func _hearts(id: String) -> int:
	var fr: Dictionary = GameState.flags["friends3d"]
	return clampi(int(fr[id]["pts"]) / 20, 0, 5) if fr.has(id) else 0


func _heart_text(id: String) -> String:
	return "♥".repeat(_hearts(id)) + "♡".repeat(5 - _hearts(id))


func _talked_today(id: String) -> bool:
	var fr: Dictionary = GameState.flags["friends3d"]
	return int(fr[id]["last"]) == day and bool(fr[id]["met"])


## Friends remember what you did and what you told them.
func _friend_line(id: String) -> String:
	var fl := GameState.flags
	var fr: Dictionary = fl["friends3d"]
	var drifted := bool(fr[id]["met"]) and day - int(fr[id]["last"]) > 3
	match id:
		"rohan":
			if drifted:
				return "Bhai, where have you been? Office has eaten you alive."
			if fl.has("beat_rohan"):
				fl.erase("beat_rohan")
				return "Still can't believe how you batted at the nets. Rematch?"
			if fl.has("masters_prep"):
				return "GRE words of the day: 'ubiquitous'. Like chai in Pune."
			if fl.has("mba_prep"):
				return "How's CAT prep going? I'm sticking to cricket."
			return "Yaar, the PG food is killing me. Football this evening?"
		"meera":
			if fl.has("product_company") and not fl.has("c_probation_done"):
				return "Probation review is coming. Don't stress, just ship things."
			if fl.has("night_shift"):
				return "Night shift life! You look like a panda."
			if fl.has("relationship"):
				return "Did you call your partner today? Don't be that person."
			return "The build broke again. Same time tomorrow, same pain."
		"raju":
			if int(fl.get("chai_count", 0)) >= 3:
				return "My best helper! Evening rush starts at 6, come na."
			if surprise == "rain":
				return "Barish mein chai! Today it tastes double."
			return "Cutting chai, ₹20. Extra adrak for you?"
	return "Hey!"


func _pick_surprise() -> void:
	surprise = ""
	if day == 0:
		return
	var r := randf()
	if day % 7 >= 5 and r < 0.4:
		surprise = "festival"
		_make_procession()
		_toast("Dhol beats from the main road: a Ganpati procession today!", 4.0)
	elif r < 0.55:
		surprise = "rain"
		_make_rain()
		_toast("Monsoon rain! The turf is muddy, Rohan is at the chai stall.", 4.0)
	elif not dog_follow and r < 0.85:
		surprise = "dog"
		_make_dog()
		_toast("A stray dog is hanging around Raju's chai stall...", 3.5)


func _make_rain() -> void:
	if rain:
		return
	rain = CPUParticles3D.new()
	rain.amount = 1500
	rain.lifetime = 1.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(18, 0.5, 18)
	rain.direction = Vector3(0, -1, 0)
	rain.spread = 3.0
	rain.gravity = Vector3(0, -30, 0)
	rain.initial_velocity_min = 14.0
	rain.initial_velocity_max = 18.0
	var m := BoxMesh.new()
	m.size = Vector3(0.03, 0.5, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	rain.mesh = m
	rain.position = Vector3(0, 14, 0)
	player.add_child(rain)


func _make_dog() -> void:
	if dog:
		dog.position = Vector3(-11.5, 0.15, -12.5)
		return
	dog = Node3D.new()
	var body := _box(Vector3(0.9, 0.4, 0.35), Vector3(0, 0.5, 0), "b07548", false, dog)
	body.name = "Body"
	_box(Vector3(0.35, 0.32, 0.3), Vector3(0.55, 0.75, 0), "9a6238", false, dog)
	_box(Vector3(0.12, 0.14, 0.08), Vector3(0.55, 0.96, 0.1), "6b4428", false, dog)
	_box(Vector3(0.12, 0.14, 0.08), Vector3(0.55, 0.96, -0.1), "6b4428", false, dog)
	_box(Vector3(0.1, 0.1, 0.1), Vector3(0.75, 0.72, 0), "2b2220", false, dog)
	var tail := _box(Vector3(0.3, 0.08, 0.08), Vector3(-0.55, 0.75, 0), "9a6238", false, dog)
	tail.name = "Tail"
	tail.rotation.z = 0.6
	for lx in [-0.3, 0.3]:
		for lz in [-0.12, 0.12]:
			_box(Vector3(0.1, 0.32, 0.1), Vector3(lx, 0.16, lz), "6b4428", false, dog)
	var tag := Label3D.new()
	tag.name = "Tag"
	tag.text = "Stray dog"
	tag.font_size = 56
	tag.pixel_size = 0.006
	tag.outline_size = 12
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 1.4, 0)
	_tag3d(tag, 2)
	dog.add_child(tag)
	dog.position = Vector3(-11.5, 0.15, -12.5)
	add_child(dog)
	interactables.append({"id": "dog", "node": dog, "label": "Pet the dog", "radius": 2.0, "kind": "door"})


func _feed_dog() -> void:
	if not _spend(10):
		return
	var fed := int(GameState.flags.get("dog_fed", 0)) + 1
	GameState.flags["dog_fed"] = fed
	GameState.apply_effects({"peace": 2})
	if fed >= 3:
		dog_follow = true
		(dog.get_node("Tag") as Label3D).text = "Bhidu"
		_unlock("bhidu")
		_toast("The dog follows you everywhere now. You name him Bhidu.", 4.0)
	else:
		_toast("The dog wags its tail. (%d/3 visits)" % fed)
	_refresh_hud()


func _make_procession() -> void:
	if procession:
		return
	procession = Node3D.new()
	var skins := ["skin_man.png", "skin_woman.png", "skin_manAlternative.png", "skin_womanAlternative.png", "skin_adventurer.png", "skin_man.png", "skin_woman.png", "skin_manAlternative.png"]
	for i in skins.size():
		var ch := _character(skins[i])
		ch.position = Vector3(-i * 1.3, 0.1, (i % 2) * 1.2 - 0.6)
		ch.rotation.y = PI / 2.0
		ch.set_meta("dancer", true)
		procession.add_child(ch)
	var banner := Label3D.new()
	banner.text = "Ganpati Bappa Morya!"
	banner.font_size = 160
	banner.pixel_size = 0.008
	banner.outline_size = 24
	_tag3d(banner, 1)
	banner.modulate = Color("f2a65a")
	banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	banner.position = Vector3(-4, 3.2, 0)
	procession.add_child(banner)
	_box(Vector3(1.2, 1.4, 1.0), Vector3(1.6, 0.8, 0), "f2a65a", false, procession)
	procession.position = Vector3(-30, 0.1, 1.6)
	add_child(procession)
	interactables.append({"id": "procession", "node": procession, "label": "Join the Ganpati procession", "radius": 5.0, "kind": "door"})


func _boss_call() -> void:
	if day % 7 >= 5 or not GameState.flags.has("employed") or randf() > 0.35:
		return
	_toast("Phone ringing... Vikram (manager)", 2.0)
	_open("Vikram · phone call, 9:40 pm", "The client found a bug in today's release. Can you log in and fix it now, or first thing tomorrow?", [
		["FIX IT NOW · log in and fix it  Career↑ Health↓", func():
			GameState.apply_effects({"career": 3, "health": -2, "peace": -1})
			_toast("$ life.hotfix  ·  fixed at 11:30 pm. Vikram: \"Life saver.\"")
			_close()
			_refresh_hud()],
		["PUT OFF · tomorrow morning, I'm off the clock  Peace↑", func():
			GameState.apply_effects({"career": -1, "peace": 2})
			_toast("$ life.stash  ·  reminder set for 9 am")
			_close()
			_refresh_hud()]])


# ================================================================ 4. answers come back

func _record_flag_days(flags: Array) -> void:
	var fd: Dictionary = GameState.flags["flag_day"]
	for f in flags:
		if not fd.has(f):
			fd[f] = day


func _check_consequences() -> void:
	if dialog.visible or minigame != "":
		return
	var done: Array = GameState.flags["conseq_done"]
	var fd: Dictionary = GameState.flags["flag_day"]
	for c in consequences:
		var cd: Dictionary = c
		if done.has(cd["id"]) or not fd.has(cd["flag"]):
			continue
		if cd.get("only_nri", false) and not _nri():
			continue
		if day >= int(fd[cd["flag"]]) + int(cd["after_days"]):
			_deliver(cd)
			return


func _deliver(c: Dictionary) -> void:
	var opts: Array = []
	for o in c["options"]:
		var od: Dictionary = o
		var ok := true
		for req in od.get("requires", []):
			if not GameState.flags.has(req):
				ok = false
		if ok:
			opts.append([String(od["label"]), _consequence_pick.bind(c, od)])
	_toast("Your earlier choice is back...", 2.0)
	_open(String(c["title"]), String(c["text"]), opts)


func _consequence_pick(c: Dictionary, o: Dictionary) -> void:
	(GameState.flags["conseq_done"] as Array).append(c["id"])
	GameState.flags[String(c["id"]) + "_done"] = true
	var effects: Dictionary = o.get("effects", {})
	var reply := String(o.get("reply", ""))
	if o.has("check"):
		for k in o["check"]:
			if int(GameState.meters.get(k, 0)) < int(o["check"][k]):
				effects = o.get("fail_effects", {})
				reply = String(o.get("fail_reply", reply))
	var parts := GameState.apply_effects(effects)
	if o.has("wallet"):
		wallet += float(o["wallet"])
	for k in o.get("profile", {}):
		GameState.profile[k] = o["profile"][k]
	if o.has("nre"):
		_money()["nre"] = float(_money()["nre"]) + float(o["nre"])
	if o.get("nri_accounts", false):
		_open_nri_accounts()
	if o.get("abroad_choice", false):
		_abroad_choice.call_deferred("Vikram's offer stands. TechNova has teams in five countries.")
	for f in o.get("flags", []):
		GameState.flags[f] = true
	_record_flag_days(o.get("flags", []))
	GameState.commit(String(o["label"]).to_lower())
	_close()
	_toast("%s   (%s)" % [reply, ", ".join(PackedStringArray(parts))], 5.0)
	if auto:
		print("  CONSEQUENCE %s -> %s %s" % [c["id"], o["label"], parts])
	_refresh_hud()
	_check_consequences.call_deferred()


# ================================================================ 5. collect and unlock

func _stamp(id: String) -> void:
	var st: Array = GameState.flags["stamps3d"]
	if st.has(id) or not STAMPS.has(id):
		return
	st.append(id)
	_toast("New Pune stamp: %s  (%d/%d)" % [STAMPS[id], st.size(), STAMPS.size()])
	if st.size() >= STAMPS.size():
		_unlock("explorer")


func _unlock(key: String) -> void:
	var a: Array = GameState.flags["ach3d"]
	if a.has(key):
		return
	a.append(key)
	Sfx.play("confirm")
	var badge := _ui_panel(Vector2(440, 150), Vector2(400, 66), "1a2a1f", "7ee0a1")
	var l1 := _label("ACHIEVEMENT UNLOCKED", 11, "7ee0a1", true)
	l1.position = Vector2(18, 10)
	badge.add_child(l1)
	var l2 := _label(String(ACH[key]), 18, "e8ecf4", true)
	l2.position = Vector2(18, 28)
	badge.add_child(l2)
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(badge, "modulate:a", 0.0, 0.5)
	tw.tween_callback(badge.queue_free)
	if auto:
		print("  ACHIEVEMENT %s" % key)


func _bike_stall(o: Vector3) -> void:
	_box(Vector3(4, 0.2, 2.6), o + Vector3(0, 2.6, 0), "3fb950", false)
	for x in [-1.9, 1.9]:
		_box(Vector3(0.12, 2.6, 0.12), o + Vector3(x, 1.3, 1.2), "4a3a2a", false)
	_sign("Sunny's Used Bikes", o + Vector3(0, 3.2, 1.0), 0.0, "7ee0a1", 130)
	for i in 2:
		var b := _make_bike()
		b.position = o + Vector3(-1 + i * 2.0, 0.1, 0)
		b.rotation.y = PI / 2.0
		add_child(b)
	interactables.append({"id": "bikes", "pos": o + Vector3(0, 0, 1.8), "label": "Sunny's Used Bikes", "radius": 2.8, "kind": "door"})


func _make_bike() -> Node3D:
	var b := Node3D.new()
	for z in [-0.55, 0.55]:
		var w := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22
		tm.outer_radius = 0.32
		w.mesh = tm
		w.material_override = _mat("1b1b1b")
		w.rotation.z = PI / 2.0
		w.position = Vector3(0, 0.32, z)
		b.add_child(w)
	_box(Vector3(0.12, 0.12, 1.1), Vector3(0, 0.55, 0), "b62324", false, b)
	_box(Vector3(0.3, 0.28, 0.5), Vector3(0, 0.7, -0.05), "b62324", false, b)
	_box(Vector3(0.12, 0.45, 0.1), Vector3(0, 0.8, 0.5), "4a4f5a", false, b)
	_box(Vector3(0.6, 0.06, 0.06), Vector3(0, 1.02, 0.5), "4a4f5a", false, b)
	_box(Vector3(0.28, 0.08, 0.5), Vector3(0, 0.86, -0.2), "1b1b1b", false, b)
	return b


func _buy_bike() -> void:
	if not _spend(12000):
		return
	bike = true
	bike_node = _make_bike()
	bike_node.visible = false
	player.add_child(bike_node)
	GameState.apply_effects({"peace": 3, "money": -5})
	_unlock("bike")
	_close()
	_toast("You bought a second-hand Splendor! Press B to ride it.", 4.0)
	_refresh_hud()


func _toggle_bike() -> void:
	if not bike:
		return
	riding = not riding
	bike_node.visible = riding
	player_body.position.y = 0.55 if riding else 0.0
	_toast("Riding your bike (fast!)" if riding else "Parked the bike", 1.5)


func _toggle_journal() -> void:
	if journal and is_instance_valid(journal):
		journal.queue_free()
		journal = null
		_side_panels(true)
		return
	_side_panels(false)
	journal = _ui_panel(Vector2(190, 60), Vector2(900, 660), "0f1420", "c9a8ff")
	var y := 20
	var add := func(t: String, sz: int, c: String, b: bool, x: int, yy: int):
		var l := _label(t, sz, c, b)
		l.position = Vector2(x, yy)
		journal.add_child(l)
	add.call("JOURNAL · Day %d in Pune · wallet ₹%s · net worth ₹%s" % [day + 1, _num(wallet), _num(_net_worth())], 20, "e8ecf4", true, 28, y)
	add.call("Friends", 15, "f778ba", true, 28, 64)
	var fy := 90
	for id in FRIEND_INFO:
		add.call("%s  %s · %s" % [_heart_text(id), FRIEND_INFO[id][0], FRIEND_INFO[id][1]], 16, "e8ecf4", false, 28, fy)
		fy += 26
	var st: Array = GameState.flags["stamps3d"]
	add.call("Pune stamps %d/%d" % [st.size(), STAMPS.size()], 15, "c9a8ff", true, 470, 64)
	var sy := 90
	for id in STAMPS:
		add.call(("✔ " + String(STAMPS[id])) if st.has(id) else "·  ???", 14, "e8ecf4" if st.has(id) else "6e7681", false, 470, sy)
		sy += 22
	var p := GameState.profile
	add.call("Your choices", 15, "f2d58a", true, 28, 190)
	var lines := ["Room: ₹%s rent" % _num(float(p.get("rent", 0))), "Studied: %s" % (p.get("branch", "?") if _answered().has("hr_degree") else "not told anyone yet"), "Job: %s" % (("%s, %s company" % [p["role"], p.get("company_type", "")]) if p.has("role") and GameState.flags.has("employed") else "not yet"), "Sent home: ₹%s a month" % _num(float(p.get("sent_home", 0))), "Next step: %s" % p.get("higher_studies", "?"), "SIP: ₹%s a month" % _num(float(p.get("sip", 0)))]
	var ly := 216
	for line in lines:
		add.call(line, 14, "e8ecf4", false, 28, ly)
		ly += 22
	var ach: Array = GameState.flags["ach3d"]
	add.call("Achievements %d/%d" % [ach.size(), ACH.size()], 15, "7ee0a1", true, 28, 370)
	var ay := 396
	var col := 0
	for key in ACH:
		add.call(("★ " if ach.has(key) else "☆ ") + String(ACH[key]), 14, "e8ecf4" if ach.has(key) else "6e7681", false, 28 + col * 430, ay)
		col += 1
		if col == 2:
			col = 0
			ay += 24
	add.call("Tab to close", 12, "6e7681", false, 28, 628)


# ================================================================ 6. Money app (phone) · plan versus reality

const MONTHS := ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec", "Jan", "Feb", "Mar", "Apr", "May", "Jun"]
var fin: Dictionary = {}
var phone: Panel
var phone_tab := "month"


func _money() -> Dictionary:
	return GameState.flags["money3d"]


func _money_ready() -> void:
	var f := FileAccess.open("res://data/finance_india.json", FileAccess.READ)
	fin = JSON.parse_string(f.get_as_text())
	if not GameState.flags.has("money3d"):
		GameState.flags["money3d"] = {"stash": 0.0, "stash_monthly": 0.0, "invest": 0.0, "pf": 0.0, "mix": "growth", "month": 0, "emi_left": 0, "loan_left": 0, "history": [], "last": {}, "seen": []}


# Salary slip for one month: gross, PF, tax, in-hand.
func _slip() -> Dictionary:
	var gross := float(GameState.profile.get("salary", 0))
	var pf: float = round(gross * float(fin["epf"]["basic_share_of_ctc"]) * float(fin["epf"]["employee_rate"]))
	var tx: Dictionary = fin["tax_new_regime"]
	var taxable := gross * 12.0 - float(tx["standard_deduction"])
	var tax := 0.0
	if taxable > float(tx["rebate_limit"]):
		var lo := 0.0
		for s in tx["slabs"]:
			var hi := float(s[0])
			if taxable > lo:
				tax += (minf(taxable, hi) - lo) * float(s[1])
			lo = hi
		tax = round(tax * (1.0 + float(tx["cess"])) / 12.0)
	return {"gross": gross, "pf": pf, "tax": tax, "net": gross - pf - tax}


# Fixed monthly money going out, in order, as [label, amount, command].
func _outgoings() -> Array:
	var p := GameState.profile
	var m := _money()
	var gc: Dictionary = fin["game_costs"]
	var out: Array = []
	out.append(["Rent", float(p.get("rent", 0)), ""])
	out.append(["Food, travel and bills", float(p.get("living", 0)), ""])
	if int(m["emi_left"]) > 0:
		out.append(["Phone EMI (%d left)" % int(m["emi_left"]), float(p.get("emi_personal", 4000)), ""])
	if int(m["loan_left"]) > 0:
		out.append(["Personal loan EMI (%d left)" % int(m["loan_left"]), float(gc["loan_emi"]), ""])
	if float(p.get("classes", 0)) > 0:
		out.append(["Weekend classes", float(p["classes"]), ""])
	if p.get("health_insurance", false):
		out.append(["Health insurance", float(gc["insurance_monthly"]), ""])
	out.append(["Sent home", float(p.get("sent_home", 0)), "life.push india"])
	out.append(["Index fund SIP (%s)" % String(fin["mixes"][m["mix"]]["label"]), float(p.get("sip", 0)), "life.add"])
	out.append(["Emergency fund", float(m["stash_monthly"]), "life.stash"])
	return out


func _monthly_spend() -> float:
	var t := 0.0
	if _nri():
		for o in _outgoings_abroad():
			if String(o[2]) == "" or String(o[2]) == "life.push india":
				t += float(o[1]) * _here_fx()
		return t
	for o in _outgoings():
		if String(o[0]).begins_with("Rent") or String(o[0]).begins_with("Food") or String(o[0]).contains("EMI") or String(o[0]).begins_with("Sent"):
			t += float(o[1])
	return t


func _net_worth() -> float:
	var m := _money()
	return wallet + float(m["stash"]) + float(m["invest"]) + float(m["pf"]) + (_nri_worth() if not abroad.is_empty() else 0.0) + float(m.get("foreign_pension_inr", 0))


# Goals from the answers you gave in the city.
func _goals() -> Array:
	var f := GameState.flags
	var want: Array = ["emergency"]
	if f.has("goal_home"):
		want.append("home")
	if f.has("goal_abroad") and not f.has("nri") and not f.has("returned"):
		want.append("abroad")
	if f.has("masters_prep") or f.has("mba_prep"):
		want.append("upskill")
	if f.has("parents_depend"):
		want.append("parents")
	if f.has("relationship") or f.has("arranged_search"):
		want.append("wedding")
	var out: Array = []
	for g in fin["goals"]:
		if want.has(g["id"]):
			var amt := 6.0 * _monthly_spend() if g["id"] == "emergency" else float(g["default_amount"])
			out.append({"id": g["id"], "label": g["label"], "amount": amt, "years": int(g["default_years"])})
	return out


# Monthly saving needed to reach an amount in n years at a yearly rate.
func _pmt(amount: float, years: int, rate_pct: float) -> float:
	var i := rate_pct / 100.0 / 12.0
	var n := years * 12
	if i <= 0.0:
		return amount / n
	return amount * i / (pow(1.0 + i, n) - 1.0)


# Plan versus reality: needed per month against what you put away.
func _plan_vs_now() -> Dictionary:
	var m := _money()
	var rate := float(fin["mixes"][m["mix"]]["rate"])
	var need := 0.0
	var rows: Array = []
	var pot := float(m["invest"]) + float(m.get("nre", 0)) + float(m.get("fcnr_usd", 0)) * _fx("USD")
	var long_goals := 0
	for g in _goals():
		if g["id"] != "emergency":
			long_goals += 1
	for g in _goals():
		var have := (float(m["stash"]) + float(m.get("nro", 0)) + float(m.get("local_save", 0)) * (_here_fx() if _nri() else 0.0)) if g["id"] == "emergency" else (pot / maxf(1.0, long_goals))
		var left := maxf(0.0, float(g["amount"]) - have)
		var per := _pmt(left, int(g["years"]), float(fin["game_costs"]["savings_rate"]) if g["id"] == "emergency" else rate)
		need += per
		rows.append({"label": g["label"], "amount": g["amount"], "have": have, "per": per, "years": g["years"]})
	var doing := float(GameState.profile.get("sip", 0)) + float(m["stash_monthly"])
	if _nri():
		doing = (float(GameState.profile.get("sip", 0)) if GameState.flags.has("nre_open") else 0.0) + float(m["nre_monthly"]) + float(m["stash_monthly"]) * _here_fx()
	return {"need": need, "doing": doing, "rows": rows}


# Month end (every Saturday in the city): salary in, everything else out.
func _month_end() -> void:
	if _nri():
		_month_end_abroad()
		return
	var m := _money()
	var gc: Dictionary = fin["game_costs"]
	if float(GameState.profile.get("savings", 0)) > 0:
		m["stash"] = float(m["stash"]) + float(GameState.profile["savings"])
		GameState.profile["savings"] = 0
	var seen: Array = m["seen"]
	if GameState.flags.has("phone_emi") and not seen.has("phone_emi"):
		seen.append("phone_emi")
		m["emi_left"] = int(gc["phone_emi_months"])
	if GameState.flags.has("personal_loan") and not seen.has("personal_loan"):
		seen.append("personal_loan")
		m["loan_left"] = int(gc["loan_months"])
	if GameState.flags.has("sip_sold"):
		GameState.profile["sip"] = 0
	var slip := _slip()
	if slip["gross"] <= 0:
		return
	var outs := _outgoings()
	var total := 0.0
	for o in outs:
		total += float(o[1])
	var left := float(slip["net"]) - total
	# grow what you already have, then add this month's money
	var mix := String(m["mix"])
	var vol := float(gc["volatility"][mix])
	var ret := float(fin["mixes"][mix]["rate"]) / 1200.0 + randf_range(-vol, vol)
	var inv_before := float(m["invest"])
	m["invest"] = round(inv_before * (1.0 + ret) + float(GameState.profile.get("sip", 0)))
	m["stash"] = round(float(m["stash"]) * (1.0 + float(gc["savings_rate"]) / 1200.0) + float(m["stash_monthly"]))
	m["pf"] = round(float(m["pf"]) * (1.0 + float(fin["rates"]["epf"]) / 1200.0) + float(slip["pf"]) * 2.0)
	if int(m["emi_left"]) > 0:
		m["emi_left"] = int(m["emi_left"]) - 1
	if int(m["loan_left"]) > 0:
		m["loan_left"] = int(m["loan_left"]) - 1
	wallet += left
	var note := ""
	if wallet < 0:
		var take := minf(float(m["stash"]), -wallet)
		m["stash"] = float(m["stash"]) - take
		wallet += take
		note = " Short this month: ₹%s taken from your emergency fund." % _num(take)
		GameState.apply_effects({"money": -3, "peace": -2})
		if wallet < 0:
			note = " Overdrawn! Cut your SIP or what you send home."
			GameState.apply_effects({"peace": -3})
	m["month"] = int(m["month"]) + 1
	m["last"] = {"slip": slip, "outs": outs, "left": left, "ret": ret, "month": int(m["month"])}
	var hist: Array = m["history"]
	hist.append({"month": int(m["month"]), "worth": _net_worth(), "wallet": wallet, "stash": m["stash"], "invest": m["invest"], "pf": m["pf"]})
	Sfx.play("confirm")
	if auto:
		print("  MONTH %d in-hand %s left %s worth %s" % [int(m["month"]), slip["net"], left, _num(_net_worth())])
	_toast("Month end! Salary ₹%s in; ₹%s left to spend after bills.%s  Press M to open your Money app." % [_num(slip["net"]), _num(left), note], 5.0)
	var e := 6.0 * _monthly_spend()
	if e > 0 and float(m["stash"]) >= e:
		_unlock("rainy_day")
	if _net_worth() >= 100000:
		_unlock("first_lakh")
	if int(m["month"]) % 3 == 0:
		_review.call_deferred()
	_refresh_hud()


# life.review: every 3 months, compare the plan with what really happened.
func _review() -> void:
	if dialog.visible or minigame != "":
		return
	var pv := _plan_vs_now()
	var gap := float(pv["doing"]) - float(pv["need"])
	var txt := "life.diff plan..now\nYour goals need about ₹%s a month. You are putting away ₹%s a month (SIP + emergency fund)." % [_num(round(pv["need"])), _num(pv["doing"])]
	if gap >= 0:
		txt += "\nYou are ahead of plan by ₹%s a month. Nice." % _num(round(gap))
		GameState.apply_effects({"peace": 3, "money": 2})
	else:
		txt += "\nYou are behind by ₹%s a month. What do you want to change?" % _num(round(-gap))
	var opts: Array = []
	opts.append(["Raise the SIP by ₹2,000 (life.add)", func():
		GameState.profile["sip"] = float(GameState.profile.get("sip", 0)) + 2000
		GameState.flags["sip_started"] = true
		GameState.apply_effects({"money": 3, "peace": -1})
		_close()
		_toast("SIP is now ₹%s a month." % _num(float(GameState.profile["sip"])))])
	opts.append(["Put ₹2,000 a month into the emergency fund (life.stash)", func():
		_money()["stash_monthly"] = float(_money()["stash_monthly"]) + (round(2000.0 / _here_fx() / 10.0) * 10.0 if _nri() else 2000.0)
		GameState.apply_effects({"peace": 2})
		_close()
		_toast("Emergency fund: %s a month." % (_lc(float(_money()["stash_monthly"])) if _nri() else "₹" + _num(float(_money()["stash_monthly"]))))])
	var spare := wallet - 15000.0
	if spare >= 5000:
		var amt: float = floor(spare / 1000.0) * 1000.0
		opts.append(["Move ₹%s of spare cash into investments" % _num(amt), func():
			wallet -= amt
			_money()["invest"] = float(_money()["invest"]) + amt
			GameState.apply_effects({"money": 4})
			_close()
			_refresh_hud()
			_toast("₹%s is now invested. Cash in hand: ₹%s." % [_num(amt), _num(wallet)])])
	opts.append(["Keep the plan as it is", _close])
	_open("Mentor Rao · 3-month money review", txt, opts)


func _toggle_phone() -> void:
	if phone and is_instance_valid(phone):
		phone.queue_free()
		phone = null
		_side_panels(true)
		if dialog.visible == false and minigame == "":
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_draw_phone()


func _draw_phone() -> void:
	if phone and is_instance_valid(phone):
		phone.queue_free()
	_side_panels(false)
	phone = _ui_panel(Vector2(800, 16), Vector2(440, 772), "0d1117", "58a6ff")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var m := _money()
	var head := _label("₹ Money · %s %s%s" % [MONTHS[int(m["month"]) % 12], "· month %d" % int(m["month"]) if int(m["month"]) > 0 else "· first month", (" · " + String(_cty()["city"])) if _nri() else ""], 18, "e8ecf4", true)
	head.position = Vector2(22, 16)
	phone.add_child(head)
	var nw := _label("Net worth ₹%s   ·   wallet ₹%s" % [_num(_net_worth()), _num(wallet)], 14, "7ee0a1", false)
	nw.position = Vector2(22, 46)
	phone.add_child(nw)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(18, 76)
	phone.add_child(tabs)
	var tablist: Array = [["month", "This month"], ["goals", "Goals"], ["log", "History"]]
	if _nri() or GameState.flags.has("returned"):
		tablist.append(["india", "India 🇮🇳" if _nri() else "NRI"])
	for t in tablist:
		var b := _ui_btn(("● " if phone_tab == t[0] else "") + String(t[1]), 15)
		var id: String = t[0]
		b.pressed.connect(func():
			phone_tab = id
			Sfx.play("click")
			_draw_phone())
		tabs.add_child(b)
	var body := VBoxContainer.new()
	body.position = Vector2(22, 120)
	body.size = Vector2(396, 560)
	body.add_theme_constant_override("separation", 5)
	phone.add_child(body)
	match phone_tab:
		"month":
			if _nri():
				_phone_month_abroad(body)
			else:
				_phone_month(body)
		"india":
			_phone_india(body)
		"goals":
			_phone_goals(body)
		"log":
			_phone_log(body)
	var foot := _label("M to close · numbers are illustrative, not financial advice", 11, "6e7681", false)
	foot.position = Vector2(22, 748)
	phone.add_child(foot)


func _row(body: Control, left: String, right: String, c := "e8ecf4", sz := 14, cmd := "") -> HBoxContainer:
	var h := HBoxContainer.new()
	var a := _label(left, sz, c, false)
	a.custom_minimum_size.x = 250 if cmd == "" else 190
	h.add_child(a)
	if cmd != "":
		var k := _label(cmd, 11, "8b949e", false)
		k.custom_minimum_size.x = 60
		h.add_child(k)
	var b := _label(right, sz, c, true)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.custom_minimum_size.x = 130 if cmd == "" else 0
	h.add_child(b)
	body.add_child(h)
	return h


func _stepper(h: HBoxContainer, get_v: Callable, set_v: Callable, step := 1000) -> void:
	for d in [-step, step]:
		var b := _ui_btn("−" if d < 0 else "+", 14)
		b.custom_minimum_size = Vector2(30, 24)
		var dd: int = d
		b.pressed.connect(func():
			set_v.call(maxf(0.0, float(get_v.call()) + dd))
			Sfx.play("click")
			_draw_phone())
		h.add_child(b)


func _phone_month(body: VBoxContainer) -> void:
	var slip := _slip()
	if slip["gross"] <= 0:
		_row(body, "No salary yet.", "", "f2d58a")
		_row(body, "Talk to HR at TechNova IT Park to get a job.", "", "8b949e", 13)
		_row(body, "Wallet (from home)", "₹" + _num(wallet))
		return
	_row(body, "SALARY SLIP (every month, paid Saturday)", "", "58a6ff", 12)
	_row(body, "Gross salary", "₹" + _num(slip["gross"]))
	_row(body, "Provident fund (EPF, 12% of basic)", "−₹" + _num(slip["pf"]), "8b949e")
	_row(body, "Income tax (new regime)", "−₹" + _num(slip["tax"]) if slip["tax"] > 0 else "₹0 (under ₹12 lakh)", "8b949e")
	_row(body, "In hand", "₹" + _num(slip["net"]), "7ee0a1")
	_row(body, "", "")
	_row(body, "WHERE IT GOES  (− / + to change)", "", "58a6ff", 12)
	var total := 0.0
	var p := GameState.profile
	var m := _money()
	for o in _outgoings():
		total += float(o[1])
		var cmd := String(o[2])
		var h := _row(body, String(o[0]), "₹" + _num(float(o[1])), "e8ecf4", 13, cmd)
		match cmd:
			"life.add":
				_stepper(h, func(): return float(p.get("sip", 0)), func(v): p["sip"] = v)
			"life.push india":
				_stepper(h, func(): return float(p.get("sent_home", 0)), func(v): p["sent_home"] = v)
			"life.stash":
				_stepper(h, func(): return float(m["stash_monthly"]), func(v): m["stash_monthly"] = v)
	var left := float(slip["net"]) - total
	_row(body, "Left to spend in the city", "₹" + _num(left), "7ee0a1" if left >= 3000 else "ff7b72", 15)
	_row(body, "", "")
	_row(body, "INVESTMENT MIX  (life.branch)", "", "58a6ff", 12)
	var mixes := HBoxContainer.new()
	for k in ["safe", "balanced", "growth"]:
		var b := _ui_btn(("● " if m["mix"] == k else "") + String(fin["mixes"][k]["label"]), 13)
		var kk: String = k
		b.pressed.connect(func():
			m["mix"] = kk
			Sfx.play("click")
			_draw_phone())
		mixes.add_child(b)
	body.add_child(mixes)
	var mx: Dictionary = fin["mixes"][m["mix"]]
	var ml := _label("%s · about %s%% a year · %s" % [mx["detail"], str(mx["rate"]), mx["risk"]], 11, "8b949e", false)
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ml.custom_minimum_size = Vector2(390, 0)
	body.add_child(ml)
	_row(body, "", "")
	_row(body, "SAVED SO FAR", "", "58a6ff", 12)
	_row(body, "Investments (%s)" % String(mx["label"]), "₹" + _num(float(m["invest"])))
	_row(body, "Emergency fund", "₹" + _num(float(m["stash"])))
	_row(body, "EPF (you + employer)", "₹" + _num(float(m["pf"])))


func _phone_goals(body: VBoxContainer) -> void:
	var pv := _plan_vs_now()
	_row(body, "life.diff plan..now", "", "8b949e", 12)
	for r in pv["rows"]:
		_row(body, String(r["label"]), "", "e8ecf4", 14)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(390, 10)
		bar.max_value = maxf(1.0, float(r["amount"]))
		bar.value = minf(float(r["have"]), float(r["amount"]))
		body.add_child(bar)
		_row(body, "₹%s of ₹%s · in %d yrs" % [_num(round(r["have"])), _num(round(r["amount"])), int(r["years"])], "₹%s/mo" % _num(round(r["per"])), "8b949e", 12)
	_row(body, "", "")
	var gap := float(pv["doing"]) - float(pv["need"])
	_row(body, "Plan needs", "₹%s a month" % _num(round(pv["need"])))
	_row(body, "You put away", "₹%s a month" % _num(pv["doing"]))
	_row(body, "Ahead of plan" if gap >= 0 else "Behind plan", "₹%s a month" % _num(round(absf(gap))), "7ee0a1" if gap >= 0 else "ff7b72", 15)
	if pv["rows"].size() <= 1:
		_row(body, "More goals appear as you answer people in the city", "", "8b949e", 12)
		_row(body, "(a home, studies, parents, a wedding, moving abroad).", "", "8b949e", 12)


func _phone_log(body: VBoxContainer) -> void:
	var hist: Array = _money()["history"]
	_row(body, "life.log --money", "", "8b949e", 12)
	if hist.is_empty():
		_row(body, "Your first month ends on Saturday.", "", "e8ecf4")
		return
	var top := 1.0
	for h in hist:
		top = maxf(top, float(h["worth"]))
	var chart := Control.new()
	chart.custom_minimum_size = Vector2(390, 180)
	body.add_child(chart)
	var shown := hist.slice(maxi(0, hist.size() - 12))
	var w := 390.0 / maxf(6.0, shown.size())
	for i in shown.size():
		var v := maxf(0.0, float(shown[i]["worth"]))
		var hgt := 160.0 * v / top
		var r := ColorRect.new()
		r.color = Color("58a6ff") if i < shown.size() - 1 else Color("7ee0a1")
		r.position = Vector2(i * w + 4, 165 - hgt)
		r.size = Vector2(w - 8, hgt)
		chart.add_child(r)
		var l := _label(MONTHS[(int(shown[i]["month"]) - 1) % 12], 10, "8b949e", false)
		l.position = Vector2(i * w + 4, 166)
		chart.add_child(l)
	_row(body, "", "")
	for h in shown.slice(maxi(0, shown.size() - 6)):
		_row(body, "Month %d · %s" % [int(h["month"]), MONTHS[(int(h["month"]) - 1) % 12]], "₹" + _num(float(h["worth"])), "e8ecf4", 13)
	var last: Dictionary = _money()["last"]
	if not last.is_empty():
		var pct := float(last["ret"]) * 100.0
		_row(body, "Investments last month", "%s%.1f%%" % ["+" if pct >= 0 else "", pct], "7ee0a1" if pct >= 0 else "ff7b72", 13)


# ================================================================ 7. Working abroad (NRI) · life.checkout <country> · life.remote add

var abroad: Dictionary = {}
var force_abroad := false


func _nri() -> bool:
	return bool(_money().get("nri", false))


func _cty() -> Dictionary:
	return abroad["countries"].get(String(_money().get("country", "")), {})


func _fx(cur: String) -> float:
	var fx: Dictionary = _money()["fx"]
	return float(fx.get(cur, fin["fx_to_inr"].get(cur, 1.0)))


func _here_fx() -> float:
	return _fx(String(_cty().get("currency", "INR")))


func _lc(v: float) -> String:
	return String(_cty().get("symbol", "₹")) + _num(round(v))


func _nri_ready() -> void:
	var f := FileAccess.open("res://data/abroad.json", FileAccess.READ)
	abroad = JSON.parse_string(f.get_as_text())
	var m := _money()
	for k in ["nre", "nro", "fcnr_usd", "nre_monthly", "local_save", "local_pension", "months_abroad", "fx_start"]:
		if not m.has(k):
			m[k] = 0.0
	if not m.has("fx"):
		m["fx"] = (fin["fx_to_inr"] as Dictionary).duplicate()
	if not m.has("nri"):
		m["nri"] = false
		m["country"] = ""
	force_abroad = OS.get_cmdline_user_args().has("--abroad")


func _tax_slabs(income: float, slabs: Array) -> float:
	var lo := 0.0
	var t := 0.0
	for s in slabs:
		var hi := float(s[0])
		if income > lo:
			t += (minf(income, hi) - lo) * float(s[1])
		lo = hi
	return t


# Monthly salary slip in local currency.
func _slip_abroad() -> Dictionary:
	var c := _cty()
	var gross := float(GameState.profile.get("salary_local", c["salary"]))
	var y := gross * 12.0
	var pen: Dictionary = c["pension"]
	var pension := gross * float(pen["employee"])
	var tax := 0.0
	var social := 0.0
	match String(c["tax"]["type"]):
		"slabs":
			tax = _tax_slabs(y - float(c["tax"]["deduction"]) - (pension * 12.0 if String(c["currency"]) == "SGD" else 0.0), c["tax"]["slabs"])
			if String(c["currency"]) == "EUR":
				social = pension
				pension = gross * 0.093
				social -= pension
				tax = _tax_slabs(y - float(c["tax"]["deduction"]) - (social + pension) * 12.0 * 0.6, c["tax"]["slabs"])
		"us":
			var u: Dictionary = abroad["us_tax"]
			tax = _tax_slabs(y - float(u["deduction"]) - pension * 12.0, u["slabs"])
			social = y * float(u["fica"])
		"uk":
			var k: Dictionary = abroad["uk_tax"]
			tax = _tax_slabs(maxf(0.0, y - float(k["allowance"])), k["slabs"])
			social = (clampf(y, float(k["ni_pt"]), float(k["ni_uel"])) - float(k["ni_pt"])) * float(k["ni_main"]) + maxf(0.0, y - float(k["ni_uel"])) * float(k["ni_upper"])
	tax = round(tax / 12.0)
	social = round(social / 12.0)
	pension = round(pension)
	return {"gross": gross, "tax": tax, "social": social, "pension": pension, "net": gross - tax - social - pension, "employer": round(gross * float(pen["employer"]))}


# Monthly money going out while abroad, as [label, local amount, command, rupees or -1].
func _outgoings_abroad() -> Array:
	var c := _cty()
	var p := GameState.profile
	var m := _money()
	var fx := _here_fx()
	var out: Array = []
	out.append(["Rent in %s" % c["city"], float(c["rent"]), "", -1.0])
	out.append(["Food, travel and bills", float(c["living"]), "", -1.0])
	if int(m["emi_left"]) > 0:
		out.append(["Phone EMI in India (%d left)" % int(m["emi_left"]), float(p.get("emi_personal", 4000)) / fx, "", float(p.get("emi_personal", 4000))])
	if int(m["loan_left"]) > 0:
		out.append(["Personal loan EMI (%d left)" % int(m["loan_left"]), float(fin["game_costs"]["loan_emi"]) / fx, "", float(fin["game_costs"]["loan_emi"])])
	out.append(["Sent home to parents", float(p.get("sent_home", 0)) / fx, "life.push india", float(p.get("sent_home", 0))])
	out.append(["Into your NRE account", float(m["nre_monthly"]) / fx, "life.push nre", float(m["nre_monthly"])])
	var sip := float(p.get("sip", 0)) if GameState.flags.has("nre_open") else 0.0
	out.append(["India index fund SIP%s" % ("" if GameState.flags.has("nre_open") else " (paused: KYC)"), sip / fx, "life.add", sip])
	out.append(["Emergency fund here", float(m["stash_monthly"]), "life.stash", -1.0])
	return out


func _nri_worth() -> float:
	var m := _money()
	return float(m["nre"]) + float(m["nro"]) + float(m["fcnr_usd"]) * _fx("USD") + (float(m["local_save"]) + float(m["local_pension"])) * _here_fx()


func _month_end_abroad() -> void:
	var m := _money()
	var ind: Dictionary = abroad["india"]
	var c := _cty()
	var fx: Dictionary = m["fx"]
	for cur in fx:
		if cur != "INR" and not String(cur).begins_with("_"):
			fx[cur] = float(fx[cur]) * (1.0 + float(ind["rupee_drift_per_year"]) / 12.0 + randf_range(-0.008, 0.008))
	var hf := _here_fx()
	var slip := _slip_abroad()
	var outs := _outgoings_abroad()
	var total := 0.0
	for o in outs:
		total += float(o[1])
	var left := float(slip["net"]) - total
	var mix := String(m["mix"])
	var gc: Dictionary = fin["game_costs"]
	var ret := float(fin["mixes"][mix]["rate"]) / 1200.0 + randf_range(-float(gc["volatility"][mix]), float(gc["volatility"][mix]))
	var sip := float(GameState.profile.get("sip", 0)) if GameState.flags.has("nre_open") else 0.0
	m["invest"] = round(float(m["invest"]) * (1.0 + ret) + sip)
	m["nre"] = round(float(m["nre"]) * (1.0 + float(ind["nre_rate"]) / 1200.0) + float(m["nre_monthly"]))
	m["nro"] = round(float(m["nro"]) * (1.0 + float(ind["nro_rate"]) * (1.0 - float(ind["nro_tds"])) / 1200.0))
	m["fcnr_usd"] = float(m["fcnr_usd"]) * (1.0 + float(ind["fcnr_rate"]) / 1200.0)
	m["local_save"] = round(float(m["local_save"]) * 1.0025 + float(m["stash_monthly"]))
	m["local_pension"] = round(float(m["local_pension"]) * 1.004 + float(slip["pension"]) + float(slip["employer"]))
	if String(c["currency"]) == "EUR":
		m["local_pension"] = float(m["local_pension"]) + float(slip["pension"])
	for k in ["emi_left", "loan_left"]:
		if int(m[k]) > 0:
			m[k] = int(m[k]) - 1
	wallet += left * hf
	var note := ""
	if wallet < 0:
		var take := minf(float(m["local_save"]) * hf, -wallet)
		m["local_save"] = float(m["local_save"]) - take / hf
		wallet += take
		note = " Short this month: %s taken from your emergency fund." % _lc(take / hf)
		GameState.apply_effects({"money": -3, "peace": -2})
	m["months_abroad"] = float(m["months_abroad"]) + 1.0
	m["month"] = int(m["month"]) + 1
	m["last"] = {"slip": slip, "outs": outs, "left": left, "ret": ret, "month": int(m["month"])}
	(m["history"] as Array).append({"month": int(m["month"]), "worth": _net_worth(), "wallet": wallet, "stash": m["stash"], "invest": m["invest"], "pf": m["pf"]})
	Sfx.play("confirm")
	if auto:
		print("  MONTH %d abroad %s net %s left %s fx %.2f nre %s worth %s" % [int(m["month"]), c["label"], slip["net"], round(left), hf, _num(float(m["nre"])), _num(_net_worth())])
	_toast("Month end in %s! Salary %s in; %s (₹%s) left after bills.%s  Press M." % [c["city"], _lc(slip["net"]), _lc(left), _num(round(left * hf)), note], 5.0)
	_unlock("nri")
	if _net_worth() >= 100000:
		_unlock("first_lakh")
	if int(m["month"]) % 3 == 0:
		_review.call_deferred()
	_refresh_hud()


# life.checkout <country>: choose where to move.
func _abroad_choice(intro := "") -> void:
	var opts: Array = []
	for id in ["singapore", "uae", "germany", "uk", "usa"]:
		var c: Dictionary = abroad["countries"][id]
		var inr := float(c["salary"]) * _fx(String(c["currency"]))
		var cid: String = id
		opts.append(["%s · %s%s a month (about ₹%s lakh)" % [c["label"], c["symbol"], _num(float(c["salary"])), "%.1f" % (inr / 100000.0)], func(): _move_abroad(cid)])
	opts.append(["Stay in Pune", func():
		_close()
		_toast("Pune it is. Raju's chai is not available in Berlin anyway.")])
	_open("life.checkout <country> · job offers abroad", (intro + "\n" if intro != "" else "") + "Pick a country. Pay looks huge in rupees, but rent, tax and living costs are paid in the local currency too.", opts)


func _move_abroad(id: String) -> void:
	_close()
	var m := _money()
	var c: Dictionary = abroad["countries"][id]
	m["nri"] = true
	m["country"] = id
	m["months_abroad"] = 0.0
	m["fx_start"] = _fx(String(c["currency"]))
	m["stash_monthly"] = 0.0
	GameState.profile["india_salary"] = GameState.profile.get("salary", 0)
	GameState.profile["salary_local"] = c["salary"]
	GameState.profile["country"] = c["label"]
	GameState.flags["nri"] = true
	GameState.flags["moved_" + id] = true
	_record_flag_days(["nri"])
	GameState.apply_effects({"career": 8, "money": 6, "family": -8, "peace": -3})
	Sfx.play("confirm")
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func(): _toast("✈  You moved to %s! Your first salary there lands on Saturday. Press M to see your new money app." % c["city"], 6.0))
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	tw.tween_callback(fade.queue_free)
	_refresh_hud()


# life.remote add nre nro: set up NRI banking.
func _open_nri_accounts() -> void:
	var m := _money()
	GameState.flags["nre_open"] = true
	GameState.flags["nro_converted"] = true
	if float(m["stash"]) > 0:
		m["nro"] = float(m["nro"]) + float(m["stash"])
		m["stash"] = 0.0
	if float(m["nre_monthly"]) <= 0:
		m["nre_monthly"] = maxf(10000.0, round(float(_slip_abroad()["net"]) * _here_fx() * 0.2 / 5000.0) * 5000.0) if _nri() else 10000.0
	_unlock("remote")


func _to_fcnr(inr: float) -> void:
	var m := _money()
	if float(m["nre"]) < inr:
		return
	m["nre"] = float(m["nre"]) - inr
	m["fcnr_usd"] = float(m["fcnr_usd"]) + inr / _fx("USD")
	_toast("₹%s moved into an FCNR deposit: $%s at %s%%, tax-free and safe from rupee swings." % [_num(inr), _num(round(inr / _fx("USD"))), str(abroad["india"]["fcnr_rate"])], 4.0)


# life.checkout india: move back home.
func _return_india() -> void:
	var m := _money()
	var c := _cty()
	var hf := _here_fx()
	var brought := float(m["local_save"]) * hf
	var pension_note := String(c["on_return"])
	if String(c["currency"]) == "AED":
		brought += float(m["local_pension"]) * hf
		m["local_pension"] = 0.0
	m["stash"] = float(m["stash"]) + brought
	m["local_save"] = 0.0
	m["foreign_pension_inr"] = float(m["local_pension"]) * hf
	m["local_pension"] = 0.0
	m["returned_from"] = m["country"]
	m["nri"] = false
	m["stash_monthly"] = 0.0
	var back := maxf(float(GameState.profile.get("india_salary", 50000)) * 1.6, 90000.0)
	GameState.profile["salary"] = round(back / 1000.0) * 1000.0
	GameState.profile["country"] = "India"
	GameState.flags.erase("nri")
	GameState.flags["returned"] = true
	_record_flag_days(["returned"])
	GameState.apply_effects({"family": 12, "peace": 6, "money": -4})
	_unlock("homecoming")
	_close()
	_open("Welcome home · life.checkout india", "You are back in Pune with a ₹%s a month job. %s brought home as savings.\n%s\nYou are RNOR for now: %s" % [_num(float(GameState.profile["salary"])), "₹" + _num(round(brought)), pension_note, "money you earn abroad (like FCNR interest) isn't taxed in India for a while."], [["Hug Mummy and Papa", _close]])
	if phone and is_instance_valid(phone):
		_draw_phone()
	_refresh_hud()


func _phone_month_abroad(body: VBoxContainer) -> void:
	var c := _cty()
	var slip := _slip_abroad()
	var hf := _here_fx()
	var pen: Dictionary = c["pension"]
	_row(body, "SALARY SLIP · %s · 1 %s = ₹%.2f" % [c["city"], c["currency"], hf], "", "58a6ff", 12)
	_row(body, "Gross salary", _lc(slip["gross"]))
	_row(body, "Income tax", "−" + _lc(slip["tax"]) if slip["tax"] > 0 else "none", "8b949e")
	if slip["social"] > 0:
		_row(body, "Social security / insurance", "−" + _lc(slip["social"]), "8b949e")
	if slip["pension"] > 0:
		_row(body, String(pen["name"]), "−" + _lc(slip["pension"]), "8b949e")
	_row(body, "In hand", "%s  (₹%s)" % [_lc(slip["net"]), _num(round(slip["net"] * hf))], "7ee0a1")
	var pl := _label(String(pen["note"]), 11, "8b949e", false)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.custom_minimum_size = Vector2(390, 0)
	body.add_child(pl)
	_row(body, "WHERE IT GOES  (− / + to change)", "", "58a6ff", 12)
	var total := 0.0
	var p := GameState.profile
	var m := _money()
	for o in _outgoings_abroad():
		total += float(o[1])
		var cmd := String(o[2])
		var shown := _lc(float(o[1])) if float(o[3]) < 0 else "₹" + _num(float(o[3]))
		var h := _row(body, String(o[0]), shown, "e8ecf4", 13, cmd)
		match cmd:
			"life.add":
				_stepper(h, func(): return float(p.get("sip", 0)), func(v): p["sip"] = v)
			"life.push india":
				_stepper(h, func(): return float(p.get("sent_home", 0)), func(v): p["sent_home"] = v, 5000)
			"life.push nre":
				_stepper(h, func(): return float(m["nre_monthly"]), func(v): m["nre_monthly"] = v, 10000)
			"life.stash":
				_stepper(h, func(): return float(m["stash_monthly"]), func(v): m["stash_monthly"] = v, 100)
	var left := float(slip["net"]) - total
	_row(body, "Left to spend", "%s  (₹%s)" % [_lc(left), _num(round(left * hf))], "7ee0a1" if left >= 0 else "ff7b72", 15)
	_row(body, "Local investing: " + String(c["local_invest"]), "", "8b949e", 11)


func _phone_india(body: VBoxContainer) -> void:
	var m := _money()
	var ind: Dictionary = abroad["india"]
	if _nri():
		var c := _cty()
		_row(body, "YOUR INDIA ACCOUNTS  (life.remote -v)", "", "58a6ff", 12)
		if not GameState.flags.has("nre_open"):
			_row(body, "You are an NRI now. Your resident savings", "", "f2d58a", 13)
			_row(body, "account must become NRO, and you need an NRE", "", "f2d58a", 13)
			_row(body, "account for money you earn abroad.", "", "f2d58a", 13)
			var b := _ui_btn("life.remote add nre nro  ·  open NRI accounts", 14)
			b.pressed.connect(func():
				_open_nri_accounts()
				Sfx.play("confirm")
				_draw_phone())
			body.add_child(b)
		else:
			_row(body, "NRE · earnings from abroad", "₹" + _num(float(m["nre"])))
			_row(body, "   %s%% · interest tax-free in India · can go back abroad" % str(ind["nre_rate"]), "", "8b949e", 11)
			_row(body, "NRO · your old Indian savings", "₹" + _num(float(m["nro"])))
			_row(body, "   interest taxed in India (about 30% TDS)", "", "8b949e", 11)
			_row(body, "FCNR · deposit kept in US dollars", "$%s (₹%s)" % [_num(round(float(m["fcnr_usd"]))), _num(round(float(m["fcnr_usd"]) * _fx("USD")))])
			_row(body, "   %s%% in dollars · tax-free · no rupee risk" % str(ind["fcnr_rate"]), "", "8b949e", 11)
			if float(m["nre"]) >= 50000:
				var b := _ui_btn("Move ₹50,000 from NRE to FCNR", 13)
				b.pressed.connect(func():
					_to_fcnr(50000)
					Sfx.play("click")
					_draw_phone())
				body.add_child(b)
		_row(body, "", "")
		_row(body, "ABROAD", "", "58a6ff", 12)
		_row(body, "Emergency fund in %s" % c["city"], _lc(float(m["local_save"])))
		_row(body, String(c["pension"]["name"]), _lc(float(m["local_pension"])))
		_row(body, "Rupee: 1 %s = ₹%.2f (₹%.2f when you moved)" % [c["currency"], _here_fx(), float(m["fx_start"])], "", "8b949e", 12)
		_row(body, "", "")
		_row(body, "PLAN YOUR RETURN  (life.checkout india)", "", "58a6ff", 12)
		var rn := _label(String(abroad["rnor"]), 11, "8b949e", false)
		rn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rn.custom_minimum_size = Vector2(390, 0)
		body.add_child(rn)
		var on := _label(String(c["on_return"]), 11, "8b949e", false)
		on.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		on.custom_minimum_size = Vector2(390, 0)
		body.add_child(on)
		if float(m["months_abroad"]) >= 3:
			var b := _ui_btn("Move back to India", 14)
			b.pressed.connect(func():
				_open("life.checkout india", "Pack up %s and move home to Pune? Your emergency fund comes home with you; your %s stays as described." % [c["city"], c["pension"]["name"]], [["Yes, take me home", _return_india], ["Not yet", _close]]))
			body.add_child(b)
		else:
			_row(body, "You can plan a return after 3 months abroad (%d so far)." % int(m["months_abroad"]), "", "8b949e", 12)
	else:
		_row(body, "BACK IN INDIA  ·  RNOR", "", "58a6ff", 12)
		_row(body, "NRE (convert to a resident account)", "₹" + _num(float(m["nre"])))
		_row(body, "NRO", "₹" + _num(float(m["nro"])))
		_row(body, "FCNR (keep till it matures)", "$%s" % _num(round(float(m["fcnr_usd"]))))
		_row(body, "Pension left abroad", "₹" + _num(float(m.get("foreign_pension_inr", 0))))
		var rn := _label(String(abroad["rnor"]), 11, "8b949e", false)
		rn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rn.custom_minimum_size = Vector2(390, 0)
		body.add_child(rn)


# ================================================================ automatic test of a few in-game days

var dbg_t := 0.0

func _auto_life(delta: float) -> void:
	busy_auto -= delta
	if busy_auto > 0 or dialog.visible or minigame != "":
		return
	busy_auto = 0.25
	for who in ["landlord", "hr", "rohan", "atm", "meera", "rao"]:
		var pe := _pending_for(who)
		if not pe.is_empty():
			_encounter(pe)
			return
	var s := _slot()
	var weekday := day % 7 < 5
	if weekday and s in ["morning", "work"] and GameState.flags.has("employed") and not GameState.flags.has("worked_%d" % day):
		_stamp("office")
		_start_bugs()
	elif s == "night":
		_stamp("home")
		if force_abroad and GameState.flags.has("employed"):
			if not _nri() and not GameState.flags.has("returned"):
				_move_abroad("singapore")
			elif _nri() and float(_money()["months_abroad"]) >= 3:
				_return_india()
				_close()
			_month_end()
			_close()
		_sleep()
	elif s in ["afternoon", "evening"]:
		var r := randf()
		if r < 0.35:
			_stamp("chai")
			_start_rush()
		elif r < 0.65:
			_stamp("turf")
			_start_nets()
		elif r < 0.8 and dog and dog.visible and not dog_follow:
			_feed_dog()
		elif r < 0.85 and phone == null:
			phone_tab = ["month", "goals", "log"][randi() % 3]
			_toggle_phone()
			_toggle_phone()
			_money()["mix"] = ["safe", "balanced", "growth"][randi() % 3]
			_advance()
		elif r < 0.9 and wallet >= 12000 and not bike:
			_stamp("bikes")
			_buy_bike()
		else:
			_stamp("restaurant")
			_friend("meera", 6)
			_advance()
	else:
		_friend("rohan", 8)
		_friend("raju", 4)
		_advance()
	if day >= (9 if force_abroad else 13):
		print("== MONEY == months %d · net worth ₹%s · invest ₹%s · stash ₹%s · pf ₹%s · plan %s" % [int(_money()["month"]), _num(_net_worth()), _num(float(_money()["invest"])), _num(float(_money()["stash"])), _num(float(_money()["pf"])), _plan_vs_now()["need"]])
		print("== LIFE AUTORUN == days %d · wallet ₹%s · meters %s · achievements %s · stamps %d · hearts rohan %d meera %d raju %d · consequences %s" % [day, _num(wallet), GameState.meters, GameState.flags["ach3d"], (GameState.flags["stamps3d"] as Array).size(), _hearts("rohan"), _hearts("meera"), _hearts("raju"), GameState.flags["conseq_done"]])
		get_tree().quit()


# ================================================================ UI

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Inter", "Segoe UI", "Roboto", "Arial", "DejaVu Sans"])
	bold = SystemFont.new()
	bold.font_names = font.font_names
	bold.font_weight = 700
	hud = _label("", 18, "e8ecf4", true)
	hud.position = Vector2(20, 16)
	_panel_style(hud, "0f1420", "2b3653")
	ui.add_child(hud)
	goals_label = _label("", 15, "e8ecf4", true)
	_panel_style(goals_label, "0f1420", "f2a65a")
	ui.add_child(goals_label)
	prompt = _label("", 18, "0b0f19", true)
	_panel_style(prompt, "f2d58a", "f2d58a")
	prompt.visible = false
	ui.add_child(prompt)
	toast = _label("", 15, "e8ecf4", true)
	_panel_style(toast, "0f1420", "7ee0a1")
	toast.visible = false
	ui.add_child(toast)
	dialog = Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("0f1420", 0.96)
	st.set_corner_radius_all(16)
	st.border_color = Color("f2d58a")
	st.set_border_width_all(2)
	dialog.add_theme_stylebox_override("panel", st)
	dialog.position = Vector2(190, 540)
	dialog.size = Vector2(900, 230)
	dialog.visible = false
	ui.add_child(dialog)
	dialog_title = _label("", 15, "f2d58a", true)
	dialog_title.position = Vector2(20, 12)
	dialog.add_child(dialog_title)
	dialog_text = _label("", 17, "e8ecf4", false)
	dialog_text.position = Vector2(20, 38)
	dialog_text.size = Vector2(860, 50)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog.add_child(dialog_text)
	dialog_box = VBoxContainer.new()
	dialog_box.position = Vector2(20, 96)
	dialog_box.size = Vector2(860, 120)
	dialog.add_child(dialog_box)
	_refresh_hud()


func _label(t: String, sz: int, c: String, b: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", bold if b else font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(c))
	return l


func _panel_style(l: Label, bg: String, border: String) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg, 0.94)
	st.set_corner_radius_all(10)
	st.border_color = Color(border)
	st.set_border_width_all(1)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	l.add_theme_stylebox_override("normal", st)


func _refresh_hud() -> void:
	if overlay == null:
		return
	hud.text = _hud_text()


func _toast(t: String, secs := 3.0) -> void:
	toast.text = t
	toast.visible = true
	toast.modulate.a = 1.0
	# Fit the toast into the free strip under the top bar, left of the TODAY panel
	# (or left of the phone), wrapping long messages instead of running under panels.
	var right := 780.0 if (phone and is_instance_valid(phone)) else 890.0
	var room := right - 20.0
	toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast.custom_minimum_size = Vector2.ZERO
	toast.reset_size()
	if toast.size.x > room:
		toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		toast.custom_minimum_size = Vector2(room, 0)
		toast.size = Vector2(room, 0)
		toast.reset_size()
	toast.position = Vector2(20.0 + (room - toast.size.x) / 2.0, 64)
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


# The top bar and TODAY panel sit where the phone opens, so hide them while it's up.
func _side_panels(show: bool) -> void:
	if hud:
		hud.visible = show
	if goals_label:
		goals_label.visible = show


func _open(title: String, text: String, opts: Array) -> void:
	if phone and is_instance_valid(phone):
		_toggle_phone()
	if journal and is_instance_valid(journal):
		_toggle_journal()
	dialog.visible = true
	dialog_title.text = title
	dialog_text.text = text
	for c in dialog_box.get_children():
		dialog_box.remove_child(c)
		c.queue_free()
	dialog_calls = []
	var i := 1
	for o in opts:
		var b := Button.new()
		b.text = "%d   %s" % [i, o[0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		var cb: Callable = o[1]
		b.pressed.connect(func(): cb.call())
		dialog_box.add_child(b)
		dialog_calls.append(cb)
		i += 1
	var lines := 0
	for part in text.split("\n"):
		lines += 1 + int(part.length() / 95)
	var extra := maxi(0, lines - 2) * 24
	dialog_box.position.y = 96 + extra
	dialog.size.y = 110 + extra + opts.size() * 38
	dialog.position.y = 790 - dialog.size.y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if auto:
		var pick := randi() % dialog_calls.size()
		(func(): if dialog.visible and pick < dialog_calls.size(): (dialog_calls[pick] as Callable).call()).call_deferred()


func _close() -> void:
	dialog.visible = false


# ================================================================ interactions

func _interact() -> void:
	if near.is_empty():
		return
	var id := String(near["id"])
	var pend := _pending_for(id)
	if not pend.is_empty():
		_encounter(pend)
		return
	var st := {"raju": "chai", "waiter": "restaurant", "home": "home", "turf": "turf", "office": "office", "atm": "atm", "bikes": "bikes", "restaurant": "restaurant"}
	if st.has(id):
		_stamp(st[id])
	var sl := _slot()
	var evening := sl in ["afternoon", "evening"]
	match id:
		"raju":
			var opts: Array = [["One cutting chai (₹20)  Peace↑", func():
				if _spend(20):
					GameState.apply_effects({"peace": 4 if surprise == "rain" else 2})
					GameState.flags["chai_count"] = int(GameState.flags.get("chai_count", 0)) + 1
					_friend("raju", 4)
					_toast("Hot, sweet, gingery.")
				_close()
				_refresh_hud()]]
			if evening:
				opts.append(["Help Raju with the evening rush (mini-game, earn tips)", _start_rush])
			if dog and dog.visible and not dog_follow:
				opts.append(["Buy Parle-G biscuits for the stray dog (₹10)", func():
					_close()
					_feed_dog()])
			if not _talked_today("raju"):
				opts.append(["Chat for a bit  ♥", func():
					_friend("raju", 6)
					_close()])
			opts.append(["Not now", _close])
			_open("Raju · chai wala   " + _heart_text("raju"), _friend_line("raju"), opts)
		"rohan":
			var ro: Array = []
			if not _talked_today("rohan"):
				ro.append(["Chat for a bit  ♥", func():
					_friend("rohan", 8)
					GameState.apply_effects({"peace": 1})
					_close()])
			if surprise != "rain":
				ro.append(["Football: score 3 past him in 60 seconds", func():
					_close()
					goals = 0
					turf_timer = 60.0
					_stamp("turf")
					_toast("Kick-off! Walk into the ball to dribble, Space near it to shoot.")])
				ro.append(["Cricket nets: he bowls, you bat (mini-game)", _start_nets])
			ro.append(["Later", _close])
			_open("Rohan · college friend   " + _heart_text("rohan"), _friend_line("rohan"), ro)
		"meera":
			var mo: Array = []
			if not _talked_today("meera"):
				mo.append(["Chat for a bit  ♥", func():
					_friend("meera", 8)
					_close()])
			mo.append(["See you later", _close])
			_open("Meera · teammate   " + _heart_text("meera"), _friend_line("meera"), mo)
		"waiter":
			var meera_here: bool = people.get("meera_at_restaurant", false)
			_open("Waiter · Spice Route", "Table for one? Today's special: paneer butter masala and garlic naan.", [
				["Order the special (₹450)  Peace↑ Health↓", func():
					if _spend(450):
						GameState.apply_effects({"peace": 3, "health": -1})
						_serve()
						_friend("meera", 5)
						_advance()
					_close()],
				["Just a masala dosa (₹150)  Peace↑", func():
					if _spend(150):
						GameState.apply_effects({"peace": 2})
						_serve()
						_advance()
					_close()],
				["Only looking", _close]])
		"landlord":
			var lo: Array = []
			if GameState.flags.has("shared_room") and not GameState.flags.has("single_room") and day >= 2:
				lo.append(["Upgrade to a single room (₹12,000/month)  Peace↑ Money↓", func():
					GameState.flags.erase("shared_room")
					GameState.flags["single_room"] = true
					_record_flag_days(["single_room"])
					GameState.profile["rent"] = 12000
					GameState.apply_effects({"peace": 6, "money": -4})
					_toast("Your own room! Quiet at last.")
					_close()
					_refresh_hud()])
			lo.append(["Okay uncle", _close])
			_open("Mr. Deshmukh · PG owner", "Rent on the 5th, beta. And no cooking after 11!", lo)
		"home":
			var ho: Array = []
			if sl in ["evening", "night"]:
				ho.append(["Go to sleep (end the day)", _sleep])
			else:
				ho.append(["Take a nap  Health↑ (time passes)", func():
					GameState.apply_effects({"health": 2, "peace": 1})
					_close()
					_advance()])
				ho.append(["Video call home  Family↑", func():
					GameState.apply_effects({"family": 3})
					_close()
					_advance()])
			ho.append(["Leave", _close])
			_open("Sai Krupa PG · your room", "A bed, a desk, a fan that clicks. %s" % ("Time to sleep?" if sl in ["evening", "night"] else "What now?"), ho)
		"office":
			if not GameState.flags.has("employed"):
				_toast("Security: \"Visitor? Meet Ms. Kapoor from HR outside first.\"")
			elif day % 7 < 5 and sl in ["morning", "work"] and not GameState.flags.has("worked_%d" % day):
				var oo: Array = [["Start work (mini-game)", _start_bugs]]
				if not _nri() and not GameState.flags.has("returned") and int(_money()["month"]) >= 1:
					oo.append(["Ask HR about jobs abroad (life.checkout <country>)", func(): _abroad_choice()])
				oo.append(["Not yet", _close])
				_open("TechNova IT Park", "Badge in. Coffee. Standup in 5 minutes. Ready for today's bugs?", oo)
			else:
				_toast("Office is quiet now. Come back on a workday morning.")
		"turf":
			_toast("Closed: puddles everywhere." if surprise == "rain" else "Walk in through the gap in the net. Talk to Rohan to play.")
		"atm":
			phone_tab = "month"
			if not (phone and is_instance_valid(phone)):
				_toggle_phone()
		"bikes":
			if bike:
				_toast("Sunny: \"How's the bike running? Get it serviced every 3,000 km!\"")
			else:
				_open("Sunny · used bikes", "2019 Hero Splendor, one owner, 18,000 km. For you, ₹12,000 cash.", [["Buy it (₹12,000)  Peace↑ Money↓", _buy_bike], ["Too expensive for now", _close]])
		"dog":
			if dog_follow:
				GameState.apply_effects({"peace": 1})
				_toast("Bhidu rolls over for belly rubs. Peace +1")
			else:
				_toast("The dog sniffs you, unsure. Maybe biscuits from Raju's stall?")
		"procession":
			_open("Ganpati procession", "Dhol, gulal, and a hundred people dancing. Someone pulls you in!", [["Dance with them  Peace↑ Family↑", func():
				GameState.apply_effects({"peace": 6, "family": 2, "network": 2})
				_unlock("festival")
				_close()
				_advance()], ["Watch from the side", _close]])
		"restaurant":
			_toast("Walk in through the door. The waiter is near the kitchen.")


func _serve() -> void:
	if plate:
		plate.queue_free()
	plate = _model("res://assets/3d/furniture/tableRound.glb", Vector3(22.8, 0.1, -20.1), 0.6)
	_toast("Food's here! Sit back and enjoy. Peace up.")
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= event.relative.x * 0.004
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.003, -1.1, 0.25)
	if event is InputEventMouseButton and event.pressed and not dialog.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if dialog.visible and minigame == "":
			if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < dialog_calls.size():
				(dialog_calls[k - KEY_1] as Callable).call()
			elif k == KEY_ESCAPE:
				_close()
			return
		if minigame == "nets" and k == KEY_SPACE:
			_swing()
			return
		if minigame == "rush" and k >= KEY_1 and k <= KEY_4:
			_pour(k - KEY_1)
			return
		if minigame != "":
			return
		if k == KEY_TAB:
			_toggle_journal()
		elif k == KEY_M:
			_toggle_phone()
		elif k == KEY_B:
			_toggle_bike()
		elif k == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif k == KEY_E:
			_interact()
		elif k == KEY_SPACE and ball and ball.position.distance_to(player.position) < 1.6:
			var dir := (ball.position - player.position)
			dir.y = 0
			ball.apply_central_impulse(dir.normalized() * 9.0 + Vector3(0, 2.5, 0))


var frame_n := 0

func _physics_process(delta: float) -> void:
	_declutter(delta)
	frame_n += 1
	if minigame == "nets":
		if mg.get("live", false):
			mg["t"] = float(mg["t"]) + delta
			if auto and absf(_ball_y() - 367.0) < randf_range(4.0, 40.0):
				_swing()
			elif _ball_y() > 430.0:
				mg["outs"] = int(mg["outs"]) + 1
				mg["msg"] = "Missed it completely! Bowled."
				_next_ball()
		var pitch := overlay.get_node_or_null("Panel/Pitch")
		for c in overlay.get_children():
			var pc := c.get_node_or_null("Pitch")
			if pc:
				(pc as Control).queue_redraw()
		return
	if minigame == "bugs":
		_bugs_tick(delta)
		return
	if minigame == "rush":
		_rush_tick(delta)
		return
	if Input.is_physical_key_pressed(KEY_Q):
		cam_yaw += 2.0 * delta
	if Input.is_physical_key_pressed(KEY_E) and false:
		cam_yaw -= 2.0 * delta
	if Input.is_physical_key_pressed(KEY_R):
		cam_yaw -= 2.0 * delta
	spring.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var input := Vector2.ZERO
	if not dialog.visible and journal == null:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			input.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			input.y += 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			input.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			input.x += 1
	if auto:
		input = Vector2(0.3, -1.0)
	var basis := Basis(Vector3.UP, cam_yaw)
	var dir := (basis * Vector3(input.x, 0, input.y)).normalized() if input.length() > 0 else Vector3.ZERO
	var spd := RUN if Input.is_physical_key_pressed(KEY_SHIFT) else WALK
	if riding:
		spd = 11.0
	player.velocity.x = dir.x * spd
	player.velocity.z = dir.z * spd
	if not player.is_on_floor():
		player.velocity.y -= 22.0 * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) and not dialog.visible and (ball == null or ball.position.distance_to(player.position) > 1.6):
		player.velocity.y = 7.0
	player.move_and_slide()
	# push the ball when you walk into it
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		if c.get_collider() == ball:
			ball.apply_central_impulse(-c.get_normal() * 2.2 + Vector3(0, 0.3, 0))
	if dir.length() > 0:
		player_body.rotation.y = lerp_angle(player_body.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
		walk_t += delta * (14.0 if spd == RUN else 9.0)
		_animate(player_body, walk_t, 0.0 if riding else 0.7)
	else:
		_animate(player_body, 0.0, 0.0)
	_update_world(delta)
	_update_near()
	_check_phone(delta)
	for k in markers:
		(markers[k] as Node3D).position.y = (3.9 if k == "atm" else 2.9) + sin(scene_time * 3.0) * 0.12
	if auto:
		_auto_life(delta)


func _update_world(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for n: Node3D in npcs:
		var w: Vector3 = n.get_meta("walk")
		if w != Vector3.ZERO:
			n.position += w * 1.4 * delta
			n.rotation.y = atan2(w.x, w.z)
			_animate(n, t * 8.0 + n.position.x, 0.6)
			if absf(n.position.x) > 58 or absf(n.position.z) > 58:
				n.position -= w * 110.0
	for car: Node3D in cars:
		var d: Vector3 = car.get_meta("dir")
		var spd: float = car.get_meta("speed")
		var ahead := car.position + d * 4.0
		# cars stop for you
		var blocked := Vector2(ahead.x - player.position.x, ahead.z - player.position.z).length() < 3.0
		if not blocked:
			car.position += d * spd * delta
		elif randf() < 0.01:
			_toast("Beep beep! The driver waves you off the road.", 1.5)
		if absf(car.position.x) > 62 or absf(car.position.z) > 62:
			car.position -= d * 124.0
	# Rohan in goal tracks the ball
	if keeper and ball:
		var target_z := clampf(ball.position.z, keeper.get_meta("goal_z", 26.0) - 2.2, keeper.get_meta("goal_z", 26.0) + 2.2)
		keeper.position.z = move_toward(keeper.position.z, target_z, 3.2 * delta)
		_animate(keeper, t * 10.0, 0.3 if absf(keeper.position.z - target_z) > 0.1 else 0.0)
		if keeper.position.distance_to(ball.position) < 0.8:
			ball.apply_central_impulse(Vector3(3.5, 1.5, randf_range(-1, 1)))
	if ball:
		var gx: float = ball.get_meta("goal_x")
		var turf: Vector3 = ball.get_meta("turf")
		if ball.position.x < gx and absf(ball.position.z - turf.z) < 2.4 and ball.position.y < 2.2:
			goals += 1
			GameState.apply_effects({"peace": 2, "health": 1})
			_toast("GOAAAL! Rohan can't believe it. (%d)" % goals)
			ball.linear_velocity = Vector3.ZERO
			ball.position = ball.get_meta("home")
			_refresh_hud()
		if ball.position.y < -5:
			ball.position = ball.get_meta("home")
			ball.linear_velocity = Vector3.ZERO
	if turf_timer > 0.0:
		turf_timer -= delta
		if turf_timer <= 0.0:
			_toast("Full time! You scored %d. %s" % [goals, "Rohan buys the chai." if goals >= 3 else "Rohan: \"Told you.\""], 4.0)
			_friend("rohan", 6 if goals >= 3 else 3)
			GameState.apply_effects({"health": 3})
			if goals >= 3:
				_unlock("hat_trick")
			_advance()
	if dog and dog.visible:
		var tail := dog.get_node_or_null("Tail")
		if tail:
			(tail as Node3D).rotation.y = sin(t * 12.0) * 0.6
		if dog_follow:
			var target := player.position + Vector3(-1.2, -0.15, 1.0)
			dog.position = dog.position.lerp(target, 0.05)
			if dog.position.distance_to(target) > 0.3:
				dog.rotation.y = atan2(-(target.z - dog.position.z), target.x - dog.position.x)
	if procession and procession.visible:
		procession.position.x += 1.2 * delta
		if procession.position.x > 55:
			procession.position.x = -55
		for ch in procession.get_children():
			if ch.has_meta("dancer"):
				(ch as Node3D).position.y = 0.1 + absf(sin(t * 6.0 + ch.position.x)) * 0.25
				_animate(ch as Node3D, t * 9.0 + ch.position.x, 0.9)
	# see inside the restaurant: hide its roof when you're in
	if restaurant_roof:
		var o := Vector3(22, 0, -20)
		restaurant_roof.visible = not (absf(player.position.x - o.x) < 8 and absf(player.position.z - o.z) < 6)


func _update_near() -> void:
	near = {}
	var best := 999.0
	for it in interactables:
		if it.has("node") and not (it["node"] as Node3D).visible:
			continue
		var p: Vector3 = it["node"].position if it.has("node") else it["pos"]
		var d := Vector2(p.x - player.position.x, p.z - player.position.z).length()
		if d < float(it["radius"]) and d < best:
			best = d
			near = it
	if near.is_empty() or dialog.visible:
		prompt.visible = false
		return
	prompt.text = ("E  Talk to %s" if near["kind"] == "npc" else "E  %s") % near["label"]
	prompt.visible = true
	prompt.reset_size()
	prompt.position = Vector2((1280 - prompt.size.x) / 2.0, 690)


func _take_shot() -> void:
	match shot:
		"evening", "night":
			slot = 2 if shot == "evening" else 3
			_slot_changed()
			player.position = Vector3(-3.6, 0.3, 14)
			cam_yaw = -0.2
			cam_pitch = -0.18
		"rain":
			surprise = "rain"
			_make_rain()
			slot = 0
			_slot_changed()
			player.position = Vector3(-12, 0.3, -9)
			cam_yaw = 0.4
			cam_pitch = -0.2
		"festival":
			day = 5
			surprise = "festival"
			_make_procession()
			procession.position = Vector3(-14, 0.1, 1.6)
			slot = 1
			_slot_changed()
			player.position = Vector3(-4, 0.3, 3.2)
			cam_yaw = -1.25
			cam_pitch = -0.2
		"dogbike":
			surprise = "dog"
			_make_dog()
			dog_follow = true
			wallet = 20000
			_buy_bike()
			_toggle_bike()
			_place_people()
			player.position = Vector3(-2.5, 0.3, 14)
			dog.position = player.position + Vector3(-1.2, -0.15, 1.0)
			cam_yaw = -0.6
			cam_pitch = -0.22
		"rush":
			_start_rush()
		"nets":
			_start_nets()
			mg["t"] = 0.6
		"bugs":
			_start_bugs()
			mg["cell"] = 6
			mg["next"] = 9.0
		"journal":
			(GameState.flags["stamps3d"] as Array).append_array(["home", "chai", "office", "turf"])
			(GameState.flags["ach3d"] as Array).append_array(["first_day", "hat_trick", "bhidu"])
			_friend("rohan", 50)
			_friend("raju", 25)
			_toggle_journal()
		"money", "goals", "history", "review", "nri_month", "nri_india", "nri_offer", "nri_back":
			var pr := GameState.profile
			for k in {"salary": 75000, "company_type": "Product", "role": "Developer", "rent": 12000, "living": 9000, "sent_home": 5000, "sip": 3000, "health_insurance": true}.keys():
				pr[k] = {"salary": 75000, "company_type": "Product", "role": "Developer", "rent": 12000, "living": 9000, "sent_home": 5000, "sip": 3000, "health_insurance": true}[k]
			for fl in ["employed", "product_company", "goal_home", "parents_depend", "phone_emi", "sip_started"]:
				GameState.flags[fl] = true
			_money()["stash_monthly"] = 2000.0
			for i in 5:
				_month_end()
				wallet -= 9000
			_close.call_deferred()
			toast.visible = false
			for c in overlay.get_children():
				c.queue_free()
			player.position = Vector3(-10.5, 0.3, -12)
			cam_yaw = 0.5
			cam_pitch = -0.2
			phone_tab = {"money": "month", "goals": "goals", "history": "log", "review": "month", "nri_month": "month", "nri_india": "india", "nri_offer": "month", "nri_back": "india"}[shot]
			if shot.begins_with("nri"):
				for fl in ["goal_abroad", "onsite_soon"]:
					GameState.flags[fl] = true
				if shot != "nri_offer":
					_move_abroad("singapore")
					_open_nri_accounts()
					_money()["stash_monthly"] = 300.0
					for i in 4:
						_month_end()
						wallet -= 30000
					_to_fcnr(50000)
				for c in overlay.get_children():
					c.queue_free()
				if shot == "nri_back":
					_return_india()
				else:
					_close.call_deferred()
			if shot == "nri_offer":
				_abroad_choice.call_deferred()
			elif shot == "nri_back":
				_close.call_deferred()
				_toggle_phone.call_deferred()
			elif shot == "review":
				_review.call_deferred()
			else:
				_toggle_phone.call_deferred()
		"landlord":
			player.position = Vector3(-21.5, 0.3, -12.5)
			cam_yaw = 0.0
			cam_pitch = -0.25
		"street":
			player.position = Vector3(-3.6, 0.3, 14)
			cam_yaw = -PI / 4.0
			cam_pitch = -0.22
		"restaurant":
			player.position = Vector3(22, 0.2, -18)
			cam_yaw = PI
			cam_pitch = -0.55
		"door":
			player.position = Vector3(22, 0.3, -8)
			cam_yaw = 0.15
			cam_pitch = -0.2
		"turf":
			player.position = Vector3(-30, 0.2, 26)
			cam_yaw = PI / 2.0 - 0.15
			cam_pitch = -0.3
		"chai":
			player.position = Vector3(-14, 0.3, -11)
			cam_yaw = 0.3
			cam_pitch = -0.25
		"office":
			player.position = Vector3(20, 0.3, 12)
			cam_yaw = 0.4
			cam_pitch = -0.05
	for i in 40:
		await get_tree().process_frame
	if shot == "landlord":
		player.position = Vector3(-21.5, 0.3, -14.4)
		cam_yaw = 0.0
		cam_pitch = -0.25
		for i in 30:
			await get_tree().process_frame
		_update_near()
		_interact()
	if shot == "chai_talk":
		player.position = Vector3(-14, 0.3, -12.5)
		_update_near()
		_interact()
	for i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()
