extends Node
## Holds the whole state of one life: meters, flags, commits, stash, clones.

const METERS := ["money", "career", "family", "health", "peace"]
const MAX_CLONES := 3

var player_name := ""
var branch := ""
var finances := ""
var age := 21
var year := 2026
var events_this_year := 0
var meters := {}
var hidden := {}
var flags := {}
var regrets: Array = []
var commits: Array = []
var stash: Array = []
var used_events := {}
var delayed: Array = []
var clones_left := MAX_CLONES
var scars: Array = []
var last_push := {}
var look := 0


func new_life(n: String, br: String) -> void:
	player_name = n
	branch = br
	age = 21
	year = 2026
	events_this_year = 0
	var roll := randi() % 3
	finances = ["tight", "middle", "comfortable"][roll]
	meters = {"money": [20, 35, 50][roll], "career": 30, "family": 60, "health": 80, "peace": 50}
	hidden = {"integrity": 50, "network": 30}
	flags = {}
	regrets = []
	commits = []
	stash = []
	used_events = {}
	delayed = []
	clones_left = MAX_CLONES
	scars = []
	last_push = _snapshot()


func unpushed_count() -> int:
	var n := 0
	for c in commits:
		if not c["pushed"]:
			n += 1
	return n


func pushed_count() -> int:
	return commits.size() - unpushed_count()


## Applies meter / hidden-value changes. Returns visible change labels.
func apply_effects(effects: Dictionary) -> Array:
	var parts := []
	for key in effects:
		var d := int(effects[key])
		if d == 0:
			continue
		if meters.has(key):
			meters[key] = clampi(int(meters[key]) + d, 0, 100)
			parts.append("%s %+d" % [String(key).capitalize(), d])
		elif hidden.has(key):
			hidden[key] = clampi(int(hidden[key]) + d, 0, 100)
	return parts


## Applies a chosen option from an event. Returns a one-line summary.
func apply_option(opt: Dictionary, event_id: String) -> String:
	used_events[event_id] = true
	var parts := apply_effects(opt.get("effects", {}))
	var rnd: Dictionary = opt.get("random", {})
	for key in rnd:
		var r: Array = rnd[key]
		var d := randi_range(int(r[0]), int(r[1]))
		parts.append_array(apply_effects({key: d}))
	for f in opt.get("set_flags", []):
		flags[f] = true
	if opt.has("regret"):
		regrets.append("age %d: %s" % [age, opt["regret"]])
		parts.append("regret logged")
	if opt.has("delayed"):
		var dl: Dictionary = opt["delayed"]
		delayed.append({"event": dl["event"], "age": age + int(dl.get("years", 1))})
		parts.append("consequences later")
	if parts.is_empty():
		return "no visible change"
	return "  ".join(PackedStringArray(parts))


func stash_event(e: Dictionary) -> void:
	var id: String = e.get("id", "")
	used_events[id] = true
	if e.get("returned_from_stash", false):
		regrets.append("age %d: never decided on \"%s\"" % [age, e.get("title", id)])
		meters["peace"] = clampi(int(meters["peace"]) - 5, 0, 100)
		return
	stash.append({"event": id, "age": age + 1})


func commit(message: String) -> void:
	commits.append({"age": age, "year": year, "message": message, "pushed": false})


func push() -> int:
	var n := unpushed_count()
	for c in commits:
		c["pushed"] = true
	last_push = _snapshot()
	return n


func advance_year() -> String:
	age += 1
	year += 1
	events_this_year = 0
	var drift := {}
	if flags.has("employed"):
		drift["money"] = 4
	if int(meters["career"]) >= 75:
		drift["health"] = -4
		drift["family"] = -3
	if not flags.has("upskilled"):
		drift["career"] = -1
	var parts := apply_effects(drift)
	if parts.is_empty():
		return "yearly drift: none"
	return "yearly drift: " + "  ".join(PackedStringArray(parts))


func check_crisis() -> Dictionary:
	var result := {"dead": false, "reason": "", "messages": []}
	var msgs := {
		"money": "Debt crisis: you borrow from family to cover your EMIs. (Money reset to 10)",
		"career": "Laid off. It takes months to find the next job. (Career reset to 10)",
		"family": "Home goes quiet. Nobody calls you any more. (Family reset to 10)",
		"peace": "Burnout. You lose months to recovery. (Peace reset to 10, Health -10)",
	}
	for key in msgs:
		if int(meters[key]) <= 0:
			meters[key] = 10
			result["messages"].append(msgs[key])
			if key == "peace":
				meters["health"] = clampi(int(meters["health"]) - 10, 0, 100)
	if int(meters["health"]) <= 0:
		result["dead"] = true
		result["reason"] = "Age %d: your body gave up after years of strain." % age
	return result


## Restores the last pushed snapshot. Returns how many unpushed decisions were lost.
func do_clone() -> int:
	var lost := unpushed_count()
	var died_at := age
	var snap: Dictionary = last_push.duplicate(true)
	age = snap["age"]
	year = snap["year"]
	events_this_year = snap["events_this_year"]
	meters = snap["meters"]
	hidden = snap["hidden"]
	flags = snap["flags"]
	regrets = snap["regrets"]
	commits = snap["commits"]
	stash = snap["stash"]
	used_events = snap["used_events"]
	delayed = snap["delayed"]
	clones_left -= 1
	scars.append("died at %d, cloned back to %d" % [died_at, age])
	return lost


func _snapshot() -> Dictionary:
	return {
		"age": age,
		"year": year,
		"events_this_year": events_this_year,
		"meters": meters.duplicate(true),
		"hidden": hidden.duplicate(true),
		"flags": flags.duplicate(true),
		"regrets": regrets.duplicate(true),
		"commits": commits.duplicate(true),
		"stash": stash.duplicate(true),
		"used_events": used_events.duplicate(true),
		"delayed": delayed.duplicate(true),
	}
