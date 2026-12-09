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
	_refresh_markers()
	_toast("WASD walk · Shift run · mouse or Q/E turn · E talk · Esc frees the mouse", 6.0)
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
	add_child(l)
	return l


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
	add_child(env)
	var sun := DirectionalLight3D.new()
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
	_answered().append(e["id"])
	GameState.commit(String(o["label"]).to_lower())
	_close()
	_toast("%s   (%s)" % [String(o.get("reply", "")), ", ".join(PackedStringArray(parts))], 5.0)
	current_enc = {}
	_refresh_hud()
	_refresh_markers()
	if auto:
		print("  ANSWER %s -> %s %s" % [e["id"], o["label"], parts])
	if _answered().size() == encounters.size():
		_toast("Your life in Pune is set up! Every answer you gave will come back later. Now explore.", 6.0)


func _check_phone(delta: float) -> void:
	scene_time += delta
	if dialog.visible:
		return
	var e := _pending_for("phone")
	if not e.is_empty() and scene_time > float(e.get("after_seconds", 30)) * (0.05 if auto else 1.0):
		_toast("Phone ringing...", 1.5)
		_encounter(e)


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
	hud.text = "Wakad, Pune · Monday 6:30 pm     Money %d · Career %d · Health %d · Peace %d%s" % [GameState.meters["money"], GameState.meters["career"], GameState.meters["health"], GameState.meters["peace"], "     Goals %d" % goals if goals > 0 else ""]


func _toast(t: String, secs := 3.0) -> void:
	toast.text = t
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.position = Vector2((1280 - toast.size.x) / 2.0, 70)
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


func _open(title: String, text: String, opts: Array) -> void:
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
	dialog.size.y = 110 + opts.size() * 38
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
	match id:
		"raju":
			_open("Raju · chai wala", "Arre, saheb! Cutting chai? Fresh adrak, just boiled.", [
				["One cutting chai (₹20)  Peace↑", func():
					GameState.apply_effects({"peace": 2})
					_toast("Hot, sweet, gingery. Peace +2")
					_refresh_hud()
					_close()],
				["Not now", _close]])
		"rohan":
			_open("Rohan · college friend", "I'm in goal, bhai. Bet you can't score 3 past me in 60 seconds!", [
				["You're on! (walk into the ball to kick it, Space for a big kick)", func():
					_close()
					goals = 0
					turf_timer = 60.0
					_toast("Kick-off! Score past Rohan in 60 seconds.")],
				["Later", _close]])
		"meera":
			_open("Meera · teammate", "Long day. The client changed the requirements again. Coming for dinner at Spice Route?", [
				["Sure, let's go  Peace↑ Friendship↑", func():
					GameState.apply_effects({"peace": 2})
					_toast("Meera: \"See you inside!\"")
					_close()],
				["Can't, gym day", _close]])
		"waiter":
			_open("Waiter · Spice Route", "Table for one? Today's special: paneer butter masala and garlic naan.", [
				["Order the special (₹450)  Peace↑ Health↓", func():
					GameState.apply_effects({"peace": 3, "health": -1})
					_serve()
					_close()],
				["Just a masala dosa (₹150)  Peace↑", func():
					GameState.apply_effects({"peace": 2})
					_serve()
					_close()],
				["Only looking", _close]])
		"landlord":
			_toast("Mr. Deshmukh: \"Rent on the 5th, beta. And no cooking after 11!\"")
		"hr":
			_toast("Ms. Kapoor: \"Your ID card will be ready on Monday.\"")
		"rao":
			_toast("Mrs. Rao: \"Remember: increase your SIP every time you get a raise.\"")
		"atm":
			_toast("Balance checked. Payday is the 1st.")
		"restaurant":
			_toast("Walk in through the door. The waiter is near the kitchen.")
		"home":
			_toast("Your PG. (Going inside comes in the next build.)")
		"office":
			_toast("TechNova IT Park. (Your desk and the bug-squash game move here next.)")
		"turf":
			_toast("Walk in through the gap in the net. Rohan is in goal.")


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
		if dialog.visible:
			if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < dialog_calls.size():
				(dialog_calls[k - KEY_1] as Callable).call()
			elif k == KEY_ESCAPE:
				_close()
			return
		if k == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif k == KEY_E:
			_interact()
		elif k == KEY_SPACE and ball and ball.position.distance_to(player.position) < 1.6:
			var dir := (ball.position - player.position)
			dir.y = 0
			ball.apply_central_impulse(dir.normalized() * 9.0 + Vector3(0, 2.5, 0))


func _physics_process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_Q):
		cam_yaw += 2.0 * delta
	if Input.is_physical_key_pressed(KEY_E) and false:
		cam_yaw -= 2.0 * delta
	if Input.is_physical_key_pressed(KEY_R):
		cam_yaw -= 2.0 * delta
	spring.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var input := Vector2.ZERO
	if not dialog.visible:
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
		_animate(player_body, walk_t, 0.7)
	else:
		_animate(player_body, 0.0, 0.0)
	_update_world(delta)
	_update_near()
	_check_phone(delta)
	for k in markers:
		(markers[k] as Node3D).position.y = (3.9 if k == "atm" else 2.9) + sin(scene_time * 3.0) * 0.12
	if auto:
		auto_t += delta
		if fmod(auto_t, 0.5) < delta and not dialog.visible:
			for who in ["landlord", "hr", "rohan", "atm", "meera", "rao"]:
				var pe := _pending_for(who)
				if not pe.is_empty():
					_encounter(pe)
					break
		if auto_t > 8.0:
			print("ANSWERED %d/%d · meters %s · profile rent %s branch %s salary %s" % [_answered().size(), encounters.size(), GameState.meters, GameState.profile.get("rent"), GameState.profile.get("branch"), GameState.profile.get("salary")])
			print("== 3D AUTORUN OK == walked to %s, cars %d, people %d, ball at %s" % [player.position.round(), cars.size(), npcs.size(), ball.position.round()])
			get_tree().quit()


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
	# see inside the restaurant: hide its roof when you're in
	if restaurant_roof:
		var o := Vector3(22, 0, -20)
		restaurant_roof.visible = not (absf(player.position.x - o.x) < 8 and absf(player.position.z - o.z) < 6)


func _update_near() -> void:
	near = {}
	var best := 999.0
	for it in interactables:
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
