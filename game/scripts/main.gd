extends Control
## COMMIT prototype v0.3: simple screens with cartoon characters who react to your choices.
## Testing: `-- --autoplay [--fragile] [--shot=<screen>:<n>:<path.png>]`

const END_AGE := 28
const EVENTS_PER_YEAR := 2
const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const INFO_COMMANDS := ["life.pull", "life.fetch"]
const SECONDARY := ["life.pull", "life.fetch", "life.stash"]
const ACTIONS := {
	"life.commit": "DECIDE", "life.stash": "Put it off", "life.pull": "Ask for advice",
	"life.fetch": "Find out more", "life.remote": "STAY CONNECTED", "life.hotfix": "FIX IT NOW",
	"life.sleep": "REST", "life.call": "CALL", "life.add": "TAKE IT ON",
}
const CMD_COLORS := {"life.commit": "238636", "life.remote": "1f6feb", "life.hotfix": "b62324", "life.sleep": "8957e5", "life.call": "bf8700", "life.add": "bf8700"}
const GIT_TIPS := {
	"life.commit": "In real git, a commit saves a change, with a short message saying what changed.",
	"life.stash": "In real git, stash parks unfinished work so you can come back to it later.",
	"life.pull": "In real git, pull brings in the latest changes your teammates made.",
	"life.fetch": "In real git, fetch checks what changed elsewhere without touching your own work.",
	"life.remote": "In real git, a remote is a copy of the project kept somewhere else, like the team's server.",
	"life.hotfix": "A hotfix is an urgent fix shipped straight to live users. (A custom game command.)",
	"life.sleep": "A custom game command. Real engineers need it too.",
	"life.call": "A custom game command: call someone who matters.",
	"life.add": "In real git, add picks up a new change so it becomes part of your next commit.",
	"life.push": "In real git, push sends your saved commits to the shared server so the whole team can see them.",
	"life.clone": "In real git, clone makes a full copy of a project, with all its history.",
}
const PLAYER_LOOKS := [
	{"skin": "c68b5e", "hair": "short", "hair_color": "2b2220", "top": "3b6ea5"},
	{"skin": "d9a274", "hair": "long", "hair_color": "1f1a18", "top": "c2477a"},
	{"skin": "8d5a3b", "hair": "curly", "hair_color": "1a1412", "top": "2f8f6a", "glasses": true},
	{"skin": "e0b48a", "hair": "bun", "hair_color": "3a2a20", "top": "e3a13b"},
]
const CAST := {
	"papa": {"skin": "b97a52", "hair": "bald", "hair_color": "9a9a9a", "top": "8a6a4f", "beard": true, "glasses": true, "age": "elder"},
	"amma": {"skin": "c98b5b", "hair": "bun", "hair_color": "6a6a6a", "top": "c2477a", "bindi": true, "age": "elder"},
	"meera": {"skin": "c98b5b", "hair": "long", "hair_color": "2b2220", "top": "3b6ea5", "badge": true},
	"rohan": {"skin": "b07548", "hair": "curly", "hair_color": "1a1412", "top": "e3613b"},
	"vikram": {"skin": "d9a274", "hair": "short", "hair_color": "2b2220", "top": "5a5f6e", "badge": true},
	"hr": {"skin": "e0b48a", "hair": "bun", "hair_color": "4a2f22", "top": "7a5bd0", "badge": true, "glasses": true},
	"recruiter": {"skin": "c68b5e", "hair": "short", "hair_color": "3a2a20", "top": "2f8f6a", "badge": true},
	"officer": {"skin": "a86e45", "hair": "short", "hair_color": "6a6a6a", "top": "6b4e3a", "glasses": true, "age": "elder"},
	"pm": {"skin": "d9a274", "hair": "short", "hair_color": "1f1a18", "top": "1f4f7a", "badge": true, "glasses": true},
	"lead": {"skin": "b07548", "hair": "short", "hair_color": "2b2220", "top": "4a7a3b", "badge": true, "beard": true},
	"salesman": {"skin": "c68b5e", "hair": "short", "hair_color": "1f1a18", "top": "a33b3b"},
	"didi": {"skin": "c98b5b", "hair": "long", "hair_color": "1f1a18", "top": "d14a8a", "bindi": true},
}
const C_PANEL := "0f1420"
const C_CARD := "151d30"
const C_BORDER := "2b3653"
const C_TEXT := "e8ecf4"
const C_MUTED := "aab3c5"
const C_GREEN := "7ee0a1"
const C_ORANGE := "f2a65a"
const C_RED := "ff7b72"
const C_BLUE := "79c0ff"

var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
var char_script: Script
var scene_view: Control
var stage: Control
var hud: Control
var bottom_bar: Control
var overlay: Control
var path_label: Label
var meter_labels := {}
var meter_bars := {}
var push_button: Button
var toast: Label
var name_edit: LineEdit
var branch_pick: OptionButton
var look_buttons: Array = []
var player_look := 0
var mode := "adventure"
var setup_step := 0
var profile_fields: Array = []
var setup_screens: Array = []
var beats: Array = []
var counsellor := {}
var last_reaction: Array = []
var finance := {}
var career_pick := -1
var career_buttons: Array = []
var career_slider: HSlider
var career_target_label: Label
var career_skills: Label
var plan := {}
var plan_labels := {}
var plan_expense: SpinBox
var plan_mix_buttons := {}
var plan_risk: Label
var plan_goal_rows: Array = []
var plan_total: Label
var plan_verdict: Label
var presets: Array = []
var form_controls := {}
var player_name_input := ""
var player_char: Control
var hint_box: Label
var choice_cards: Array = []

var pending_event := {}
var year_log: Array = []
var merge_picks := {}
var merge_ui := {}
var autoplay := false
var fragile := false
var shot_screen := ""
var shot_n := 1
var shot_path := ""
var shot_seen := {}


func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	autoplay = args.has("--autoplay")
	fragile = args.has("--fragile")
	for a in args:
		if a.begins_with("--shot="):
			var p := a.trim_prefix("--shot=").split(":", true, 2)
			shot_screen = p[0]
			shot_n = int(p[1])
			shot_path = p[2]
	char_script = load("res://scripts/character.gd")
	_make_fonts()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	scene_view = Control.new()
	scene_view.set_script(load("res://scripts/scene_view.gd"))
	_place(scene_view, self, Vector2.ZERO, Vector2(1280, 800))
	stage = Control.new()
	_place(stage, self, Vector2.ZERO, Vector2(1280, 800))
	_build_hud()
	_build_bottom_bar()
	overlay = Control.new()
	_place(overlay, self, Vector2.ZERO, Vector2(1280, 800))
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast = _lbl("", 15, C_TEXT, "bold")
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ts := _box(C_PANEL, 10, C_GREEN, 1)
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	ts.content_margin_top = 7
	ts.content_margin_bottom = 7
	toast.clip_text = true
	toast.add_theme_font_size_override("font_size", 14)
	toast.add_theme_stylebox_override("normal", ts)
	toast.visible = false
	_place(toast, self, Vector2(610, 748), Vector2(646, 38))
	if autoplay:
		player_name_input = "Autoplay"
		mode = "story"
		_show_profile()
	elif shot_screen.begins_with("setup") or shot_screen in ["career", "plan"]:
		player_name_input = "Priya"
		_show_profile()
		if shot_screen == "setup_form":
			GameState.profile = _defaults()
			var vals: Dictionary = presets[1]["values"]
			for k in vals:
				GameState.profile[k] = vals[k]
			setup_step = maxi(1, shot_n)
			shot_n = 1
			last_reaction = _counsel_reaction(String(beats[setup_step - 2]["id"])) if setup_step > 1 else []
			_show_setup()
		elif shot_screen == "setup":
			_pick_preset(2)
		elif shot_screen == "career" or shot_screen == "plan":
			_pick_preset(2 if shot_n == 2 else 0)
			shot_n = 1
			if shot_screen == "career":
				_on_profile_done()
			else:
				_show_career()
				_on_career_done()
	else:
		_show_title()


# ================================================================ building blocks

func _make_fonts() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Inter", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "DejaVu Sans"])
	bold_font = SystemFont.new()
	bold_font.font_names = ui_font.font_names
	bold_font.font_weight = 700
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Menlo", "DejaVu Sans Mono", "monospace"])
	var t := Theme.new()
	t.default_font = ui_font
	t.default_font_size = 15
	theme = t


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


func _lbl(text: String, sz := 15, color := C_TEXT, style := "ui") -> Label:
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


func _button(text: String, bg := C_CARD, fg := C_TEXT, border := C_BORDER, sz := 14, style := "ui") -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", sz)
	if style == "mono":
		b.add_theme_font_override("font", mono_font)
	elif style == "bold":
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
	hover.border_color = Color(C_GREEN)
	hover.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b


func _big_button(text: String) -> Button:
	return _button(text, "238636", "ffffff", "2ea043", 17, "bold")


func _char(look: Dictionary, mood: String, parent: Node, pos: Vector2, sz: Vector2) -> Control:
	var c := Control.new()
	c.set_script(char_script)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(c, parent, pos, sz)
	c.call("setup", look, mood)
	return c


func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


func _show_toast(text: String, color := C_GREEN) -> void:
	toast.text = text
	(toast.get_theme_stylebox("normal") as StyleBoxFlat).border_color = Color(color)
	toast.visible = true
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): toast.visible = false)


func _maybe_shot(screen: String) -> bool:
	if shot_screen != screen:
		return false
	shot_seen[screen] = int(shot_seen.get(screen, 0)) + 1
	if shot_seen[screen] < shot_n:
		return false
	_save_shot.call_deferred()
	return true


func _save_shot() -> void:
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()


# ================================================================ HUD and bottom bar

func _build_hud() -> void:
	hud = Control.new()
	_place(hud, self, Vector2.ZERO, Vector2(1280, 76))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_label = _lbl("", 15, C_TEXT, "bold")
	var ps := _box(C_PANEL, 10)
	ps.content_margin_left = 14
	ps.content_margin_right = 14
	ps.content_margin_top = 10
	ps.content_margin_bottom = 10
	path_label.add_theme_stylebox_override("normal", ps)
	_place(path_label, hud, Vector2(24, 18), Vector2(0, 44))
	var x := 676
	for key in METERS:
		var p := _panel(hud, Vector2(x, 18), Vector2(110, 46), C_PANEL, 10)
		_place(_lbl(METERS[key], 12, C_MUTED), p, Vector2(12, 6), Vector2(86, 16))
		var v := _lbl("", 13, C_TEXT, "bold")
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
	hud.visible = false


func _build_bottom_bar() -> void:
	bottom_bar = HBoxContainer.new()
	bottom_bar.add_theme_constant_override("separation", 8)
	_place(bottom_bar, self, Vector2(24, 750), Vector2(1232, 36))
	var story := _button("My story · life.log", C_PANEL, C_TEXT, C_BORDER, 13)
	story.pressed.connect(_show_log)
	bottom_bar.add_child(story)
	var status := _button("How am I doing? · life.status", C_PANEL, C_TEXT, C_BORDER, 13)
	status.pressed.connect(_on_status)
	bottom_bar.add_child(status)
	push_button = _button("", C_PANEL, C_ORANGE, C_ORANGE, 13)
	push_button.tooltip_text = GIT_TIPS["life.push"]
	push_button.pressed.connect(_on_push)
	bottom_bar.add_child(push_button)
	bottom_bar.visible = false


func _refresh_hud() -> void:
	var s := GameState
	path_label.text = "%s  ·  Age %d  ·  %d  ·  %s" % [s.player_name, s.age, s.year, _city()]
	path_label.size = Vector2(0, 44)
	for key in METERS:
		meter_labels[key].text = str(s.meters[key])
		meter_bars[key].value = s.meters[key]
	var n := s.unpushed_count()
	if n > 0:
		push_button.text = "Tell everyone · life.push  (%d new)" % n
		push_button.add_theme_color_override("font_color", Color(C_ORANGE))
	else:
		push_button.text = "Tell everyone · life.push  (all told)"
		push_button.add_theme_color_override("font_color", Color(C_GREEN))


func _city() -> String:
	if not GameState.profile.is_empty() and String(GameState.profile.get("city_now", "")) != "":
		return GameState.city_now()
	var f := GameState.flags
	if f.has("went_onsite"):
		return "Singapore"
	if f.has("moved_city"):
		return "Bengaluru"
	if f.has("employed"):
		return "Pune"
	return "Campus"


func _mood() -> float:
	return minf(GameState.meters["health"], GameState.meters["peace"]) / 60.0


func _player_mood() -> String:
	var m := GameState.meters
	if int(m["health"]) < 25 or int(m["peace"]) < 20:
		return "sad"
	if int(m["money"]) < 15 or int(m["health"]) < 40 or int(m["family"]) < 25:
		return "worried"
	var avg := (int(m["money"]) + int(m["career"]) + int(m["family"]) + int(m["health"]) + int(m["peace"])) / 5.0
	return "happy" if avg >= 60 else "neutral"


func _game_chrome(visible_: bool) -> void:
	hud.visible = visible_
	bottom_bar.visible = visible_
	if visible_:
		_refresh_hud()


# ================================================================ title and profile

func _show_title() -> void:
	Sfx.jingle("title")
	_clear(stage)
	_game_chrome(false)
	scene_view.set_scene("home", 1.0)
	_char(PLAYER_LOOKS[0], "happy", stage, Vector2(90, 230), Vector2(260, 390))
	_char(CAST["papa"], "happy", stage, Vector2(930, 230), Vector2(260, 390))
	var p := _panel(stage, Vector2(390, 160), Vector2(500, 420), C_PANEL, 18, C_BORDER, 1)
	var t := _lbl("COMMIT", 64, C_TEXT, "bold")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(t, p, Vector2(0, 50), Vector2(500, 80))
	var st := _lbl("An Engineer's Life", 24, C_ORANGE, "bold")
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(st, p, Vector2(0, 132), Vector2(500, 32))
	var tag := _wrap(_lbl("Every engineer commits code. This game asks what you commit your life to.", 15, C_MUTED), 400)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(tag, p, Vector2(50, 184), Vector2(400, 44))
	var start := _big_button("Start my life in Pune")
	start.pressed.connect(_choose_mode.bind("adventure"))
	_place(start, p, Vector2(110, 250), Vector2(280, 56))
	var story := _button("Story mode (cards only)", C_CARD, C_TEXT, C_BORDER, 15)
	story.pressed.connect(_choose_mode.bind("story"))
	_place(story, p, Vector2(110, 320), Vector2(280, 44))


func _choose_mode(m: String) -> void:
	mode = m
	_show_profile()


func _show_profile() -> void:
	setup_step = 0
	if profile_fields.is_empty():
		var f := FileAccess.open("res://data/profile_fields.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		profile_fields = d["fields"]
		setup_screens = d["screens"]
		beats = d["beats"]
		counsellor = d["counsellor"]
		var f2 := FileAccess.open("res://data/presets.json", FileAccess.READ)
		presets = JSON.parse_string(f2.get_as_text())
	_show_setup()


func _defaults() -> Dictionary:
	var out := {}
	for fd in profile_fields:
		var v = fd["default"]
		if fd["type"] == "choice":
			v = fd["options"][int(v)]
		out[fd["id"]] = v
	return out


func _summary_step() -> int:
	return beats.size() + 1


func _show_setup() -> void:
	_clear(stage)
	_game_chrome(false)
	scene_view.set_scene("counsellor", 1.0)
	if setup_step >= 1 and setup_step <= beats.size():
		_setup_counsellor()
		return
	var p := _panel(stage, Vector2(120, 30), Vector2(1040, 740), C_PANEL, 18, C_BORDER, 1)
	if setup_step == 0:
		_setup_start(p)
	else:
		_setup_summary(p)
	if autoplay and setup_step == _summary_step():
		_on_profile_done.call_deferred()


func _setup_start(p: Panel) -> void:
	_place(_lbl("Who are you?", 30, C_TEXT, "bold"), p, Vector2(36, 24), Vector2(600, 40))
	_place(_lbl("Pick your look", 14, C_MUTED), p, Vector2(36, 76), Vector2(300, 18))
	look_buttons = []
	for i in PLAYER_LOOKS.size():
		var b := _button("")
		b.toggle_mode = true
		b.pressed.connect(_pick_look.bind(i))
		_place(b, p, Vector2(36 + i * 130, 100), Vector2(118, 150))
		_char(PLAYER_LOOKS[i], "happy", b, Vector2(9, 6), Vector2(100, 138))
		look_buttons.append(b)
	_pick_look(player_look)
	_place(_lbl("Your name", 14, C_MUTED), p, Vector2(580, 100), Vector2(300, 18))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Type your name"
	name_edit.text = player_name_input
	name_edit.add_theme_font_size_override("font_size", 17)
	name_edit.add_theme_stylebox_override("normal", _box(C_CARD, 10, C_BORDER, 1))
	name_edit.text_changed.connect(func(t): player_name_input = t)
	_place(name_edit, p, Vector2(580, 124), Vector2(420, 50))
	if mode == "adventure":
		_place(_wrap(_lbl("You've just got off the bus in Pune with one suitcase. Your landlord, your new office, your friends and your family will ask the big questions as you go, and your answers shape your life.", 16, C_MUTED), 960), p, Vector2(36, 290), Vector2(960, 60))
		var go := _big_button("Step off the bus  →")
		go.pressed.connect(_quick_start)
		_place(go, p, Vector2(36, 380), Vector2(300, 60))
		name_edit.grab_focus.call_deferred()
		if _maybe_shot("setup_start"):
			return
		return
	_place(_lbl("Quick start: play a ready-made engineer", 18, C_TEXT, "bold"), p, Vector2(36, 280), Vector2(700, 26))
	for i in presets.size():
		var pr: Dictionary = presets[i]
		var b := _button("", C_CARD, C_TEXT, C_BORDER)
		b.pressed.connect(_pick_preset.bind(i))
		_place(b, p, Vector2(36 + i * 330, 316), Vector2(314, 120))
		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(inner, b, Vector2(16, 14), Vector2(282, 96))
		_place(_lbl(pr["title"], 17, C_TEXT, "bold"), inner, Vector2(0, 0), Vector2(282, 24))
		_place(_wrap(_lbl(pr["blurb"], 13, C_MUTED), 282), inner, Vector2(0, 32), Vector2(282, 60))
	_place(_lbl("Or make it you", 18, C_TEXT, "bold"), p, Vector2(36, 470), Vector2(700, 26))
	_place(_wrap(_lbl("Sit down with %s, the college career counsellor. She asks about home, studies, work, money, family and goals, one thing at a time, and tells you what she thinks. Every question can be skipped. Your answers stay on this device." % counsellor.get("name", "the counsellor"), 14, C_MUTED), 960), p, Vector2(36, 502), Vector2(960, 40))
	var me := _big_button("Talk to the counsellor")
	me.pressed.connect(_make_it_me)
	_place(me, p, Vector2(36, 570), Vector2(280, 56))
	var quick := _button("Just play (random)", C_CARD, C_TEXT, C_BORDER, 15)
	quick.pressed.connect(_skip_setup)
	_place(quick, p, Vector2(332, 570), Vector2(220, 56))
	name_edit.grab_focus.call_deferred()
	if _maybe_shot("setup_start"):
		return
	if autoplay and OS.get_cmdline_user_args().has("--counsel"):
		_make_it_me.call_deferred()
	elif autoplay:
		_pick_preset.call_deferred(randi() % presets.size())


## Adventure: only name and look up front; the city asks the rest.
func _quick_start() -> void:
	GameState.profile = _defaults()
	GameState.profile["city_now"] = "Pune"
	GameState.profile["salary"] = 0
	_start_life(_name_or_default(), "Computer Science / IT")


func _make_it_me() -> void:
	GameState.profile = _defaults()
	last_reaction = []
	setup_step = 1
	_show_setup()


func _pick_preset(i: int) -> void:
	GameState.profile = _defaults()
	var vals: Dictionary = presets[i]["values"]
	for k in vals:
		GameState.profile[k] = vals[k]
	setup_step = _summary_step()
	_show_setup()


func _skip_setup() -> void:
	GameState.profile = {}
	setup_step = _summary_step()
	_show_setup()


## The setup as a conversation: the counsellor asks one thing at a time,
## you answer in your reply bubble, and your file fills up on her desk.
func _setup_counsellor() -> void:
	var beat: Dictionary = beats[setup_step - 1]
	# people and desk
	var c_mood: String = last_reaction[1] if last_reaction.size() > 1 else "happy"
	_char(counsellor.get("look", {}), c_mood, stage, Vector2(30, 236), Vector2(270, 400))
	_char(PLAYER_LOOKS[player_look], "neutral", stage, Vector2(985, 236), Vector2(270, 400))
	var desk := _panel(stage, Vector2(0, 566), Vector2(1280, 234), "8a6a4f", 0)
	_panel(desk, Vector2(0, 0), Vector2(1280, 14), "a3815f", 0)
	var plate := _panel(desk, Vector2(46, 40), Vector2(240, 56), "2b2220", 8, "e3a13b", 2)
	_place(_lbl(String(counsellor.get("name", "Counsellor")), 16, "f2d58a", "bold"), plate, Vector2(14, 6), Vector2(220, 22))
	_place(_lbl(String(counsellor.get("title", "")), 12, "e8d9c0"), plate, Vector2(14, 30), Vector2(220, 18))
	var nplate := _panel(desk, Vector2(1000, 40), Vector2(240, 56), "2b2220", 8, C_BLUE, 2)
	_place(_lbl(_name_or_default(), 16, C_BLUE, "bold"), nplate, Vector2(14, 6), Vector2(220, 22))
	_place(_lbl("Visitor", 12, "e8d9c0"), nplate, Vector2(14, 30), Vector2(220, 18))

	# progress
	var total := beats.size()
	_place(_chip("QUESTION %d OF %d" % [setup_step, total], "1f6feb", "ffffff", 12), stage, Vector2(322, 18), Vector2(0, 0))
	for i in total:
		var dot := _panel(stage, Vector2(480 + i * 26, 24), Vector2(16, 8), C_GREEN if i < setup_step - 1 else ("ffffff" if i == setup_step - 1 else "b89f7a"), 4)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# her speech bubble: reaction to your last answer, then the question
	var bubble := VBoxContainer.new()
	bubble.add_theme_constant_override("separation", 6)
	var bst := _box("fbf7ef", 16, "1b2233", 2)
	bst.content_margin_left = 18
	bst.content_margin_right = 18
	bst.content_margin_top = 12
	bst.content_margin_bottom = 12
	var bpanel := PanelContainer.new()
	bpanel.add_theme_stylebox_override("panel", bst)
	bpanel.custom_minimum_size = Vector2(640, 0)
	bpanel.add_child(bubble)
	if not last_reaction.is_empty():
		bubble.add_child(_wrap(_lbl(String(last_reaction[0]), 15, "2f7a4a"), 600))
	bubble.add_child(_wrap(_lbl(String(beat["line"]), 20, "1b2233", "bold"), 600))
	stage.add_child(bpanel)
	bpanel.position = Vector2(320, 48)
	bpanel.reset_size()
	var bh := bpanel.get_combined_minimum_size().y
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(324, 48 + bh - 34), Vector2(324, 48 + bh - 6), Vector2(236, 262)])
	tail.color = Color("fbf7ef")
	stage.add_child(tail)
	stage.move_child(tail, bpanel.get_index())
	bpanel.pivot_offset = Vector2(0, bh)
	bpanel.scale = Vector2(0.85, 0.85)
	create_tween().tween_property(bpanel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# your reply bubble with the answer controls
	var ry := 48.0 + bh + 18.0
	var n_fields: int = beat["fields"].size()
	var has_help := false
	var has_money := false
	for id in beat["fields"]:
		has_help = has_help or _field(id).has("help")
		has_money = has_money or String(_field(id).get("type", "")) == "money"
	var rh := minf(548.0 - ry, 40.0 + ceilf(n_fields / 2.0) * (92.0 if has_help else 70.0) + 84.0)
	var reply := _panel(stage, Vector2(320, ry), Vector2(640, rh), C_PANEL, 16, C_BLUE, 2)
	var rtail := Polygon2D.new()
	rtail.polygon = PackedVector2Array([Vector2(958, ry + 26), Vector2(958, ry + 58), Vector2(1046, 300)])
	rtail.color = Color(C_BLUE)
	stage.add_child(rtail)
	_place(_lbl("You" + ("  ·  amounts in %s" % GameState.currency() if has_money and GameState.currency() != "" else ""), 13, C_MUTED), reply, Vector2(20, 12), Vector2(600, 18))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroll, reply, Vector2(20, 38), Vector2(604, rh - 110))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	form_controls = {}
	for id in beat["fields"]:
		var fd := _field(id)
		if fd.is_empty():
			continue
		grid.add_child(_field_cell(fd))
	var back := _button("Back", C_CARD, C_TEXT, C_BORDER, 14)
	back.pressed.connect(_setup_move.bind(-1, true))
	_place(back, reply, Vector2(20, rh - 62), Vector2(96, 44))
	var skip := _button("Skip", C_CARD, C_MUTED, C_BORDER, 14)
	skip.pressed.connect(_setup_move.bind(1, false))
	_place(skip, reply, Vector2(126, rh - 62), Vector2(96, 44))
	var nxt := _big_button("Answer" if setup_step < total else "Answer · see my starting point")
	nxt.pressed.connect(_setup_move.bind(1, true))
	_place(nxt, reply, Vector2(640 - 20 - (200 if setup_step < total else 300), rh - 62), Vector2(200 if setup_step < total else 300, 44))

	# your file on the desk
	_place(_lbl("YOUR FILE", 13, "f2d58a", "bold"), desk, Vector2(330, 26), Vector2(200, 18))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_place(flow, desk, Vector2(330, 52), Vector2(640, 170))
	var shown := 0
	for i in setup_step - 1:
		var b: Dictionary = beats[i]
		if _beat_skipped(b):
			continue
		var paper := _lbl(_file_line(b), 12, "1b2233")
		var pst := _box("fbf7ef", 6, "c9b99a", 1)
		pst.content_margin_left = 8
		pst.content_margin_right = 8
		pst.content_margin_top = 4
		pst.content_margin_bottom = 4
		paper.add_theme_stylebox_override("normal", pst)
		flow.add_child(paper)
		shown += 1
	if shown == 0:
		_place(_lbl("Empty for now. It fills up as you answer.", 13, "e8d9c0"), desk, Vector2(330, 56), Vector2(600, 18))
	if _maybe_shot("setup_form"):
		return
	if autoplay:
		print("COUNSEL %d %s · %s" % [setup_step, beat["id"], last_reaction])
		_setup_move.call_deferred(1, true)


func _field(id: String) -> Dictionary:
	for fd in profile_fields:
		if fd["id"] == id:
			return fd
	return {}


func _field_cell(fd: Dictionary) -> Control:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size = Vector2(290, 0)
	cell.add_theme_constant_override("separation", 4)
	var label: String = fd["label"]
	if fd["type"] == "money" and GameState.currency() != "":
		label += "  (%s)" % GameState.currency()
	cell.add_child(_lbl(label, 13, C_MUTED))
	var v = GameState.profile.get(fd["id"], fd["default"])
	var ctl: Control
	match String(fd["type"]):
		"text":
			var le := LineEdit.new()
			le.text = str(v)
			ctl = le
		"choice":
			var ob := OptionButton.new()
			for o in fd["options"]:
				ob.add_item(o)
			var idx: int = fd["options"].find(v)
			ob.select(maxi(idx, 0))
			ctl = ob
		"number", "money":
			var sb := SpinBox.new()
			sb.min_value = float(fd.get("min", 0))
			sb.max_value = float(fd.get("max", 100000000))
			sb.step = float(fd.get("step", 1 if fd["type"] == "number" else 100))
			sb.allow_greater = true
			sb.value = float(v)
			ctl = sb
		"yesno":
			var cb := CheckBox.new()
			cb.text = "Yes"
			cb.button_pressed = bool(v)
			ctl = cb
		_:
			var hs := HSlider.new()
			hs.min_value = 1
			hs.max_value = 5
			hs.step = 1
			hs.value = float(v)
			hs.tick_count = 5
			hs.ticks_on_borders = true
			ctl = hs
	ctl.custom_minimum_size = Vector2(290, 38)
	cell.add_child(ctl)
	if fd.has("help"):
		cell.add_child(_wrap(_lbl(fd["help"], 12, C_BLUE), 290))
	form_controls[fd["id"]] = ctl
	return cell


func _pv(id: String):
	var fd := _field(id)
	return GameState.profile.get(id, fd.get("default", 0) if not fd.is_empty() else 0)


func _fmt_money(v: float) -> String:
	var n := int(round(v))
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	out = digits + out
	var cur := GameState.currency()
	return (cur + " " if cur != "" else "") + ("-" if n < 0 else "") + out


func _fmt_value(id: String) -> String:
	if id == "emi_total":
		return _fmt_money(_emi_total())
	if id == "spend_total":
		return _fmt_money(float(_pv("rent")) + float(_pv("living")) + float(_pv("sent_home")))
	var fd := _field(id)
	var v = _pv(id)
	match String(fd.get("type", "")):
		"money":
			return _fmt_money(float(v))
		"yesno":
			return "Yes" if bool(v) else "No"
		"number", "slider":
			return str(int(v))
	return str(v)


func _file_line(b: Dictionary) -> String:
	var t: String = b.get("file", "")
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	for m in re.search_all(t):
		t = t.replace(m.get_string(0), _fmt_value(m.get_string(1)))
	return t


func _emi_total() -> float:
	return float(_pv("emi_education")) + float(_pv("emi_home")) + float(_pv("emi_car")) + float(_pv("emi_personal"))


func _beat_skipped(b: Dictionary) -> bool:
	if String(b.get("skip_if", "")) == "single_no_kids":
		return String(_pv("marital")) == "Single" and int(_pv("kids")) == 0
	return false


func _setup_move(delta: int, save: bool) -> void:
	if save:
		for id in form_controls:
			var c: Control = form_controls[id]
			if c is LineEdit:
				GameState.profile[id] = (c as LineEdit).text
			elif c is OptionButton:
				var ob := c as OptionButton
				GameState.profile[id] = ob.get_item_text(ob.selected)
			elif c is SpinBox:
				GameState.profile[id] = (c as SpinBox).value
			elif c is CheckBox:
				GameState.profile[id] = (c as CheckBox).button_pressed
			elif c is HSlider:
				GameState.profile[id] = (c as HSlider).value
	if setup_step >= 1 and setup_step <= beats.size() and delta > 0:
		last_reaction = _counsel_reaction(String(beats[setup_step - 1]["id"])) if save else ["Fine, we can come back to that.", "neutral"]
	elif delta < 0:
		last_reaction = []
	setup_step = clampi(setup_step + delta, 0, _summary_step())
	# jump over questions that don't apply
	while setup_step >= 1 and setup_step <= beats.size() and _beat_skipped(beats[setup_step - 1]):
		setup_step = clampi(setup_step + (1 if delta >= 0 else -1), 0, _summary_step())
	_show_setup()


## What the counsellor says about your answer: [line, her mood].
func _counsel_reaction(id: String) -> Array:
	var salary := float(_pv("salary"))
	match id:
		"home":
			return ["Ah, %s! Good people come from there." % String(_pv("home_city")), "happy"]
		"now":
			if String(_pv("residency")) == "NRI":
				return ["Living abroad changes your taxes, visas and how you invest. I'll keep that in mind.", "neutral"]
			if String(_pv("city_now")).to_lower() != String(_pv("home_city")).to_lower():
				return ["A new city. Rent costs money, and so does loneliness. Plan for both.", "neutral"]
			return ["Staying close to home has its own strengths.", "happy"]
		"study":
			if String(_pv("college_tier")) == "Tier 1":
				return ["A tier 1 college opens doors early. Skills keep them open.", "happy"]
			return ["Your college matters for the first job, much less after that. Skills matter more.", "happy"]
		"more_study":
			if String(_pv("higher_studies")) == "None":
				return ["That's fine. Work is also an education.", "happy"]
			return ["Good. Plan for the fees, and for the years you won't be earning.", "neutral"]
		"work":
			if String(_pv("employment_type")) == "Contract":
				return ["Contract work often pays more but has no safety net. Keep a bigger emergency fund.", "worried"]
			if String(_pv("company_type")) == "Startup":
				return ["Startups teach fast and pay unevenly. Keep a bigger cushion.", "neutral"]
			if String(_pv("company_type")) == "Government":
				return ["Stable, if slower. Use that stability to save.", "happy"]
			return ["Good. Learn who your work depends on, and who depends on you.", "happy"]
		"hours":
			if int(_pv("work_hours")) >= 55:
				return ["That many hours for years? Your health will send the bill later.", "worried"]
			return ["That's a workable week.", "happy"]
		"pay":
			if salary <= 0:
				return ["No salary yet? Then your first job is our first goal.", "neutral"]
			return ["Noted. A simple rule: save at least a fifth of that every month.", "happy"]
		"saved":
			var cash := float(_pv("savings")) + float(_pv("fd"))
			if salary > 0 and cash >= salary * 6.0:
				return ["A good cushion. That's about six months of pay or more. Well done.", "happy"]
			return ["Build an emergency fund of about six months of expenses before you invest more.", "neutral"]
		"invest":
			if float(_pv("stocks")) + float(_pv("gold")) + float(_pv("property_value")) + float(_pv("sip")) <= 0:
				return ["Nothing yet is okay. Starting early matters more than starting big.", "neutral"]
			return ["Good, you're not keeping all your eggs in one basket.", "happy"]
		"loans":
			var emi := _emi_total()
			if salary > 0 and emi > salary * 0.4:
				return ["Over 40%% of your pay goes on EMIs (%s). Let's avoid new loans for now." % _fmt_money(emi), "worried"]
			if emi > 0:
				return ["Manageable. Clear the most expensive loan first.", "neutral"]
			return ["No loans. That's real freedom.", "happy"]
		"spend":
			var left := salary - _emi_total() - float(_pv("rent")) - float(_pv("living")) - float(_pv("sent_home"))
			if salary <= 0:
				return ["Once the salary starts, we'll see what's left at month end.", "neutral"]
			if left < 0:
				return ["You spend more than you earn. That has to change first.", "worried"]
			if left >= salary * 0.2:
				return ["You keep about %d%% of your pay each month. That's healthy." % int(left / salary * 100.0), "happy"]
			return ["Not much is left at month end. Small cuts add up.", "worried"]
		"cover":
			if not bool(_pv("health_insurance")):
				return ["Please get health insurance. One hospital bill can wipe out years of savings.", "worried"]
			if bool(_pv("life_cover")):
				return ["Good, you're covered.", "happy"]
			return ["Health cover, good. Life cover matters once someone depends on you.", "neutral"]
		"family":
			if String(_pv("marital")) == "Married" or int(_pv("kids")) > 0:
				return ["Family brings joy, and a new kind of deadline.", "happy"]
			return ["Plenty of time. The choices you make now set up that future.", "happy"]
		"partner":
			if bool(_pv("partner_works")):
				return ["Two incomes give you room to take a risk or two.", "happy"]
			return ["One income means a bigger safety fund.", "neutral"]
		"parents":
			if bool(_pv("parents_depend")):
				return ["Supporting your parents is love, and it's also a line in your budget. Their health cover matters too.", "neutral"]
			if int(_pv("parents_age")) >= 60:
				return ["Your parents are getting older. Plan for their health costs.", "worried"]
			return ["Good. Call them more often than you think you need to.", "happy"]
		"wellbeing":
			if int(_pv("stress")) >= 4 or int(_pv("sleep")) <= 2:
				return ["That worries me a little. In this game, as in life, low health and peace can end a run.", "worried"]
			if int(_pv("fitness")) >= 4:
				return ["Strong body, clear head. Keep that habit.", "happy"]
			return ["Okay. Small daily habits will lift these numbers.", "neutral"]
		"goals":
			if salary > 0 and float(_pv("target_salary")) > salary * 2.0:
				return ["Ambitious! That needs a plan: new skills, a job switch, maybe a move.", "surprised"]
			return ["That's reachable. Let's see how your choices get you there.", "happy"]
		"long_view":
			if String(_pv("risk")) == "Take risks":
				return ["Bold. Just keep a safety net under you.", "surprised"]
			return ["Sensible. Let's see where you start.", "happy"]
	return ["Noted.", "neutral"]


func _setup_summary(p: Panel) -> void:
	GameState.new_life(_name_or_default(), String(GameState.profile.get("branch", "Computer Science / IT")))
	GameState.apply_profile()
	_place(_chip("YOUR STARTING POINT", "238636", "ffffff", 13), p, Vector2(36, 26), Vector2(0, 0))
	var where := "%s · lives in %s" % [_name_or_default(), GameState.city_now()] if not GameState.profile.is_empty() else "%s · a random start" % _name_or_default()
	_place(_lbl(where, 26, C_TEXT, "bold"), p, Vector2(36, 58), Vector2(960, 36))
	_char(PLAYER_LOOKS[player_look], "happy", p, Vector2(36, 120), Vector2(170, 250))
	var reasons := {}
	for r in GameState.profile_reasons:
		reasons[r[0]] = r[1]
	var y := 116
	for key in METERS:
		var row := _panel(p, Vector2(230, y), Vector2(774, 68), C_CARD, 12)
		_place(_lbl(METERS[key], 14, C_MUTED), row, Vector2(16, 10), Vector2(120, 18))
		_place(_lbl(str(GameState.meters[key]), 26, METER_COLORS[key], "bold"), row, Vector2(16, 28), Vector2(80, 32))
		_place(_wrap(_lbl(reasons.get(key, "Standard start"), 14, C_TEXT), 620), row, Vector2(130, 14), Vector2(620, 44))
		y += 78
	var fl := []
	for f in ["nri", "has_kids", "parents_depend"]:
		if GameState.flags.has(f):
			fl.append({"nri": "a work-pass renewal (NRI life)", "has_kids": "your child's school meeting", "parents_depend": "your parents' medical bills"}[f])
	var extra := "Extra events because of your answers: " + ", ".join(PackedStringArray(fl)) + "." if not fl.is_empty() else "Everyone starts at 21 for now; later life stages will use more of your answers."
	_place(_wrap(_lbl(extra, 14, C_BLUE), 960), p, Vector2(36, 520), Vector2(960, 40))
	_place(_wrap(_lbl("Numbers are simplified to help you understand choices; this is not financial advice.", 12, C_MUTED), 960), p, Vector2(36, 566), Vector2(960, 20))
	if not last_reaction.is_empty():
		_place(_wrap(_lbl("%s: \"%s\"" % [counsellor.get("name", "Counsellor"), last_reaction[0]], 14, C_GREEN), 960), p, Vector2(36, 596), Vector2(960, 40))
	var back := _button("Change answers", C_CARD, C_TEXT, C_BORDER, 15)
	back.pressed.connect(func(): setup_step = 0 if GameState.profile.is_empty() else 1; last_reaction = []; _show_setup())
	_place(back, p, Vector2(36, 656), Vector2(200, 50))
	if autoplay:
		print("PROFILE %s · meters %s · flags %s" % [GameState.city_now(), GameState.meters, GameState.flags.keys()])
		for r in GameState.profile_reasons:
			print("  ", r[0], ": ", r[1])
	var go := _big_button("Next: career guide  →")
	go.pressed.connect(_on_profile_done)
	_place(go, p, Vector2(724, 656), Vector2(280, 50))
	if _maybe_shot("setup"):
		return


func _name_or_default() -> String:
	var n := player_name_input.strip_edges()
	return n if n != "" else "Engineer"


func _pick_look(i: int) -> void:
	player_look = i
	for k in look_buttons.size():
		var b: Button = look_buttons[k]
		b.button_pressed = k == i
		var st := _box(C_CARD, 14, C_GREEN if k == i else C_BORDER, 3 if k == i else 1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("pressed", st)


func _on_profile_done() -> void:
	plan = {}
	_show_career()


func _start_life(n: String, br: String, keep := false) -> void:
	if not keep:
		GameState.new_life(n, br)
		GameState.apply_profile()
	GameState.look = player_look
	if mode == "adventure" and not autoplay:
		get_tree().change_scene_to_file.call_deferred("res://scenes/town3d.tscn")
		return
	if mode == "city" and not autoplay:
		get_tree().change_scene_to_file.call_deferred("res://scenes/city.tscn")
		return
	if fragile:
		GameState.meters["health"] = 12
		GameState.last_push["meters"]["health"] = 12
	year_log = []
	pending_event = {}
	_game_chrome(true)
	_show_toast("A new life begins. Family finances: %s." % GameState.finances)
	_go_hub()


# ================================================================ life planning: career guide and 5-year call

func _fin() -> Dictionary:
	if finance.is_empty():
		var f := FileAccess.open("res://data/finance_india.json", FileAccess.READ)
		finance = JSON.parse_string(f.get_as_text())
	return finance


func _inr(v: float) -> String:
	var n := int(round(v))
	var digits := str(absi(n))
	var out := ""
	# Indian grouping: last 3 digits, then 2 at a time
	if digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3)
		digits = digits.substr(0, digits.length() - 3)
		while digits.length() > 2:
			out = "," + digits.substr(digits.length() - 2) + out
			digits = digits.substr(0, digits.length() - 2)
	return ("-" if n < 0 else "") + "₹" + digits + out


func _lpa(v: float) -> String:
	return "₹%s LPA" % (str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v)


func _careers() -> Array:
	var br := String(GameState.profile.get("branch", "Computer Science / IT"))
	var c: Dictionary = _fin()["careers"]
	return c.get(br, c["Computer Science / IT"])


## Step 1 of planning: which jobs your degree leads to, and a 5-year pay target (life.config + life.milestone).
func _show_career() -> void:
	_clear(stage)
	_game_chrome(false)
	scene_view.set_scene("counsellor", 0.6)
	var p := _panel(stage, Vector2(40, 24), Vector2(1200, 752), C_PANEL, 18, C_BORDER, 1)
	_place(_chip("LIFE.CONFIG · CAREER GUIDE", "1f6feb", "ffffff", 12), p, Vector2(30, 22), Vector2(0, 0))
	var br := String(GameState.profile.get("branch", "Computer Science / IT"))
	var deg := String(GameState.profile.get("degree", "B.Tech"))
	_place(_lbl("Where can a %s in %s take you?" % [deg, br], 26, C_TEXT, "bold"), p, Vector2(30, 50), Vector2(1100, 34))
	_place(_wrap(_lbl("%s: \"Pick the path that interests you most. Pay is a yearly package (CTC) in lakhs. Five-year figures are estimates, not promises.\"" % counsellor.get("name", "Counsellor"), 14, C_GREEN), 1120), p, Vector2(30, 90), Vector2(1120, 40))
	var cards := _careers()
	if career_pick < 0 or career_pick >= cards.size():
		career_pick = 0
	career_buttons = []
	for i in cards.size():
		var c: Dictionary = cards[i]
		var b := _button("", C_CARD, C_TEXT, C_BORDER)
		b.pressed.connect(_pick_career.bind(i))
		_place(b, p, Vector2(30 + (i % 3) * 384, 136 + (i / 3) * 214), Vector2(372, 204))
		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(inner, b, Vector2(14, 12), Vector2(344, 184))
		_place(_wrap(_lbl(String(c["name"]), 16, C_TEXT, "bold"), 344), inner, Vector2(0, 0), Vector2(344, 22))
		_place(_wrap(_lbl(String(c["does"]), 12, C_MUTED), 344), inner, Vector2(0, 50), Vector2(344, 34))
		_place(_lbl("Starts %s–%s" % [_lpa(c["fresher"][0]), _lpa(c["fresher"][1]).trim_prefix("₹")], 14, C_ORANGE, "bold"), inner, Vector2(0, 90), Vector2(344, 18))
		_place(_lbl("In 5 years: %s–%s (estimate)" % [_lpa(c["five_year"][0]), _lpa(c["five_year"][1]).trim_prefix("₹")], 13, C_BLUE), inner, Vector2(0, 110), Vector2(344, 18))
		_place(_wrap(_lbl("+ " + String(c["plus"]), 12, C_GREEN), 344), inner, Vector2(0, 134), Vector2(344, 18))
		_place(_wrap(_lbl("− " + String(c["minus"]), 12, C_RED), 344), inner, Vector2(0, 156), Vector2(344, 18))
		career_buttons.append(b)
	var y := 136 + ((cards.size() + 2) / 3) * 214 + 4
	career_target_label = _lbl("", 17, C_TEXT, "bold")
	_place(career_target_label, p, Vector2(30, y), Vector2(700, 24))
	career_slider = HSlider.new()
	career_slider.min_value = 3
	career_slider.max_value = 60
	career_slider.step = 0.5
	career_slider.value_changed.connect(func(_v): _career_label())
	_place(career_slider, p, Vector2(30, y + 32), Vector2(700, 24))
	career_skills = _wrap(_lbl("", 13, C_MUTED), 700)
	_place(career_skills, p, Vector2(30, y + 62), Vector2(700, 40))
	_pick_career(career_pick)
	var back := _button("Back", C_CARD, C_TEXT, C_BORDER, 15)
	back.pressed.connect(func(): setup_step = _summary_step(); _show_setup())
	_place(back, p, Vector2(30, 690), Vector2(120, 46))
	var go := _big_button("life.milestone: set my target  →")
	go.pressed.connect(_on_career_done)
	_place(go, p, Vector2(830, 690), Vector2(340, 46))
	_place(_wrap(_lbl("Pay data researched in %s. Sources are listed in the game's data file. Not financial advice." % _fin()["as_of"], 11, C_MUTED), 600), p, Vector2(170, 702), Vector2(600, 30))
	if _maybe_shot("career"):
		return
	if autoplay:
		_on_career_done.call_deferred()


func _pick_career(i: int) -> void:
	career_pick = i
	var cards := _careers()
	for k in career_buttons.size():
		var b: Button = career_buttons[k]
		var st := _box(C_CARD, 12, C_GREEN if k == i else C_BORDER, 3 if k == i else 1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", st)
	var c: Dictionary = cards[i]
	career_slider.value = (float(c["five_year"][0]) + float(c["five_year"][1])) / 2.0
	career_skills.text = "Skills to build: %s" % c["skills"]
	_career_label()


func _career_label() -> void:
	career_target_label.text = "My target package at 26: %s a year" % _lpa(career_slider.value)


func _on_career_done() -> void:
	var c: Dictionary = _careers()[career_pick]
	GameState.flags["career_path"] = c["id"]
	GameState.flags["target_lpa"] = career_slider.value
	plan["path"] = c
	plan["target_lpa"] = career_slider.value
	# starting package: your salary if you entered one, else the middle of the path's fresher range
	var monthly := float(GameState.profile.get("salary", 0))
	var cur := GameState.currency()
	var fx: Dictionary = _fin()["fx_to_inr"]
	plan["abroad"] = cur != "" and cur != "INR"
	plan["fx"] = float(fx.get(cur, 1.0))
	plan["ctc"] = monthly * 12.0 * float(plan["fx"]) if monthly > 0 else (float(c["fresher"][0]) + float(c["fresher"][1])) / 2.0 * 100000.0
	if autoplay:
		print("CAREER %s · target %s · start CTC %s" % [c["name"], _lpa(career_slider.value), _inr(plan["ctc"])])
	_show_plan()


## Tax under the new regime (FY 2026-27), simplified: standard deduction, slabs, the Rs 12 lakh rebate and 4% cess.
func _tax(ctc: float) -> Dictionary:
	var f := _fin()
	if plan.get("abroad", false):
		# working abroad: local tax and pension rules are not modelled yet (see docs/TODO.md)
		return {"tax": 0.0, "pf": 0.0, "in_hand": ctc / 12.0}
	var tx: Dictionary = f["tax_new_regime"]
	var basic := ctc * float(f["epf"]["basic_share_of_ctc"])
	var pf := basic * float(f["epf"]["employee_rate"])
	var taxable := maxf(0.0, ctc - pf - float(tx["standard_deduction"]))
	var tax := 0.0
	if taxable > float(tx["rebate_limit"]):
		var prev := 0.0
		for s in tx["slabs"]:
			var top := float(s[0])
			if taxable > prev:
				tax += (minf(taxable, top) - prev) * float(s[1])
			prev = top
		tax *= 1.0 + float(tx["cess"])
	var in_hand := (ctc - 2.0 * pf - tax) / 12.0
	return {"tax": tax, "pf": pf, "in_hand": in_hand}


func _sip(target: float, years: float, rate_pct: float) -> float:
	var i := rate_pct / 100.0 / 12.0
	var n := years * 12.0
	if n <= 0:
		return target
	return target * i / ((pow(1.0 + i, n) - 1.0) * (1.0 + i))


## Step 2: the 5-year planning call (life.review): what you take home, your goals and what they need each month.
func _show_plan() -> void:
	_clear(stage)
	_game_chrome(false)
	scene_view.set_scene("counsellor", 0.5)
	var f := _fin()
	var p := _panel(stage, Vector2(40, 24), Vector2(1200, 752), C_PANEL, 18, C_BORDER, 1)
	# the video call window
	var call := _panel(p, Vector2(24, 22), Vector2(330, 230), "1b2438", 14, "2b3653", 1)
	_char(counsellor.get("look", {}), "happy", call, Vector2(70, 14), Vector2(190, 200))
	_place(_chip("● LIVE  life.review", "b62324", "ffffff", 11), call, Vector2(12, 10), Vector2(0, 0))
	_place(_lbl("%s · 5-year planning call" % counsellor.get("name", ""), 13, C_TEXT, "bold"), call, Vector2(12, 202), Vector2(310, 18))
	# money breakdown
	var box := _panel(p, Vector2(24, 266), Vector2(330, 400), C_CARD, 12)
	_place(_lbl("YOUR MONEY AT 21", 12, C_MUTED, "bold"), box, Vector2(16, 12), Vector2(300, 16))
	plan_labels = {}
	var rows := [["ctc", "Package (CTC) per year"], ["tax", "Income tax (new regime)"], ["pf", "Provident fund (you + company)"], ["in_hand", "In hand per month"]]
	var yy := 36
	for r in rows:
		_place(_lbl(r[1], 13, C_MUTED), box, Vector2(16, yy), Vector2(200, 18))
		var v := _lbl("", 14, C_TEXT, "bold")
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(v, box, Vector2(190, yy), Vector2(124, 18))
		plan_labels[r[0]] = v
		yy += 26
	_place(_lbl("Expenses per month (rent, food, travel, EMIs, home)", 12, C_MUTED), box, Vector2(16, yy + 6), Vector2(310, 16))
	plan_expense = SpinBox.new()
	plan_expense.min_value = 0
	plan_expense.max_value = 10000000
	plan_expense.step = 500
	plan_expense.allow_greater = true
	_place(plan_expense, box, Vector2(16, yy + 26), Vector2(298, 36))
	var left_l := _lbl("", 16, C_GREEN, "bold")
	_place(left_l, box, Vector2(16, yy + 74), Vector2(300, 22))
	plan_labels["left"] = left_l
	var tax_note := "Tax uses FY 2026-27 slabs: no tax up to ₹12 lakh of taxable income after the ₹75,000 standard deduction. PF assumes basic pay is 40% of CTC. Simplified."
	if plan.get("abroad", false):
		tax_note = "Your %s pay is shown in rupees at about ₹%s per %s (late 2026). Local tax and pension abroad aren't included yet, so use your take-home pay for expenses." % [GameState.currency(), str(int(plan["fx"])), GameState.currency()]
	_place(_wrap(_lbl(tax_note, 11, C_MUTED), 300), box, Vector2(16, yy + 104), Vector2(300, 60))
	var tx := _tax(float(plan["ctc"]))
	var exp_default := float(GameState.profile.get("rent", 0)) + float(GameState.profile.get("living", 0)) + float(GameState.profile.get("sent_home", 0))
	exp_default += float(GameState.profile.get("emi_education", 0)) + float(GameState.profile.get("emi_home", 0)) + float(GameState.profile.get("emi_car", 0)) + float(GameState.profile.get("emi_personal", 0))
	exp_default *= float(plan.get("fx", 1.0))
	if exp_default <= 0:
		exp_default = round(float(tx["in_hand"]) * 0.55 / 500.0) * 500.0
	plan_expense.value = exp_default
	plan_expense.value_changed.connect(func(_v): _plan_refresh())

	# right side: goals
	_place(_chip("LIFE.REVIEW · NEXT 5 YEARS", "238636", "ffffff", 12), p, Vector2(380, 22), Vector2(0, 0))
	var c: Dictionary = plan["path"]
	_place(_wrap(_lbl("Path: %s. Target at 26: %s a year." % [c["name"], _lpa(plan["target_lpa"])], 18, C_TEXT, "bold"), 790), p, Vector2(380, 48), Vector2(790, 26))
	_place(_lbl("How do you want to invest?", 13, C_MUTED), p, Vector2(380, 84), Vector2(400, 18))
	var mx := 380
	plan_mix_buttons = {}
	for m in f["mixes"]:
		var md: Dictionary = f["mixes"][m]
		var b := _button("%s · about %.1f%% a year\n%s" % [md["label"], md["rate"], md["detail"]], C_CARD, C_TEXT, C_BORDER, 13)
		b.pressed.connect(func(): plan["mix"] = m; _plan_refresh())
		_place(b, p, Vector2(mx, 106), Vector2(258, 56))
		plan_mix_buttons[m] = b
		mx += 266
	if not plan.has("mix"):
		plan["mix"] = String(GameState.profile.get("risk", "Balanced")).to_lower().replace("play it safe", "safe").replace("take risks", "growth")
		if not f["mixes"].has(plan["mix"]):
			plan["mix"] = "balanced"
	plan_risk = _lbl("", 12, C_ORANGE)
	_place(plan_risk, p, Vector2(380, 166), Vector2(790, 16))
	# goal rows
	var head_y := 192
	for h in [["Goal", 380], ["Amount", 760], ["Years", 920], ["Needs / month", 1040]]:
		_place(_lbl(h[0], 12, C_MUTED, "bold"), p, Vector2(h[1], head_y), Vector2(150, 16))
	plan_goal_rows = []
	var gy := head_y + 22
	for g in f["goals"]:
		var cb := CheckBox.new()
		cb.text = String(g["label"])
		cb.add_theme_font_size_override("font_size", 14)
		cb.button_pressed = g["id"] in ["emergency", "parents", "home"]
		cb.toggled.connect(func(_on): _plan_refresh())
		_place(cb, p, Vector2(376, gy), Vector2(380, 34))
		var amt := SpinBox.new()
		amt.min_value = 0
		amt.max_value = 100000000
		amt.step = 10000
		amt.allow_greater = true
		amt.value = float(g.get("default_amount", 0))
		amt.editable = not g.has("auto")
		amt.value_changed.connect(func(_v): _plan_refresh())
		_place(amt, p, Vector2(760, gy), Vector2(150, 34))
		var yrs := SpinBox.new()
		yrs.min_value = 1
		yrs.max_value = 10
		yrs.value = float(g["default_years"])
		yrs.value_changed.connect(func(_v): _plan_refresh())
		_place(yrs, p, Vector2(920, gy), Vector2(100, 34))
		var need := _lbl("", 14, C_TEXT, "bold")
		_place(need, p, Vector2(1040, gy + 6), Vector2(140, 20))
		plan_goal_rows.append({"g": g, "cb": cb, "amt": amt, "yrs": yrs, "need": need})
		gy += 42
	plan_total = _lbl("", 17, C_TEXT, "bold")
	_place(plan_total, p, Vector2(380, gy + 8), Vector2(790, 24))
	plan_verdict = _wrap(_lbl("", 14, C_GREEN), 790)
	_place(plan_verdict, p, Vector2(380, gy + 38), Vector2(790, 44))
	# NRI: the accounts to know
	if GameState.flags.has("nri") or String(GameState.profile.get("residency", "")) == "NRI":
		var nri := _panel(p, Vector2(380, gy + 88), Vector2(790, 96), "151d30", 10, "1f6feb", 1)
		_place(_lbl("Living abroad? life.remote add: the three NRI accounts", 13, C_BLUE, "bold"), nri, Vector2(14, 8), Vector2(760, 18))
		var ny := 30
		for a in f["nri_accounts"]:
			_place(_lbl("%s · %s. %s. %s." % [a["name"], a["what"], a["tax"], a["move"]], 12, C_TEXT), nri, Vector2(14, ny), Vector2(770, 16))
			ny += 20
	var back := _button("Back", C_CARD, C_TEXT, C_BORDER, 15)
	back.pressed.connect(_show_career)
	_place(back, p, Vector2(24, 690), Vector2(120, 46))
	var go := _big_button("life.commit -m \"5-year plan\"  ·  begin at 21")
	go.pressed.connect(_on_plan_done)
	_place(go, p, Vector2(760, 690), Vector2(410, 46))
	_place(_wrap(_lbl("Returns are long-run averages (FD 6.25%, PPF 7.1%, EPF 8.25%, Nifty 50 about 11–12% over 20 years), not guarantees. Not financial advice.", 11, C_MUTED), 580), p, Vector2(160, 696), Vector2(580, 30))
	_plan_refresh()
	if _maybe_shot("plan"):
		return
	if autoplay:
		_on_plan_done.call_deferred()


func _plan_refresh() -> void:
	var f := _fin()
	var tx := _tax(float(plan["ctc"]))
	(plan_labels["ctc"] as Label).text = _inr(plan["ctc"])
	(plan_labels["tax"] as Label).text = "not included" if plan.get("abroad", false) else (_inr(tx["tax"]) if float(tx["tax"]) > 0 else "₹0")
	(plan_labels["pf"] as Label).text = "not included" if plan.get("abroad", false) else _inr(float(tx["pf"]) * 2.0)
	(plan_labels["in_hand"] as Label).text = _inr(tx["in_hand"])
	var left := float(tx["in_hand"]) - plan_expense.value
	(plan_labels["left"] as Label).text = "Left to save each month: %s" % _inr(left)
	(plan_labels["left"] as Label).add_theme_color_override("font_color", Color(C_GREEN if left > 0 else C_RED))
	var mix := String(plan["mix"])
	for m in plan_mix_buttons:
		var b: Button = plan_mix_buttons[m]
		var st := _box("1a2a1f" if m == mix else C_CARD, 10, C_GREEN if m == mix else C_BORDER, 2 if m == mix else 1)
		st.content_margin_left = 12
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	var md: Dictionary = f["mixes"][mix]
	plan_risk.text = "%s: %s" % [md["label"], md["risk"]]
	var total := 0.0
	var goals := []
	for row in plan_goal_rows:
		var g: Dictionary = row["g"]
		var amt: SpinBox = row["amt"]
		if g.has("auto"):
			amt.value = round(plan_expense.value * 6.0 / 1000.0) * 1000.0
		var on: bool = (row["cb"] as CheckBox).button_pressed
		var yrs: float = (row["yrs"] as SpinBox).value
		# the emergency fund stays in a bank FD whatever the mix
		var rate := float(f["rates"]["fd"]) if g.has("auto") else float(md["rate"])
		var need := _sip(amt.value, yrs, rate)
		(row["need"] as Label).text = _inr(need) if on else "—"
		(row["need"] as Label).add_theme_color_override("font_color", Color(C_TEXT if on else C_MUTED))
		if on:
			total += need
			goals.append({"id": g["id"], "amount": amt.value, "years": yrs, "monthly": round(need)})
	plan["goals"] = goals
	plan["monthly_needed"] = round(total)
	plan["monthly_left"] = round(left)
	plan_total.text = "Total to invest: %s a month, out of %s you can save" % [_inr(total), _inr(maxf(left, 0))]
	var name := String(counsellor.get("name", "Counsellor"))
	if left <= 0:
		plan_verdict.text = "%s: \"Right now you spend all you earn. Let's cut expenses first; even ₹2,000 a month is a start.\"" % name
		plan_verdict.add_theme_color_override("font_color", Color(C_RED))
	elif total <= left:
		plan_verdict.text = "%s: \"You can do all of this and still keep %s a month spare. Start the SIPs in your first month, before lifestyle catches up.\"" % [name, _inr(left - total)]
		plan_verdict.add_theme_color_override("font_color", Color(C_GREEN))
	else:
		plan_verdict.text = "%s: \"You're short by %s a month. Push a goal back a year or two, pick a smaller amount, or aim for that higher package.\"" % [name, _inr(total - left)]
		plan_verdict.add_theme_color_override("font_color", Color(C_ORANGE))


func _on_plan_done() -> void:
	Sfx.jingle("plan")
	plan["expenses"] = plan_expense.value
	GameState.flags["plan"] = plan.duplicate(true)
	# a plan you can afford gives peace of mind; an impossible one adds a little pressure
	if float(plan["monthly_needed"]) <= float(plan["monthly_left"]) and float(plan["monthly_left"]) > 0:
		GameState.meters["peace"] = mini(100, int(GameState.meters["peace"]) + 5)
		GameState.meters["money"] = mini(100, int(GameState.meters["money"]) + 3)
	else:
		GameState.meters["peace"] = maxi(0, int(GameState.meters["peace"]) - 3)
	GameState.last_push = GameState._snapshot()
	if autoplay:
		print("PLAN mix %s · needs %s/month · can save %s/month · goals %d" % [plan["mix"], _inr(plan["monthly_needed"]), _inr(plan["monthly_left"]), plan["goals"].size()])
	_start_life(_name_or_default(), String(GameState.profile.get("branch", "Computer Science / IT")), true)


# ================================================================ hub

func _go_hub() -> void:
	if GameState.age > END_AGE:
		_show_ending("Demo complete: you reached the end of Early Career.")
		return
	if pending_event.is_empty():
		pending_event = EventManager.next_event()
	_show_hub()


func _show_hub() -> void:
	_clear(stage)
	_refresh_hud()
	var e := pending_event
	scene_view.set_scene(e.get("scene", "pg_room") if not e.is_empty() else "pg_room", _mood())
	player_char = _char(PLAYER_LOOKS[player_look], _player_mood(), stage, Vector2(110, 250), Vector2(280, 420))
	var card := _panel(stage, Vector2(470, 220), Vector2(700, 300), C_PANEL, 20, C_ORANGE, 2)
	if e.is_empty():
		_place(_lbl("A quiet season", 30, C_TEXT, "bold"), card, Vector2(40, 40), Vector2(620, 40))
		_place(_wrap(_lbl("Nothing needs you right now. Time passes.", 18, C_MUTED), 620), card, Vector2(40, 96), Vector2(620, 30))
		var cont := _big_button("Let time pass")
		cont.pressed.connect(_after_decision)
		_place(cont, card, Vector2(40, 200), Vector2(240, 56))
		if not _maybe_shot("hub") and autoplay:
			_after_decision.call_deferred()
		return
	var who: String = e.get("who", "")
	var tx := 40
	if CAST.has(who):
		_char(CAST[who], e.get("mood", "neutral"), card, Vector2(24, 40), Vector2(150, 230))
		tx = 196
	var channel: String = e.get("channel", "person")
	var kind := {"phone": "NEW MESSAGE", "laptop": "ON YOUR LAPTOP", "person": "SOMEONE WANTS TO TALK", "merge": "CLASH!"}
	_place(_chip(kind.get("merge" if e.get("type", "") == "merge" else channel, "NEWS"), "b35900", "ffffff", 13), card, Vector2(tx, 40), Vector2(0, 0))
	_place(_wrap(_lbl(e.get("notify", "Someone needs you"), 28, C_TEXT, "bold"), 700 - tx - 40), card, Vector2(tx, 80), Vector2(700 - tx - 40, 80))
	if e.get("returned_from_stash", false):
		_place(_lbl("You put this off last year. It's back.", 15, "c9a8ff"), card, Vector2(tx, 168), Vector2(460, 20))
	var open := _big_button("Open")
	open.pressed.connect(_open_pending)
	_place(open, card, Vector2(tx, 210), Vector2(200, 56))
	if _maybe_shot("hub"):
		return
	if autoplay:
		_open_pending.call_deferred()


func _open_pending() -> void:
	if pending_event.get("type", "") == "merge":
		_show_merge(pending_event)
	else:
		_show_decision(pending_event)


# ================================================================ decision

func _show_decision(e: Dictionary) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene(e.get("scene", "pg_room"), _mood())
	var back := _button("← Home", C_PANEL, C_TEXT, C_BORDER, 13)
	back.pressed.connect(_show_hub)
	_place(back, stage, Vector2(24, 84), Vector2(96, 34))
	player_char = _char(PLAYER_LOOKS[player_look], _player_mood(), stage, Vector2(40, 170), Vector2(260, 380))

	var who: String = e.get("who", "")
	var channel: String = e.get("channel", "person")
	var has_char := CAST.has(who) and channel != "phone"

	var nar := _panel(stage, Vector2(320, 84), Vector2(620, 74), C_PANEL, 14)
	nar.modulate.a = 0.95
	_place(_lbl(String(e.get("time", "")).to_upper(), 12, C_ORANGE, "bold"), nar, Vector2(18, 12), Vector2(580, 16))
	_place(_lbl(e.get("caption", ""), 17, C_TEXT, "bold"), nar, Vector2(18, 34), Vector2(590, 26))

	if channel == "phone":
		var phone := _panel(stage, Vector2(960, 84), Vector2(290, 450), "05070c", 34)
		var screen := _panel(phone, Vector2(10, 10), Vector2(270, 430), "0e1424", 26)
		var head := _panel(screen, Vector2(0, 0), Vector2(270, 74), "18213a", 0)
		if CAST.has(who):
			_char(CAST[who], "neutral", head, Vector2(8, 4), Vector2(56, 70))
		_place(_lbl(e.get("speaker", ""), 16, C_TEXT, "bold"), head, Vector2(72, 18), Vector2(190, 20))
		_place(_lbl("on your phone", 12, C_MUTED), head, Vector2(72, 42), Vector2(190, 16))
		var bubbles := VBoxContainer.new()
		bubbles.add_theme_constant_override("separation", 8)
		_place(bubbles, screen, Vector2(12, 88), Vector2(246, 0))
		for m in e.get("messages", [e.get("text", "")]):
			bubbles.add_child(_bubble(m, "232d47", 222, 15))
	else:
		if has_char:
			_char(CAST[who], e.get("mood", "neutral"), stage, Vector2(980, 150), Vector2(270, 400))
		var bw := 620 if has_char else 900
		var bub := _panel(stage, Vector2(320, 176), Vector2(bw, 200), "fbf7ef", 22)
		if has_char:
			var tail := Polygon2D.new()
			tail.polygon = PackedVector2Array([Vector2(bw - 2, 60), Vector2(bw + 34, 84), Vector2(bw - 2, 100)])
			tail.color = Color("fbf7ef")
			bub.add_child(tail)
		_place(_lbl(e.get("speaker", ""), 14, "8a5a2b", "bold"), bub, Vector2(24, 18), Vector2(bw - 48, 18))
		var text: String = e.get("text", "")
		_place(_wrap(_lbl(text, 20, "1b2233"), bw - 48), bub, Vector2(24, 44), Vector2(bw - 48, 140))

	var sx := 320
	for opt in e.get("options", []):
		var cmd: String = opt.get("command", "life.commit")
		if SECONDARY.has(cmd):
			var b := _button("%s  ·  %s" % [ACTIONS.get(cmd, cmd), cmd], C_PANEL, "c9a8ff" if cmd == "life.stash" else C_BLUE, C_BORDER, 13)
			b.pressed.connect(_on_option.bind(opt, b))
			b.tooltip_text = GIT_TIPS.get(cmd, "")
			_place(b, stage, Vector2(sx, 392), Vector2(0, 36))
			sx += int(b.get_minimum_size().x) + 10
	hint_box = _wrap(_lbl("", 15, "1b2233"), 590)
	var hs := _box("e9e1ff", 14)
	hs.content_margin_left = 14
	hs.content_margin_right = 14
	hs.content_margin_top = 10
	hs.content_margin_bottom = 10
	hint_box.add_theme_stylebox_override("normal", hs)
	hint_box.visible = false
	_place(hint_box, stage, Vector2(320, 440), Vector2(620, 0))

	var mains := []
	for opt in e.get("options", []):
		if not SECONDARY.has(opt.get("command", "life.commit")):
			mains.append(opt)
	choice_cards = []
	var cw := 400
	var total: int = mains.size() * cw + (mains.size() - 1) * 16
	var x0: int = 640 - total / 2
	for i in mains.size():
		var card := _choice_card(mains[i], cw)
		_place(card, stage, Vector2(x0 + i * (cw + 16), 560), Vector2(cw, 176))
		choice_cards.append(card)
	if _maybe_shot("decision"):
		return
	if autoplay:
		_autoplay_pick.call_deferred(e)


func _bubble(text: String, bg: String, width: int, sz: int) -> Label:
	var l := _wrap(_lbl(text, sz, C_TEXT), width)
	var st := _box(bg, 14)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	l.add_theme_stylebox_override("normal", st)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l


func _choice_card(opt: Dictionary, width: int) -> Button:
	var cmd: String = opt.get("command", "life.commit")
	var b := _button("", C_CARD, C_TEXT, C_BORDER)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, b, Vector2(18, 14), Vector2(width - 36, 150))
	_place(_chip(ACTIONS.get(cmd, "DECIDE"), CMD_COLORS.get(cmd, "238636")), inner, Vector2(0, 0), Vector2(0, 0))
	var label := _wrap(_lbl(opt.get("label", ""), 19, C_TEXT, "bold"), width - 36)
	label.max_lines_visible = 2
	_place(label, inner, Vector2(0, 32), Vector2(width - 36, 54))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(row, inner, Vector2(0, 92), Vector2(width - 36, 24))
	for chip in _effect_chips(opt):
		row.add_child(chip)
	_place(_lbl(cmd, 12, C_MUTED, "mono"), inner, Vector2(0, 128), Vector2(200, 16))
	var q := _button("?", C_PANEL, C_MUTED, C_BORDER, 13, "bold")
	q.tooltip_text = "What is this in real git?"
	q.pressed.connect(_show_tip.bind(cmd))
	_place(q, inner, Vector2(width - 36 - 32, 120), Vector2(32, 28))
	b.pressed.connect(_on_option.bind(opt, b))
	return b


func _effect_chips(opt: Dictionary) -> Array:
	var chips := []
	var eff: Dictionary = opt.get("effects", {})
	for key in METERS:
		if eff.has(key) and int(eff[key]) != 0:
			var d := int(eff[key])
			var a := "↑" if d > 0 else "↓"
			if absi(d) >= 15:
				a += a
			chips.append(_chip("%s %s" % [METERS[key], a], "2a3346", METER_COLORS[key], 12))
	for key in opt.get("random", {}):
		if METERS.has(key):
			chips.append(_chip("%s ?" % METERS[key], "2a3346", METER_COLORS[key], 12))
	if opt.has("delayed"):
		chips.append(_chip("later…", "2a3346", C_ORANGE, 12))
	return chips


func _show_tip(cmd: String) -> void:
	_show_toast(GIT_TIPS.get(cmd, ""), C_BLUE)


func _on_option(opt: Dictionary, b: Button) -> void:
	var cmd: String = opt.get("command", "life.commit")
	if INFO_COMMANDS.has(cmd):
		GameState.apply_effects(opt.get("effects", {}))
		if hint_box:
			hint_box.text = opt.get("hint", "")
			hint_box.visible = true
		if b:
			b.disabled = true
		_refresh_hud()
		return
	for c in choice_cards:
		(c as Button).disabled = true
	if cmd == "life.stash":
		GameState.stash_event(pending_event)
		year_log.append("Put off: %s" % pending_event.get("title", ""))
		_show_toast("$ life.stash  ·  it will come back", "c9a8ff")
		pending_event = {}
		_react("worried", [])
		return
	var msg: String = opt.get("message", String(opt.get("label", "")).to_lower())
	var before := GameState.meters.duplicate()
	var changes := GameState.apply_option(opt, pending_event.get("id", ""))
	GameState.commit(msg)
	if autoplay:
		print("COMMIT ", msg)
	year_log.append("%s  ·  %s" % [msg, changes])
	_show_toast("$ %s -m \"%s\"" % ["life.commit" if cmd == "life.commit" else cmd + " && life.commit", msg])
	pending_event = {}
	var net := 0
	var deltas := []
	for key in METERS:
		var d := int(GameState.meters[key]) - int(before[key])
		net += d
		if d != 0:
			deltas.append([key, d])
	_react("happy" if net > 0 else ("sad" if net < -4 else "neutral"), deltas)


## The player's face reacts and the meter changes float up, then the game moves on.
func _react(mood: String, deltas: Array) -> void:
	_refresh_hud()
	if player_char:
		player_char.call("set_mood", mood)
		var y := 0
		for d in deltas:
			var chip := _chip("%s %+d" % [METERS[d[0]], d[1]], "0f1420", METER_COLORS[d[0]], 15)
			_place(chip, stage, player_char.position + Vector2(210, 30 + y), Vector2(0, 0))
			var tw := create_tween()
			tw.tween_property(chip, "position:y", chip.position.y - 40, 1.4)
			tw.parallel().tween_property(chip, "modulate:a", 0.0, 1.4).set_delay(0.6)
			y += 34
	if autoplay:
		_after_decision.call_deferred()
		return
	var tw2 := create_tween()
	tw2.tween_interval(1.6)
	tw2.tween_callback(_after_decision)


# ================================================================ merge conflict

func _show_merge(e: Dictionary) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene(e.get("scene", "home"), _mood())
	merge_picks = {}
	merge_ui = {"buttons": []}
	if autoplay:
		print("MERGE SHOWN at age %d" % GameState.age)
	var back := _button("← Home", C_PANEL, C_TEXT, C_BORDER, 13)
	back.pressed.connect(_show_hub)
	_place(back, stage, Vector2(24, 84), Vector2(96, 34))
	var head := _panel(stage, Vector2(140, 84), Vector2(1116, 74), C_PANEL, 14)
	_place(_chip("CLASH!  life.merge", "b62324", "ffffff", 13), head, Vector2(18, 12), Vector2(0, 0))
	_place(_lbl(e.get("caption", ""), 19, C_TEXT, "bold"), head, Vector2(18, 40), Vector2(1080, 26))

	var voices: Array = e.get("voices", [])
	var vx := [24, 1030]
	for i in mini(voices.size(), 2):
		var v: Dictionary = voices[i]
		if CAST.has(v.get("who", "")):
			_char(CAST[v["who"]], v.get("mood", "worried"), stage, Vector2(vx[i], 330), Vector2(226, 330))
		var q := _panel(stage, Vector2(vx[i], 176), Vector2(226, 150), "fbf7ef", 18)
		_place(_lbl(v.get("name", ""), 14, "8a5a2b", "bold"), q, Vector2(14, 12), Vector2(200, 18))
		_place(_wrap(_lbl(v.get("quote", ""), 15, "1b2233"), 198), q, Vector2(14, 34), Vector2(198, 110))

	var hunks: Array = e.get("hunks", [])
	var y := 176
	for i in hunks.size():
		var h: Dictionary = hunks[i]
		var hp := _panel(stage, Vector2(268, y), Vector2(744, 150), C_PANEL, 14, C_BORDER, 1)
		_place(_lbl(h.get("date", ""), 18, C_TEXT, "bold"), hp, Vector2(18, 14), Vector2(200, 24))
		_place(_lbl("Work:  " + h.get("career", ""), 15, "79c0ff"), hp, Vector2(18, 48), Vector2(700, 22))
		_place(_lbl("Family:  " + h.get("family", ""), 15, "f778ba"), hp, Vector2(18, 76), Vector2(700, 22))
		var row := []
		var bx := 18
		for side in [["career", "Keep work", "1f6feb"], ["family", "Keep family", "bf3989"], ["both", "Try both", "9e6a03"]]:
			var sb := _button(side[1], "21262d", "c9d1d9", "30363d", 14, "bold")
			sb.pressed.connect(_on_merge_pick.bind(i, side[0], e))
			_place(sb, hp, Vector2(bx, 106), Vector2(132, 34))
			row.append([side[0], sb, side[2]])
			bx += 142
		merge_ui["buttons"].append(row)
		y += 162
	var dp := _panel(stage, Vector2(268, 666), Vector2(470, 62), "0f1a14", 12, "2e5a3c", 1)
	_place(_lbl("life.diff", 12, C_GREEN, "mono"), dp, Vector2(14, 8), Vector2(200, 16))
	merge_ui["effect"] = _lbl("Choose for each day to see what it costs.", 15, C_TEXT, "bold")
	_place(merge_ui["effect"], dp, Vector2(14, 30), Vector2(450, 22))
	var commit := _button("Choose all 3 days first", "21262d", C_MUTED, "30363d", 15, "bold")
	commit.disabled = true
	commit.pressed.connect(_on_merge_commit.bind(e))
	_place(commit, stage, Vector2(752, 666), Vector2(260, 62))
	merge_ui["commit"] = commit
	if _maybe_shot("merge"):
		if autoplay:
			for i in hunks.size():
				_on_merge_pick(i, ["career", "family", "both"].pick_random(), e)
		return
	if autoplay:
		for i in hunks.size():
			_on_merge_pick(i, ["career", "family", "both"].pick_random(), e)
		_on_merge_commit.call_deferred(e)


func _on_merge_pick(i: int, side: String, e: Dictionary) -> void:
	merge_picks[i] = side
	for trio in merge_ui["buttons"][i]:
		var b: Button = trio[1]
		var chosen: bool = trio[0] == side
		var st := _box(trio[2] if chosen else "21262d", 10, "30363d", 1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_color_override("font_color", Color("ffffff" if chosen else "c9d1d9"))
	var totals := _merge_totals(e)
	var parts := []
	for k in totals:
		if int(totals[k]) != 0:
			parts.append("%s %+d" % [String(k).capitalize(), totals[k]])
	merge_ui["effect"].text = "  ".join(PackedStringArray(parts)) if not parts.is_empty() else "No change yet"
	var commit: Button = merge_ui["commit"]
	if merge_picks.size() == e.get("hunks", []).size():
		commit.disabled = false
		commit.text = "DECIDE  ·  life.commit"
		var st := _box("238636", 10, "2ea043", 1)
		commit.add_theme_stylebox_override("normal", st)
		commit.add_theme_stylebox_override("hover", st)
		commit.add_theme_color_override("font_color", Color("ffffff"))


func _merge_totals(e: Dictionary) -> Dictionary:
	var totals := {}
	var eff: Dictionary = e.get("pick_effects", {})
	for i in merge_picks:
		for k in eff.get(merge_picks[i], {}):
			totals[k] = int(totals.get(k, 0)) + int(eff[merge_picks[i]][k])
	return totals


func _merge_message() -> String:
	var vals := merge_picks.values()
	if vals.count("family") == vals.size():
		return "resolve: family first"
	if vals.count("career") == vals.size():
		return "resolve: ship the release"
	return "resolve: split the week"


func _on_merge_commit(e: Dictionary) -> void:
	var opt := {"effects": _merge_totals(e)}
	var key := int(e.get("key_hunk", -1))
	if key >= 0 and merge_picks.get(key, "") == "career":
		opt["regret"] = e.get("regret", "chose work over family")
	var msg := _merge_message()
	var changes := GameState.apply_option(opt, e.get("id", ""))
	GameState.commit(msg)
	year_log.append("%s  ·  %s" % [msg, changes])
	_show_toast("$ life.merge && life.commit -m \"%s\"   %s" % [msg, changes])
	pending_event = {}
	_after_decision()


# ================================================================ year recap, crisis, death

func _after_decision() -> void:
	GameState.events_this_year += 1
	var crisis := GameState.check_crisis()
	for line in crisis["messages"]:
		year_log.append(line)
	if crisis["dead"]:
		_show_death(crisis["reason"])
		return
	if GameState.events_this_year >= EVENTS_PER_YEAR:
		_show_recap()
	else:
		_go_hub()


func _show_recap() -> void:
	_clear(stage)
	_refresh_hud()
	_char(PLAYER_LOOKS[player_look], _player_mood(), stage, Vector2(30, 260), Vector2(250, 400))
	var p := _panel(stage, Vector2(300, 100), Vector2(700, 600), C_PANEL, 20, C_BORDER, 1)
	_place(_chip("YEAR RECAP", "b35900", "ffffff", 13), p, Vector2(36, 32), Vector2(0, 0))
	_place(_lbl("%d  ·  you're about to turn %d" % [GameState.year, GameState.age + 1], 28, C_TEXT, "bold"), p, Vector2(36, 66), Vector2(640, 38))
	_place(_lbl("This year you decided:", 15, C_MUTED), p, Vector2(36, 120), Vector2(640, 20))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_place(box, p, Vector2(36, 150), Vector2(628, 0))
	if year_log.is_empty():
		box.add_child(_lbl("A quiet year.", 16, C_MUTED))
	for line in year_log:
		box.add_child(_wrap(_lbl("•  " + line, 16, C_TEXT), 628))
	var n := GameState.unpushed_count()
	if n > 0:
		var warn := _panel(p, Vector2(36, 380), Vector2(628, 86), "2a1f10", 12, "6b4a1a", 1)
		_place(_wrap(_lbl("You haven't told anyone about %d decision(s). If something happens to you, life.clone can only bring back what you told people (pushed)." % n, 15, C_ORANGE), 596), warn, Vector2(16, 14), Vector2(596, 60))
		var push := _big_button("Tell everyone  ·  life.push")
		push.pressed.connect(_finish_year.bind(true))
		_place(push, p, Vector2(36, 500), Vector2(320, 56))
		var skip := _button("Not now", C_CARD, C_TEXT, C_BORDER, 16)
		skip.pressed.connect(_finish_year.bind(false))
		_place(skip, p, Vector2(372, 500), Vector2(160, 56))
	else:
		var cont := _big_button("Next year")
		cont.pressed.connect(_finish_year.bind(false))
		_place(cont, p, Vector2(36, 500), Vector2(220, 56))
	if _maybe_shot("recap"):
		return
	if autoplay:
		_finish_year.call_deferred(randf() < 0.6)


func _finish_year(push: bool) -> void:
	if push and GameState.unpushed_count() > 0:
		GameState.push()
	var drift := GameState.advance_year()
	year_log = []
	_show_toast("You're %d now.  %s" % [GameState.age, drift], C_ORANGE)
	var crisis := GameState.check_crisis()
	for line in crisis["messages"]:
		year_log.append(line)
	if crisis["dead"]:
		_show_death(crisis["reason"])
		return
	_go_hub()


func _show_death(reason: String) -> void:
	Sfx.jingle("death")
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene(scene_view.scene_name, 0.0)
	_char(PLAYER_LOOKS[player_look], "ko", stage, Vector2(60, 260), Vector2(250, 400))
	var p := _panel(stage, Vector2(340, 150), Vector2(700, 460), "1a0d10", 20, "6e2a2f", 1)
	_place(_lbl("fatal: process life terminated", 26, C_RED, "mono"), p, Vector2(40, 40), Vector2(620, 34))
	_place(_wrap(_lbl(reason, 18, C_TEXT), 620), p, Vector2(40, 92), Vector2(620, 50))
	if GameState.clones_left > 0:
		var lost := GameState.unpushed_count()
		_place(_wrap(_lbl("You can come back at age %d, the last time you told everyone (pushed). %d decision(s) you never pushed will be lost. Clones left: %d." % [GameState.last_push["age"], lost, GameState.clones_left], 16, C_MUTED), 620), p, Vector2(40, 162), Vector2(620, 70))
		_place(_wrap(_lbl(GIT_TIPS["life.clone"], 14, C_BLUE), 620), p, Vector2(40, 250), Vector2(620, 40))
		var b := _big_button("Come back  ·  life.clone")
		b.pressed.connect(_on_clone)
		_place(b, p, Vector2(40, 360), Vector2(320, 58))
		if _maybe_shot("death"):
			return
		if autoplay:
			_on_clone.call_deferred()
	else:
		_place(_lbl("No clones left.", 17, C_MUTED), p, Vector2(40, 170), Vector2(620, 24))
		var b := _button("See the life you lived", C_CARD, C_TEXT, C_BORDER, 17, "bold")
		b.pressed.connect(_show_ending.bind("No clones left. Your story ends at age %d." % GameState.age))
		_place(b, p, Vector2(40, 360), Vector2(320, 58))
		if autoplay:
			_show_ending.call_deferred("No clones left. Your story ends at age %d." % GameState.age)


func _on_clone() -> void:
	var lost := GameState.do_clone()
	year_log = []
	pending_event = {}
	_show_toast("$ life.clone  ·  back at age %d  ·  %d decision(s) lost" % [GameState.age, lost], C_RED)
	_go_hub()


# ================================================================ ending

func _show_ending(title: String) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene("home", 1.0)
	var s := GameState
	_char(PLAYER_LOOKS[player_look], _player_mood(), stage, Vector2(30, 260), Vector2(250, 400))
	var p := _panel(stage, Vector2(300, 90), Vector2(820, 640), C_PANEL, 20, C_BORDER, 1)
	_place(_chip("YOUR LIFE SO FAR  ·  life.log", "1f6feb", "ffffff", 13), p, Vector2(36, 28), Vector2(0, 0))
	_place(_wrap(_lbl(title, 26, C_TEXT, "bold"), 748), p, Vector2(36, 62), Vector2(748, 70))
	_place(_lbl("%s  ·  %s engineer  ·  age %d  ·  %s" % [s.player_name, s.branch, s.age, _city()], 15, C_MUTED), p, Vector2(36, 136), Vector2(748, 20))
	var x := 36
	for key in METERS:
		var mp := _panel(p, Vector2(x, 172), Vector2(140, 70), C_CARD, 12)
		_place(_lbl(METERS[key], 13, C_MUTED), mp, Vector2(14, 10), Vector2(110, 16))
		_place(_lbl(str(s.meters[key]), 26, METER_COLORS[key], "bold"), mp, Vector2(14, 30), Vector2(110, 32))
		x += 150
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_place(box, p, Vector2(36, 264), Vector2(748, 0))
	box.add_child(_lbl("Decisions: %d made, %d told to everyone" % [s.commits.size(), s.pushed_count()], 16, C_TEXT))
	for sc in s.scars:
		box.add_child(_wrap(_lbl("Clone scar: " + sc, 15, C_RED), 748))
	for r in s.regrets:
		box.add_child(_wrap(_lbl("Regret: " + r, 15, C_ORANGE), 748))
	box.add_child(_wrap(_lbl("Git ideas you used: commit, push, stash, pull, fetch, merge, conflict, clone, log.", 15, C_BLUE), 748))
	var again := _big_button("Start a new life")
	again.pressed.connect(_show_profile)
	_place(again, p, Vector2(36, 556), Vector2(260, 56))
	if _maybe_shot("ending"):
		return
	if autoplay:
		print("== SUMMARY ==")
		print(title)
		print("Meters: ", s.meters)
		print("Commits: %d (%d pushed) · clones used: %d · regrets: %d" % [s.commits.size(), s.pushed_count(), s.scars.size(), s.regrets.size()])
		for sc in s.scars:
			print("Scar: ", sc)
		get_tree().quit()


# ================================================================ always-available commands

func _on_status() -> void:
	var m := []
	for key in METERS:
		m.append("%s %d" % [METERS[key], GameState.meters[key]])
	_show_toast("$ life.status  ·  " + "  ".join(PackedStringArray(m)) + "  ·  clones %d" % GameState.clones_left, C_BLUE)


func _on_push() -> void:
	if GameState.unpushed_count() == 0:
		_show_toast("$ life.push  ·  everyone already knows", C_BLUE)
		return
	var n := GameState.push()
	_show_toast("$ life.push  ·  told family, manager and friends about %d decision(s)" % n)
	_refresh_hud()


func _show_log() -> void:
	_clear(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(overlay, Vector2(800, 80), Vector2(456, 660), C_PANEL, 16, C_BORDER, 1)
	_place(_lbl("My story  ·  life.log", 18, C_TEXT, "bold"), p, Vector2(20, 18), Vector2(340, 24))
	var close := _button("Close", C_CARD, C_TEXT, C_BORDER, 13)
	close.pressed.connect(_close_overlay)
	_place(close, p, Vector2(366, 14), Vector2(74, 32))
	var scroll := ScrollContainer.new()
	_place(scroll, p, Vector2(20, 60), Vector2(420, 586))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(400, 0)
	scroll.add_child(box)
	var commits: Array = GameState.commits
	if commits.is_empty():
		box.add_child(_lbl("No decisions yet.", 15, C_MUTED))
	for i in range(commits.size() - 1, -1, -1):
		var c: Dictionary = commits[i]
		var h := "%07x" % (hash(String(c["message"]) + str(c["age"])) & 0xFFFFFFF)
		box.add_child(_lbl("%s  ·  %d  ·  age %d%s" % [h, c["year"], c["age"], "" if c["pushed"] else "  ·  not told yet"], 12, C_GREEN if c["pushed"] else C_ORANGE, "mono"))
		box.add_child(_wrap(_lbl(c["message"], 15, C_TEXT), 400))


func _close_overlay() -> void:
	_clear(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ================================================================ autoplay (testing)

func _autoplay_pick(e: Dictionary) -> void:
	if randf() < 0.3:
		_on_push()
	var choices: Array = e.get("options", []).filter(func(o): return not INFO_COMMANDS.has(o.get("command", "life.commit")))
	if fragile:
		choices.sort_custom(func(a, b): return int(a.get("effects", {}).get("health", 0)) < int(b.get("effects", {}).get("health", 0)))
		_on_option(choices[0], null)
		return
	_on_option(choices.pick_random(), null)
