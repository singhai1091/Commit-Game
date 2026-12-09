extends Node2D
## Adventure mode, Level 1: "Campus to first job" (age 21-22).
## Kenney CC0 art and sounds; decisions happen in speech bubbles in the world.
## Checkpoint flags are life.push; falling or losing all health means life.clone.
## Testing: `res://scenes/level.tscn -- --autorun` and `--shot=<x|dialog|death|goal>:<path.png>`

const GROUND_Y := 600.0
const LEVEL_END := 6400.0
const CITY_START := 2150.0
const PARK_START := 4350.0
const SEGMENTS := [[0, 1408], [1536, 2688], [2880, 4224], [4416, 6400]]
const PLATFORMS := [[576, 472, 3], [1024, 448, 3], [1408, 480, 2], [2240, 464, 3], [2752, 480, 2], [3392, 456, 3], [4288, 480, 2], [4928, 464, 3]]
const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const PICKUPS := {"coin": ["money", 1, "coinGold"], "book": ["career", 2, "gemBlue"], "heart": ["health", 4, "gemGreen"], "house": ["family", 2, "gemRed"], "lotus": ["peace", 2, "star"]}
const SECONDARY := ["life.pull", "life.fetch", "life.stash"]
const ACTIONS := {
	"life.commit": "DECIDE", "life.stash": "PUT OFF", "life.pull": "ASK", "life.fetch": "FIND OUT",
	"life.remote": "STAY CONNECTED", "life.hotfix": "FIX IT NOW", "life.sleep": "REST", "life.call": "CALL", "life.add": "TAKE IT ON",
}
const LOOK_SETS := [["male_person", "malePerson"], ["female_person", "femalePerson"], ["male_adventurer", "maleAdventurer"], ["female_adventurer", "femaleAdventurer"]]
# x, event id, sprite set index (-1 = bank machine), display name, tint
const NPCS := [
	[760, "campus_001_first_offer", 2, "Placement officer", "c8c8c8"],
	[1900, "campus_002_govt_job", 0, "Papa", "b0a8a0"],
	[3050, "campus_005_rohan_startup", 2, "Rohan", "ffffff"],
	[3900, "campus_003_edu_loan", -1, "Bank", "ffffff"],
	[5050, "campus_004_first_day", 1, "Meera, your manager", "ffffff"],
	[5650, "campus_007_far_city", 3, "HR", "e8e0ff"],
]
const FLAGS := [[1300, false], [3500, true], [5350, false]]
const BUGS := [[1100, 1300], [2300, 2600], [3250, 3450], [4600, 4850], [5800, 6000]]

var ui: CanvasLayer
var ui_root: Control
var overlay: Control
var hud_label: Label
var meter_labels := {}
var meter_bars := {}
var push_button: Button
var toast: Label
var player: Player
var cam: Camera2D
var npcs: Array = []
var bugs: Array = []
var near_npc: Npc = null
var current_npc: Npc = null
var dialog_open := false
var dialog_nodes: Array = []
var choice_list: Array = []
var hint_label: Label
var dead_state := false
var goal_done := false
var last_flag_pos := Vector2(140, GROUND_Y - 50)
var city_layers: Array = []
var sfx := {}
var shake := 0.0
var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
var auto := false
var shot := ""
var shot_path := ""


# ================================================================ world objects

class Player extends CharacterBody2D:
	var level
	var sprite: AnimatedSprite2D
	var facing := 1
	var invuln := 0.0
	var frozen := false
	var t := 0.0
	var was_on_floor := true
	const BASE := Vector2(0.78, 0.78)

	func _physics_process(delta: float) -> void:
		if frozen:
			velocity.x = 0.0
			if not is_on_floor():
				velocity.y += 1800.0 * delta
				move_and_slide()
			sprite.play("idle")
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
			level.play_sfx("jump")
			_squash(Vector2(0.62, 0.95))
		move_and_slide()
		position.x = clampf(position.x, 20.0, 6380.0)
		if is_on_floor() and not was_on_floor:
			_squash(Vector2(0.95, 0.62))
			level.dust(position + Vector2(0, 40))
		was_on_floor = is_on_floor()
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		sprite.flip_h = facing < 0
		t += delta
		if not is_on_floor():
			sprite.play("jump" if velocity.y < 0.0 else "fall")
		elif dir != 0.0:
			sprite.play("walk")
		else:
			sprite.play("idle")
		sprite.modulate.a = 0.35 if (invuln > 0.0 and int(t * 12.0) % 2 == 0) else 1.0

	func _squash(to: Vector2) -> void:
		sprite.scale = to
		var tw := create_tween()
		tw.tween_property(sprite, "scale", BASE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


class Pickup extends Area2D:
	var level
	var kind := "coin"
	var base_y := 0.0
	var t := 0.0

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 22.0
		cs.shape = c
		add_child(cs)
		base_y = position.y
		t = randf() * TAU
		body_entered.connect(_on_body)

	func _process(delta: float) -> void:
		t += delta
		position.y = base_y + sin(t * 3.0) * 5.0
		rotation = sin(t * 2.0) * 0.08

	func _on_body(b: Node) -> void:
		if b == level.player:
			level.on_pickup(self)


class Bug extends Area2D:
	var level
	var x0 := 0.0
	var x1 := 0.0
	var dir := 1.0
	var t := 0.0
	var dead := false
	var sprite: Sprite2D

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(46, 30)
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
		sprite.flip_h = dir > 0.0
		sprite.position.y = -6.0 + absf(sin(t * 10.0)) * -3.0

	func _on_body(b: Node) -> void:
		if not dead and b == level.player:
			level.on_bug(self)


class Npc extends Area2D:
	var level
	var event_id := ""
	var display_name := ""
	var done := false
	var sprite: Node2D
	var mark: Label
	var teaser: Control

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(170, 140)
		cs.shape = r
		cs.position = Vector2(0, -70)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.set_near(self))
		body_exited.connect(func(b): if b == level.player and level.near_npc == self: level.set_near(null))

	func _process(_delta: float) -> void:
		if mark:
			mark.visible = not done
			mark.position.y = -200.0 + sin(Time.get_ticks_msec() / 220.0) * 5.0


class Flag extends Area2D:
	var level
	var reached := false
	var birthday := false
	var sprite: AnimatedSprite2D

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(60, 220)
		cs.shape = r
		cs.position = Vector2(0, -110)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.on_flag(self))


class Goal extends Area2D:
	var level

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(90, 160)
		cs.shape = r
		cs.position = Vector2(0, -80)
		add_child(cs)
		body_entered.connect(func(b): if b == level.player: level.on_goal())

	func _draw() -> void:
		draw_rect(Rect2(-180, -400, 360, 400), Color("8fb3d9"))
		for row in 5:
			for col in 4:
				draw_rect(Rect2(-158 + col * 82, -378 + row * 62, 58, 40), Color("dfe9f5"))
		draw_rect(Rect2(-180, -432, 360, 36), Color("3b6ea5"))
		draw_string(ThemeDB.fallback_font, Vector2(-122, -407), "TECH PARK · YOUR FIRST JOB", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)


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
	_load_sfx()
	_build_world()
	_build_ui()
	_spawn_player()
	_refresh_hud()
	_toast("← → move · Space jump · E talk · 1 2 3 choose · flags = life.push", "79c0ff", 5.0)
	if shot != "":
		_take_shot.call_deferred()


func _tex(path: String) -> Texture2D:
	return load("res://assets/" + path) as Texture2D


func _frames(set_index: int) -> SpriteFrames:
	var dir: String = LOOK_SETS[set_index][0]
	var pre: String = LOOK_SETS[set_index][1]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in ["idle", "jump", "fall"]:
		sf.add_animation(anim)
		sf.add_frame(anim, _tex("characters/%s/%s_%s.png" % [dir, pre, anim]))
	sf.add_animation("walk")
	sf.set_animation_speed("walk", 14.0)
	for i in 8:
		sf.add_frame("walk", _tex("characters/%s/%s_walk%d.png" % [dir, pre, i]))
	return sf


func _load_sfx() -> void:
	var names := {"jump": "jump1", "coin": "coin1", "gem": "coin2", "squish": "hit2", "hurt": "hurt1", "push": "secret2", "death": "gameover2", "clone": "phaseJump1", "decide": "upgrade1", "stash": "error3", "win": "upgrade2"}
	for k in names:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/sounds/%s.wav" % names[k])
		p.volume_db = -6.0
		add_child(p)
		sfx[k] = p


func play_sfx(name: String) -> void:
	if sfx.has(name):
		sfx[name].play()


func _sprite(tex_path: String, pos: Vector2, scl: float, parent: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(tex_path)
	s.position = pos
	s.scale = Vector2(scl, scl)
	(parent if parent else self).add_child(s)
	return s


func _tiled(parent: Node, tex_path: String, pos: Vector2, width: float, height: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = _tex(tex_path)
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.position = pos
	r.scale = Vector2(0.5, 0.5)
	r.size = Vector2(width * 2.0, height * 2.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _build_world() -> void:
	var bg := Node2D.new()
	bg.z_index = -20
	add_child(bg)
	# campus sky with a soft gradient and clouds
	var grad := Gradient.new()
	grad.set_color(0, Color("7fb7e8"))
	grad.set_color(1, Color("d8ecfa"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = gt
	sky.position = Vector2(0, -200)
	sky.size = Vector2(CITY_START, GROUND_Y + 200)
	bg.add_child(sky)
	for c in [[260, 90], [700, 140], [1180, 70], [1650, 120], [2000, 80]]:
		for k in 3:
			_circle(bg, Vector2(c[0] + k * 38, c[1] + (k % 2) * -14), 30, Color(1, 1, 1, 0.85))
	# college building
	_rect(bg, Rect2(180, 290, 640, 310), "e4d5b7")
	_rect(bg, Rect2(160, 262, 680, 32), "b5894f")
	for i in 6:
		_rect(bg, Rect2(212 + i * 100, 330, 54, 72), "6f8fb3")
		_rect(bg, Rect2(212 + i * 100, 450, 54, 72), "6f8fb3")
	_rect(bg, Rect2(450, 500, 100, 100), "7a5236")
	var title := Label.new()
	title.text = "ENGINEERING COLLEGE"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.position = Vector2(400, 266)
	bg.add_child(title)
	for tx in [980, 1240, 1760]:
		_rect(bg, Rect2(tx - 10, 480, 20, 120), "6b4e3a")
		_circle(bg, Vector2(tx, 450), 64, Color("4f8a3f"))
		_circle(bg, Vector2(tx - 36, 480), 44, Color("5c9a48"))
		_circle(bg, Vector2(tx + 36, 480), 44, Color("5c9a48"))

	# city and tech park: layered pixel skyline with parallax
	var dusk := ColorRect.new()
	dusk.color = Color("2b1d3d")
	dusk.position = Vector2(CITY_START, -200)
	dusk.size = Vector2(LEVEL_END - CITY_START + 200, GROUND_Y + 200)
	bg.add_child(dusk)
	var layers := [["bg/far-buildings.png", 0.75, 256.0], ["bg/back-buildings.png", 0.5, 256.0], ["bg/foreground.png", 0.25, 352.0]]
	for L in layers:
		var holder := Node2D.new()
		holder.z_index = -18 + layers.find(L)
		add_child(holder)
		var scl := 3.4
		var w: float = L[2] * scl
		var x := CITY_START
		while x < LEVEL_END + 2400.0:
			var s := Sprite2D.new()
			s.texture = _tex(L[0])
			s.centered = false
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.scale = Vector2(scl, scl)
			s.position = Vector2(x, GROUND_Y - 192.0 * scl + 30.0)
			holder.add_child(s)
			x += w
		# fade the left edge of each layer into the dusk colour (moves with the layer)
		var fg := Gradient.new()
		fg.set_color(0, Color(0.17, 0.11, 0.24, 1.0))
		fg.set_color(1, Color(0.17, 0.11, 0.24, 0.0))
		var ft := GradientTexture2D.new()
		ft.gradient = fg
		ft.width = 256
		ft.height = 4
		var fade := TextureRect.new()
		fade.texture = ft
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.position = Vector2(CITY_START - 2.0, -200)
		fade.size = Vector2(320, GROUND_Y + 200)
		holder.add_child(fade)
		city_layers.append([holder, L[1]])
	# soft blend from campus sky into the city, so there is no hard seam
	var seam_g := Gradient.new()
	seam_g.set_color(0, Color(0.17, 0.11, 0.24, 0.0))
	seam_g.set_color(1, Color(0.17, 0.11, 0.24, 1.0))
	var seam_t := GradientTexture2D.new()
	seam_t.gradient = seam_g
	seam_t.width = 256
	seam_t.height = 4
	var seam_in := TextureRect.new()
	seam_in.texture = seam_t
	seam_in.stretch_mode = TextureRect.STRETCH_SCALE
	seam_in.position = Vector2(CITY_START - 420.0, -200)
	seam_in.size = Vector2(420, GROUND_Y + 200)
	bg.add_child(seam_in)
	var park_tint := ColorRect.new()
	park_tint.color = Color(0.75, 0.85, 1.0, 0.35)
	park_tint.position = Vector2(PARK_START, -200)
	park_tint.size = Vector2(LEVEL_END - PARK_START + 200, GROUND_Y + 200)
	park_tint.z_index = -14
	add_child(park_tint)

	for s in [[60, "CAMPUS · age 21"], [CITY_START + 40, "PUNE · first salary city"], [PARK_START + 40, "TECH PARK"]]:
		var l := Label.new()
		l.text = s[1]
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color("1b2233"))
		l.add_theme_constant_override("outline_size", 6)
		l.position = Vector2(s[0], 150)
		l.z_index = -5
		add_child(l)

	# ground made of tiles
	for seg in SEGMENTS:
		var w: float = seg[1] - seg[0]
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w, 260)
		cs.shape = r
		cs.position = Vector2(seg[0] + w / 2.0, GROUND_Y + 130)
		body.add_child(cs)
		add_child(body)
		var city: bool = seg[0] >= CITY_START - 100
		var kind := "stone" if city else "grass"
		_tiled(self, "tiles/%sCenter.png" % kind, Vector2(seg[0], GROUND_Y + 64), w, 256)
		_tiled(self, "tiles/%sMid.png" % kind, Vector2(seg[0], GROUND_Y), w, 64)
		if seg[0] > 0:
			_sprite("tiles/%sLeft.png" % kind, Vector2(seg[0] + 32, GROUND_Y + 32), 0.5)
		if seg[1] < LEVEL_END:
			_sprite("tiles/%sRight.png" % kind, Vector2(seg[1] - 32, GROUND_Y + 32), 0.5)
	for p in PLATFORMS:
		var n: int = p[2]
		var w := n * 64.0
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w, 20)
		cs.shape = r
		cs.one_way_collision = true
		cs.position = Vector2(p[0] + w / 2.0, p[1] + 10)
		body.add_child(cs)
		add_child(body)
		var kind := "stone" if p[0] >= CITY_START else "grass"
		for i in n:
			var part := "mid"
			if i == 0:
				part = "left"
			elif i == n - 1:
				part = "right"
			_sprite("tiles/%sHalf_%s.png" % [kind, part], Vector2(p[0] + 32 + i * 64, p[1] + 32), 0.5)
	for d in [[120, "bush"], [430, "grass_sprout"], [1180, "bush"], [1600, "plantPurple"], [2050, "bush"], [2400, "boxCrate"], [3700, "boxCrate"], [4500, "bush"], [5500, "plantPurple"], [6050, "bush"]]:
		var s := _sprite("tiles/%s.png" % d[1], Vector2(d[0], GROUND_Y - 32), 0.5)
		s.z_index = -2

	var plan := [
		["coin", 300, 540], ["coin", 345, 540], ["coin", 390, 540], ["book", 670, 420], ["coin", 1060, 395], ["coin", 1105, 395],
		["heart", 1470, 430], ["house", 1760, 540], ["house", 1820, 540], ["coin", 2050, 540], ["lotus", 2330, 410], ["coin", 2600, 540],
		["coin", 2645, 540], ["book", 2810, 430], ["heart", 3200, 540], ["coin", 3450, 400], ["coin", 3495, 400], ["coin", 3540, 400],
		["lotus", 3750, 540], ["house", 4150, 540], ["book", 4350, 430], ["coin", 4700, 540], ["coin", 4745, 540], ["book", 5000, 410],
		["book", 5060, 410], ["heart", 5450, 540], ["lotus", 5900, 540], ["coin", 6050, 540], ["coin", 6095, 540],
	]
	for item in plan:
		var pk := Pickup.new()
		pk.level = self
		pk.kind = item[0]
		pk.position = Vector2(item[1], item[2])
		var s := _sprite("items/%s.png" % PICKUPS[item[0]][2], Vector2.ZERO, 0.38, pk)
		if item[0] == "lotus":
			s.modulate = Color("c9a8ff")
		add_child(pk)
	for b in BUGS:
		var bug := Bug.new()
		bug.level = self
		bug.x0 = b[0]
		bug.x1 = b[1]
		bug.position = Vector2(b[0], GROUND_Y - 18)
		bug.sprite = _sprite("enemies/ladybug.png", Vector2(0, -6), 0.42, bug)
		add_child(bug)
		bugs.append(bug)
	for n in NPCS:
		var npc := Npc.new()
		npc.level = self
		npc.event_id = n[1]
		npc.display_name = n[3]
		npc.position = Vector2(n[0], GROUND_Y)
		add_child(npc)
		if int(n[2]) >= 0:
			var a := AnimatedSprite2D.new()
			a.sprite_frames = _frames(n[2])
			a.play("idle")
			a.scale = Vector2(0.82, 0.82)
			a.position = Vector2(0, -52)
			a.flip_h = true
			a.modulate = Color(n[4])
			npc.add_child(a)
			npc.sprite = a
		else:
			var atm := Node2D.new()
			npc.add_child(atm)
			_rect(atm, Rect2(-38, -126, 76, 126), "2b3653")
			_rect(atm, Rect2(-28, -114, 56, 36), "79c0ff")
			_rect(atm, Rect2(-22, -62, 44, 8), "0d1117")
			npc.sprite = atm
		var tag := _world_label(n[3], 14, "ffffff")
		tag.position = Vector2(-80, 8)
		tag.size = Vector2(160, 20)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		npc.add_child(tag)
		var mark := _world_label("!", 30, "ffffff")
		var ms := StyleBoxFlat.new()
		ms.bg_color = Color("f2a65a")
		ms.set_corner_radius_all(20)
		ms.content_margin_left = 14
		ms.content_margin_right = 14
		mark.add_theme_stylebox_override("normal", ms)
		mark.position = Vector2(-18, -200)
		npc.add_child(mark)
		npc.mark = mark
		npcs.append(npc)
	for f in FLAGS:
		var flag := Flag.new()
		flag.level = self
		flag.birthday = f[1]
		flag.position = Vector2(f[0], GROUND_Y)
		var a := AnimatedSprite2D.new()
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		for col in ["Red", "Green"]:
			sf.add_animation(col)
			sf.set_animation_speed(col, 4.0)
			sf.add_frame(col, _tex("items/flag%s1.png" % col))
			sf.add_frame(col, _tex("items/flag%s2.png" % col))
		a.sprite_frames = sf
		a.play("Red")
		a.scale = Vector2(0.9, 0.9)
		a.position = Vector2(0, -56)
		flag.add_child(a)
		flag.sprite = a
		var tag := _world_label("life.push" if not f[1] else "life.push · birthday", 14, "ffffff")
		tag.position = Vector2(-70, 8)
		tag.size = Vector2(140, 20)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flag.add_child(tag)
		add_child(flag)
	var goal := Goal.new()
	goal.level = self
	goal.position = Vector2(6200, GROUND_Y)
	goal.z_index = -6
	add_child(goal)
	_sprite("tiles/doorClosed_mid.png", Vector2(6200, GROUND_Y - 32), 0.5).z_index = -5
	_sprite("tiles/doorClosed_top.png", Vector2(6200, GROUND_Y - 96), 0.5).z_index = -5
	_sprite("tiles/signExit.png", Vector2(6110, GROUND_Y - 32), 0.5)


func _rect(parent: Node, r: Rect2, color: String) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(color)
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _circle(parent: Node, center: Vector2, radius: float, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	p.polygon = pts
	p.color = color
	parent.add_child(p)
	return p


func _world_label(text: String, sz: int, color: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(color))
	l.add_theme_color_override("font_outline_color", Color("1b2233"))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _spawn_player() -> void:
	player = Player.new()
	player.level = self
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 80)
	cs.shape = r
	player.add_child(cs)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = _frames(GameState.look % LOOK_SETS.size())
	a.scale = Player.BASE
	a.position = Vector2(0, -6)
	a.play("idle")
	player.add_child(a)
	player.sprite = a
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = int(LEVEL_END)
	cam.limit_top = -200
	cam.limit_bottom = 800
	cam.position = Vector2(0, -140)
	cam.position_smoothing_enabled = true
	player.add_child(cam)
	player.position = last_flag_pos
	add_child(player)


func _process(delta: float) -> void:
	if cam:
		var cx := cam.get_screen_center_position().x
		for L in city_layers:
			L[0].position.x = maxf(0.0, cx - CITY_START) * float(L[1])
		if shake > 0.0:
			shake = maxf(0.0, shake - delta)
			cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 10.0 * (shake / 0.3)
		else:
			cam.offset = Vector2.ZERO


func burst(at: Vector2, color: Color, amount := 14) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = color
	p.z_index = 15
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func dust(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = 8
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	p.color = Color(0.9, 0.9, 0.9, 0.7)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


# ================================================================ UI (HUD only; decisions live in the world)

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
	overlay = Control.new()
	overlay.size = Vector2(1280, 800)
	overlay.visible = false
	ui_root.add_child(overlay)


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


func _toast(text: String, color := "7ee0a1", secs := 2.6) -> void:
	toast.text = text
	(toast.get_theme_stylebox("normal") as StyleBoxFlat).border_color = Color(color)
	toast.visible = true
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


func _float_text(at: Vector2, text: String, color: String) -> void:
	var l := _world_label(text, 19, color)
	l.add_theme_font_override("font", bold_font)
	l.position = at + Vector2(-50, -40)
	l.z_index = 20
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 55, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.45)
	tw.tween_callback(l.queue_free)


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
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if dialog_open:
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			var i := k - KEY_1
			if i < choice_list.size():
				_on_choice(choice_list[i][0], choice_list[i][1])
		elif k == KEY_ESCAPE:
			_close_dialog()
		return
	if event.keycode == KEY_E and near_npc and not near_npc.done and not dead_state:
		_open_dialog(near_npc)


func set_near(npc: Npc) -> void:
	near_npc = npc
	for n in npcs:
		if n.teaser:
			n.teaser.queue_free()
			n.teaser = null
	if npc and not npc.done and not dialog_open:
		var e: Dictionary = EventManager.events.get(npc.event_id, {})
		var b := _speech(npc, String(e.get("notify", "Got a minute?")) + "\n[E] talk", 300, "fbf7ef", "1b2233")
		npc.teaser = b


## A speech bubble in the world, above a character, with a little tail.
func _speech(npc: Node2D, text: String, width: int, bg: String, fg: String, tail_x: float = -1.0) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 30
	var l := _wrap(_lbl(text, 16, fg), width - 28)
	var st := _box(bg, 16, "1b2233", 2)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	l.add_theme_stylebox_override("normal", st)
	holder.add_child(l)
	npc.add_child(holder)
	l.reset_size()
	var h := l.get_combined_minimum_size().y
	# tail_x: where along the bubble the tail sits (default: middle)
	var tx := width / 2.0 if tail_x < 0.0 else tail_x
	holder.position = Vector2(-tx, -230.0 - h)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(tx - 12, h - 2), Vector2(tx + 12, h - 2), Vector2(tx, h + 18)])
	tail.color = Color(bg)
	holder.add_child(tail)
	holder.scale = Vector2(0.6, 0.6)
	holder.pivot_offset = Vector2(tx, h)
	var tw := create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return holder


func on_pickup(p: Pickup) -> void:
	var info: Array = PICKUPS[p.kind]
	GameState.apply_effects({info[0]: info[1]})
	_float_text(p.position, "+%d %s" % [info[1], METERS[info[0]]], METER_COLORS[info[0]])
	burst(p.position, Color(METER_COLORS[info[0]]), 12)
	play_sfx("coin" if p.kind == "coin" else "gem")
	p.queue_free()
	_refresh_hud()


func on_bug(bug: Bug) -> void:
	if dead_state:
		return
	if player.velocity.y > 40.0 and player.position.y < bug.position.y - 18.0:
		bug.dead = true
		var tw := create_tween()
		tw.tween_property(bug, "scale", Vector2(1.5, 0.2), 0.12)
		tw.tween_callback(bug.queue_free)
		player.velocity.y = -520.0
		GameState.apply_effects({"career": 2})
		_float_text(bug.position, "Bug fixed! +2 Career", "58a6ff")
		burst(bug.position, Color("d73a49"), 16)
		play_sfx("squish")
	elif player.invuln <= 0.0:
		GameState.apply_effects({"health": -8})
		player.invuln = 1.2
		player.velocity.y = -380.0
		_float_text(player.position, "A bug bit you! -8 Health", "ff7b72")
		shake = 0.3
		play_sfx("hurt")
		if int(GameState.meters["health"]) <= 0:
			_die("Too many bugs, too little sleep. Your health ran out.")
	_refresh_hud()


func on_flag(flag: Flag) -> void:
	if flag.reached or dead_state:
		return
	flag.reached = true
	flag.sprite.play("Green")
	if flag.birthday:
		var drift := GameState.advance_year()
		_float_text(flag.position + Vector2(0, -220), "Happy birthday! You're %d" % GameState.age, "f2a65a")
		_toast("Age %d. %s" % [GameState.age, drift], "f2a65a")
	last_flag_pos = flag.position + Vector2(0, -50)
	var n := GameState.push()
	_float_text(flag.position + Vector2(0, -170), "life.push · saved", "7ee0a1")
	burst(flag.position + Vector2(20, -120), Color("3fb950"), 20)
	play_sfx("push")
	if not flag.birthday:
		_toast("Checkpoint: life.push saved %d decision(s). Fall, and life.clone brings you back here." % n)
	_refresh_hud()


func _manual_push() -> void:
	var n := GameState.push()
	if player.is_on_floor():
		last_flag_pos = player.position + Vector2(0, -10)
	play_sfx("push")
	_toast("life.push · %d decision(s) saved. You'll come back here if you fall." % n)
	_refresh_hud()


func _restart() -> void:
	GameState.new_life(GameState.player_name, GameState.branch)
	GameState.apply_profile()
	get_tree().reload_current_scene()


func on_goal() -> void:
	Sfx.jingle("level_done")
	if goal_done or dead_state:
		return
	goal_done = true
	player.frozen = true
	play_sfx("win")
	burst(player.position + Vector2(0, -60), Color("e3b341"), 30)
	_clear_overlay()
	overlay.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(overlay, Vector2(240, 120), Vector2(800, 520), "0f1420", 20, "2b3653", 1)
	var chip := _lbl("LEVEL 1 COMPLETE", 14, "ffffff", "bold")
	var cs := _box("238636", 6)
	cs.content_margin_left = 8
	cs.content_margin_right = 8
	chip.add_theme_stylebox_override("normal", cs)
	_place(chip, p, Vector2(36, 32), Vector2(0, 0))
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


func _clear_overlay() -> void:
	for c in overlay.get_children():
		c.queue_free()


func _die(reason: String) -> void:
	Sfx.jingle("death")
	if dead_state:
		return
	dead_state = true
	_close_dialog()
	player.frozen = true
	player.sprite.play("fall")
	shake = 0.4
	play_sfx("death")
	if auto:
		print("DIED at x=%d: %s" % [int(player.position.x), reason])
	_clear_overlay()
	overlay.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0, 0, 0.55)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(overlay, Vector2(290, 170), Vector2(700, 420), "1a0d10", 20, "6e2a2f", 1)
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
	overlay.visible = false
	_clear_overlay()
	play_sfx("clone")
	burst(player.position, Color("79c0ff"), 30)
	_toast("life.clone · back at your last checkpoint · %d unsaved decision(s) lost" % lost, "ff7b72")
	_refresh_hud()


# ================================================================ decisions, in the world

func _open_dialog(npc: Npc) -> void:
	var e: Dictionary = EventManager.events.get(npc.event_id, {})
	if e.is_empty():
		return
	dialog_open = true
	current_npc = npc
	player.frozen = true
	player.facing = 1 if npc.position.x > player.position.x else -1
	player.sprite.flip_h = player.facing < 0
	if npc.teaser:
		npc.teaser.queue_free()
		npc.teaser = null
	var text: String = e.get("text", "")
	if e.has("messages"):
		text = "\n".join(PackedStringArray(e["messages"]))
	dialog_nodes.append(_speech(npc, text, 420, "fbf7ef", "1b2233", 50.0))
	# choices float beside the player
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.z_index = 31
	choice_list = []
	var i := 1
	for opt in e.get("options", []):
		var cmd: String = opt.get("command", "life.commit")
		var eff := ""
		var effects: Dictionary = opt.get("effects", {})
		for key in METERS:
			if effects.has(key) and int(effects[key]) != 0:
				eff += "  %s%s" % [METERS[key], "↑" if int(effects[key]) > 0 else "↓"]
		for key in opt.get("random", {}):
			if METERS.has(key):
				eff += "  %s?" % METERS[key]
		var b := _button("%d  %s · %s%s" % [i, ACTIONS.get(cmd, "DECIDE"), opt.get("label", ""), eff], "0f1420" if not SECONDARY.has(cmd) else "1a1530", "e8ecf4" if not SECONDARY.has(cmd) else "c9a8ff", "2b3653", 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = cmd
		b.pressed.connect(_on_choice.bind(opt, b))
		box.add_child(b)
		choice_list.append([opt, b])
		i += 1
	var walk := _button("Esc  walk away (decide later)", "0f1420", "aab3c5", "2b3653", 13)
	walk.alignment = HORIZONTAL_ALIGNMENT_LEFT
	walk.focus_mode = Control.FOCUS_NONE
	walk.pressed.connect(_close_dialog)
	box.add_child(walk)
	add_child(box)
	box.reset_size()
	var bw := box.get_combined_minimum_size().x
	# keep the choices clear of the NPC's speech bubble (bubble is 420 wide, centred on the NPC)
	var npc_x := npc.position.x
	# the camera follows the player, so use the player as the screen centre
	var scr_l := player.position.x - 620.0
	var scr_r := player.position.x + 620.0
	# dialog bubble runs from npc_x - 50 to npc_x + 370
	var left_x := npc_x - 70.0 - bw
	var right_x := npc_x + 390.0
	var bx := left_x
	if left_x < scr_l and right_x + bw <= scr_r:
		bx = right_x
	elif left_x < scr_l:
		bx = scr_l
	box.position = Vector2(bx, GROUND_Y - 300)
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.2)
	dialog_nodes.append(box)
	hint_label = null
	if shot == "dialog":
		return
	if auto:
		var mains := choice_list.filter(func(c): return not SECONDARY.has(c[0].get("command", "life.commit")))
		var pick: Array = mains.pick_random()
		_on_choice.call_deferred(pick[0], pick[1])


func _on_choice(opt: Dictionary, b: Button) -> void:
	if not dialog_open:
		return
	var cmd: String = opt.get("command", "life.commit")
	if cmd == "life.pull" or cmd == "life.fetch":
		if hint_label == null:
			hint_label = _wrap(_lbl("", 15, "1b2233"), 380)
			var st := _box("e9e1ff", 14, "7a5bd0", 2)
			st.content_margin_left = 12
			st.content_margin_right = 12
			st.content_margin_top = 8
			st.content_margin_bottom = 8
			hint_label.add_theme_stylebox_override("normal", st)
			hint_label.z_index = 32
			add_child(hint_label)
			hint_label.position = current_npc.position + Vector2(-200, -470)
			dialog_nodes.append(hint_label)
		hint_label.text = opt.get("hint", "")
		if b:
			b.disabled = true
		return
	if cmd == "life.stash":
		play_sfx("stash")
		_toast("life.stash · you walk away for now. They'll still be here.", "c9a8ff")
		_close_dialog()
		return
	var e: Dictionary = EventManager.events.get(current_npc.event_id, {})
	var msg: String = opt.get("message", String(opt.get("label", "")).to_lower())
	var before := GameState.meters.duplicate()
	GameState.apply_option(opt, e.get("id", ""))
	GameState.commit(msg)
	current_npc.done = true
	var y := 0.0
	var net := 0
	for key in METERS:
		var d := int(GameState.meters[key]) - int(before[key])
		net += d
		if d != 0:
			_float_text(player.position + Vector2(0, -70 - y), "%s %+d" % [METERS[key], d], METER_COLORS[key])
			y += 30.0
	play_sfx("decide")
	burst(player.position + Vector2(0, -60), Color("7ee0a1") if net >= 0 else Color("ff7b72"), 18)
	_toast("$ %s -m \"%s\"" % ["life.commit" if cmd == "life.commit" else cmd + " && life.commit", msg])
	_close_dialog()
	if int(GameState.meters["health"]) <= 0:
		_die("You pushed yourself too hard. Your health ran out.")


func _close_dialog() -> void:
	for n in dialog_nodes:
		if is_instance_valid(n):
			n.queue_free()
	dialog_nodes = []
	choice_list = []
	hint_label = null
	if dialog_open:
		dialog_open = false
		if not dead_state and not goal_done:
			player.frozen = false
	_refresh_hud()


# ================================================================ testing helpers

func auto_input(p: Player) -> Array:
	var jump := false
	var ahead := p.position.x + 80.0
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
			player.position = Vector2(NPCS[1][0] - 70, GROUND_Y - 50)
			for i in 30:
				await get_tree().physics_frame
			_open_dialog(npcs[1])
		"teaser":
			player.position = Vector2(NPCS[0][0] - 70, GROUND_Y - 50)
		"death":
			player.position = Vector2(2000, GROUND_Y - 50)
			for i in 20:
				await get_tree().physics_frame
			_die("You fell into a gap. Some deadlines swallow you whole.")
		"goal":
			player.position = Vector2(6150, GROUND_Y - 50)
		_:
			player.position = Vector2(float(shot), GROUND_Y - 50)
	for i in 50:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()
