extends Node
## Réglages, records et partie en cours, conservés sur l'appareil.
## Autoload accessible via `Profile`.

const DEFAULT_SETTINGS := {"music": 0.6, "sfx": 0.9, "vibration": true, "speed": 1}

var path := "user://profile.json"
var settings := DEFAULT_SETTINGS.duplicate()
## héros -> {"best": tour atteint, "wins": victoires}
var records := {}
var runs := 0
var run := {}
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
	seen_help = bool(d.get("seen_help", false))


func save_file() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({
		"settings": settings, "records": records, "runs": runs, "run": run, "seen_help": seen_help,
	}))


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
