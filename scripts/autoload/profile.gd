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
var marathon_run := {}
## Les cinq meilleures courses du Marathon : [{id, score, step, hero, sets}]
var marathon: Array = []
## difficulté -> {"best": manches franchies, "wins": victoires, "hearts": cœurs restants}
var campaign := {}
var seen_help := false
## Expérience totale et plateau choisi.
var xp := 0
var board := "pierre"
var tuto_done := false
var last_sets: Array = []
var last_hero := "raph"
## Débloque tout, pour essayer le jeu (versions de test seulement).
var unlock_all := false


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
	marathon_run = d.get("marathon_run", {})
	marathon = d.get("marathon", [])
	xp = int(d.get("xp", 0))
	board = d.get("board", "pierre")
	last_sets = d.get("last_sets", [])
	last_hero = d.get("last_hero", "raph")
	tuto_done = bool(d.get("tuto_done", false))
	unlock_all = bool(d.get("unlock_all", false)) and OS.is_debug_build()
	seen_help = bool(d.get("seen_help", false))


func save_file() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({
		"settings": settings, "records": records, "runs": runs, "run": run, "seen_help": seen_help,
		"campaign_run": campaign_run, "campaign": campaign, "marathon_run": marathon_run, "marathon": marathon,
		"xp": xp, "last_sets": last_sets, "last_hero": last_hero, "board": board, "tuto_done": tuto_done, "unlock_all": unlock_all,
	}))


# --- Progression ----------------------------------------------------------------------------

func level() -> int:
	return Progress.level_of(xp)[0]


func unlocked(type: String, id: String) -> bool:
	return unlock_all or level() >= Progress.unlock_level(type, id)


func sets() -> Array:
	return Sets.LIST.keys().filter(func(s: String) -> bool: return unlocked("set", s))


## Trois sets au hasard pour une partie de survie.
func random_sets() -> Array:
	var all := sets()
	all.shuffle()
	return all.slice(0, 3)


func get_run(mode: String) -> Dictionary:
	return campaign_run if mode == "campagne" else marathon_run if mode == "marathon" else run


func set_run(mode: String, d: Dictionary) -> void:
	if mode == "campagne":
		campaign_run = d
	elif mode == "marathon":
		marathon_run = d
	else:
		run = d


## Une course garde une seule ligne, mise à jour à chaque étape.
func record_marathon(id: int, score: int, step: int, hero: String, sets: Array) -> void:
	marathon = marathon.filter(func(r: Dictionary) -> bool: return int(r["id"]) != id)
	marathon.append({"id": id, "score": score, "step": step, "hero": hero, "sets": sets.duplicate()})
	marathon.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["score"]) > int(b["score"]) if int(a["score"]) != int(b["score"]) else int(a["step"]) > int(b["step"]))
	marathon = marathon.slice(0, 5)
	save_file()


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
	marathon = []
	marathon_run = {}
	runs = 0
	xp = 0
	board = "pierre"
	tuto_done = false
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
