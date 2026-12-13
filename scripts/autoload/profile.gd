extends Node
## Réglages, records et partie en cours, conservés sur l'appareil.
## Autoload accessible via `Profile`.

const DEFAULT_SETTINGS := {"music": 0.6, "sfx": 0.9, "vibration": true, "speed": 0, "shake": true, "effects": true}

var path := "user://profile.json"
var settings := DEFAULT_SETTINGS.duplicate()
## héros -> {"best": tour atteint, "wins": victoires}
var records := {}
var runs := 0
## Partie de survie en cours, et campagne en cours : chaque mode garde la sienne.
var run := {}
var campaign_run := {}
## difficulté -> {"best": manches franchies, "wins": victoires, "hearts": cœurs restants}
var campaign := {}
var seen_help := false


func _ready() -> void:
	load_file()


func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary:
		return
	for k: String in DEFAULT_SETTINGS:
		settings[k] = d.get("settings", {}).get(k, DEFAULT_SETTINGS[k])
	records = d.get("records", {})
	runs = int(d.get("runs", 0))
	run = d.get("run", {})
	campaign_run = d.get("campaign_run", {})
	campaign = d.get("campaign", {})
	seen_help = bool(d.get("seen_help", false))


func save_file() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({
		"settings": settings, "records": records, "runs": runs, "run": run, "seen_help": seen_help,
		"campaign_run": campaign_run, "campaign": campaign,
	}))


func get_run(mode: String) -> Dictionary:
	return campaign_run if mode == "campagne" else run


func set_run(mode: String, d: Dictionary) -> void:
	if mode == "campagne":
		campaign_run = d
	else:
		run = d


func record_campaign(difficulty: String, rounds: int, victory: bool, hearts: int) -> void:
	var r: Dictionary = campaign.get(difficulty, {"best": 0, "wins": 0, "hearts": 0})
	r["best"] = maxi(int(r["best"]), rounds)
	if victory:
		r["wins"] = int(r["wins"]) + 1
		r["hearts"] = maxi(int(r["hearts"]), hearts)
	campaign[difficulty] = r
	save_file()


## Efface les records et les parties en cours. Les réglages restent.
func reset_progress() -> void:
	records = {}
	campaign = {}
	run = {}
	campaign_run = {}
	runs = 0
	seen_help = false
	save_file()


func record(hero: String, turn: int, victory: bool) -> void:
	var r: Dictionary = records.get(hero, {"best": 0, "wins": 0})
	r["best"] = maxi(int(r["best"]), turn)
	if victory:
		r["wins"] = int(r["wins"]) + 1
	records[hero] = r
	save_file()


func best_turn() -> int:
	var b := 0
	for h: String in records:
		b = maxi(b, int(records[h]["best"]))
	return b
