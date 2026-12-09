extends Node
## Loads events from data/events.json and picks the next one for the current age.

var events := {}
var order: Array = []


func _ready() -> void:
	var f := FileAccess.open("res://data/events.json", FileAccess.READ)
	if f == null:
		push_error("Cannot open res://data/events.json")
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY or not data.has("events"):
		push_error("events.json is not valid")
		return
	for e in data["events"]:
		events[e["id"]] = e
		order.append(e["id"])


func next_event() -> Dictionary:
	# 1. Delayed consequences that are now due.
	for i in range(GameState.delayed.size()):
		var d: Dictionary = GameState.delayed[i]
		if int(d["age"]) <= GameState.age and events.has(d["event"]):
			GameState.delayed.remove_at(i)
			return events[d["event"]].duplicate(true)
	# 2. Stashed decisions coming back.
	for i in range(GameState.stash.size()):
		var s: Dictionary = GameState.stash[i]
		if int(s["age"]) <= GameState.age and events.has(s["event"]):
			GameState.stash.remove_at(i)
			var e: Dictionary = events[s["event"]].duplicate(true)
			e["returned_from_stash"] = true
			return e
	# 3. The next regular event for this age.
	for id in order:
		var e: Dictionary = events[id]
		if GameState.used_events.has(id) or e.get("delayed_only", false):
			continue
		if GameState.age < int(e.get("min_age", 0)) or GameState.age > int(e.get("max_age", 99)):
			continue
		if not _flags_ok(e):
			continue
		return e
	return {}


func _flags_ok(e: Dictionary) -> bool:
	for f in e.get("requires_flags", []):
		if not GameState.flags.has(f):
			return false
	for f in e.get("excludes_flags", []):
		if GameState.flags.has(f):
			return false
	return true
