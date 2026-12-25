extends Node
## v16: local profile — records + lightweight achievements. No account, no telemetry, local save only.

const PATH := "user://profile.cfg"
const ACH_ORDER := ["first_shift", "crew_of_four", "golden_hunter", "untouchable", "speed_shift", "blade_master"]
const ACH_NAMES := {
	"first_shift": ["FIRST SHIFT", "complete a shift in the plant"],
	"crew_of_four": ["CREW OF FOUR", "complete a shift in co-op"],
	"golden_hunter": ["GOLDEN HUNTER", "find all 5 golden scoops in one run"],
	"untouchable": ["UNTOUCHABLE", "finish a shift without getting hit"],
	"speed_shift": ["SPEED SHIFT", "finish a shift in under 10 minutes"],
	"blade_master": ["BLADE MASTER", "stun Mr. Scoops with the Spirit Blade"],
}

var first_run := true
var runs := 0
var coop_runs := 0
var best_time := 0.0
var best_time_coop := 0.0
var total_deaths := 0
var golden_best := 0
var ach := {}

func _ready() -> void:
	for k in ACH_ORDER:
		ach[k] = false
	load_profile()

func load_profile() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	first_run = bool(cf.get_value("meta", "first_run", first_run))
	runs = int(cf.get_value("stats", "runs", runs))
	coop_runs = int(cf.get_value("stats", "coop_runs", coop_runs))
	best_time = float(cf.get_value("stats", "best_time", best_time))
	best_time_coop = float(cf.get_value("stats", "best_time_coop", best_time_coop))
	total_deaths = int(cf.get_value("stats", "total_deaths", total_deaths))
	golden_best = int(cf.get_value("stats", "golden_best", golden_best))
	var a = cf.get_value("ach", "flags", {})
	if typeof(a) == TYPE_DICTIONARY:
		for k in a.keys():
			if ach.has(str(k)):
				ach[str(k)] = bool(a[k])

func save_profile() -> void:
	var cf := ConfigFile.new()
	cf.set_value("meta", "first_run", first_run)
	cf.set_value("stats", "runs", runs)
	cf.set_value("stats", "coop_runs", coop_runs)
	cf.set_value("stats", "best_time", best_time)
	cf.set_value("stats", "best_time_coop", best_time_coop)
	cf.set_value("stats", "total_deaths", total_deaths)
	cf.set_value("stats", "golden_best", golden_best)
	cf.set_value("ach", "flags", ach)
	cf.save(PATH)

func mark_seen() -> void:
	if first_run:
		first_run = false
		save_profile()

func complete_run(d: Dictionary, persist: bool = true) -> Array:
	var timed := float(d.get("time", 0.0))
	var coop := bool(d.get("coop", false))
	var golden := int(d.get("golden", 0))
	runs += 1
	if coop:
		coop_runs += 1
	if timed > 0.0:
		if not coop and (best_time <= 0.0 or timed < best_time):
			best_time = timed
		if coop and (best_time_coop <= 0.0 or timed < best_time_coop):
			best_time_coop = timed
	golden_best = maxi(golden_best, golden)
	var newly: Array = []
	for k in ["first_shift", "crew_of_four", "golden_hunter", "untouchable", "speed_shift", "blade_master"]:
		var hit := false
		match k:
			"first_shift": hit = true
			"crew_of_four": hit = coop
			"golden_hunter": hit = golden >= 5
			"untouchable": hit = int(d.get("hits", 0)) == 0
			"speed_shift": hit = timed > 0.0 and timed <= 600.0
			"blade_master": hit = bool(d.get("blade", false))
		if hit and not bool(ach.get(k, false)):
			ach[k] = true
			newly.append(k)
	if persist:
		save_profile()
	return newly

func on_death() -> void:
	total_deaths += 1
	save_profile()

func fmt_time(t: float) -> String:
	if t <= 0.0:
		return "--:--"
	var s := int(round(t))
	return "%d:%02d" % [s / 60, s % 60]
