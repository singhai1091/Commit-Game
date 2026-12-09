extends Node
## Game-wide sounds: a soft click on every button in every scene, plus short music jingles.
## Autoloaded as "Sfx". Sounds are off during automatic tests.

const UI := {"click": "click_002", "confirm": "confirmation_001", "error": "error_004", "open": "open_001", "close": "close_001", "toggle": "toggle_001"}
const JINGLES := {"title": "jingles_PIZZI00", "plan": "jingles_PIZZI07", "week_done": "jingles_SAX01", "level_done": "jingles_NES03", "death": "jingles_STEEL04"}

var players := {}
var music: AudioStreamPlayer
var quiet := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	quiet = args.has("--autoplay") or args.has("--autorun")
	for k in UI:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/sounds/ui/%s.ogg" % UI[k])
		p.volume_db = -8.0
		add_child(p)
		players[k] = p
	music = AudioStreamPlayer.new()
	music.volume_db = -6.0
	add_child(music)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		var b := n as BaseButton
		if b is CheckBox or b is CheckButton:
			b.toggled.connect(func(_on): play("toggle"))
		else:
			b.pressed.connect(func(): play("click"))


func play(k: String) -> void:
	if quiet or not players.has(k):
		return
	(players[k] as AudioStreamPlayer).play()


func jingle(k: String) -> void:
	if quiet or not JINGLES.has(k):
		return
	music.stream = load("res://assets/music/%s.ogg" % JINGLES[k])
	music.play()
