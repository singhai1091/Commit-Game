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
var profile := {}
var profile_reasons: Array = []
const CURRENCIES := {"India": "INR", "Singapore": "SGD", "UAE": "AED", "Germany": "EUR", "UK": "GBP", "USA": "USD", "Other": ""}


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


# ================================================================ player profile ("Make it me")

func p(key: String, fallback = 0):
	return profile.get(key, fallback)


func currency() -> String:
	return CURRENCIES.get(String(p("country_now", "India")), "")


func city_now() -> String:
	var c := String(p("city_now", ""))
	return c if c != "" else String(p("country_now", "India"))


## Sets starting meters and flags from the profile, with a reason for each meter.
func apply_profile() -> void:
	if profile.is_empty():
		return
	profile_reasons = []
	var salary := float(p("salary", 0))
	var assets := float(p("savings")) + float(p("fd")) + float(p("pf")) + float(p("sip")) * 12.0 + float(p("stocks")) + float(p("gold"))
	var emi := float(p("emi_education")) + float(p("emi_home")) + float(p("emi_car")) + float(p("emi_personal"))
	var spend := float(p("rent")) + float(p("living")) + float(p("sent_home"))

	# Money
	if salary > 0.0:
		var months := assets / salary
		var emi_ratio := emi / salary
		var spare := (salary - emi - spend) / salary
		var money := 30.0 + minf(months, 24.0) * 1.2 - emi_ratio * 40.0 + spare * 20.0
		if float(p("property_value")) > 0.0:
			money += 5.0
		meters["money"] = clampi(int(money), 5, 95)
		finances = "tight" if meters["money"] < 30 else ("comfortable" if meters["money"] > 60 else "middle")
		profile_reasons.append(["money", "%s of salary saved, EMIs take %d%% of pay, %d%% left over each month" % ["%.1f months" % months, int(emi_ratio * 100), int(maxf(spare, 0.0) * 100)]])
	else:
		profile_reasons.append(["money", "No salary yet: family finances are %s" % finances])

	# Career
	var tier := {"Tier 1": 10, "Tier 2": 5, "Tier 3": 0}
	var higher := {"None": 0, "Master's": 6, "MBA": 8}
	var yrs := float(p("experience"))
	meters["career"] = clampi(int(25.0 + minf(yrs, 30.0) * 1.5 + tier.get(p("college_tier", "Tier 2"), 5) + higher.get(p("higher_studies", "None"), 0)), 5, 95)
	profile_reasons.append(["career", "%d years of experience, %s college, %s" % [int(yrs), p("college_tier", "Tier 2"), String(p("higher_studies", "None")).to_lower() if p("higher_studies", "None") != "None" else "no higher studies"]])

	# Family
	var fam := 55.0
	var why := []
	if p("marital", "Single") == "Married":
		fam += 5.0
		why.append("married")
	if int(p("kids")) > 0:
		fam += 3.0 * int(p("kids"))
		why.append("%d kid(s)" % int(p("kids")))
	if float(p("sent_home")) > 0.0:
		fam += 5.0
		why.append("you send money home")
	if p("country_now", "India") != p("home_country", "India"):
		fam -= 8.0
		why.append("you live far from home")
	if bool(p("parents_depend", false)):
		why.append("parents depend on you")
	meters["family"] = clampi(int(fam), 5, 95)
	profile_reasons.append(["family", ", ".join(PackedStringArray(why)) if not why.is_empty() else "single, close to home"])

	# Health
	var hours := float(p("work_hours", 45))
	meters["health"] = clampi(int(30.0 + float(p("fitness", 3)) * 8.0 + float(p("sleep", 3)) * 5.0 - maxf(0.0, hours - 45.0)), 5, 95)
	profile_reasons.append(["health", "fitness %d/5, sleep %d/5, %d-hour work weeks" % [int(p("fitness", 3)), int(p("sleep", 3)), int(hours)]])

	# Peace
	var peace := 75.0 - float(p("stress", 2)) * 9.0
	var pw := ["stress %d/5" % int(p("stress", 2))]
	if bool(p("health_insurance", false)):
		peace += 3.0
		pw.append("health insurance")
	if bool(p("life_cover", false)):
		peace += 2.0
		pw.append("life cover")
	if salary > 0.0 and emi / salary > 0.4:
		peace -= 8.0
		pw.append("heavy EMIs")
	meters["peace"] = clampi(int(peace), 5, 95)
	profile_reasons.append(["peace", ", ".join(PackedStringArray(pw))])

	# Flags that decide which events can appear
	if p("country_now", "India") != "India" or p("residency", "Resident") == "NRI":
		flags["nri"] = true
	if int(p("kids")) > 0:
		flags["has_kids"] = true
	if p("marital", "Single") == "Married":
		flags["married"] = true
	if bool(p("parents_depend", false)):
		flags["parents_depend"] = true
	if float(p("emi_home")) > 0.0:
		flags["home_loan"] = true
	if p("employment_type", "Permanent") == "Contract":
		flags["contract"] = true
	if salary > 0.0:
		flags["employed"] = true
	branch = String(p("branch", branch))
	last_push = _snapshot()
