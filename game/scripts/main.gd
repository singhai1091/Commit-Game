extends Control
## COMMIT prototype v0.2: illustrated scenes, home hub, phone/laptop decisions,
## plain-English command cards, merge conflicts, year recap, clone and ending.
## Testing: `-- --autoplay [--fragile] [--shot=<screen>:<n>:<path.png>]`

const END_AGE := 28
const EVENTS_PER_YEAR := 2
const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const INFO_COMMANDS := ["life.pull", "life.fetch"]
const ACTIONS := {
	"life.commit": "Decide", "life.stash": "Put off", "life.pull": "Ask for advice",
	"life.fetch": "Find out more", "life.remote": "Stay connected", "life.hotfix": "Fix it now",
	"life.sleep": "Rest", "life.call": "Call", "life.add": "Take it on", "life.merge": "Combine",
}
const CMD_COLORS := {"life.stash": "c9a8ff", "life.pull": "79c0ff", "life.fetch": "79c0ff", "life.call": "f2a65a", "life.sleep": "f2a65a", "life.hotfix": "ff9b8f"}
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
	"life.merge": "In real git, merge joins two lines of work. If both changed the same thing, there's a conflict and a person must choose.",
}
const C_PANEL := "0f1420"
const C_CARD := "141c2f"
const C_BORDER := "2b3653"
const C_TEXT := "e8ecf4"
const C_MUTED := "aab3c5"
const C_GREEN := "7ee0a1"
const C_ORANGE := "f2a65a"
const C_RED := "ff7b72"

var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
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
var tip_label: Label
var name_edit: LineEdit
var branch_pick: OptionButton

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
	ts.content_margin_top = 8
	ts.content_margin_bottom = 8
	toast.add_theme_stylebox_override("normal", ts)
	toast.visible = false
	_place(toast, self, Vector2(180, 84), Vector2(620, 40))
	if autoplay:
		_start_life("Autoplay", "Software / IT")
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
	var normal := _box(bg, 8, border, 1)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(bg).lightened(0.12)
	hover.border_color = Color(C_GREEN)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b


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
	path_label = _lbl("", 15, C_GREEN, "mono")
	var ps := _box(C_PANEL, 8)
	ps.content_margin_left = 14
	ps.content_margin_right = 14
	ps.content_margin_top = 9
	ps.content_margin_bottom = 9
	path_label.add_theme_stylebox_override("normal", ps)
	_place(path_label, hud, Vector2(24, 20), Vector2(0, 40))
	var x := 676
	for key in METERS:
		var p := _panel(hud, Vector2(x, 20), Vector2(110, 44), C_PANEL, 8)
		var l := _lbl(METERS[key], 12, C_MUTED)
		_place(l, p, Vector2(12, 5), Vector2(86, 16))
		var v := _lbl("", 12, C_TEXT, "bold")
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(v, p, Vector2(12, 5), Vector2(86, 16))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _box("2a3346", 3))
		bar.add_theme_stylebox_override("fill", _box(METER_COLORS[key], 3))
		_place(bar, p, Vector2(12, 28), Vector2(86, 7))
		meter_labels[key] = v
		meter_bars[key] = bar
		x += 118
	hud.visible = false


func _build_bottom_bar() -> void:
	bottom_bar = HBoxContainer.new()
	bottom_bar.add_theme_constant_override("separation", 8)
	_place(bottom_bar, self, Vector2(24, 748), Vector2(1232, 36))
	var story := _button("Your story · life.log", C_PANEL, C_TEXT, C_BORDER, 13)
	story.pressed.connect(_show_log)
	bottom_bar.add_child(story)
	var status := _button("How am I doing? · life.status", C_PANEL, C_TEXT, C_BORDER, 13)
	status.pressed.connect(_on_status)
	bottom_bar.add_child(status)
	push_button = _button("", C_PANEL, C_ORANGE, C_ORANGE, 13)
	push_button.tooltip_text = GIT_TIPS["life.push"]
	push_button.pressed.connect(_on_push)
	bottom_bar.add_child(push_button)
	var rebase := _button("life.rebase · fatal: life has no rebase", C_PANEL, C_MUTED, "232b3d", 13, "mono")
	rebase.disabled = true
	rebase.tooltip_text = "You can only move forward."
	bottom_bar.add_child(rebase)
	bottom_bar.visible = false


func _refresh_hud() -> void:
	var s := GameState
	path_label.text = "~/life.git (main) · %s · Age %d · %d · %s" % [s.player_name, s.age, s.year, _city()]
	path_label.size = Vector2(0, 40)
	for key in METERS:
		meter_labels[key].text = str(s.meters[key])
		meter_bars[key].value = s.meters[key]
	var n := s.unpushed_count()
	if n > 0:
		push_button.text = "Tell everyone · life.push (%d unpushed)" % n
		push_button.add_theme_color_override("font_color", Color(C_ORANGE))
	else:
		push_button.text = "Tell everyone · life.push (up to date)"
		push_button.add_theme_color_override("font_color", Color(C_GREEN))


func _city() -> String:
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


func _game_chrome(visible_: bool) -> void:
	hud.visible = visible_
	bottom_bar.visible = visible_
	if visible_:
		_refresh_hud()


# ================================================================ title and profile

func _show_title() -> void:
	_clear(stage)
	_game_chrome(false)
	scene_view.set_scene("pg_room", 1.0)
	var p := _panel(stage, Vector2(700, 200), Vector2(500, 360), C_PANEL, 16, C_BORDER, 1)
	_place(_lbl("$ life.init", 14, C_GREEN, "mono"), p, Vector2(36, 34), Vector2(400, 20))
	_place(_lbl("COMMIT", 64, C_TEXT, "bold"), p, Vector2(36, 60), Vector2(420, 80))
	_place(_lbl("An Engineer's Life", 24, C_ORANGE, "bold"), p, Vector2(36, 140), Vector2(420, 32))
	_place(_wrap(_lbl("Every engineer commits code. This game asks what you commit your life to.", 15, C_MUTED), 420), p, Vector2(36, 184), Vector2(420, 44))
	var start := _button("Start a new life", "238636", "ffffff", "2ea043", 16, "bold")
	start.pressed.connect(_show_profile)
	_place(start, p, Vector2(36, 262), Vector2(220, 48))
	_place(_lbl("Single player · Couples mode coming soon", 12, C_MUTED), p, Vector2(36, 320), Vector2(420, 18))


func _show_profile() -> void:
	_clear(stage)
	var p := _panel(stage, Vector2(700, 160), Vector2(500, 440), C_PANEL, 16, C_BORDER, 1)
	_place(_lbl("$ life.config", 14, C_GREEN, "mono"), p, Vector2(36, 30), Vector2(400, 20))
	_place(_lbl("Who are you?", 30, C_TEXT, "bold"), p, Vector2(36, 56), Vector2(420, 40))
	_place(_lbl("Your name", 13, C_MUTED), p, Vector2(36, 118), Vector2(400, 18))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Type your name"
	name_edit.add_theme_stylebox_override("normal", _box(C_CARD, 8, C_BORDER, 1))
	name_edit.text_submitted.connect(func(_t): _on_profile_done())
	_place(name_edit, p, Vector2(36, 140), Vector2(428, 44))
	_place(_lbl("Engineering branch", 13, C_MUTED), p, Vector2(36, 204), Vector2(400, 18))
	branch_pick = OptionButton.new()
	for b in ["Software / IT", "Mechanical", "Civil", "Electrical"]:
		branch_pick.add_item(b)
	_place(branch_pick, p, Vector2(36, 226), Vector2(428, 44))
	_place(_wrap(_lbl("Your family's finances are rolled at random, just like real life.", 13, C_MUTED), 428), p, Vector2(36, 286), Vector2(428, 36))
	var go := _button("Begin at age 21", "238636", "ffffff", "2ea043", 16, "bold")
	go.pressed.connect(_on_profile_done)
	_place(go, p, Vector2(36, 352), Vector2(220, 48))
	name_edit.grab_focus.call_deferred()


func _on_profile_done() -> void:
	var n := name_edit.text.strip_edges()
	_start_life(n if n != "" else "Engineer", branch_pick.get_item_text(branch_pick.selected))


func _start_life(n: String, br: String) -> void:
	GameState.new_life(n, br)
	if fragile:
		GameState.meters["health"] = 12
		GameState.last_push["meters"]["health"] = 12
	year_log = []
	pending_event = {}
	_game_chrome(true)
	_show_toast("Life initialised. Family finances: %s." % GameState.finances)
	_go_hub()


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
	var cap := _panel(stage, Vector2(60, 590), Vector2(560, 120), C_PANEL, 12)
	cap.modulate.a = 0.94
	_place(_lbl("HOME HUB · AGE %d · %d" % [GameState.age, GameState.year], 12, C_ORANGE, "bold"), cap, Vector2(20, 16), Vector2(520, 16))
	_place(_wrap(_lbl("%s. What needs you right now?" % _city(), 22, C_TEXT, "bold"), 520), cap, Vector2(20, 38), Vector2(520, 60))

	var card := _panel(stage, Vector2(780, 300), Vector2(440, 210), C_PANEL, 14, C_ORANGE, 1)
	if e.is_empty():
		_place(_lbl("A quiet season", 22, C_TEXT, "bold"), card, Vector2(24, 24), Vector2(390, 30))
		_place(_wrap(_lbl("Nothing urgent needs you. Time passes.", 15, C_MUTED), 390), card, Vector2(24, 66), Vector2(390, 40))
		var cont := _button("Let time pass", "238636", "ffffff", "2ea043", 15, "bold")
		cont.pressed.connect(_after_decision)
		_place(cont, card, Vector2(24, 140), Vector2(200, 46))
		if not _maybe_shot("hub") and autoplay:
			_after_decision.call_deferred()
		return
	var channel: String = e.get("channel", "person")
	var icon: String = {"phone": "PHONE", "laptop": "LAPTOP", "person": "IN PERSON", "merge": "CONFLICT"}.get(channel if e.get("type", "") != "merge" else "merge", "IN PERSON")
	_place(_lbl(icon, 12, C_ORANGE, "bold"), card, Vector2(24, 20), Vector2(390, 16))
	_place(_wrap(_lbl(e.get("notify", e.get("speaker", "Someone") + " needs you"), 22, C_TEXT, "bold"), 390), card, Vector2(24, 42), Vector2(390, 60))
	if e.get("returned_from_stash", false):
		_place(_lbl("You put this off last year. It's back.", 13, "c9a8ff"), card, Vector2(24, 108), Vector2(390, 18))
	var open := _button("Open", "238636", "ffffff", "2ea043", 16, "bold")
	open.pressed.connect(_open_pending)
	_place(open, card, Vector2(24, 140), Vector2(160, 46))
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
	var back := _button("← Back to hub", C_PANEL, C_TEXT, C_BORDER, 13)
	back.pressed.connect(_show_hub)
	_place(back, stage, Vector2(24, 84), Vector2(140, 34))

	var cap := _panel(stage, Vector2(60, 560), Vector2(560, 160), C_PANEL, 12)
	cap.modulate.a = 0.94
	_place(_lbl(String(e.get("time", "Age %d" % GameState.age)).to_upper(), 12, C_ORANGE, "bold"), cap, Vector2(20, 16), Vector2(520, 16))
	_place(_wrap(_lbl(e.get("caption", e.get("text", "")), 21, C_TEXT, "bold"), 520), cap, Vector2(20, 38), Vector2(520, 60))
	tip_label = _wrap(_lbl("Tap ? on a card to learn the real git command.", 13, C_MUTED), 520)
	_place(tip_label, cap, Vector2(20, 112), Vector2(520, 36))

	var channel: String = e.get("channel", "person")
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	if channel == "phone":
		var phone := _panel(stage, Vector2(820, 84), Vector2(400, 656), "05070c", 40)
		var screen := _panel(phone, Vector2(12, 12), Vector2(376, 632), "0e1424", 30)
		var head := _panel(screen, Vector2(0, 0), Vector2(376, 70), "18213a", 0)
		var av := _panel(head, Vector2(18, 16), Vector2(40, 40), "c98b5b", 20)
		var initial := _lbl(String(e.get("speaker", "?")).left(1), 16, "2a1a10", "bold")
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(initial, av, Vector2(0, 9), Vector2(40, 22))
		_place(_lbl(e.get("speaker", ""), 16, C_TEXT, "bold"), head, Vector2(70, 16), Vector2(290, 20))
		_place(_lbl("online", 12, C_MUTED), head, Vector2(70, 38), Vector2(200, 16))
		var bubbles := VBoxContainer.new()
		bubbles.add_theme_constant_override("separation", 6)
		_place(bubbles, screen, Vector2(14, 82), Vector2(348, 0))
		for m in e.get("messages", [e.get("text", "")]):
			_add_bubble(bubbles, m, "232d47", 300)
		list.set_meta("bubbles", bubbles)
		_place(_lbl("$ life --help", 12, C_MUTED, "mono"), screen, Vector2(14, 632 - 26 - _cards_height(e)), Vector2(300, 16))
		_place(list, screen, Vector2(14, 632 - 10 - _cards_height(e)), Vector2(348, 0))
		_fill_cards(list, e, 348)
	else:
		var top := 128
		var p := _panel(stage, Vector2(660, top), Vector2(580, 600), "0d1117" if channel == "laptop" else C_PANEL, 14, C_BORDER, 1)
		var y := 20
		if channel == "laptop":
			_place(_lbl("$ life --help · %s" % e.get("speaker", ""), 13, C_MUTED, "mono"), p, Vector2(22, y), Vector2(530, 18))
			y += 28
		else:
			var av := _panel(p, Vector2(22, y), Vector2(52, 52), "f3d9c4", 26)
			var initial := _lbl(String(e.get("speaker", "?")).left(1), 20, "2a1a10", "bold")
			initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_place(initial, av, Vector2(0, 12), Vector2(52, 26))
			_place(_lbl(e.get("speaker", ""), 17, C_TEXT, "bold"), p, Vector2(88, y + 14), Vector2(460, 22))
			y += 66
		var text := _wrap(_lbl("\"%s\"" % e.get("text", "") if channel == "person" else e.get("text", ""), 16, C_TEXT), 536)
		_place(text, p, Vector2(22, y), Vector2(536, 0))
		var bubbles := VBoxContainer.new()
		_place(bubbles, p, Vector2(22, y + 76), Vector2(536, 0))
		list.set_meta("bubbles", bubbles)
		var ch := _cards_height(e)
		_place(_lbl("$ life --help", 12, C_MUTED, "mono"), p, Vector2(22, 600 - 30 - ch), Vector2(300, 16))
		_place(list, p, Vector2(22, 600 - 12 - ch), Vector2(536, 0))
		_fill_cards(list, e, 536)
	if _maybe_shot("decision"):
		return
	if autoplay:
		_autoplay_pick.call_deferred(e)


func _cards_height(e: Dictionary) -> int:
	var n: int = e.get("options", []).size()
	return n * 84 - 8


func _add_bubble(box: VBoxContainer, text: String, bg: String, width: int) -> void:
	var l := _wrap(_lbl(text, 14, C_TEXT), width)
	var st := _box(bg, 12)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	l.add_theme_stylebox_override("normal", st)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(l)


func _fill_cards(list: VBoxContainer, e: Dictionary, width: int) -> void:
	for opt in e.get("options", []):
		list.add_child(_command_card(opt, width, list))


func _command_card(opt: Dictionary, width: int, list: VBoxContainer) -> Button:
	var cmd: String = opt.get("command", "life.commit")
	var b := _button("")
	b.custom_minimum_size = Vector2(width, 76)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, b, Vector2(14, 8), Vector2(width - 28, 60))
	var action := _lbl(ACTIONS.get(cmd, "Decide"), 13, CMD_COLORS.get(cmd, C_GREEN), "bold")
	_place(action, inner, Vector2(0, 0), Vector2(160, 18))
	var git := _lbl(cmd, 12, C_MUTED, "mono")
	_place(git, inner, Vector2(action.get_minimum_size().x + 10, 1), Vector2(200, 18))
	var q := _button("?", C_PANEL, C_MUTED, C_BORDER, 12, "bold")
	q.tooltip_text = "What is this in real git?"
	q.pressed.connect(_show_tip.bind(cmd))
	_place(q, inner, Vector2(width - 28 - 30, -2), Vector2(30, 24))
	var label := _lbl(opt.get("label", ""), 15, C_TEXT, "bold")
	label.clip_text = true
	_place(label, inner, Vector2(0, 21), Vector2(width - 70, 22))
	var preview := ""
	if INFO_COMMANDS.has(cmd):
		preview = "No time spent. Learn something first."
	elif cmd == "life.stash":
		preview = "Comes back next year. Putting it off twice is a regret."
	else:
		preview = "life.branch preview: " + _arrows(opt)
	_place(_lbl(preview, 12, C_MUTED), inner, Vector2(0, 45), Vector2(width - 40, 16))
	b.pressed.connect(_on_option.bind(opt, b, list))
	return b


func _arrows(opt: Dictionary) -> String:
	var parts := []
	var eff: Dictionary = opt.get("effects", {})
	for key in METERS:
		if eff.has(key) and int(eff[key]) != 0:
			var d := int(eff[key])
			var a := "↑" if d > 0 else "↓"
			if absi(d) >= 15:
				a += a
			parts.append("%s %s" % [METERS[key], a])
	for key in opt.get("random", {}):
		if METERS.has(key):
			parts.append("%s ?" % METERS[key])
	if opt.has("delayed"):
		parts.append("consequences later")
	return " · ".join(PackedStringArray(parts)) if not parts.is_empty() else "no visible change"


func _show_tip(cmd: String) -> void:
	if tip_label:
		tip_label.text = GIT_TIPS.get(cmd, "")
		tip_label.add_theme_color_override("font_color", Color("79c0ff"))


func _on_option(opt: Dictionary, b: Button, list: VBoxContainer) -> void:
	var cmd: String = opt.get("command", "life.commit")
	if INFO_COMMANDS.has(cmd):
		GameState.apply_effects(opt.get("effects", {}))
		var bubbles: VBoxContainer = list.get_meta("bubbles")
		_add_bubble(bubbles, opt.get("hint", ""), "2a2147", 300 if bubbles.size.x < 400 else 500)
		if b:
			b.disabled = true
		_refresh_hud()
		return
	if cmd == "life.stash":
		GameState.stash_event(pending_event)
		year_log.append("Put off: %s" % pending_event.get("title", ""))
		_show_toast("$ life.stash · it will come back", "c9a8ff")
		pending_event = {}
		_after_decision()
		return
	var msg: String = opt.get("message", String(opt.get("label", "")).to_lower())
	var changes := GameState.apply_option(opt, pending_event.get("id", ""))
	GameState.commit(msg)
	year_log.append("%s  ·  %s" % [msg, changes])
	_show_toast("$ %s -m \"%s\"   %s" % ["life.commit" if cmd == "life.commit" else cmd + " && life.commit", msg, changes])
	pending_event = {}
	_after_decision()


# ================================================================ merge conflict

func _show_merge(e: Dictionary) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene(e.get("scene", "home"), _mood())
	merge_picks = {}
	merge_ui = {"buttons": []}
	if autoplay:
		print("MERGE SHOWN at age %d" % GameState.age)
	var bg := _panel(stage, Vector2(24, 80), Vector2(1232, 660), "0d1117", 14, C_BORDER, 1)
	var back := _button("← Back to hub", C_PANEL, C_TEXT, C_BORDER, 13)
	back.pressed.connect(_show_hub)
	_place(back, bg, Vector2(20, 16), Vector2(140, 32))
	_place(_lbl("CONFLICT (content): Merge conflict in %s" % e.get("conflict_file", "life.plan"), 14, "ff9b8f", "mono"), bg, Vector2(180, 22), Vector2(800, 20))
	_place(_lbl(e.get("caption", ""), 20, C_TEXT, "bold"), bg, Vector2(20, 60), Vector2(800, 28))
	_place(_lbl("Automatic merge failed. Choose what to keep for each day, then commit.", 14, C_MUTED), bg, Vector2(20, 94), Vector2(780, 20))
	var hunks: Array = e.get("hunks", [])
	var y := 132
	for i in hunks.size():
		var h: Dictionary = hunks[i]
		var hp := _panel(bg, Vector2(20, y), Vector2(800, 160), "161b22", 10, "30363d", 1)
		_place(_lbl(h.get("date", ""), 16, C_TEXT, "bold"), hp, Vector2(14, 14), Vector2(300, 22))
		var row := []
		var bx := 470
		for side in [["career", "Keep career"], ["family", "Keep family"], ["both", "Try both"]]:
			var sb := _button(side[1], "21262d", "c9d1d9", "30363d", 13, "bold")
			sb.pressed.connect(_on_merge_pick.bind(i, side[0], e))
			_place(sb, hp, Vector2(bx, 10), Vector2(102, 32))
			row.append([side[0], sb])
			bx += 108
		merge_ui["buttons"].append(row)
		var code := _panel(hp, Vector2(14, 52), Vector2(772, 96), "0d1117", 6)
		_place(_lbl("<<<<<<< career (%s)" % e.get("career_label", "work"), 13, "8b949e", "mono"), code, Vector2(12, 6), Vector2(740, 16))
		_place(_lbl(h.get("career", ""), 13, "79c0ff", "mono"), code, Vector2(12, 24), Vector2(740, 16))
		_place(_lbl("=======", 13, "8b949e", "mono"), code, Vector2(12, 42), Vector2(740, 16))
		_place(_lbl(h.get("family", ""), 13, "f778ba", "mono"), code, Vector2(12, 60), Vector2(740, 16))
		_place(_lbl(">>>>>>> family (%s)" % e.get("family_label", "home"), 13, "8b949e", "mono"), code, Vector2(12, 76), Vector2(740, 16))
		y += 172
	var ry := 20
	for v in e.get("voices", []):
		var vp := _panel(bg, Vector2(840, ry), Vector2(372, 118), "161b22", 12, "30363d", 1)
		_place(_lbl(v.get("name", ""), 15, C_TEXT, "bold"), vp, Vector2(14, 12), Vector2(340, 20))
		_place(_lbl(v.get("role", ""), 12, C_MUTED), vp, Vector2(14, 34), Vector2(340, 16))
		_place(_wrap(_lbl("\"%s\"" % v.get("quote", ""), 14, C_TEXT), 344), vp, Vector2(14, 56), Vector2(344, 50))
		ry += 130
	var dp := _panel(bg, Vector2(840, ry), Vector2(372, 110), "0f1a14", 12, "2e5a3c", 1)
	_place(_lbl("$ life.diff --merge", 12, C_GREEN, "mono"), dp, Vector2(14, 12), Vector2(340, 16))
	merge_ui["effect"] = _wrap(_lbl("Pick a side for each day to see what it costs.", 15, C_TEXT, "bold"), 344)
	_place(merge_ui["effect"], dp, Vector2(14, 36), Vector2(344, 60))
	var commit := _button("Resolve all days first", "21262d", C_MUTED, "30363d", 13, "mono")
	commit.disabled = true
	commit.pressed.connect(_on_merge_commit.bind(e))
	_place(commit, bg, Vector2(840, ry + 124), Vector2(372, 48))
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
	var on := {"career": "1f6feb", "family": "bf3989", "both": "9e6a03"}
	for pair in merge_ui["buttons"][i]:
		var b: Button = pair[1]
		var chosen: bool = pair[0] == side
		var st := _box(on[pair[0]] if chosen else "21262d", 8, "30363d", 1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_color_override("font_color", Color("ffffff" if chosen else "c9d1d9"))
	var totals := _merge_totals(e)
	var parts := []
	for k in totals:
		if int(totals[k]) != 0:
			parts.append("%s %+d" % [String(k).capitalize(), totals[k]])
	merge_ui["effect"].text = " · ".join(PackedStringArray(parts)) if not parts.is_empty() else "No change yet"
	var commit: Button = merge_ui["commit"]
	if merge_picks.size() == e.get("hunks", []).size():
		commit.disabled = false
		commit.text = "life.commit -m \"%s\"" % _merge_message(e)
		var st := _box("238636", 8, "2ea043", 1)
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


func _merge_message(e: Dictionary) -> String:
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
	var msg := _merge_message(e)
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
	var p := _panel(stage, Vector2(290, 130), Vector2(700, 520), C_PANEL, 16, C_BORDER, 1)
	_place(_lbl("YEAR RECAP", 12, C_ORANGE, "bold"), p, Vector2(32, 28), Vector2(600, 16))
	_place(_lbl("%d · you are turning %d" % [GameState.year, GameState.age + 1], 28, C_TEXT, "bold"), p, Vector2(32, 50), Vector2(640, 38))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_place(box, p, Vector2(32, 108), Vector2(636, 0))
	if year_log.is_empty():
		box.add_child(_lbl("A quiet year.", 15, C_MUTED))
	for line in year_log:
		box.add_child(_wrap(_lbl("• " + line, 14, C_TEXT), 636))
	var n := GameState.unpushed_count()
	if n > 0:
		_place(_wrap(_lbl("%d decision(s) are still only in your head. If something happens to you, life.clone can only bring back what you pushed." % n, 14, C_ORANGE), 636), p, Vector2(32, 352), Vector2(636, 44))
		var push := _button("Tell everyone, then continue · life.push", "238636", "ffffff", "2ea043", 14, "bold")
		push.pressed.connect(_finish_year.bind(true))
		_place(push, p, Vector2(32, 430), Vector2(360, 48))
		var skip := _button("Continue without telling", C_CARD, C_TEXT, C_BORDER, 14)
		skip.pressed.connect(_finish_year.bind(false))
		_place(skip, p, Vector2(408, 430), Vector2(260, 48))
	else:
		var cont := _button("Continue", "238636", "ffffff", "2ea043", 15, "bold")
		cont.pressed.connect(_finish_year.bind(false))
		_place(cont, p, Vector2(32, 430), Vector2(200, 48))
	if _maybe_shot("recap"):
		return
	if autoplay:
		_finish_year.call_deferred(randf() < 0.6)


func _finish_year(push: bool) -> void:
	if push and GameState.unpushed_count() > 0:
		GameState.push()
	var drift := GameState.advance_year()
	year_log = []
	_show_toast("Happy birthday: you're %d. %s" % [GameState.age, drift], C_ORANGE)
	var crisis := GameState.check_crisis()
	for line in crisis["messages"]:
		year_log.append(line)
	if crisis["dead"]:
		_show_death(crisis["reason"])
		return
	_go_hub()


func _show_death(reason: String) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene(scene_view.scene_name, 0.0)
	var p := _panel(stage, Vector2(290, 170), Vector2(700, 420), "1a0d10", 16, "6e2a2f", 1)
	_place(_lbl("fatal: process life terminated", 26, C_RED, "mono"), p, Vector2(40, 40), Vector2(620, 34))
	_place(_wrap(_lbl(reason, 17, C_TEXT), 620), p, Vector2(40, 92), Vector2(620, 50))
	if GameState.clones_left > 0:
		var lost := GameState.unpushed_count()
		_place(_wrap(_lbl("Come back from your last push, at age %d. %d decision(s) you never pushed will be lost. Clones left: %d." % [GameState.last_push["age"], lost, GameState.clones_left], 15, C_MUTED), 620), p, Vector2(40, 160), Vector2(620, 50))
		_place(_wrap(_lbl(GIT_TIPS["life.clone"], 13, "79c0ff"), 620), p, Vector2(40, 226), Vector2(620, 36))
		var b := _button("Come back · life.clone", "238636", "ffffff", "2ea043", 16, "bold")
		b.pressed.connect(_on_clone)
		_place(b, p, Vector2(40, 320), Vector2(280, 52))
		if _maybe_shot("death"):
			return
		if autoplay:
			_on_clone.call_deferred()
	else:
		_place(_lbl("No clones left.", 16, C_MUTED), p, Vector2(40, 170), Vector2(620, 24))
		var b := _button("See the life you lived", C_CARD, C_TEXT, C_BORDER, 16, "bold")
		b.pressed.connect(_show_ending.bind("No clones left. Your story ends at age %d." % GameState.age))
		_place(b, p, Vector2(40, 320), Vector2(280, 52))
		if autoplay:
			_show_ending.call_deferred("No clones left. Your story ends at age %d." % GameState.age)


func _on_clone() -> void:
	var lost := GameState.do_clone()
	year_log = []
	pending_event = {}
	_show_toast("$ life.clone · back at age %d · %d decision(s) lost" % [GameState.age, lost], C_RED)
	_go_hub()


# ================================================================ ending

func _show_ending(title: String) -> void:
	_clear(stage)
	_refresh_hud()
	scene_view.set_scene("home", 1.0)
	var s := GameState
	var p := _panel(stage, Vector2(240, 100), Vector2(800, 620), C_PANEL, 16, C_BORDER, 1)
	_place(_lbl("$ life.log --summary", 13, C_GREEN, "mono"), p, Vector2(36, 28), Vector2(700, 18))
	_place(_wrap(_lbl(title, 26, C_TEXT, "bold"), 728), p, Vector2(36, 54), Vector2(728, 70))
	_place(_lbl("%s · %s engineer · age %d · %s" % [s.player_name, s.branch, s.age, _city()], 15, C_MUTED), p, Vector2(36, 128), Vector2(728, 20))
	var x := 36
	for key in METERS:
		var mp := _panel(p, Vector2(x, 166), Vector2(136, 64), C_CARD, 10)
		_place(_lbl(METERS[key], 12, C_MUTED), mp, Vector2(12, 8), Vector2(110, 16))
		_place(_lbl(str(s.meters[key]), 24, METER_COLORS[key], "bold"), mp, Vector2(12, 26), Vector2(110, 30))
		x += 146
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_place(box, p, Vector2(36, 250), Vector2(728, 0))
	box.add_child(_lbl("Decisions: %d committed, %d pushed" % [s.commits.size(), s.pushed_count()], 15, C_TEXT))
	for sc in s.scars:
		box.add_child(_wrap(_lbl("Clone scar: " + sc, 14, C_RED), 728))
	for r in s.regrets:
		box.add_child(_wrap(_lbl("Regret: " + r, 14, C_ORANGE), 728))
	box.add_child(_wrap(_lbl("Git ideas you used: commit, push, stash, pull, fetch, merge, conflict, clone, log.", 14, "79c0ff"), 728))
	var again := _button("Start a new life · life.init", "238636", "ffffff", "2ea043", 15, "bold")
	again.pressed.connect(_show_profile)
	_place(again, p, Vector2(36, 548), Vector2(280, 48))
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
	_show_toast("$ life.status · " + " · ".join(PackedStringArray(m)) + " · clones %d" % GameState.clones_left, "79c0ff")


func _on_push() -> void:
	if GameState.unpushed_count() == 0:
		_show_toast("$ life.push · Everything up-to-date", "79c0ff")
		return
	var n := GameState.push()
	_show_toast("$ life.push · told family, manager and friends about %d decision(s). Progress saved." % n)
	_refresh_hud()


func _show_log() -> void:
	_clear(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(overlay, Vector2(800, 80), Vector2(456, 660), C_PANEL, 14, C_BORDER, 1)
	_place(_lbl("$ life.log · your story so far", 14, C_GREEN, "mono"), p, Vector2(20, 18), Vector2(380, 18))
	var close := _button("Close", C_CARD, C_TEXT, C_BORDER, 13)
	close.pressed.connect(_close_overlay)
	_place(close, p, Vector2(370, 12), Vector2(70, 30))
	var scroll := ScrollContainer.new()
	_place(scroll, p, Vector2(20, 56), Vector2(420, 590))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(400, 0)
	scroll.add_child(box)
	var commits: Array = GameState.commits
	if commits.is_empty():
		box.add_child(_lbl("No commits yet.", 14, C_MUTED))
	for i in range(commits.size() - 1, -1, -1):
		var c: Dictionary = commits[i]
		var h := "%07x" % (hash(String(c["message"]) + str(c["age"])) & 0xFFFFFFF)
		box.add_child(_lbl("%s  %d · age %d%s" % [h, c["year"], c["age"], "" if c["pushed"] else "  (not pushed)"], 12, C_GREEN if c["pushed"] else C_ORANGE, "mono"))
		box.add_child(_wrap(_lbl(c["message"], 14, C_TEXT), 400))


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
		_on_option(choices[0], null, null)
		return
	_on_option(choices.pick_random(), null, null)
