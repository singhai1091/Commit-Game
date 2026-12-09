extends Control
## Main screen: builds the UI in code and runs the turn loop.
## Run with `-- --autoplay` (optionally `--fragile`) to play automatically for testing.

const PROTOTYPE_END_AGE := 28
const EVENTS_PER_YEAR := 2
const METER_NAMES := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const INFO_COMMANDS := ["life.pull", "life.fetch"]
const COMMAND_HELP := {
	"life.commit": "decide",
	"life.stash": "postpone (adds to the regret pile)",
	"life.pull": "learn more before deciding",
	"life.fetch": "gather information without acting",
	"life.remote": "keep a long-distance link alive",
	"life.hotfix": "fix the emergency yourself (custom)",
	"life.sleep": "rest (custom)",
	"life.call": "call family (custom)",
	"life.add": "take on something new",
}
const GREEN := "7ee787"
const GREY := "8b949e"
const ORANGE := "f0883e"
const PURPLE := "d2a8ff"
const BLUE := "79c0ff"
const RED := "ff7b72"

var header_label: Label
var meter_bars := {}
var meter_values := {}
var story_label: RichTextLabel
var options_box: VBoxContainer
var preview_label: Label
var console: RichTextLabel
var global_bar: HBoxContainer
var name_edit: LineEdit
var branch_pick: OptionButton
var current_event := {}
var autoplay := false
var fragile := false
var shot_path := ""
var shot_at := 1
var shot_events := 0


func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	autoplay = args.has("--autoplay")
	fragile = args.has("--fragile")
	for a in args:
		if a.begins_with("--screenshot="):
			shot_path = a.trim_prefix("--screenshot=")
		elif a.begins_with("--screenshot-at="):
			shot_at = int(a.trim_prefix("--screenshot-at="))
	_build_ui()
	if autoplay:
		_start_life("Autoplay", "Software / IT")
	else:
		_show_config()


# ---------------------------------------------------------------- UI building

func _build_ui() -> void:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Menlo", "DejaVu Sans Mono", "monospace"])
	t.default_font = font
	t.default_font_size = 16
	theme = t
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("0d1117")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	header_label = Label.new()
	header_label.add_theme_color_override("font_color", Color(GREEN))
	root.add_child(header_label)

	var meters_row := HBoxContainer.new()
	meters_row.add_theme_constant_override("separation", 16)
	root.add_child(meters_row)
	for key in METER_NAMES:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl := Label.new()
		lbl.text = METER_NAMES[key]
		lbl.add_theme_color_override("font_color", Color(GREY))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(METER_COLORS[key])
		fill.set_corner_radius_all(3)
		var back := StyleBoxFlat.new()
		back.bg_color = Color("21262d")
		back.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		col.add_child(lbl)
		col.add_child(bar)
		meters_row.add_child(col)
		meter_bars[key] = bar
		meter_values[key] = lbl

	story_label = RichTextLabel.new()
	story_label.bbcode_enabled = true
	story_label.fit_content = true
	story_label.custom_minimum_size = Vector2(0, 90)
	root.add_child(story_label)

	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 6)
	root.add_child(options_box)

	preview_label = Label.new()
	preview_label.add_theme_color_override("font_color", Color(PURPLE))
	root.add_child(preview_label)

	global_bar = HBoxContainer.new()
	global_bar.add_theme_constant_override("separation", 8)
	root.add_child(global_bar)
	_add_global_button("life.status", _on_status)
	_add_global_button("life.log", _on_log)
	_add_global_button("life.push", _on_push)
	var rebase := Button.new()
	rebase.text = "life.rebase"
	rebase.disabled = true
	rebase.tooltip_text = "fatal: life has no rebase"
	global_bar.add_child(rebase)
	var rebase_note := Label.new()
	rebase_note.text = "fatal: life has no rebase"
	rebase_note.add_theme_color_override("font_color", Color("6e7681"))
	global_bar.add_child(rebase_note)
	global_bar.visible = false

	console = RichTextLabel.new()
	console.bbcode_enabled = true
	console.scroll_following = true
	console.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console.custom_minimum_size = Vector2(0, 140)
	root.add_child(console)


func _add_global_button(text: String, handler: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(handler)
	global_bar.add_child(b)


func _clear_options() -> void:
	for child in options_box.get_children():
		child.queue_free()


func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _log(text: String) -> void:
	console.append_text(text + "\n")
	if autoplay:
		var plain := RegEx.new()
		plain.compile("\\[/?[a-z]+(=[^\\]]*)?\\]")
		print(plain.sub(text, "", true))


func _c(color: String, text: String) -> String:
	return "[color=#%s]%s[/color]" % [color, text]


# ---------------------------------------------------------------- Start of life

func _show_config() -> void:
	_clear_options()
	global_bar.visible = false
	preview_label.text = ""
	header_label.text = "$ life.init"
	story_label.text = "[b]COMMIT: An Engineer's Life[/b]\nInitialized empty life repository in ~/life.git\n\nRun %s to set up who you are." % _c(GREEN, "life.config")
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "user.name"
	name_edit.custom_minimum_size = Vector2(320, 0)
	options_box.add_child(name_edit)
	branch_pick = OptionButton.new()
	for b in ["Software / IT", "Mechanical", "Civil", "Electrical"]:
		branch_pick.add_item(b)
	options_box.add_child(branch_pick)
	var go := _menu_button("life.config --apply")
	go.pressed.connect(_on_config_apply)
	options_box.add_child(go)


func _on_config_apply() -> void:
	var n := name_edit.text.strip_edges()
	if n == "":
		n = "Engineer"
	_start_life(n, branch_pick.get_item_text(branch_pick.selected))


func _start_life(n: String, br: String) -> void:
	GameState.new_life(n, br)
	if fragile:
		GameState.meters["health"] = 12
		GameState.last_push["meters"]["health"] = 12
	global_bar.visible = true
	console.clear()
	_log("$ life.init")
	_log("$ life.config user.name \"%s\" && life.config branch \"%s\"" % [n, br])
	_log(_c(GREY, "Family finances: %s. Tip: life.branch previews a choice, life.push saves your progress, life.clone restores your last push." % GameState.finances))
	_next_turn()


# ---------------------------------------------------------------- Turn loop

func _next_turn() -> void:
	if GameState.age > PROTOTYPE_END_AGE:
		_show_end("Demo complete: you reached the end of Early Career.")
		return
	var e: Dictionary = EventManager.next_event()
	if e.is_empty():
		_log(_c(GREY, "A quiet stretch of the year passes."))
		_after_decision()
		return
	_show_event(e)


func _show_event(e: Dictionary) -> void:
	current_event = e
	preview_label.text = ""
	_refresh_header()
	var prefix := ""
	if e.get("returned_from_stash", false):
		prefix = _c(ORANGE, "(popped from your stash: decide now)") + "\n"
	story_label.text = "%s%s %s" % [prefix, _c(BLUE, "[%s]" % e.get("speaker", "")), e.get("text", "")]
	_clear_options()
	var usage := Label.new()
	usage.text = "$ life --help\nusage: life <command>"
	usage.add_theme_color_override("font_color", Color(GREY))
	options_box.add_child(usage)
	for opt in e.get("options", []):
		_add_option_row(opt)
	if shot_path != "":
		shot_events += 1
		if shot_events >= shot_at:
			_on_branch(e["options"][0])
			_save_screenshot.call_deferred()
			return
	if autoplay:
		_autoplay_pick.call_deferred()


func _save_screenshot() -> void:
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()


func _add_option_row(opt: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var cmd: String = opt.get("command", "life.commit")
	var help: String = opt.get("help", COMMAND_HELP.get(cmd, "decide"))
	var btn := _menu_button("%s \"%s\"" % [cmd.rpad(13), opt.get("label", "")])
	btn.tooltip_text = help
	btn.pressed.connect(_on_option.bind(opt, btn))
	row.add_child(btn)
	var desc := Label.new()
	desc.text = help
	desc.custom_minimum_size = Vector2(320, 0)
	desc.add_theme_color_override("font_color", Color(GREY))
	row.add_child(desc)
	if not INFO_COMMANDS.has(cmd) and cmd != "life.stash":
		var br := Button.new()
		br.text = "life.branch"
		br.tooltip_text = "preview what would happen"
		br.pressed.connect(_on_branch.bind(opt))
		row.add_child(br)
	options_box.add_child(row)


func _on_branch(opt: Dictionary) -> void:
	preview_label.text = "$ life.branch \"%s\"  →  %s" % [opt.get("label", ""), _effects_arrows(opt)]


func _effects_arrows(opt: Dictionary) -> String:
	var parts := []
	var effects: Dictionary = opt.get("effects", {})
	for key in METER_NAMES:
		if effects.has(key) and int(effects[key]) != 0:
			var d := int(effects[key])
			var arrow := "↑" if d > 0 else "↓"
			if absi(d) >= 15:
				arrow += arrow
			parts.append("%s %s" % [METER_NAMES[key], arrow])
	var rnd: Dictionary = opt.get("random", {})
	for key in rnd:
		if METER_NAMES.has(key):
			parts.append("%s ?" % METER_NAMES[key])
	if opt.has("delayed"):
		parts.append("consequences later")
	if parts.is_empty():
		return "no visible change"
	return "  ".join(PackedStringArray(parts))


func _on_option(opt: Dictionary, btn: Button) -> void:
	var cmd: String = opt.get("command", "life.commit")
	if INFO_COMMANDS.has(cmd):
		_log("$ %s  %s" % [cmd, _c(GREY, "# " + String(opt.get("label", "")))])
		_log(_c(PURPLE, opt.get("hint", "")))
		GameState.apply_effects(opt.get("effects", {}))
		if btn:
			btn.disabled = true
		_refresh_header()
	elif cmd == "life.stash":
		_log("$ life.stash  %s" % _c(GREY, "# " + String(opt.get("label", ""))))
		GameState.stash_event(current_event)
		_after_decision()
	else:
		_do_commit(cmd, opt)


func _do_commit(cmd: String, opt: Dictionary) -> void:
	var msg: String = opt.get("message", String(opt.get("label", "")).to_lower())
	if cmd == "life.commit":
		_log("$ life.commit -m \"%s\"" % msg)
	else:
		_log("$ %s && life.commit -m \"%s\"" % [cmd, msg])
	var changes := GameState.apply_option(opt, current_event.get("id", ""))
	_log(_c(GREY, "  " + changes))
	GameState.commit(msg)
	_after_decision()


func _after_decision() -> void:
	GameState.events_this_year += 1
	if GameState.events_this_year >= EVENTS_PER_YEAR:
		var drift := GameState.advance_year()
		_log(_c(GREY, "── %d · age %d ── %s" % [GameState.year, GameState.age, drift]))
	var crisis := GameState.check_crisis()
	for line in crisis["messages"]:
		_log(_c(ORANGE, line))
	if crisis["dead"]:
		_show_death(crisis["reason"])
		return
	_next_turn()


# ---------------------------------------------------------------- Death and clone

func _show_death(reason: String) -> void:
	_refresh_header()
	preview_label.text = ""
	story_label.text = "%s\n%s" % [_c(RED, "fatal: process life terminated"), reason]
	_log(_c(RED, "fatal: process life terminated"))
	_clear_options()
	var b: Button
	if GameState.clones_left > 0:
		var lost := GameState.unpushed_count()
		b = _menu_button("%s restore from your last push   (%d clone(s) left · %d unpushed decision(s) will be lost)" % ["life.clone".rpad(13), GameState.clones_left, lost])
		b.pressed.connect(_on_clone)
		if autoplay:
			_on_clone.call_deferred()
	else:
		b = _menu_button("%s see the life you lived" % "life.log".rpad(13))
		b.pressed.connect(_show_end.bind("No clones left. Your story ends at age %d." % GameState.age))
		if autoplay:
			_show_end.call_deferred("No clones left. Your story ends at age %d." % GameState.age)
	options_box.add_child(b)


func _on_clone() -> void:
	var lost := GameState.do_clone()
	_log("$ life.clone")
	_log(_c(GREEN, "Cloned from your last push. Back at age %d. %d unpushed decision(s) lost. Clones left: %d" % [GameState.age, lost, GameState.clones_left]))
	_next_turn()


# ---------------------------------------------------------------- Ending

func _show_end(title: String) -> void:
	_refresh_header()
	preview_label.text = ""
	_clear_options()
	var s := GameState
	var lines := []
	lines.append("[b]%s[/b]" % title)
	lines.append("%s · %s engineer · age %d" % [s.player_name, s.branch, s.age])
	var m := []
	for key in METER_NAMES:
		m.append("%s %d" % [METER_NAMES[key], s.meters[key]])
	lines.append("  ".join(PackedStringArray(m)))
	lines.append("Decisions committed: %d (%d pushed)" % [s.commits.size(), s.pushed_count()])
	if not s.scars.is_empty():
		lines.append(_c(RED, "Clones used: " + "; ".join(PackedStringArray(s.scars))))
	if not s.regrets.is_empty():
		lines.append(_c(ORANGE, "Regrets: " + "; ".join(PackedStringArray(s.regrets))))
	story_label.text = "\n".join(PackedStringArray(lines))
	_on_log()
	var again := _menu_button("%s start a new life" % "life.init".rpad(13))
	again.pressed.connect(_show_config)
	options_box.add_child(again)
	if autoplay:
		_log("== SUMMARY ==\n" + story_label.text)
		get_tree().quit()


# ---------------------------------------------------------------- Always-available commands

func _on_status() -> void:
	_log("$ life.status")
	var m := []
	for key in METER_NAMES:
		m.append("%s %d" % [METER_NAMES[key], GameState.meters[key]])
	_log("On branch main · %d unpushed decision(s) · %d stashed · clones left: %d" % [GameState.unpushed_count(), GameState.stash.size(), GameState.clones_left])
	_log("  " + "  ".join(PackedStringArray(m)))


func _on_log() -> void:
	_log("$ life.log")
	var commits: Array = GameState.commits
	if commits.is_empty():
		_log(_c(GREY, "  (no commits yet)"))
		return
	var start := maxi(0, commits.size() - 12)
	for i in range(commits.size() - 1, start - 1, -1):
		var c: Dictionary = commits[i]
		var h := "%07x" % (hash(String(c["message"]) + str(c["age"])) & 0xFFFFFFF)
		var mark := "" if c["pushed"] else _c(ORANGE, " (not pushed)")
		_log("  %s  %d · age %d  %s%s" % [_c(ORANGE if not c["pushed"] else GREEN, h), c["year"], c["age"], c["message"], mark])


func _on_push() -> void:
	if GameState.unpushed_count() == 0:
		_log("$ life.push")
		_log(_c(GREY, "Everything up-to-date"))
		return
	var n := GameState.push()
	_log("$ life.push")
	_log(_c(GREEN, "Pushed %d decision(s) to: manager, family, friends. Progress saved for life.clone." % n))
	_refresh_header()


func _refresh_header() -> void:
	var s := GameState
	header_label.text = "~/life.git (main)  ·  %s  ·  age %d  ·  %d  ·  clones %d  ·  unpushed %d" % [s.player_name, s.age, s.year, s.clones_left, s.unpushed_count()]
	for key in METER_NAMES:
		meter_bars[key].value = s.meters[key]
		meter_values[key].text = "%s %d" % [METER_NAMES[key], s.meters[key]]


# ---------------------------------------------------------------- Autoplay (testing)

func _autoplay_pick() -> void:
	if randf() < 0.4:
		_on_push()
	var opts: Array = current_event.get("options", [])
	var choices := opts.filter(func(o): return not INFO_COMMANDS.has(o.get("command", "life.commit")))
	if fragile:
		choices.sort_custom(func(a, b): return int(a.get("effects", {}).get("health", 0)) < int(b.get("effects", {}).get("health", 0)))
		_on_option(choices[0], null)
		return
	_on_option(choices.pick_random(), null)
