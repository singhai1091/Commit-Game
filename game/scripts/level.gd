extends Node2D
## Adventure mode, Level 1: "Campus to first job" (age 21-22).
## Run and jump with your cartoon character; meet people to make life decisions;
## checkpoint flags are life.push; falling or losing all health means life.clone.
## Testing: `res://scenes/level.tscn -- --autorun` and `--shot=<x|dialog|death|goal>:<path.png>`

const GROUND_Y := 600.0
const LEVEL_END := 6400.0
const SEGMENTS := [[0, 1400], [1560, 2700], [2860, 4250], [4410, 6400]]
const PLATFORMS := [[620, 480, 160], [1020, 450, 150], [1470, 480, 110], [2250, 470, 180], [2770, 480, 110], [3420, 460, 170], [4320, 480, 110], [4950, 470, 180]]
const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const PICKUPS := {"coin": ["money", 1], "book": ["career", 2], "heart": ["health", 4], "house": ["family", 2], "lotus": ["peace", 2]}
const SECONDARY := ["life.pull", "life.fetch", "life.stash"]
const ACTIONS := {
	"life.commit": "DECIDE", "life.stash": "Put it off", "life.pull": "Ask for advice", "life.fetch": "Find out more",
	"life.remote": "STAY CONNECTED", "life.hotfix": "FIX IT NOW", "life.sleep": "REST", "life.call": "CALL", "life.add": "TAKE IT ON",
}
const PLAYER_LOOKS := [
	{"skin": "c68b5e", "hair": "short", "hair_color": "2b2220", "top": "3b6ea5"},
	{"skin": "d9a274", "hair": "long", "hair_color": "1f1a18", "top": "c2477a"},
	{"skin": "8d5a3b", "hair": "curly", "hair_color": "1a1412", "top": "2f8f6a", "glasses": true},
	{"skin": "e0b48a", "hair": "bun", "hair_color": "3a2a20", "top": "e3a13b"},
]
const CAST := {
	"officer": {"skin": "a86e45", "hair": "short", "hair_color": "6a6a6a", "top": "6b4e3a", "glasses": true, "age": "elder"},
	"papa": {"skin": "b97a52", "hair": "bald", "hair_color": "9a9a9a", "top": "8a6a4f", "beard": true, "glasses": true, "age": "elder"},
	"rohan": {"skin": "b07548", "hair": "curly", "hair_color": "1a1412", "top": "e3613b"},
	"meera": {"skin": "c98b5b", "hair": "long", "hair_color": "2b2220", "top": "3b6ea5", "badge": true},
	"hr": {"skin": "e0b48a", "hair": "bun", "hair_color": "4a2f22", "top": "7a5bd0", "badge": true, "glasses": true},
}
# x position, event id, cast key ("" = a cash machine)
const NPCS := [[760, "campus_001_first_offer", "officer"], [1900, "campus_002_govt_job", "papa"], [3050, "campus_005_rohan_startup", "rohan"], [3900, "campus_003_edu_loan", ""], [5050, "campus_004_first_day", "meera"], [5650, "campus_007_far_city", "hr"]]
const FLAGS := [[1330, false], [3500, true], [5350, false]]
const BUGS := [[1100, 1300], [2300, 2600], [3250, 3450], [4600, 4850], [5800, 6000]]

var char_script: Script
var ui: CanvasLayer
var ui_root: Control
var dialog: Control
var hud_label: Label
var meter_labels := {}
var meter_bars := {}
var push_button: Button
var toast: Label
var player: Player
var npcs: Array = []
var bugs: Array = []
var near_npc: Npc = null
var current_npc: Npc = null
var dialog_open := false
var dead_state := false
var goal_done := false
var last_flag_pos := Vector2(140, GROUND_Y - 50)
var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
var auto := false
var shot := ""
var shot_path := ""


# ================================================================ world objects

class Player extends CharacterBody2D:
	var level
	var visual: Control
	var facing := 1
	var invuln := 0.0
	var frozen := false
	var t := 0.0

	func _physics_process(delta: float) -> void:
		if frozen:
			velocity = Vector2.ZERO
			return
		invuln = maxf(0.0, invuln - delta)
		var dir := 0.0
		var jump := false
		if level.auto:
			var a: Array = level.auto_input(self)
			dir = a[0]
			jump = a[1]
		else:
			if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
				dir -= 1.0
			if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
				dir += 1.0
			jump = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
		velocity.x = dir * 330.0
		if not is_on_floor():
			velocity.y += 1800.0 * delta
		elif jump:
			velocity.y = -760.0
		move_and_slide()
		position.x = clampf(position.x, 20.0, 6380.0)
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		visual.scale.x = facing
		t += delta
		var bob := sin(t * 14.0) * 3.0 if (dir != 0.0 and is_on_floor()) else 0.0
		visual.position.y = -78.0 + bob
		visual.modulate.a = 0.4 if (invuln > 0.0 and int(t * 10.0) % 2 == 0) else 1.0


class Pickup extends Area2D:
	var level
	var kind := "coin"
	var base_y := 0.0
	var t := 0.0

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 18.0
		cs.shape = c
		add_child(cs)
		base_y = position.y
		t = randf() * TAU
		body_entered.connect(_on_body)

	func _process(delta: float) -> void:
		t += delta
		position.y = base_y + sin(t * 3.0) * 4.0

	func _on_body(b: Node) -> void:
		if b == level.player:
			level.on_pickup(self)

	func _draw() -> void:
		match kind:
			"coin":
				draw_circle(Vector2.ZERO, 14, Color("e3b341"))
				draw_circle(Vector2.ZERO, 9, Color("f5d77a"))
				draw_rect(Rect2(-2, -6, 4, 12), Color("b8861b"))
			"book":
				draw_rect(Rect2(-14, -11, 28, 22), Color("58a6ff"))
				draw_rect(Rect2(-14, -11, 5, 22), Color("1f4f7a"))
				draw_line(Vector2(-5, -4), Vector2(10, -4), Color.WHITE, 2.0)
				draw_line(Vector2(-5, 2), Vector2(10, 2), Color.WHITE, 2.0)
			"heart":
				draw_circle(Vector2(-6, -4), 8, Color("3fb950"))
				draw_circle(Vector2(6, -4), 8, Color("3fb950"))
				draw_colored_polygon(PackedVector2Array([Vector2(-14, -1), Vector2(14, -1), Vector2(0, 14)]), Color("3fb950"))
			"house":
				draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(0, -14), Vector2(16, 0)]), Color("f778ba"))
				draw_rect(Rect2(-11, 0, 22, 14), Color("f778ba"))
				draw_rect(Rect2(-3, 5, 6, 9), Color("7a2a50"))
			"lotus":
				draw_circle(Vector2(-8, 0), 7, Color("a371f7"))
				draw_circle(Vector2(8, 0), 7, Color("a371f7"))
				draw_circle(Vector2(0, -6), 8, Color("c9a8ff"))
				draw_rect(Rect2(-12, 5, 24, 5), Color("3fb950"))


class Bug extends Area2D:
	var level
	var x0 := 0.0
	var x1 := 0.0
	var dir := 1.0
	var t := 0.0
	var dead := false

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(42, 28)
		cs.shape = r
		add_child(cs)
		body_entered.connect(_on_body)

	func _process(delta: float) -> void:
		if dead:
			return
		t += delta
		position.x += dir * 70.0 * delta
		if position.x > x1:
			dir = -1.0
		elif position.x < x0:
			dir = 1.0
		queue_redraw()

	func _on_body(b: Node) -> void:
		if not dead and b == level.player:
			level.on_bug(self)

	func _draw() -> void:
		var c := Color("d73a49")
		var leg := sin(t * 18.0) * 4.0
		for i in 3:
			var lx := -12.0 + i * 12.0
			draw_line(Vector2(lx, 4), Vector2(lx - 6, 14 + leg * (1 if i % 2 == 0 else -1)), Color("5a1a22"), 3.0)
			draw_line(Vector2(lx, 4), Vector2(lx + 6, 14 - leg * (1 if i % 2 == 0 else -1)), Color("5a1a22"), 3.0)
		draw_circle(Vector2(-6, 0), 14, c)
		draw_circle(Vector2(8, 0), 12, c)
		draw_line(Vector2(1, -13), Vector2(1, 12), Color("7a1f2b"), 2.0)
		var ex := 10.0 * dir
		draw_circle(Vector2(ex, -4), 5, Color.WHITE)
		draw_circle(Vector2(ex + 1.5 * dir, -4), 2.5, Color("1b2233"))
		draw_line(Vector2(ex, -12), Vector2(ex + 6 * dir, -22), Color("5a1a22"), 2.0)


class Npc extends Area2D:
	var level
	var event_id := ""
	var look := {}
	var done := false
	var visual: Control

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 140)
		cs.shape = r
		cs.position = Vector2(0, -70)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.near_npc = self)
		body_exited.connect(func(b): if b == level.player and level.near_npc == self: level.near_npc = null)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if look.is_empty():
			draw_rect(Rect2(-36, -120, 72, 120), Color("2b3653"))
			draw_rect(Rect2(-26, -108, 52, 34), Color("79c0ff"))
			draw_rect(Rect2(-20, -60, 40, 8), Color("0d1117"))
			draw_string(ThemeDB.fallback_font, Vector2(-18, -82), "BANK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("0d1117"))
		if not done:
			var y := -170.0 + sin(Time.get_ticks_msec() / 250.0) * 4.0
			draw_circle(Vector2(0, y), 18, Color("f2a65a"))
			draw_string(ThemeDB.fallback_font, Vector2(-5, y + 9), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
			if level.near_npc == self and not level.dialog_open:
				draw_string(ThemeDB.fallback_font, Vector2(-46, y - 28), "Press E to talk", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


class Flag extends Area2D:
	var level
	var reached := false
	var birthday := false

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(50, 220)
		cs.shape = r
		cs.position = Vector2(0, -110)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.on_flag(self))

	func _draw() -> void:
		draw_rect(Rect2(-3, -190, 6, 190), Color("c9d1d9"))
		draw_circle(Vector2(0, -192), 6, Color("e3b341"))
		var c := Color("3fb950") if reached else Color("f2a65a")
		draw_colored_polygon(PackedVector2Array([Vector2(3, -186), Vector2(60, -166), Vector2(3, -146)]), c)
		draw_string(ThemeDB.fallback_font, Vector2(-34, 20), "life.push", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


class Goal extends Area2D:
	var level

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(80, 160)
		cs.shape = r
		cs.position = Vector2(0, -80)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.on_goal())

	func _draw() -> void:
		draw_rect(Rect2(-160, -380, 320, 380), Color("8fb3d9"))
		for row in 5:
			for col in 4:
				draw_rect(Rect2(-140 + col * 72, -360 + row * 60, 52, 38), Color("dfe9f5"))
		draw_rect(Rect2(-40, -130, 80, 130), Color("1b2233"))
		draw_rect(Rect2(-160, -410, 320, 34), Color("3b6ea5"))
		draw_string(ThemeDB.fallback_font, Vector2(-110, -386), "TECH PARK · YOUR FIRST JOB", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


# ================================================================ setup

func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	auto = args.has("--autorun")
	for a in args:
		if a.begins_with("--shot="):
			var p := a.trim_prefix("--shot=").split(":", true, 1)
			shot = p[0]
			shot_path = p[1]
	char_script = load("res://scripts/character.gd")
	if GameState.player_name == "":
		GameState.new_life("You", "Computer Science / IT")
	_build_world()
	_build_ui()
	_spawn_player()
	_refresh_hud()
	_toast("← → to move · Space to jump · E to talk · touch flags to life.push", "79c0ff", 5.0)
	if shot != "":
		_take_shot.call_deferred()


func _build_world() -> void:
	var bg := Node2D.new()
	bg.z_index = -10
	add_child(bg)
	var zones := [[0, 2150, "9cc3e6", "campus"], [2150, 4350, "e7a978", "city"], [4350, 6500, "c9d6e6", "park"]]
	for z in zones:
		_rect(bg, Rect2(z[0], -200, z[1] - z[0], GROUND_Y + 200), z[2])
	# campus: college building and trees
	_rect(bg, Rect2(180, 300, 620, 300), "d9c9a8")
	_rect(bg, Rect2(180, 280, 620, 24), "b49a73")
	for i in 6:
		_rect(bg, Rect2(210 + i * 96, 340, 52, 70), "7c95b3")
		_rect(bg, Rect2(210 + i * 96, 450, 52, 70), "7c95b3")
	for tx in [1000, 1250, 1750]:
		var tree := _circle_node(bg, Vector2(tx, 470), 70, "4f7d3f")
		_rect(bg, Rect2(tx - 10, 500, 20, 100), "6b4e3a")
		tree.z_index = 0
	# city: evening silhouettes with lit windows
	var heights := [260, 340, 200, 380, 300, 240, 360, 280, 320, 220, 300]
	for i in heights.size():
		var bx := 2200 + i * 195
		_rect(bg, Rect2(bx, GROUND_Y - heights[i], 160, heights[i]), "3a3f5c")
		for wy in range(int(GROUND_Y - heights[i]) + 20, int(GROUND_Y) - 40, 50):
			for wx in [bx + 20, bx + 70, bx + 120]:
				if (wx + wy) % 3 != 0:
					_rect(bg, Rect2(wx, wy, 18, 22), "f2c46d")
	# tech park: glass towers
	for i in 5:
		var gx := 4450 + i * 260
		var gh := 300 + (i % 3) * 70
		_rect(bg, Rect2(gx, GROUND_Y - gh, 200, gh), "a9c4e2")
		for wy in range(int(GROUND_Y - gh) + 16, int(GROUND_Y) - 20, 36):
			_rect(bg, Rect2(gx + 12, wy, 176, 18), "cfe0f2")
	# zone signs
	for s in [[60, "CAMPUS · age 21"], [2180, "PUNE · first salary city"], [4380, "TECH PARK"]]:
		var l := Label.new()
		l.text = s[1]
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color("1b2233"))
		l.position = Vector2(s[0], 120)
		bg.add_child(l)

	for seg in SEGMENTS:
		var w: float = seg[1] - seg[0]
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w, 220)
		cs.shape = r
		cs.position = Vector2(seg[0] + w / 2.0, GROUND_Y + 110)
		body.add_child(cs)
		add_child(body)
		var city: bool = seg[0] >= 2150 and seg[0] < 4350
		_rect(self, Rect2(seg[0], GROUND_Y, w, 220), "5a5f6e" if city else "6b4e3a")
		_rect(self, Rect2(seg[0], GROUND_Y, w, 16), "8a8f98" if city else "6a9f58")
	for p in PLATFORMS:
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(p[2], 20)
		cs.shape = r
		cs.one_way_collision = true
		cs.position = Vector2(p[0] + p[2] / 2.0, p[1] + 10)
		body.add_child(cs)
		add_child(body)
		_rect(self, Rect2(p[0], p[1], p[2], 20), "b48a5a")
		_rect(self, Rect2(p[0], p[1], p[2], 6), "d9b27c")

	# pickups: clusters along the way
	var plan := [
		["coin", 300, 540], ["coin", 340, 540], ["coin", 380, 540], ["book", 690, 430], ["coin", 1060, 400], ["coin", 1100, 400],
		["heart", 1520, 430], ["house", 1760, 540], ["house", 1820, 540], ["coin", 2050, 540], ["lotus", 2330, 420], ["coin", 2600, 540],
		["coin", 2640, 540], ["book", 2810, 430], ["heart", 3200, 540], ["coin", 3480, 410], ["coin", 3520, 410], ["coin", 3560, 410],
		["lotus", 3750, 540], ["house", 4150, 540], ["book", 4360, 430], ["coin", 4700, 540], ["coin", 4740, 540], ["book", 5020, 420],
		["book", 5080, 420], ["heart", 5450, 540], ["lotus", 5900, 540], ["coin", 6050, 540], ["coin", 6090, 540],
	]
	for item in plan:
		var pk := Pickup.new()
		pk.level = self
		pk.kind = item[0]
		pk.position = Vector2(item[1], item[2])
		add_child(pk)
	for b in BUGS:
		var bug := Bug.new()
		bug.level = self
		bug.x0 = b[0]
		bug.x1 = b[1]
		bug.position = Vector2(b[0], GROUND_Y - 16)
		add_child(bug)
		bugs.append(bug)
	for n in NPCS:
		var npc := Npc.new()
		npc.level = self
		npc.event_id = n[1]
		npc.look = CAST.get(n[2], {})
		npc.position = Vector2(n[0], GROUND_Y)
		add_child(npc)
		if not npc.look.is_empty():
			var v := Control.new()
			v.set_script(char_script)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			npc.add_child(v)
			v.position = Vector2(-50, -150)
			v.size = Vector2(100, 150)
			v.call("setup", npc.look, "neutral")
			npc.visual = v
		npcs.append(npc)
	for f in FLAGS:
		var flag := Flag.new()
		flag.level = self
		flag.birthday = f[1]
		flag.position = Vector2(f[0], GROUND_Y)
		add_child(flag)
	var goal := Goal.new()
	goal.level = self
	goal.position = Vector2(6200, GROUND_Y)
	goal.z_index = -5
	add_child(goal)


func _rect(parent: Node, r: Rect2, color: String) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(color)
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _circle_node(parent: Node, center: Vector2, radius: float, color: String) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	p.polygon = pts
	p.color = Color(color)
	parent.add_child(p)
	return p


func _spawn_player() -> void:
	player = Player.new()
	player.level = self
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 80)
	cs.shape = r
	player.add_child(cs)
	var v := Control.new()
	v.set_script(char_script)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.add_child(v)
	v.position = Vector2(-40, -78)
	v.size = Vector2(80, 118)
	v.pivot_offset = Vector2(40, 59)
	v.call("setup", PLAYER_LOOKS[GameState.look % PLAYER_LOOKS.size()], "happy")
	player.visual = v
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = int(LEVEL_END)
	cam.limit_top = -200
	cam.limit_bottom = 800
	cam.position = Vector2(0, -140)
	cam.position_smoothing_enabled = true
	player.add_child(cam)
	player.position = last_flag_pos
	add_child(player)


# ================================================================ UI

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	ui_root = Control.new()
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.size = Vector2(1280, 800)
	ui.add_child(ui_root)
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Inter", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "DejaVu Sans"])
	bold_font = SystemFont.new()
	bold_font.font_names = ui_font.font_names
	bold_font.font_weight = 700
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Menlo", "DejaVu Sans Mono"])
	var t := Theme.new()
	t.default_font = ui_font
	t.default_font_size = 15
	ui_root.theme = t

	hud_label = _lbl("", 15, "e8ecf4", "bold")
	var ps := _box("0f1420", 10)
	ps.content_margin_left = 14
	ps.content_margin_right = 14
	ps.content_margin_top = 10
	ps.content_margin_bottom = 10
	hud_label.add_theme_stylebox_override("normal", ps)
	_place(hud_label, ui_root, Vector2(16, 14), Vector2(0, 44))
	var x := 676
	for key in METERS:
		var p := _panel(ui_root, Vector2(x, 14), Vector2(110, 46), "0f1420", 10)
		_place(_lbl(METERS[key], 12, "aab3c5"), p, Vector2(12, 6), Vector2(86, 16))
		var v := _lbl("", 13, "e8ecf4", "bold")
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(v, p, Vector2(12, 5), Vector2(86, 16))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _box("2a3346", 4))
		bar.add_theme_stylebox_override("fill", _box(METER_COLORS[key], 4))
		_place(bar, p, Vector2(12, 29), Vector2(86, 8))
		meter_labels[key] = v
		meter_bars[key] = bar
		x += 118
	push_button = _button("", "0f1420", "f2a65a", "f2a65a", 13)
	push_button.pressed.connect(_manual_push)
	push_button.focus_mode = Control.FOCUS_NONE
	_place(push_button, ui_root, Vector2(16, 748), Vector2(0, 36))
	var back := _button("Exit to title", "0f1420", "e8ecf4", "2b3653", 13)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	_place(back, ui_root, Vector2(1140, 748), Vector2(124, 36))
	toast = _lbl("", 14, "e8ecf4", "bold")
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ts := _box("0f1420", 10, "7ee0a1", 1)
	ts.content_margin_top = 7
	ts.content_margin_bottom = 7
	toast.add_theme_stylebox_override("normal", ts)
	toast.visible = false
	_place(toast, ui_root, Vector2(300, 748), Vector2(820, 38))
	dialog = Control.new()
	dialog.size = Vector2(1280, 800)
	dialog.visible = false
	ui_root.add_child(dialog)


func _refresh_hud() -> void:
	var s := GameState
	hud_label.text = "%s  ·  Age %d  ·  Level 1: Campus to first job  ·  clones %d" % [s.player_name, s.age, s.clones_left]
	hud_label.size = Vector2(0, 44)
	for key in METERS:
		meter_labels[key].text = str(s.meters[key])
		meter_bars[key].value = s.meters[key]
	var n := s.unpushed_count()
	push_button.text = "life.push  ·  %d decision(s) not saved" % n if n > 0 else "life.push  ·  all saved"
	push_button.size = Vector2(0, 36)
	if player and not dead_state:
		player.visual.call("set_mood", _player_mood())


func _player_mood() -> String:
	var m := GameState.meters
	if int(m["health"]) < 25 or int(m["peace"]) < 20:
		return "sad"
	if int(m["money"]) < 15 or int(m["health"]) < 40 or int(m["family"]) < 25:
		return "worried"
	return "happy"


func _toast(text: String, color := "7ee0a1", secs := 2.6) -> void:
	toast.text = text
	(toast.get_theme_stylebox("normal") as StyleBoxFlat).border_color = Color(color)
	toast.visible = true
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


func _float_text(at: Vector2, text: String, color: String) -> void:
	var l := _lbl(text, 18, color, "bold")
	l.add_theme_color_override("font_outline_color", Color("0d1117"))
	l.add_theme_constant_override("outline_size", 5)
	l.position = at + Vector2(-40, -40)
	l.z_index = 20
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- small UI helpers

func _place(node: Control, parent: Node, pos: Vector2, sz: Vector2) -> Control:
	parent.add_child(node)
	node.position = pos
	node.size = sz
	return node


func _box(bg: String, radius := 10, border := "", bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.set_corner_radius_all(radius)
	if border != "":
		s.border_color = Color(border)
		s.set_border_width_all(bw)
	return s


func _panel(parent: Node, pos: Vector2, sz: Vector2, bg: String, radius := 12, border := "", bw := 0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(bg, radius, border, bw))
	_place(p, parent, pos, sz)
	return p


func _lbl(text: String, sz := 15, color := "e8ecf4", style := "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(color))
	if style == "mono":
		l.add_theme_font_override("font", mono_font)
	elif style == "bold":
		l.add_theme_font_override("font", bold_font)
	return l


func _wrap(l: Label, width: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


func _chip(text: String, bg: String, fg := "ffffff", sz := 12) -> Label:
	var l := _lbl(text, sz, fg, "bold")
	var st := _box(bg, 6)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", st)
	return l


func _button(text: String, bg := "151d30", fg := "e8ecf4", border := "2b3653", sz := 14, style := "ui") -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", sz)
	if style == "bold":
		b.add_theme_font_override("font", bold_font)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color(fg))
	b.add_theme_color_override("font_disabled_color", Color("6e7681"))
	var normal := _box(bg, 10, border, 1)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(bg).lightened(0.12)
	hover.border_color = Color("7ee0a1")
	hover.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b


# ================================================================ gameplay events

func _physics_process(_delta: float) -> void:
	if player and not dead_state and not goal_done and player.position.y > 900.0:
		_die("You fell into a gap. Some deadlines swallow you whole.")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if near_npc and not near_npc.done and not dialog_open and not dead_state:
			_open_dialog(near_npc)


func on_pickup(p: Pickup) -> void:
	var info: Array = PICKUPS[p.kind]
	GameState.apply_effects({info[0]: info[1]})
	_float_text(p.position, "+%d %s" % [info[1], METERS[info[0]]], METER_COLORS[info[0]])
	p.queue_free()
	_refresh_hud()


func on_bug(bug: Bug) -> void:
	if dead_state:
		return
	if player.velocity.y > 40.0 and player.position.y < bug.position.y - 18.0:
		bug.dead = true
		var tw := create_tween()
		tw.tween_property(bug, "scale", Vector2(1.4, 0.2), 0.15)
		tw.tween_callback(bug.queue_free)
		player.velocity.y = -520.0
		GameState.apply_effects({"career": 2})
		_float_text(bug.position, "Bug fixed! +2 Career", "58a6ff")
	elif player.invuln <= 0.0:
		GameState.apply_effects({"health": -8})
		player.invuln = 1.2
		player.velocity.y = -380.0
		_float_text(player.position, "A bug bit you! -8 Health", "ff7b72")
		if int(GameState.meters["health"]) <= 0:
			_die("Too many bugs, too little sleep. Your health ran out.")
	_refresh_hud()


func on_flag(flag: Flag) -> void:
	if flag.reached or dead_state:
		return
	flag.reached = true
	flag.queue_redraw()
	if flag.birthday:
		var drift := GameState.advance_year()
		_float_text(flag.position + Vector2(0, -200), "Happy birthday! You're %d" % GameState.age, "f2a65a")
		_toast("Age %d. %s" % [GameState.age, drift], "f2a65a")
	last_flag_pos = flag.position + Vector2(0, -50)
	var n := GameState.push()
	_float_text(flag.position + Vector2(0, -160), "life.push · progress saved", "7ee0a1")
	if not flag.birthday:
		_toast("Checkpoint: life.push saved %d decision(s). If you fall, life.clone brings you back here." % n)
	_refresh_hud()


func _manual_push() -> void:
	var n := GameState.push()
	last_flag_pos = player.position + Vector2(0, -10) if player.is_on_floor() else last_flag_pos
	_toast("life.push · %d decision(s) saved. You'll come back here if you fall." % n)
	_refresh_hud()


func on_goal() -> void:
	if goal_done or dead_state:
		return
	goal_done = true
	player.frozen = true
	player.visual.call("set_mood", "happy")
	_clear_dialog()
	dialog.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	_place(dim, dialog, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(dialog, Vector2(240, 120), Vector2(800, 520), "0f1420", 20, "2b3653", 1)
	_place(_chip("LEVEL 1 COMPLETE", "238636", "ffffff", 14), p, Vector2(36, 32), Vector2(0, 0))
	_place(_lbl("You made it to your first job!", 30, "e8ecf4", "bold"), p, Vector2(36, 70), Vector2(720, 40))
	var s := GameState
	var mx := 36
	for key in METERS:
		var mp := _panel(p, Vector2(mx, 136), Vector2(136, 70), "151d30", 12)
		_place(_lbl(METERS[key], 13, "aab3c5"), mp, Vector2(14, 10), Vector2(110, 16))
		_place(_lbl(str(s.meters[key]), 26, METER_COLORS[key], "bold"), mp, Vector2(14, 30), Vector2(110, 32))
		mx += 146
	var decided := 0
	for n in npcs:
		if n.done:
			decided += 1
	_place(_lbl("Decisions made: %d of %d  ·  saved with life.push: %d  ·  clones used: %d" % [decided, npcs.size(), s.pushed_count(), 3 - s.clones_left], 16, "e8ecf4"), p, Vector2(36, 232), Vector2(720, 22))
	_place(_wrap(_lbl("Next: Level 2, Early career in Bengaluru (night shifts, onsite offers, your sister's wedding in release week).", 16, "aab3c5"), 720), p, Vector2(36, 274), Vector2(720, 50))
	var again := _button("Play again", "238636", "ffffff", "2ea043", 17, "bold")
	again.pressed.connect(_restart)
	_place(again, p, Vector2(36, 420), Vector2(200, 56))
	var title := _button("Back to title", "151d30", "e8ecf4", "2b3653", 17)
	title.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	_place(title, p, Vector2(252, 420), Vector2(200, 56))
	if shot == "goal":
		return
	if auto:
		print("== LEVEL COMPLETE ==")
		print("Meters: ", s.meters)
		print("Decisions: %d/%d · pushed %d · clones used %d" % [decided, npcs.size(), s.pushed_count(), 3 - s.clones_left])
		get_tree().quit()


func _restart() -> void:
	GameState.new_life(GameState.player_name, GameState.branch)
	get_tree().reload_current_scene()


func _die(reason: String) -> void:
	if dead_state:
		return
	dead_state = true
	player.frozen = true
	player.visual.call("set_mood", "ko")
	if auto:
		print("DIED at x=%d: %s" % [int(player.position.x), reason])
	_clear_dialog()
	dialog.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0, 0, 0.55)
	_place(dim, dialog, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(dialog, Vector2(290, 170), Vector2(700, 420), "1a0d10", 20, "6e2a2f", 1)
	_place(_lbl("fatal: process life terminated", 26, "ff7b72", "mono"), p, Vector2(40, 40), Vector2(620, 34))
	_place(_wrap(_lbl(reason, 18, "e8ecf4"), 620), p, Vector2(40, 92), Vector2(620, 50))
	if GameState.clones_left > 0:
		_place(_wrap(_lbl("life.clone brings you back at your last checkpoint flag. %d decision(s) you didn't push will be lost. Clones left: %d." % [GameState.unpushed_count(), GameState.clones_left], 16, "aab3c5"), 620), p, Vector2(40, 160), Vector2(620, 60))
		var b := _button("Come back  ·  life.clone", "238636", "ffffff", "2ea043", 17, "bold")
		b.pressed.connect(_on_clone)
		_place(b, p, Vector2(40, 320), Vector2(320, 58))
		if auto and shot != "death":
			_on_clone.call_deferred()
	else:
		_place(_lbl("No clones left. Game over.", 18, "aab3c5"), p, Vector2(40, 170), Vector2(620, 24))
		var b := _button("Try again", "151d30", "e8ecf4", "2b3653", 17, "bold")
		b.pressed.connect(_restart)
		_place(b, p, Vector2(40, 320), Vector2(240, 58))
		if auto:
			print("GAME OVER")
			get_tree().quit()


func _on_clone() -> void:
	var lost := GameState.do_clone()
	for n in npcs:
		if not GameState.used_events.has(n.event_id):
			n.done = false
	player.position = last_flag_pos
	player.velocity = Vector2.ZERO
	player.invuln = 1.5
	dead_state = false
	player.frozen = false
	dialog.visible = false
	_clear_dialog()
	_toast("life.clone · back at your last checkpoint · %d unsaved decision(s) lost" % lost, "ff7b72")
	_refresh_hud()


# ================================================================ decisions

func _clear_dialog() -> void:
	for c in dialog.get_children():
		c.queue_free()


func _open_dialog(npc: Npc) -> void:
	var e: Dictionary = EventManager.events.get(npc.event_id, {})
	if e.is_empty():
		return
	dialog_open = true
	current_npc = npc
	player.frozen = true
	_clear_dialog()
	dialog.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	_place(dim, dialog, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(dialog, Vector2(90, 90), Vector2(1100, 620), "0f1420", 22, "2b3653", 1)
	if not npc.look.is_empty():
		var v := Control.new()
		v.set_script(char_script)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(v, p, Vector2(30, 40), Vector2(190, 290))
		v.call("setup", npc.look, e.get("mood", "neutral"))
	else:
		_place(_chip("BANK SMS", "2b3653", "79c0ff", 16), p, Vector2(60, 120), Vector2(0, 0))
	_place(_lbl(String(e.get("time", "")).to_upper(), 13, "f2a65a", "bold"), p, Vector2(250, 34), Vector2(800, 18))
	_place(_lbl(e.get("speaker", ""), 20, "e8ecf4", "bold"), p, Vector2(250, 58), Vector2(800, 28))
	var bub := _panel(p, Vector2(250, 98), Vector2(820, 170), "fbf7ef", 20)
	var text: String = e.get("text", "")
	if e.has("messages"):
		text = "\n".join(PackedStringArray(e["messages"]))
	_place(_wrap(_lbl(text, 19, "1b2233"), 780), bub, Vector2(20, 16), Vector2(780, 140))
	var hint := _wrap(_lbl("", 15, "1b2233"), 780)
	var hs := _box("e9e1ff", 12)
	hs.content_margin_left = 12
	hs.content_margin_right = 12
	hs.content_margin_top = 8
	hs.content_margin_bottom = 8
	hint.add_theme_stylebox_override("normal", hs)
	hint.visible = false
	var sx := 250
	for opt in e.get("options", []):
		var cmd: String = opt.get("command", "life.commit")
		if SECONDARY.has(cmd):
			var b := _button("%s  ·  %s" % [ACTIONS.get(cmd, cmd), cmd], "151d30", "c9a8ff" if cmd == "life.stash" else "79c0ff", "2b3653", 13)
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_on_choice.bind(opt, b, hint))
			_place(b, p, Vector2(sx, 280), Vector2(0, 36))
			sx += int(b.get_minimum_size().x) + 10
	var walk := _button("Walk away (decide later)", "151d30", "aab3c5", "2b3653", 13)
	walk.focus_mode = Control.FOCUS_NONE
	walk.pressed.connect(_close_dialog)
	_place(walk, p, Vector2(sx, 280), Vector2(0, 36))
	_place(hint, p, Vector2(250, 324), Vector2(820, 0))
	var mains := []
	for opt in e.get("options", []):
		if not SECONDARY.has(opt.get("command", "life.commit")):
			mains.append(opt)
	var cw := int((1040 - (mains.size() - 1) * 14) / mains.size())
	for i in mains.size():
		var card := _choice_card(mains[i], cw, hint)
		_place(card, p, Vector2(30 + i * (cw + 14), 420), Vector2(cw, 170))
	if shot == "dialog":
		return
	if auto:
		var pick: Dictionary = mains.pick_random()
		_on_choice.call_deferred(pick, null, hint)


func _choice_card(opt: Dictionary, width: int, hint: Label) -> Button:
	var cmd: String = opt.get("command", "life.commit")
	var b := _button("", "151d30", "e8ecf4", "2b3653")
	b.focus_mode = Control.FOCUS_NONE
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, b, Vector2(18, 14), Vector2(width - 36, 140))
	_place(_chip(ACTIONS.get(cmd, "DECIDE"), "238636"), inner, Vector2(0, 0), Vector2(0, 0))
	var label := _wrap(_lbl(opt.get("label", ""), 18, "e8ecf4", "bold"), width - 36)
	label.max_lines_visible = 2
	_place(label, inner, Vector2(0, 32), Vector2(width - 36, 50))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(row, inner, Vector2(0, 90), Vector2(width - 36, 24))
	var eff: Dictionary = opt.get("effects", {})
	for key in METERS:
		if eff.has(key) and int(eff[key]) != 0:
			var d := int(eff[key])
			row.add_child(_chip("%s %s" % [METERS[key], "↑" if d > 0 else "↓"], "2a3346", METER_COLORS[key], 12))
	for key in opt.get("random", {}):
		if METERS.has(key):
			row.add_child(_chip("%s ?" % METERS[key], "2a3346", METER_COLORS[key], 12))
	_place(_lbl(cmd, 12, "aab3c5", "mono"), inner, Vector2(0, 124), Vector2(200, 16))
	b.pressed.connect(_on_choice.bind(opt, b, hint))
	return b


func _on_choice(opt: Dictionary, b: Button, hint: Label) -> void:
	var cmd: String = opt.get("command", "life.commit")
	var e: Dictionary = EventManager.events.get(current_npc.event_id, {})
	if cmd == "life.pull" or cmd == "life.fetch":
		hint.text = opt.get("hint", "")
		hint.visible = true
		if b:
			b.disabled = true
		return
	if cmd == "life.stash":
		_toast("life.stash · you walk away for now. They'll still be here.", "c9a8ff")
		_close_dialog()
		return
	var msg: String = opt.get("message", String(opt.get("label", "")).to_lower())
	var before := GameState.meters.duplicate()
	GameState.apply_option(opt, e.get("id", ""))
	GameState.commit(msg)
	current_npc.done = true
	var net := 0
	var y := 0.0
	for key in METERS:
		var d := int(GameState.meters[key]) - int(before[key])
		net += d
		if d != 0:
			_float_text(player.position + Vector2(0, -60 - y), "%s %+d" % [METERS[key], d], METER_COLORS[key])
			y += 30.0
	if current_npc.visual:
		current_npc.visual.call("set_mood", "happy" if net >= 0 else "sad")
	_toast("$ %s -m \"%s\"" % ["life.commit" if cmd == "life.commit" else cmd + " && life.commit", msg])
	_close_dialog()
	if int(GameState.meters["health"]) <= 0:
		_die("You pushed yourself too hard. Your health ran out.")


func _close_dialog() -> void:
	dialog_open = false
	dialog.visible = false
	_clear_dialog()
	if not dead_state and not goal_done:
		player.frozen = false
	_refresh_hud()


# ================================================================ testing helpers

func auto_input(p: Player) -> Array:
	var jump := false
	var ahead := p.position.x + 70.0
	var on_ground := false
	for seg in SEGMENTS:
		if ahead >= seg[0] and ahead <= seg[1]:
			on_ground = true
	if not on_ground:
		jump = true
	for bug in bugs:
		if is_instance_valid(bug) and not bug.dead and bug.position.x > p.position.x and bug.position.x - p.position.x < 120.0:
			jump = true
	if near_npc and not near_npc.done and not dialog_open:
		_open_dialog.call_deferred(near_npc)
	return [1.0, jump]


func _take_shot() -> void:
	match shot:
		"dialog":
			player.position = Vector2(NPCS[1][0] - 40, GROUND_Y - 40)
			for i in 20:
				await get_tree().physics_frame
			_open_dialog(npcs[1])
		"death":
			player.position = Vector2(2000, GROUND_Y - 40)
			for i in 20:
				await get_tree().physics_frame
			_die("You fell into a gap. Some deadlines swallow you whole.")
		"goal":
			player.position = Vector2(6150, GROUND_Y - 40)
		_:
			player.position = Vector2(float(shot), GROUND_Y - 40)
	for i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()
