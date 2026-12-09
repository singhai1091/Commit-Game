extends Node2D
## COMMIT v1.0 — walk around your Pune neighbourhood (top-down).
## Arrows/WASD move, E talks or enters, 1-9 choose, Esc closes, Tab opens your journal.
## Places: your PG, chai tapri, park, temple, gym, office, cricket ground, restaurant, hotel, mall.
## Fun: mini-games (cricket nets, office bug squash), friends who remember you, surprises
## (rain, Ganpati procession, a stray dog, the boss calling at night), and things to unlock
## (Pune stamps, achievements, a bike).

const T := 48.0                      # one tile on screen (16px art × 3)
const W := 64
const H := 44
const SPEED := 230.0
const COLS := 27
const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const WEEKDAY_SLOTS := ["morning", "work", "evening", "night"]
const WEEKEND_SLOTS := ["morning", "afternoon", "evening", "night"]
const SLOT_TIME := {"morning": "7:30 am", "work": "9:00 am", "afternoon": "1:00 pm", "evening": "6:30 pm", "night": "10:00 pm"}
const SLOT_TINT := {"morning": Color(1.0, 0.92, 0.75, 0.10), "work": Color(1, 1, 1, 0.0), "afternoon": Color(1, 1, 1, 0.0), "evening": Color(0.95, 0.5, 0.2, 0.20), "night": Color(0.05, 0.08, 0.25, 0.52)}
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
# character rows in the sprite sheet (each has 3 frames down the rows, 4 facings across)
const CHAR_BASE := {"green": 23, "red": 104, "cap": 185, "worker": 266, "bald": 347, "dark": 428}
const PLAYER_LOOKS := ["cap", "green", "dark", "red"]
const ACTIONS := {"life.commit": "DECIDE", "life.stash": "PUT OFF", "life.pull": "ASK", "life.fetch": "FIND OUT", "life.remote": "STAY CONNECTED", "life.hotfix": "FIX IT NOW", "life.sleep": "REST", "life.call": "CALL", "life.add": "TAKE IT ON"}

# building: id, name, tile rect, wall tile, front style, door x offset
const BUILDINGS := [
	{"id": "home", "name": "Your PG", "rect": [3, 3, 9, 8], "wall": 180, "style": "house"},
	{"id": "chai", "name": "Raju's Chai Tapri", "rect": [13, 12, 5, 5], "wall": 72, "style": "stall"},
	{"id": "temple", "name": "Ganesh Temple", "rect": [24, 12, 7, 7], "wall": 180, "style": "temple"},
	{"id": "gym", "name": "Iron Gym", "rect": [33, 12, 7, 7], "wall": 99, "style": "shop"},
	{"id": "office", "name": "TechNova IT Park", "rect": [46, 2, 16, 13], "wall": 99, "style": "glass"},
	{"id": "restaurant", "name": "Spice Route Restaurant", "rect": [24, 25, 8, 7], "wall": 72, "style": "stall"},
	{"id": "hotel", "name": "Hotel Deccan Residency", "rect": [34, 24, 7, 11], "wall": 72, "style": "house"},
	{"id": "mall", "name": "Phoenix Square Mall", "rect": [46, 25, 15, 10], "wall": 99, "style": "glass"},
]
# open-air places: id, name, tile rect, entry point
const GROUNDS := [
	{"id": "park", "name": "Baner Hill Park", "rect": [24, 2, 16, 8], "entry": [31, 10]},
	{"id": "ground", "name": "Aundh Cricket Ground", "rect": [2, 25, 16, 13], "entry": [10, 38]},
]
const PLACE_ACTS := {
	"home": ["sleep", "sleep_in", "yoga_home", "cook", "call_home", "online_course", "side_project", "meditate"],
	"chai": ["chai"],
	"park": ["run", "yoga_park", "evening_walk"],
	"temple": ["temple"],
	"gym": ["gym"],
	"office": ["work", "stay_late", "team_lunch"],
	"ground": ["nets", "badminton"],
	"restaurant": ["dinner_out", "street_food"],
	"hotel": ["brunch", "office_party"],
	"mall": ["movie", "shopping", "buy_bike"],
}
const EXTRA_ACTS := {
	"sleep": {"label": "Go to sleep (end the day)", "slots": ["evening", "night"]},
	"chai": {"label": "Cutting chai", "slots": ["morning", "afternoon", "evening", "work"], "effects": {"peace": 2, "network": 1}, "price": 20},
	"work": {"label": "Start work: squash today's bugs (mini-game)", "slots": ["morning", "work"], "weekday": true},
	"nets": {"label": "Cricket nets (mini-game)", "slots": ["morning", "afternoon", "evening"]},
	"buy_bike": {"label": "Buy a second-hand bike", "slots": ["afternoon", "evening", "morning"], "price": 12000},
}
const FRIENDS := {
	"rohan": {"name": "Rohan", "look": "green", "who": "college friend"},
	"meera": {"name": "Meera", "look": "dark", "who": "your teammate"},
	"raju": {"name": "Raju", "look": "bald", "who": "chai wala"},
	"vikram": {"name": "Vikram", "look": "red", "who": "your manager"},
}
# where people are, by slot: place id or "" (not around)
const SCHEDULE := {
	"rohan": {"morning": "park", "afternoon": "ground", "evening": "chai", "night": ""},
	"meera": {"morning": "", "work": "office", "afternoon": "mall", "evening": "restaurant", "night": ""},
	"raju": {"morning": "chai", "work": "chai", "afternoon": "chai", "evening": "chai", "night": ""},
	"vikram": {"work": "office", "morning": "office", "evening": "office"},
}
const SPEAKER_TO_FRIEND := {"Rohan": "rohan", "Meera": "meera", "Vikram": "vikram", "Raju": "raju"}
const ACHIEVEMENTS := {
	"first_day": "First day at work",
	"chai_5": "Chai lover: 5 cutting chais",
	"fifty": "Half-century at the nets",
	"bug_hunter": "Bug hunter: 12 bugs in one go",
	"best_friend": "Best friends: 5 hearts with someone",
	"good_boy": "Adopted Bhidu the street dog",
	"bike": "Got your own wheels",
	"explorer": "Explorer: all 10 Pune stamps",
	"festival": "Danced in the Ganpati procession",
	"week": "Survived your first week",
}

var acts := {}
var ground_layer: TileMapLayer
var deco_layer: TileMapLayer
var world: Node2D
var player: CharacterBody2D
var player_sprite: AnimatedSprite2D
var cam: Camera2D
var facing := "down"
var npcs := {}
var places := {}            # id -> {name, door (world pos), rect}
var near_id := ""
var near_kind := ""
var dog: Node2D
var dog_follow := false
var rain: CPUParticles2D
var procession: Node2D

var ui: CanvasLayer
var hud_time: Label
var hud_wallet: Label
var hud_stamps: Label
var meter_bars := {}
var hint: Label
var prompt: Label
var tint: ColorRect
var dialog: Panel
var dialog_name: Label
var dialog_text: Label
var dialog_opts: VBoxContainer
var dialog_choices: Array = []
var dialog_open := false
var overlay: Control
var toast: Label
var minimap: Control
var journal: Panel
var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
var sfx := {}
var bug_tex: Texture2D

var day := 0
var slot := 0
var wallet := 8000.0
var weekly_pay := 7000.0
var spent_today := 0.0
var events_done := 0
var today_event := {}
var event_holder := ""
var surprise := ""
var bike := false
var minigame := ""
var mg := {}
var auto := false
var auto_t := 0.0
var shot := ""
var shot_path := ""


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
	if GameState.player_name == "":
		GameState.new_life("You", "Computer Science / IT")
	var f := FileAccess.open("res://data/activities.json", FileAccess.READ)
	acts = JSON.parse_string(f.get_as_text())
	for k in EXTRA_ACTS:
		acts[k] = EXTRA_ACTS[k]
	_money_setup()
	_load_sfx()
	bug_tex = load("res://assets/town/bug.png")
	_build_world()
	_spawn_player()
	_build_ui()
	if not GameState.flags.has("friends"):
		var fr := {}
		for id in FRIENDS:
			fr[id] = {"pts": 10, "last": -1, "met": false}
		GameState.flags["friends"] = fr
	for k in ["stamps", "achievements"]:
		if not GameState.flags.has(k):
			GameState.flags[k] = []
	_start_day()
	_toast("Arrows or WASD to walk · E to talk or go in · Tab for your journal", "79c0ff", 5.0)
	if shot != "":
		_take_shot.call_deferred()


func _money_setup() -> void:
	var plan: Dictionary = GameState.flags.get("plan", {})
	var in_hand := 30000.0
	if plan.has("ctc"):
		in_hand = float(plan["ctc"]) / 12.0 * 0.85
	weekly_pay = round(in_hand / 4.33 / 100.0) * 100.0
	var savings := float(GameState.p("savings", 0)) * float(plan.get("fx", 1.0))
	wallet = clampf(savings * 0.1, 5000.0, 50000.0) if savings > 0 else 8000.0


func _load_sfx() -> void:
	for n in [["step", "jump1"], ["coin", "coin1"], ["good", "upgrade1"], ["bad", "error3"], ["bat", "hit2"], ["out", "hurt1"], ["stamp", "secret2"], ["squash", "coin2"], ["door", "phaseJump1"], ["win", "upgrade2"]]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/sounds/%s.wav" % n[1])
		p.volume_db = -7.0
		add_child(p)
		sfx[n[0]] = p


func play_sfx(n: String) -> void:
	if sfx.has(n) and not auto:
		(sfx[n] as AudioStreamPlayer).play()


func _tile(id: int) -> Vector2i:
	return Vector2i(id % COLS, id / COLS)


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/town/urban.png")
	src.texture_region_size = Vector2i(16, 16)
	for r in 18:
		for c in COLS:
			src.create_tile(Vector2i(c, r))
	ts.add_source(src, 0)
	return ts


func _put(layer: TileMapLayer, x: int, y: int, id: int) -> void:
	layer.set_cell(Vector2i(x, y), 0, _tile(id))


func _wall(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.size / 2.0
	b.position = r.position
	b.add_child(cs)
	add_child(b)


func _build_world() -> void:
	var ts := _make_tileset()
	ground_layer = TileMapLayer.new()
	ground_layer.tile_set = ts
	ground_layer.scale = Vector2(3, 3)
	ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground_layer)
	deco_layer = TileMapLayer.new()
	deco_layer.tile_set = ts
	deco_layer.scale = Vector2(3, 3)
	deco_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(deco_layer)
	# pavement everywhere, then roads
	for y in H:
		for x in W:
			_put(ground_layer, x, y, 36)
	for y in H:
		for x in [20, 21, 42, 43]:
			_put(ground_layer, x, y, 406)
	for x in W:
		for y in [20, 21]:
			_put(ground_layer, x, y, 406)
	for x in [20, 21, 42, 43]:
		_put(ground_layer, x, 19, 405)
		_put(ground_layer, x, 22, 405)
	for y in [20, 21]:
		for x in [19, 22, 41, 44]:
			_put(ground_layer, x, y, 434)
	# parks and the cricket ground
	for g in GROUNDS:
		var r: Array = g["rect"]
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				_put(ground_layer, x, y, 28)
		places[g["id"]] = {"name": g["name"], "door": Vector2(float(g["entry"][0]) * T + T / 2.0, float(g["entry"][1]) * T + T / 2.0), "kind": "ground"}
		_sign(g["name"], Vector2(float(r[0]) * T, float(r[1]) * T - 30.0), float(r[2]) * T)
	# cricket pitch and nets
	for y in range(28, 35):
		_put(ground_layer, 9, y, 36)
		_put(ground_layer, 10, y, 36)
	for x in range(2, 18):
		_put(deco_layer, x, 25, 356)
	# park trees and benches
	for p in [[25, 3], [28, 5], [36, 3], [38, 7], [26, 8], [34, 6]]:
		_put(deco_layer, p[0], p[1], 265 if (p[0] + p[1]) % 2 == 0 else 292)
		_wall(Rect2(float(p[0]) * T + 10, float(p[1]) * T + 14, T - 20, T - 16))
	for p in [[30, 4], [32, 7]]:
		_put(deco_layer, p[0], p[1], 250)
	# street trees and lamps along the roads
	for x in range(1, W - 1, 4):
		if x in range(18, 24) or x in range(40, 46):
			continue
		_put(deco_layer, x, 23, 167)
	for y in range(1, H - 1, 5):
		_put(deco_layer, 1, y, 292)
		_put(deco_layer, W - 2, y, 265)
	# buildings
	for b in BUILDINGS:
		_building(b)
	# world edges
	_wall(Rect2(-T, -T, W * T + 2 * T, T))
	_wall(Rect2(-T, H * T, W * T + 2 * T, T))
	_wall(Rect2(-T, 0, T, H * T))
	_wall(Rect2(W * T, 0, T, H * T))
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	# people
	for id in FRIENDS:
		var n := _person(String(FRIENDS[id]["look"]), String(FRIENDS[id]["name"]))
		n.set_meta("id", id)
		world.add_child(n)
		npcs[id] = n
	# rain and the festival, hidden until a surprise needs them
	rain = CPUParticles2D.new()
	rain.amount = 400
	rain.lifetime = 0.8
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(900, 10)
	rain.direction = Vector2(-0.2, 1)
	rain.spread = 3
	rain.gravity = Vector2(0, 900)
	rain.initial_velocity_min = 700
	rain.initial_velocity_max = 900
	rain.scale_amount_min = 3.0
	rain.scale_amount_max = 5.0
	rain.color = Color(0.75, 0.85, 1.0, 0.85)
	rain.emitting = false
	rain.z_index = 40
	add_child(rain)


func _building(b: Dictionary) -> void:
	var r: Array = b["rect"]
	var x0: int = r[0]
	var y0: int = r[1]
	var w: int = r[2]
	var h: int = r[3]
	var front := 2
	# roof (9-slice) and front wall
	for y in range(y0, y0 + h - front):
		for x in range(x0, x0 + w):
			var top := y == y0
			var bot := y == y0 + h - front - 1
			var left := x == x0
			var right := x == x0 + w - 1
			var id := 109
			if top:
				id = 81 if left else (83 if right else 82)
			elif bot:
				id = 135 if left else (137 if right else 136)
			elif left:
				id = 108
			elif right:
				id = 110
			_put(ground_layer, x, y, id)
	var wall_id: int = b["wall"]
	for y in range(y0 + h - front, y0 + h):
		for x in range(x0, x0 + w):
			_put(ground_layer, x, y, wall_id)
	var door_x := x0 + w / 2
	var style: String = b["style"]
	var fy := y0 + h - 1
	if style == "glass":
		for x in range(x0 + 1, x0 + w - 1):
			_put(deco_layer, x, fy - 1, 386 if x == x0 + 1 else (388 if x == x0 + w - 2 else 387))
		_put(deco_layer, door_x, fy, 284)
		_put(deco_layer, door_x - 1, fy, 284)
	elif style == "stall":
		for x in range(x0, x0 + w):
			_put(deco_layer, x, fy - 1, 328 if x == x0 else (330 if x == x0 + w - 1 else 329))
		_put(deco_layer, door_x, fy, 283)
		for x in [x0 + 1, x0 + w - 2]:
			_put(deco_layer, x, fy, 363)
	else:
		for x in range(x0 + 1, x0 + w - 1):
			if x != door_x:
				_put(deco_layer, x, fy - 1, 335)
				_put(deco_layer, x, fy, 363 if x % 2 == 0 else 335)
		_put(deco_layer, door_x, fy, 283 if style == "house" else 284)
		_put(deco_layer, door_x, fy - 1, 335)
	_wall(Rect2(float(x0) * T, float(y0) * T, float(w) * T, float(h) * T - 6.0))
	var door := Vector2(float(door_x) * T + T / 2.0, float(y0 + h) * T + 10.0)
	places[b["id"]] = {"name": b["name"], "door": door, "kind": "building"}
	_sign(String(b["name"]), Vector2(float(x0) * T, float(y0) * T + 8.0), float(w) * T)


func _sign(text: String, pos: Vector2, width: float) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color("fbf7ef"))
	l.add_theme_color_override("font_outline_color", Color("2b2220"))
	l.add_theme_constant_override("outline_size", 7)
	l.position = pos
	l.size = Vector2(width, 26)
	l.z_index = 20
	add_child(l)


func _frames(look: String) -> SpriteFrames:
	var base: int = CHAR_BASE[look]
	var tex: Texture2D = load("res://assets/town/urban.png")
	var f := SpriteFrames.new()
	var dirs := {"left": 0, "down": 1, "up": 2, "right": 3}
	for d in dirs:
		for kind in ["idle", "walk"]:
			var anim := "%s_%s" % [kind, d]
			f.add_animation(anim)
			f.set_animation_speed(anim, 8)
			var rows := [0] if kind == "idle" else [1, 0, 2, 0]
			for rr in rows:
				var idx: int = base + int(rr) * COLS + int(dirs[d])
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2((idx % COLS) * 16, (idx / COLS) * 16, 16, 16)
				f.add_frame(anim, at)
	return f


func _person(look: String, name: String) -> Node2D:
	var n := Node2D.new()
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = _frames(look)
	s.scale = Vector2(3, 3)
	s.offset = Vector2(0, -8)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.play("idle_down")
	n.add_child(s)
	var tag := Label.new()
	tag.name = "Tag"
	tag.text = name
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", Color("fbf7ef"))
	tag.add_theme_color_override("font_outline_color", Color("1b2233"))
	tag.add_theme_constant_override("outline_size", 6)
	tag.position = Vector2(-60, 18)
	tag.size = Vector2(120, 20)
	n.add_child(tag)
	var mark := Label.new()
	mark.name = "Mark"
	mark.text = "!"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 26)
	mark.add_theme_color_override("font_color", Color("f2a65a"))
	mark.add_theme_color_override("font_outline_color", Color("1b2233"))
	mark.add_theme_constant_override("outline_size", 7)
	mark.position = Vector2(-20, -78)
	mark.size = Vector2(40, 30)
	mark.visible = false
	n.add_child(mark)
	return n


func _spawn_player() -> void:
	player = CharacterBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(26, 16)
	cs.shape = sh
	cs.position = Vector2(0, 8)
	player.add_child(cs)
	player_sprite = AnimatedSprite2D.new()
	player_sprite.sprite_frames = _frames(PLAYER_LOOKS[clampi(GameState.look, 0, 3)])
	player_sprite.scale = Vector2(3, 3)
	player_sprite.offset = Vector2(0, -8)
	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(player_sprite)
	world.add_child(player)
	player.position = places["home"]["door"] + Vector2(0, 30)
	cam = Camera2D.new()
	cam.zoom = Vector2(1, 1)
	cam.position_smoothing_enabled = true
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(W * T)
	cam.limit_bottom = int(H * T)
	player.add_child(cam)


# ================================================================ UI

func _box(bg: String, radius := 10, border := "", bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.set_corner_radius_all(radius)
	if border != "":
		s.border_color = Color(border)
		s.set_border_width_all(bw)
	return s


func _lbl(text: String, sz := 15, color := "e8ecf4", style := "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(color))
	if style == "bold":
		l.add_theme_font_override("font", bold_font)
	elif style == "mono":
		l.add_theme_font_override("font", mono_font)
	return l


func _place(node: Control, parent: Node, pos: Vector2, sz: Vector2) -> Control:
	parent.add_child(node)
	node.position = pos
	if sz != Vector2.ZERO:
		node.size = sz
	return node


func _panel(parent: Node, pos: Vector2, sz: Vector2, bg: String, radius := 12, border := "", bw := 0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(bg, radius, border, bw))
	_place(p, parent, pos, sz)
	return p


func _button(text: String, bg := "151d30", fg := "e8ecf4", sz := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", sz)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color(fg))
	b.add_theme_color_override("font_disabled_color", Color("6e7681"))
	var normal := _box(bg, 10, "2b3653", 1)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := normal.duplicate()
	hover.bg_color = Color(bg).lightened(0.12)
	hover.border_color = Color("7ee0a1")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Inter", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "DejaVu Sans"])
	bold_font = SystemFont.new()
	bold_font.font_names = ui_font.font_names
	bold_font.font_weight = 700
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Menlo", "DejaVu Sans Mono"])
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 15
	root.theme = th
	ui.add_child(root)
	tint = ColorRect.new()
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(tint, root, Vector2.ZERO, Vector2(1280, 800))
	# top-left: day, time, wallet, stamps
	var tl := _panel(root, Vector2(14, 12), Vector2(370, 76), "0f1420", 12, "2b3653", 1)
	tl.modulate.a = 0.94
	hud_time = _lbl("", 18, "e8ecf4", "bold")
	_place(hud_time, tl, Vector2(14, 8), Vector2(350, 24))
	hud_wallet = _lbl("", 14, "e3b341", "bold")
	_place(hud_wallet, tl, Vector2(14, 38), Vector2(200, 20))
	hud_stamps = _lbl("", 13, "c9a8ff")
	_place(hud_stamps, tl, Vector2(190, 40), Vector2(170, 20))
	# top-right: meters
	var tr := _panel(root, Vector2(1026, 12), Vector2(240, 120), "0f1420", 12, "2b3653", 1)
	tr.modulate.a = 0.94
	var y := 10
	for key in METERS:
		_place(_lbl(METERS[key], 11, "aab3c5"), tr, Vector2(12, y), Vector2(60, 14))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 100
		bar.add_theme_stylebox_override("background", _box("1d2536", 4))
		bar.add_theme_stylebox_override("fill", _box(METER_COLORS[key], 4))
		_place(bar, tr, Vector2(70, y + 3), Vector2(158, 9))
		meter_bars[key] = bar
		y += 21
	# minimap
	minimap = Control.new()
	minimap.draw.connect(_draw_minimap)
	_place(minimap, root, Vector2(1058, 600), Vector2(208, 143))
	# bottom hint
	hint = _lbl("", 13, "aab3c5")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(hint, root, Vector2(240, 770), Vector2(800, 20))
	prompt = _lbl("", 17, "0b0f19", "bold")
	var pst := _box("f2d58a", 10)
	pst.content_margin_left = 12
	pst.content_margin_right = 12
	pst.content_margin_top = 5
	pst.content_margin_bottom = 5
	prompt.add_theme_stylebox_override("normal", pst)
	prompt.visible = false
	_place(prompt, root, Vector2(0, 700), Vector2(0, 0))
	# dialog box (Pokémon style)
	dialog = _panel(root, Vector2(170, 520), Vector2(860, 250), "0f1420", 16, "f2d58a", 2)
	dialog_name = _lbl("", 15, "f2d58a", "bold")
	_place(dialog_name, dialog, Vector2(20, 12), Vector2(800, 20))
	dialog_text = _lbl("", 17, "e8ecf4")
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(dialog_text, dialog, Vector2(20, 38), Vector2(820, 60))
	dialog_opts = VBoxContainer.new()
	dialog_opts.add_theme_constant_override("separation", 5)
	_place(dialog_opts, dialog, Vector2(20, 100), Vector2(820, 140))
	dialog.visible = false
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(overlay, root, Vector2.ZERO, Vector2(1280, 800))
	toast = _lbl("", 15, "e8ecf4", "bold")
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ts := _box("0f1420", 10, "7ee0a1", 1)
	ts.content_margin_left = 14
	ts.content_margin_right = 14
	ts.content_margin_top = 7
	ts.content_margin_bottom = 7
	toast.add_theme_stylebox_override("normal", ts)
	toast.visible = false
	_place(toast, root, Vector2(0, 640), Vector2(0, 0))


func _refresh_hud() -> void:
	var dname: String = DAYS[day % 7]
	hud_time.text = "Day %d · %s · %s" % [day + 1, dname, SLOT_TIME.get(_slot(), "")]
	hud_wallet.text = "Wallet ₹%s%s" % [_num(wallet), "   · on a bike" if bike else ""]
	hud_stamps.text = "Pune stamps %d/10" % (GameState.flags["stamps"] as Array).size()
	for key in METERS:
		(meter_bars[key] as ProgressBar).value = int(GameState.meters[key])
	tint.color = SLOT_TINT.get(_slot(), Color(0, 0, 0, 0))
	if surprise == "rain":
		tint.color = tint.color.blend(Color(0.15, 0.2, 0.35, 0.25))
	hint.text = "WASD / arrows walk · E talk or go in · Tab journal" + ("  ·  Shift: ride your bike" if bike else "")
	minimap.queue_redraw()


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


func _toast(text: String, color := "7ee0a1", secs := 2.8) -> void:
	toast.text = text
	(toast.get_theme_stylebox("normal") as StyleBoxFlat).border_color = Color(color)
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.position.x = (1280 - toast.size.x) / 2.0
	toast.position.y = 704.0 if minigame != "" else 100.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


func _float_text(at: Vector2, text: String, color: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_font_override("font", bold_font)
	l.add_theme_color_override("font_color", Color(color))
	l.add_theme_color_override("font_outline_color", Color("0b0f19"))
	l.add_theme_constant_override("outline_size", 6)
	l.position = at + Vector2(-80, -90)
	l.z_index = 50
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50, 1.3)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.tween_callback(l.queue_free)


func _draw_minimap() -> void:
	var s := 208.0 / (W * T)
	minimap.draw_rect(Rect2(Vector2.ZERO, minimap.size), Color("0f1420", 0.92))
	minimap.draw_rect(Rect2(20 * T * s, 0, 2 * T * s, minimap.size.y), Color("3a4256"))
	minimap.draw_rect(Rect2(42 * T * s, 0, 2 * T * s, minimap.size.y), Color("3a4256"))
	minimap.draw_rect(Rect2(0, 20 * T * s, minimap.size.x, 2 * T * s), Color("3a4256"))
	for g in GROUNDS:
		var r: Array = g["rect"]
		minimap.draw_rect(Rect2(r[0] * T * s, r[1] * T * s, r[2] * T * s, r[3] * T * s), Color("2f8f6a"))
	for b in BUILDINGS:
		var r: Array = b["rect"]
		var col := Color("e3613b") if b["id"] == "home" else (Color("1f6feb") if b["id"] == "office" else Color("8a7a5f"))
		minimap.draw_rect(Rect2(r[0] * T * s, r[1] * T * s, r[2] * T * s, r[3] * T * s), col)
	for id in npcs:
		var n: Node2D = npcs[id]
		if n.visible and n.get_node("Mark").visible:
			minimap.draw_circle(n.position * s, 4, Color("f2a65a"))
	if player:
		minimap.draw_circle(player.position * s, 4.5, Color("ffffff"))
		minimap.draw_circle(player.position * s, 2.5, Color("ff3b30"))
	minimap.draw_string(ui_font, Vector2(6, 14), "Wakad · Pune", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("aab3c5"))


# ================================================================ time and the day

func _slots() -> Array:
	return WEEKEND_SLOTS if day % 7 >= 5 else WEEKDAY_SLOTS


func _slot() -> String:
	var s: Array = _slots()
	return String(s[mini(slot, s.size() - 1)])


func _start_day() -> void:
	slot = 0
	spent_today = 0.0
	player.position = places["home"]["door"] + Vector2(0, 30)
	# friends drift apart if you don't see them
	var fr: Dictionary = GameState.flags["friends"]
	for id in fr:
		if bool(fr[id]["met"]) and day - int(fr[id]["last"]) > 3:
			fr[id]["pts"] = maxi(0, int(fr[id]["pts"]) - 3)
	if day > 0 and day % 7 == 5:
		wallet += weekly_pay
		_toast("Salary credited: ₹%s  ·  life.fetch payday" % _num(weekly_pay), "e3b341", 4.0)
		play_sfx("coin")
	_pick_surprise()
	_pick_story()
	_place_people()
	_refresh_hud()


func _advance(n := 1) -> void:
	slot += n
	if slot >= _slots().size():
		slot = _slots().size() - 1
	# a weekday morning spent elsewhere: you're late for work
	if _slot() == "work" and day % 7 < 5 and not GameState.flags.has("worked_%d" % day):
		_toast("It's 9 am. Head to TechNova IT Park for work!", "f2a65a", 3.5)
	if _slot() == "evening" and day % 7 < 5 and not GameState.flags.has("worked_%d" % day) and slot >= 2:
		GameState.apply_effects({"career": -3})
		_toast("You skipped work today. Vikram noticed. Career -3", "ff7b72", 4.0)
		GameState.flags["worked_%d" % day] = "skipped"
	if _slot() == "night":
		_night_events()
	_place_people()
	_refresh_hud()


func _end_day() -> void:
	_close_dialog()
	var dname: String = DAYS[day % 7]
	play_sfx("good")
	if day % 7 == 6:
		_unlock("week")
		Sfx.jingle("week_done")
	day += 1
	if day % 2 == 0:
		GameState.advance_year()
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	_place(fade, overlay, Vector2.ZERO, Vector2(1280, 800))
	var l := _lbl("%s is over. Good night." % dname, 26, "e8ecf4", "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(l, fade, Vector2(0, 370), Vector2(1280, 40))
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.4 if not auto else 0.01)
	tw.tween_callback(_start_day)
	tw.tween_interval(0.6 if not auto else 0.01)
	tw.tween_property(fade, "color:a", 0.0, 0.4 if not auto else 0.01)
	tw.tween_callback(fade.queue_free)


func _place_people() -> void:
	var s := _slot()
	for id in npcs:
		var n: Node2D = npcs[id]
		var sched: Dictionary = SCHEDULE[id]
		var where := String(sched.get(s, ""))
		if surprise == "rain" and where in ["ground", "park"]:
			where = "chai"
		n.visible = where != "" and places.has(where)
		if n.visible:
			var spot: Vector2 = places[where]["door"]
			var off := {"rohan": Vector2(-70, 40), "meera": Vector2(70, 40), "raju": Vector2(-50, 20), "vikram": Vector2(110, 30)}
			n.position = spot + off[id]
			n.set_meta("at", where)
		(n.get_node("Mark") as Label).visible = n.visible and event_holder == id
	if dog:
		dog.visible = surprise == "dog" or dog_follow
	if procession:
		procession.visible = surprise == "festival" and s in ["afternoon", "evening"]


# ================================================================ surprises

func _pick_surprise() -> void:
	surprise = ""
	rain.emitting = false
	var weekend := day % 7 >= 5
	var r := randf()
	if day == 0:
		return
	if weekend and r < 0.35:
		surprise = "festival"
		_make_procession()
		_toast("Dhol sounds from the temple: a Ganpati procession today!", "f2a65a", 4.0)
	elif r < 0.55:
		surprise = "rain"
		rain.emitting = true
		_toast("Monsoon rain! The cricket ground and park are closed. Chai tastes better today.", "79c0ff", 4.0)
	elif not dog_follow and r < 0.85:
		surprise = "dog"
		_make_dog()
		_toast("A stray dog is hanging around Raju's chai stall...", "f2a65a", 3.5)


func _make_dog() -> void:
	if dog:
		dog.position = places["chai"]["door"] + Vector2(90, 30)
		return
	dog = Node2D.new()
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-16, -10), Vector2(12, -10), Vector2(16, -4), Vector2(16, 6), Vector2(-16, 6)])
	body.color = Color("b07548")
	dog.add_child(body)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(12, -20), Vector2(26, -18), Vector2(28, -8), Vector2(14, -6)])
	head.color = Color("9a6238")
	dog.add_child(head)
	var ear := Polygon2D.new()
	ear.polygon = PackedVector2Array([Vector2(14, -22), Vector2(19, -28), Vector2(20, -18)])
	ear.color = Color("6b4428")
	dog.add_child(ear)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-16, -8), Vector2(-26, -18), Vector2(-22, -6)])
	tail.color = Color("9a6238")
	dog.add_child(tail)
	for lx in [-13, -6, 5, 11]:
		var leg := Polygon2D.new()
		leg.polygon = PackedVector2Array([Vector2(lx, 6), Vector2(lx + 4, 6), Vector2(lx + 4, 11), Vector2(lx, 11)])
		leg.color = Color("6b4428")
		dog.add_child(leg)
	var tag := Label.new()
	tag.name = "Tag"
	tag.text = "Stray dog"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color("fbf7ef"))
	tag.add_theme_color_override("font_outline_color", Color("1b2233"))
	tag.add_theme_constant_override("outline_size", 5)
	tag.position = Vector2(-40, 16)
	tag.size = Vector2(90, 18)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dog.add_child(tag)
	dog.position = places["chai"]["door"] + Vector2(90, 30)
	world.add_child(dog)


func _make_procession() -> void:
	if procession:
		return
	procession = Node2D.new()
	var looks := ["worker", "bald", "red", "dark", "green", "cap", "worker", "bald"]
	for i in looks.size():
		var p := _person(String(looks[i]), "")
		p.position = Vector2(i * 54, (i % 2) * 30)
		(p.get_node("Sprite") as AnimatedSprite2D).play("walk_right")
		procession.add_child(p)
	var banner := Label.new()
	banner.text = "Ganpati Bappa Morya!"
	banner.add_theme_font_size_override("font_size", 20)
	banner.add_theme_color_override("font_color", Color("f2a65a"))
	banner.add_theme_color_override("font_outline_color", Color("1b2233"))
	banner.add_theme_constant_override("outline_size", 7)
	banner.position = Vector2(60, -90)
	procession.add_child(banner)
	procession.position = Vector2(23 * T, 22.4 * T)
	world.add_child(procession)


func _night_events() -> void:
	if day % 7 < 5 and randf() < 0.35:
		_open_dialog("Vikram (phone call, 9:40 pm)", "The client found a bug in today's release. Can you log in and fix it now, or first thing tomorrow?", [
			{"label": "FIX IT NOW · Log in and fix it  Career↑ Health↓", "do": func():
				GameState.apply_effects({"career": 3, "health": -2, "peace": -1})
				_friend_pts("vikram", 5)
				_toast("$ life.hotfix  ·  fixed at 11:30 pm. Vikram: \"Thanks, life saver.\"")
				_close_dialog()},
			{"label": "PUT OFF · Tomorrow morning, I'm off the clock  Peace↑", "do": func():
				GameState.apply_effects({"career": -1, "peace": 2})
				_toast("$ life.stash  ·  you set a reminder for 9 am", "c9a8ff")
				_close_dialog()},
		])


# ================================================================ story moments (decisions from events.json)

func _pick_story() -> void:
	today_event = EventManager.next_event()
	event_holder = ""
	if today_event.is_empty():
		return
	var speaker := String(today_event.get("speaker", ""))
	for k in SPEAKER_TO_FRIEND:
		if speaker.begins_with(k):
			event_holder = SPEAKER_TO_FRIEND[k]
	if event_holder == "":
		event_holder = "phone"
		var tw := create_tween()
		tw.tween_interval(2.5 if not auto else 0.05)
		tw.tween_callback(func():
			if not dialog_open and not today_event.is_empty():
				_toast("Phone ringing: %s is calling..." % speaker, "f2a65a", 2.5)
				_story_dialog(speaker + " · phone call"))


func _story_dialog(title: String) -> void:
	var e := today_event
	var opts: Array = []
	for opt in e.get("options", []):
		var o: Dictionary = opt
		var cmd := String(o.get("command", "life.commit"))
		var eff := ""
		var effects: Dictionary = o.get("effects", {})
		for key in METERS:
			if effects.has(key) and int(effects[key]) != 0:
				eff += "  %s%s" % [METERS[key], "↑" if int(effects[key]) > 0 else "↓"]
		opts.append({"label": "%s · %s%s" % [ACTIONS.get(cmd, "DECIDE"), o.get("label", ""), eff], "do": _on_story_choice.bind(o), "keep": cmd in ["life.pull", "life.fetch"]})
	_open_dialog(title, String(e.get("text", "")), opts)


func _on_story_choice(o: Dictionary) -> void:
	var cmd := String(o.get("command", "life.commit"))
	if cmd == "life.pull" or cmd == "life.fetch":
		dialog_text.text = String(o.get("hint", "No advice this time."))
		return
	if cmd == "life.stash":
		GameState.stash_event(today_event)
		_toast("$ life.stash  ·  you'll come back to this", "c9a8ff")
	else:
		var before := GameState.meters.duplicate()
		var msg := String(o.get("message", String(o.get("label", "")).to_lower()))
		GameState.apply_option(o, String(today_event.get("id", "")))
		GameState.commit(msg)
		GameState.push()
		_toast("$ life.commit -m \"%s\"  &&  life.push" % msg)
		var y := 0.0
		for key in METERS:
			var d := int(GameState.meters[key]) - int(before[key])
			if d != 0:
				_float_text(player.position + Vector2(0, -y), "%s %+d" % [METERS[key], d], METER_COLORS[key])
				y += 26.0
		play_sfx("good")
	events_done += 1
	today_event = {}
	event_holder = ""
	_close_dialog()
	_place_people()
	_refresh_hud()


# ================================================================ friends

func _friend(id: String) -> Dictionary:
	return (GameState.flags["friends"] as Dictionary)[id]


func _hearts(id: String) -> int:
	return clampi(int(_friend(id)["pts"]) / 20, 0, 5)


func _friend_pts(id: String, d: int) -> void:
	var f := _friend(id)
	var before := _hearts(id)
	f["pts"] = clampi(int(f["pts"]) + d, 0, 100)
	f["last"] = day
	f["met"] = true
	var after := _hearts(id)
	if after > before:
		play_sfx("good")
		_toast("♥ %s now likes you more (%d/5)" % [FRIENDS[id]["name"], after], "f778ba")
		if after >= 5:
			_unlock("best_friend")


func _heart_text(id: String) -> String:
	var h := _hearts(id)
	return "♥".repeat(h) + "♡".repeat(5 - h)


## What a friend says, based on what they remember.
func _friend_line(id: String) -> String:
	var f := _friend(id)
	var fl := GameState.flags
	match id:
		"rohan":
			if fl.has("rohan_lost_nets"):
				fl.erase("rohan_lost_nets")
				return "Still can't believe that six you hit at the nets. Rematch this weekend?"
			if bool(f["met"]) and day - int(f["last"]) > 3:
				return "Bhai, where have you been? Office has eaten you alive."
			if _hearts(id) >= 3:
				return "Sunday cricket, you're opening the batting. No excuses."
			return "Yaar, the PG food is killing me. Chai?"
		"meera":
			if fl.has("bug_hunter_today"):
				return "You closed half the sprint's bugs today. Vikram noticed, trust me."
			if _hearts(id) >= 3:
				return "There's an opening on the cloud team. Want me to refer you?"
			return "The build broke again. Same time tomorrow, same pain."
		"raju":
			if int(fl.get("chai_count", 0)) >= 5:
				return "Regular customer! This one is on the house, saheb."
			return "Cutting chai, ₹20. Extra adrak for you?"
		"vikram":
			if String(fl.get("worked_%d" % day, "")) == "skipped":
				return "Missed you at standup today. Everything okay?"
			return "Release is on Friday. Keep the bug count low."
	return "Hey!"


func _talk(id: String) -> void:
	var fname: String = FRIENDS[id]["name"]
	if id == event_holder and not today_event.is_empty():
		_friend_pts(id, 2)
		_story_dialog("%s · %s" % [fname, FRIENDS[id]["who"]])
		return
	var line := _friend_line(id)
	var talked_today := int(_friend(id)["last"]) == day and bool(_friend(id)["met"])
	var opts: Array = []
	if not talked_today:
		opts.append({"label": "Chat for a bit  (friendship ♥)", "do": func():
			_friend_pts(id, 8)
			GameState.apply_effects({"peace": 1, "network": 1})
			_close_dialog()})
	if id == "rohan" and _slot() != "night":
		opts.append({"label": "Challenge him at the cricket nets (mini-game)", "do": func():
			_close_dialog()
			_friend_pts(id, 5)
			_start_nets(true)})
	if id == "raju":
		opts.append({"label": "One cutting chai, please  (₹20)", "do": func():
			_close_dialog()
			_do_activity("chai", "chai")})
		if dog and dog.visible and not dog_follow:
			opts.append({"label": "Buy Parle-G biscuits for the stray dog  (₹10)", "do": func():
				_close_dialog()
				_feed_dog()})
	if id == "meera" and _hearts(id) >= 3 and not GameState.flags.has("meera_referral"):
		opts.append({"label": "Yes, refer me to the cloud team!  Career↑", "do": func():
			GameState.flags["meera_referral"] = true
			GameState.apply_effects({"career": 6, "peace": -1})
			_friend_pts(id, 5)
			_toast("Meera referred you. Interview next week!", "58a6ff")
			_close_dialog()})
	opts.append({"label": "Bye for now", "do": _close_dialog})
	_open_dialog("%s · %s   %s" % [fname, FRIENDS[id]["who"], _heart_text(id)], line, opts)


func _feed_dog() -> void:
	if wallet < 10:
		_toast("Not enough money even for biscuits. Ouch.", "ff7b72")
		return
	wallet -= 10
	var fed := int(GameState.flags.get("dog_fed", 0)) + 1
	GameState.flags["dog_fed"] = fed
	GameState.apply_effects({"peace": 2})
	if fed >= 3:
		dog_follow = true
		(dog.get_node("Tag") as Label).text = "Bhidu"
		_unlock("good_boy")
		_toast("The dog follows you home. You name him Bhidu.", "f2a65a", 4.0)
	else:
		_toast("The dog wags its tail. (%d/3 visits)" % fed, "f2a65a")
	_refresh_hud()


# ================================================================ places and activities

func _enter(id: String) -> void:
	var p: Dictionary = places[id]
	_stamp(id)
	play_sfx("door")
	var s := _slot()
	var opts: Array = []
	var closed := ""
	if surprise == "rain" and id in ["ground", "park"]:
		closed = "Closed for the rain. Puddles everywhere."
	elif s == "night" and not (id in ["home", "hotel", "restaurant"]):
		closed = "Closed for the night."
	if closed == "":
		for a in PLACE_ACTS.get(id, []):
			if _allowed(String(a)):
				opts.append({"label": _act_label(String(a)), "do": _do_activity.bind(String(a), id)})
	if id == "temple" and surprise == "festival":
		opts.push_front({"label": "Join the Ganpati aarti and procession  Peace↑ Family↑", "do": func():
			_close_dialog()
			GameState.apply_effects({"peace": 6, "family": 2, "network": 2})
			_unlock("festival")
			Sfx.jingle("title")
			_toast("Ganpati Bappa Morya! You dance till your feet hurt.", "f2a65a", 4.0)
			_advance()})
	opts.append({"label": "Leave", "do": _close_dialog})
	var text := closed if closed != "" else _place_line(id)
	_open_dialog(p["name"], text, opts)


func _place_line(id: String) -> String:
	match id:
		"home": return "Your PG room: a bed, a desk, a fan that clicks. Roommate snoring."
		"chai": return "The stall smells of ginger and rain. Raju is pouring from a height."
		"park": return "Morning walkers, a yoga group, and the city spread out below Baner hill."
		"temple": return "Bells, marigolds and a queue of people asking for exam results and promotions."
		"gym": return "Loud music, louder grunting. Membership is ₹1,500 a month."
		"office": return "TechNova IT Park. Badge in, coffee machine, 400 unread emails."
		"ground": return "A dusty ground with nets at one end. Someone always needs one more player."
		"restaurant": return "Butter chicken, paneer tikka and a waiter who knows Rohan by name."
		"hotel": return "Hotel Deccan Residency: weekend buffet, and the office party venue."
		"mall": return "Air conditioning, a multiplex, and a used-bike dealer in the parking lot."
	return ""


func _allowed(a: String) -> bool:
	if not acts.has(a):
		return false
	var ad: Dictionary = acts[a]
	var s := _slot()
	var slots: Array = ad.get("slots", [])
	if s == "work" and not slots.has("work"):
		slots = slots.duplicate()
		if slots.has("morning") or slots.has("afternoon"):
			slots.append("work")
	if not slots.has(s):
		return false
	var weekend := day % 7 >= 5
	if ad.get("weekend", false) and not weekend:
		return false
	if ad.get("weekday", false) and weekend:
		return false
	if ad.get("friday", false) and day % 7 != 4:
		return false
	if a == "work" and GameState.flags.has("worked_%d" % day):
		return false
	if a == "stay_late" and String(GameState.flags.get("worked_%d" % day, "")) != "yes":
		return false
	if a == "buy_bike" and bike:
		return false
	return true


func _price(a: String) -> float:
	var ad: Dictionary = acts.get(a, {})
	if ad.has("price"):
		return float(ad["price"])
	var prices := {"street_food": 250, "dinner_out": 1400, "brunch": 900, "movie": 450, "shopping": 1500, "gym": 120, "badminton": 150, "online_course": 400, "team_lunch": 300, "cook": 150, "temple": 50, "office_party": 0}
	return float(prices.get(a, 0))


func _act_label(a: String) -> String:
	var ad: Dictionary = acts[a]
	var eff := ""
	var effects: Dictionary = ad.get("effects", {})
	for key in METERS:
		if effects.has(key) and int(effects[key]) != 0:
			eff += "  %s%s" % [METERS[key], "↑" if int(effects[key]) > 0 else "↓"]
	var pr := _price(a)
	return "%s%s%s" % [ad["label"], "  · ₹" + _num(pr) if pr > 0 else "", eff]


func _do_activity(a: String, place: String) -> void:
	_close_dialog()
	var pr := _price(a)
	if pr > wallet:
		play_sfx("bad")
		_toast("Not enough in your wallet (₹%s). Payday is Saturday." % _num(wallet), "ff7b72")
		return
	match a:
		"sleep":
			_end_day()
			return
		"work":
			_start_bugs()
			return
		"nets":
			_start_nets(false)
			return
		"buy_bike":
			wallet -= pr
			bike = true
			_unlock("bike")
			GameState.apply_effects({"peace": 3, "money": -6})
			_toast("You bought a second-hand Splendor! Hold Shift to ride faster.", "7ee0a1", 4.0)
			_refresh_hud()
			return
	wallet -= pr
	var ad: Dictionary = acts[a]
	var effects: Dictionary = (ad.get("effects", {}) as Dictionary).duplicate()
	if surprise == "rain" and a == "chai":
		effects["peace"] = int(effects.get("peace", 0)) + 2
	var parts := GameState.apply_effects(effects)
	if a == "chai":
		var c := int(GameState.flags.get("chai_count", 0)) + 1
		GameState.flags["chai_count"] = c
		_friend_pts("raju", 4)
		if c >= 5:
			_unlock("chai_5")
	if a in ["dinner_out", "street_food"] and npcs["rohan"].visible and String(npcs["rohan"].get_meta("at", "")) == place:
		_friend_pts("rohan", 6)
	if a == "team_lunch":
		_friend_pts("meera", 6)
	if pr > 0:
		play_sfx("coin")
	_float_text(player.position, ", ".join(PackedStringArray(parts)) if not parts.is_empty() else String(ad["label"]), "7ee0a1")
	_toast("%s%s" % [ad["label"], "  · -₹" + _num(pr) if pr > 0 else ""])
	if auto:
		print("  day %d %-9s %-34s ₹%s %s" % [day + 1, _slot(), String(ad["label"]), _num(pr), parts])
	_advance()


func _stamp(id: String) -> void:
	var st: Array = GameState.flags["stamps"]
	if st.has(id):
		return
	st.append(id)
	play_sfx("stamp")
	_toast("New Pune stamp: %s  (%d/10)" % [places[id]["name"], st.size()], "c9a8ff")
	if st.size() >= 10:
		_unlock("explorer")
	_refresh_hud()


func _unlock(key: String) -> void:
	var a: Array = GameState.flags["achievements"]
	if a.has(key):
		return
	a.append(key)
	play_sfx("win")
	var badge := _panel(overlay, Vector2(440, 150), Vector2(400, 64), "1a2a1f", 14, "7ee0a1", 2)
	_place(_lbl("ACHIEVEMENT UNLOCKED", 11, "7ee0a1", "bold"), badge, Vector2(18, 10), Vector2(360, 14))
	_place(_lbl(String(ACHIEVEMENTS[key]), 18, "e8ecf4", "bold"), badge, Vector2(18, 28), Vector2(370, 24))
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(badge, "modulate:a", 0.0, 0.5)
	tw.tween_callback(badge.queue_free)


# ================================================================ dialog box

func _open_dialog(title: String, text: String, opts: Array) -> void:
	dialog_open = true
	dialog.visible = true
	prompt.visible = false
	dialog_name.text = title
	dialog_text.text = text
	_clear(dialog_opts)
	dialog_choices = []
	var i := 1
	for o in opts:
		var b := _button("%d   %s" % [i, o["label"]], "151d30", "e8ecf4", 15)
		var cb: Callable = o["do"]
		b.pressed.connect(func(): cb.call())
		dialog_opts.add_child(b)
		dialog_choices.append(cb)
		i += 1
	var h := 110.0 + opts.size() * 40.0
	dialog.size.y = h
	dialog.position.y = 790.0 - h
	if auto:
		_auto_pick.call_deferred()


func _close_dialog() -> void:
	dialog_open = false
	dialog.visible = false


# ================================================================ mini-game 1: cricket nets

func _start_nets(vs_rohan: bool) -> void:
	minigame = "nets"
	mg = {"ball": 0, "runs": 0, "outs": 0, "t": 0.0, "speed": randf_range(1.0, 1.4), "live": true, "vs": vs_rohan, "msg": "Press SPACE when the ball reaches the bat"}
	var panel := _panel(overlay, Vector2(290, 120), Vector2(700, 520), "2f6b3a", 18, "fbf7ef", 3)
	panel.name = "Nets"
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var c := Control.new()
	c.name = "Pitch"
	c.draw.connect(_draw_nets.bind(c))
	_place(c, panel, Vector2.ZERO, Vector2(700, 520))
	var hit := _button("HIT  (Space)", "238636", "ffffff", 18)
	hit.pressed.connect(_swing)
	_place(hit, panel, Vector2(270, 456), Vector2(160, 46))


func _draw_nets(c: Control) -> void:
	c.draw_rect(Rect2(300, 40, 100, 400), Color("c9b48a"))
	c.draw_rect(Rect2(300, 330, 100, 4), Color("fbf7ef"))
	c.draw_rect(Rect2(300, 380, 100, 4), Color("fbf7ef"))
	# hit zone
	c.draw_rect(Rect2(300, 334, 100, 46), Color(1, 1, 1, 0.12))
	for x in [335, 350, 365]:
		c.draw_rect(Rect2(x, 400, 4, 34), Color("fbf7ef"))
	# bowler and batsman
	c.draw_circle(Vector2(350, 60), 14, Color("e3613b"))
	c.draw_rect(Rect2(372, 350, 8, 40), Color("8a6a4f"))
	c.draw_circle(Vector2(390, 372), 14, Color("1f6feb"))
	if mg.get("live", false):
		var y := 70.0 + float(mg["t"]) / float(mg["speed"]) * 340.0
		c.draw_circle(Vector2(350 + sin(float(mg["t"]) * 5.0) * 6.0, y), 8, Color("b62324"))
	c.draw_string(bold_font, Vector2(24, 40), "CRICKET NETS%s" % ("  vs Rohan" if mg.get("vs", false) else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("fbf7ef"))
	c.draw_string(bold_font, Vector2(24, 76), "Runs %d   Ball %d/6   Out %d/2" % [mg["runs"], mini(int(mg["ball"]) + 1, 6), mg["outs"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("fbf7ef"))
	c.draw_string(ui_font, Vector2(24, 106), String(mg["msg"]), HORIZONTAL_ALIGNMENT_LEFT, 640, 16, Color("f2d58a"))


func _swing() -> void:
	if minigame != "nets" or not mg.get("live", false):
		return
	var y := 70.0 + float(mg["t"]) / float(mg["speed"]) * 340.0
	var d := absf(y - 357.0)
	var runs := 0
	if d < 10:
		runs = 6
		mg["msg"] = "SIX! Into the neighbour's balcony!"
	elif d < 24:
		runs = 4
		mg["msg"] = "FOUR! Cracking cover drive."
	elif d < 44:
		runs = 1
		mg["msg"] = "Edged it for a quick single."
	else:
		mg["outs"] = int(mg["outs"]) + 1
		mg["msg"] = "Too early! Bowled." if y < 357 else "Too late! Bowled."
		play_sfx("out")
	if runs > 0:
		play_sfx("bat")
		mg["runs"] = int(mg["runs"]) + runs
	_next_ball()


func _next_ball() -> void:
	mg["live"] = false
	mg["ball"] = int(mg["ball"]) + 1
	var tw := create_tween()
	tw.tween_interval(0.9 if not auto else 0.02)
	tw.tween_callback(func():
		if int(mg["ball"]) >= 6 or int(mg["outs"]) >= 2:
			_end_nets()
		else:
			mg["t"] = 0.0
			mg["speed"] = randf_range(0.8, 1.3)
			mg["live"] = true)


func _end_nets() -> void:
	var runs := int(mg["runs"])
	var vs: bool = mg.get("vs", false)
	minigame = ""
	_clear(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var eff := {"health": 3, "peace": 2 + runs / 8}
	GameState.apply_effects(eff)
	var best := maxi(int(GameState.flags.get("best_nets", 0)), runs)
	GameState.flags["best_nets"] = best
	if runs >= 50:
		_unlock("fifty")
	var line := "You scored %d runs. Best so far: %d." % [runs, best]
	if vs:
		var rohan_runs := randi_range(8, 28)
		if runs > rohan_runs:
			line += " Rohan made %d. You win! He buys the chai." % rohan_runs
			GameState.flags["rohan_lost_nets"] = true
			_friend_pts("rohan", 6)
		else:
			line += " Rohan made %d. He'll never let you forget it." % rohan_runs
			_friend_pts("rohan", 3)
	if auto:
		print("  NETS %d runs" % runs)
	_open_dialog("Cricket nets", line, [{"label": "Nice. Back to the city", "do": func():
		_close_dialog()
		_advance()}])


# ================================================================ mini-game 2: office bug squash

func _start_bugs() -> void:
	minigame = "bugs"
	mg = {"time": 20.0, "score": 0, "wrong": 0, "cell": -1, "kind": "bug", "next": 0.4}
	var panel := _panel(overlay, Vector2(240, 90), Vector2(800, 600), "1b2233", 18, "58a6ff", 3)
	panel.name = "Bugs"
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(_lbl("SPRINT DAY · squash the bugs, don't touch working features", 18, "e8ecf4", "bold"), panel, Vector2(24, 18), Vector2(760, 24))
	var info := _lbl("", 16, "79c0ff", "bold")
	info.name = "Info"
	_place(info, panel, Vector2(24, 50), Vector2(760, 22))
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_place(grid, panel, Vector2(40, 96), Vector2(720, 470))
	for i in 12:
		var b := _button("", "0d1117", "e8ecf4", 20)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = false
		b.custom_minimum_size = Vector2(166, 132)
		b.pressed.connect(_squash.bind(i))
		grid.add_child(b)


func _squash(i: int) -> void:
	if minigame != "bugs":
		return
	if i != int(mg["cell"]):
		return
	if String(mg["kind"]) == "bug":
		mg["score"] = int(mg["score"]) + 1
		play_sfx("squash")
	else:
		mg["wrong"] = int(mg["wrong"]) + 1
		play_sfx("bad")
	mg["cell"] = -1
	mg["next"] = 0.15


func _bugs_tick(delta: float) -> void:
	mg["time"] = float(mg["time"]) - delta
	mg["next"] = float(mg["next"]) - delta
	var panel := overlay.get_node_or_null("Bugs")
	if panel == null:
		return
	var grid: GridContainer = panel.get_node("Grid")
	if float(mg["next"]) <= 0:
		mg["cell"] = randi() % 12
		mg["kind"] = "bug" if randf() < 0.78 else "feature"
		mg["next"] = randf_range(0.65, 1.0)
	for k in 12:
		var b: Button = grid.get_child(k)
		if k == int(mg["cell"]):
			if String(mg["kind"]) == "bug":
				b.icon = bug_tex
				b.text = "BUG #%d" % (100 + k * 7 + int(mg["score"]))
				b.add_theme_color_override("font_color", Color("ff7b72"))
			else:
				b.icon = null
				b.text = "WORKS\n(leave it)"
				b.add_theme_color_override("font_color", Color("7ee0a1"))
		else:
			b.icon = null
			b.text = ""
	(panel.get_node("Info") as Label).text = "Time %d s   ·   Bugs fixed %d   ·   Features broken %d" % [ceili(maxf(float(mg["time"]), 0)), mg["score"], mg["wrong"]]
	if auto and int(mg["cell"]) >= 0 and String(mg["kind"]) == "bug" and randf() < 0.08:
		_squash(int(mg["cell"]))
	if float(mg["time"]) <= 0:
		_end_bugs()


func _end_bugs() -> void:
	var score := int(mg["score"])
	var wrong := int(mg["wrong"])
	minigame = ""
	_clear(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.flags["worked_%d" % day] = "yes"
	var career := 1 + score / 4 - wrong
	GameState.apply_effects({"career": career, "health": -1, "peace": -1 if wrong > 1 else 0})
	_unlock("first_day")
	if score >= 12:
		_unlock("bug_hunter")
		GameState.flags["bug_hunter_today"] = true
	_friend_pts("meera", 3)
	var line := "You fixed %d bugs%s. Career %+d." % [score, " and broke %d working features" % wrong if wrong > 0 else "", career]
	if score >= 12:
		line += " Vikram: \"Whoa. Who are you and what did you do with the fresher?\""
	elif score < 5:
		line += " Vikram: \"Slow day? Let's sync tomorrow.\""
	if auto:
		print("  WORK %d bugs, %d broken" % [score, wrong])
	_open_dialog("Workday done · 6:00 pm", line, [{"label": "Head out for the evening", "do": func():
		_close_dialog()
		slot = 1
		_advance()}])


# ================================================================ journal (Tab)

func _toggle_journal() -> void:
	if journal and is_instance_valid(journal):
		journal.queue_free()
		journal = null
		return
	journal = _panel(overlay, Vector2(190, 70), Vector2(900, 640), "0f1420", 18, "c9a8ff", 2)
	_place(_lbl("JOURNAL", 13, "c9a8ff", "bold"), journal, Vector2(28, 20), Vector2(300, 18))
	_place(_lbl("%s · Day %d in Pune" % [GameState.player_name, day + 1], 24, "e8ecf4", "bold"), journal, Vector2(28, 42), Vector2(800, 30))
	_place(_lbl("Friends", 15, "f778ba", "bold"), journal, Vector2(28, 90), Vector2(300, 20))
	var y := 118
	for id in FRIENDS:
		_place(_lbl("%s  %s  · %s" % [_heart_text(id), FRIENDS[id]["name"], FRIENDS[id]["who"]], 16, "e8ecf4"), journal, Vector2(28, y), Vector2(420, 22))
		y += 28
	var st: Array = GameState.flags["stamps"]
	_place(_lbl("Pune stamps  %d/10" % st.size(), 15, "c9a8ff", "bold"), journal, Vector2(470, 90), Vector2(400, 20))
	var sy := 118
	for id in ["home", "chai", "park", "temple", "gym", "office", "ground", "restaurant", "hotel", "mall"]:
		var got := st.has(id)
		var stamp_txt := ("✔ " + String(places[id]["name"])) if got else "·  ???"
		_place(_lbl(stamp_txt, 14, "e8ecf4" if got else "6e7681"), journal, Vector2(470, sy), Vector2(400, 20))
		sy += 24
	var ach: Array = GameState.flags["achievements"]
	_place(_lbl("Achievements  %d/%d" % [ach.size(), ACHIEVEMENTS.size()], 15, "7ee0a1", "bold"), journal, Vector2(28, 380), Vector2(400, 20))
	var ay := 408
	var col := 0
	for key in ACHIEVEMENTS:
		var got := ach.has(key)
		_place(_lbl(("★ " if got else "☆ ") + String(ACHIEVEMENTS[key]), 14, "e8ecf4" if got else "6e7681"), journal, Vector2(28 + col * 430, ay), Vector2(420, 20))
		col += 1
		if col == 2:
			col = 0
			ay += 26
	_place(_lbl("Press Tab to close", 12, "6e7681"), journal, Vector2(28, 606), Vector2(300, 16))


# ================================================================ input and movement

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if minigame == "nets" and k == KEY_SPACE:
		_swing()
		return
	if minigame != "":
		return
	if k == KEY_TAB:
		_toggle_journal()
		return
	if dialog_open:
		if k >= KEY_1 and k <= KEY_9:
			var i := k - KEY_1
			if i < dialog_choices.size():
				(dialog_choices[i] as Callable).call()
		elif k == KEY_ESCAPE:
			_close_dialog()
		return
	if k == KEY_E or k == KEY_ENTER or k == KEY_SPACE:
		_interact()


func _interact() -> void:
	if near_kind == "npc":
		_talk(near_id)
	elif near_kind == "place":
		_enter(near_id)
	elif near_kind == "dog":
		if dog_follow:
			GameState.apply_effects({"peace": 1})
			_toast("Bhidu rolls over for belly rubs. Peace +1", "f2a65a")
		else:
			_toast("The dog sniffs you, unsure. Maybe biscuits from Raju's stall?", "f2a65a")


func _physics_process(delta: float) -> void:
	if minigame == "nets" and mg.get("live", false):
		mg["t"] = float(mg["t"]) + delta
		var y := 70.0 + float(mg["t"]) / float(mg["speed"]) * 340.0
		if auto and absf(y - 357.0) < randf_range(4.0, 40.0):
			_swing()
		elif y > 420.0:
			mg["outs"] = int(mg["outs"]) + 1
			mg["msg"] = "Missed it completely! Bowled."
			play_sfx("out")
			_next_ball()
		var pitch := overlay.get_node_or_null("Nets/Pitch")
		if pitch:
			(pitch as Control).queue_redraw()
		return
	if minigame == "nets":
		var pitch2 := overlay.get_node_or_null("Nets/Pitch")
		if pitch2:
			(pitch2 as Control).queue_redraw()
		return
	if minigame == "bugs":
		_bugs_tick(delta)
		return
	var dir := Vector2.ZERO
	if not dialog_open and journal == null:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_physical_key_pressed(KEY_A):
			dir.x -= 1
		if Input.is_physical_key_pressed(KEY_D):
			dir.x += 1
		if Input.is_physical_key_pressed(KEY_W):
			dir.y -= 1
		if Input.is_physical_key_pressed(KEY_S):
			dir.y += 1
		if auto:
			dir = _auto_dir(delta)
	dir = dir.limit_length(1.0)
	var spd := SPEED * (1.7 if bike and Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	player.velocity = dir * spd
	player.move_and_slide()
	if dir.length() > 0.1:
		if absf(dir.x) > absf(dir.y):
			facing = "right" if dir.x > 0 else "left"
		else:
			facing = "down" if dir.y > 0 else "up"
		player_sprite.play("walk_" + facing)
	else:
		player_sprite.play("idle_" + facing)
	if dog and dog_follow and dog.visible:
		var target := player.position + Vector2(-40, 20)
		dog.position = dog.position.lerp(target, 0.08)
		dog.scale.x = -1.0 if player.position.x < dog.position.x else 1.0
	_update_near()
	if procession and procession.visible:
		procession.position.x += 40.0 * delta
		if procession.position.x > 44.0 * T:
			procession.position.x = 1.0 * T
	if rain.emitting:
		rain.position = player.position + Vector2(100, -500)
	minimap.queue_redraw()


func _update_near() -> void:
	near_id = ""
	near_kind = ""
	var best := 80.0
	for id in npcs:
		var n: Node2D = npcs[id]
		if n.visible and n.position.distance_to(player.position) < best:
			best = n.position.distance_to(player.position)
			near_id = id
			near_kind = "npc"
	if near_kind == "":
		best = 70.0
		for id in places:
			var d := (places[id]["door"] as Vector2).distance_to(player.position)
			if d < best:
				best = d
				near_id = id
				near_kind = "place"
	if near_kind == "" and dog and dog.visible and dog.position.distance_to(player.position) < 70:
		near_kind = "dog"
	if dialog_open or near_kind == "":
		prompt.visible = false
		return
	var txt := ""
	if near_kind == "npc":
		txt = "E  Talk to %s %s" % [FRIENDS[near_id]["name"], "(!)" if near_id == event_holder else ""]
	elif near_kind == "place":
		txt = "E  Go into %s" % places[near_id]["name"] if places[near_id]["kind"] == "building" else "E  %s" % places[near_id]["name"]
	else:
		txt = "E  Pet the dog"
	prompt.text = txt
	prompt.visible = true
	prompt.reset_size()
	prompt.position = Vector2((1280 - prompt.size.x) / 2.0, 700)


# ================================================================ automatic play (tests) and screenshots

var auto_target := Vector2.ZERO
var auto_goal := ""

func _auto_dir(_delta: float) -> Vector2:
	auto_t += _delta
	if auto_goal == "" or player.position.distance_to(auto_target) < 30 or auto_t > 6.0:
		if auto_goal != "" and player.position.distance_to(auto_target) < 60:
			var g := auto_goal
			auto_goal = ""
			auto_t = 0.0
			player.position = auto_target
			_update_near()
			if g.begins_with("npc:") and near_kind == "npc":
				_talk(near_id)
			elif near_kind == "place":
				_enter(near_id)
			return Vector2.ZERO
		# choose a goal: work in the morning on weekdays, else something random
		var s := _slot()
		var choices: Array = []
		if day % 7 < 5 and s in ["morning", "work"] and not GameState.flags.has("worked_%d" % day):
			choices = ["office"]
		elif s == "night":
			choices = ["home"]
		else:
			choices = ["chai", "park", "temple", "gym", "ground", "restaurant", "hotel", "mall", "home", "npc:rohan", "npc:raju"]
		var pick := String(choices.pick_random())
		auto_goal = pick
		auto_t = 0.0
		if pick.begins_with("npc:"):
			var n: Node2D = npcs[pick.trim_prefix("npc:")]
			if not n.visible:
				pick = "home"
				auto_goal = pick
				auto_target = places[pick]["door"]
			else:
				auto_target = n.position + Vector2(0, 30)
		else:
			auto_target = places[pick]["door"]
		# teleport close to keep tests quick; walking is still exercised for the last stretch
		player.position = auto_target + Vector2(0, 120)
	return (auto_target - player.position).normalized()


func _auto_pick() -> void:
	if not dialog_open or dialog_choices.is_empty():
		return
	var n := dialog_choices.size()
	var i := randi() % n
	if n > 1 and i == n - 1 and randf() < 0.8:
		i = randi() % (n - 1)
	(dialog_choices[i] as Callable).call()
	if day >= 8 and minigame == "":
		print("== AUTORUN DONE == day %d · meters %s · wallet ₹%s · stamps %d · achievements %s · friends %s" % [day, GameState.meters, _num(wallet), (GameState.flags["stamps"] as Array).size(), GameState.flags["achievements"], _hearts_summary()])
		get_tree().quit()


func _hearts_summary() -> String:
	var out := []
	for id in FRIENDS:
		out.append("%s %d" % [id, _hearts(id)])
	return ", ".join(PackedStringArray(out))


func _take_shot() -> void:
	for i in 10:
		await get_tree().process_frame
	match shot:
		"chai":
			player.position = places["chai"]["door"] + Vector2(-30, 60)
			surprise = "dog"
			_make_dog()
			_place_people()
		"office":
			player.position = places["office"]["door"] + Vector2(0, 60)
		"talk":
			slot = 2
			_place_people()
			player.position = npcs["rohan"].position + Vector2(40, 20)
			_talk("rohan")
		"nets":
			_start_nets(true)
			mg["t"] = 0.5
		"bugs":
			_start_bugs()
			mg["cell"] = 5
			mg["next"] = 5.0
		"rain":
			surprise = "rain"
			rain.emitting = true
			player.position = places["park"]["door"] + Vector2(0, 80)
		"festival":
			day = 5
			surprise = "festival"
			_make_procession()
			slot = 1
			_place_people()
			player.position = places["temple"]["door"] + Vector2(60, 150)
		"journal":
			(GameState.flags["stamps"] as Array).append_array(["home", "chai", "office"])
			(GameState.flags["achievements"] as Array).append_array(["first_day", "chai_5"])
			_friend_pts("rohan", 50)
			_toggle_journal()
		"night":
			slot = 3
			player.position = places["home"]["door"] + Vector2(150, 100)
	_refresh_hud()
	_update_near()
	for i in 24:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()
