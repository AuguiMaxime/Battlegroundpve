extends Node
## Règles de la partie : taverne, main, plateau, pouvoirs, fusions et enchaînement des tours.
## Ne connaît rien de l'affichage : les écrans écoutent les signaux. Autoload `Game`.

signal changed
signal toast(text: String, good: bool)
## Effet visuel sur une carte : "buff", "fusion", "play", "cast".
signal fx(uid: int, kind: String)
## Trois cartes fusionnent en une nouvelle.
signal fused(uids: Array, into: int)
## Un choix est proposé au joueur ("bonus" ou "wish").
signal choice_needed
## Un cri de guerre attend sa cible : l'écran doit la faire choisir.
signal target_needed

const BOARD := 7
const HAND := 10
const START_HP := 5
const MAX_LEVEL := 7
const TAVERN_COSTS := {1: 5, 2: 7, 3: 9, 4: 10, 5: 11, 6: 12}
const L_QUOTES := ["Je sais.", "Intéressant.", "Exactement comme prévu.", "Hmm...", "Vous avez fait une erreur."]
## Part des cartes de set dans l'étal (le reste : des neutres).
const SET_SHARE := 0.6

## Cartes qui créent des serviteurs de leur set : id: [set, nombre].
const GENERATORS := {"b_dresseuse": ["bete", 1], "w_conjurateur": ["sorcier", 1], "h_sergent": ["humain", 1], "b_maitre": ["bete", 2], "n_semeuse": ["nature", 1], "k_contremaitre": ["meca", 1], "w_convocateur": ["sorcier", 1]}
## Sorts de set : "add" ajoute un ou plusieurs serviteurs du set à la main, "summon" en invoque deux sur le plateau.
const SET_SPELLS := {"w_appel": ["sorcier", "add"], "h_renforts": ["humain", "add", 2], "b_ruee": ["bete", "add", 2], "n_bourgeon": ["nature", "add", 2], "k_ligne": ["meca", "add", 2], "w_portail": ["sorcier", "add", 2]}

## "survie" (15 tours), "campagne" (20 manches), "marathon" (sans fin) ou "tuto" (deux tours guidés).
var mode := "survie"
var difficulty := "moyen"
## Mission de la Campagne (voir Missions).
var mission := Missions.SATAN
## Résultat de chaque manche jouée : "win", "lose" ou "draw".
var results: Array = []
var max_hearts := START_HP
## Genres de la partie (1 à 3). Vide : toutes les cartes.
var sets: Array = []
## Cartes retirées du deck par le joueur (sets mélangés) : la taverne ne les propose jamais.
var removed: Array = []
## Expérience gagnée depuis le début de la partie, et niveau du joueur au départ.
var run_xp := 0
var start_level := 1
## Dernier chapitre dont l'histoire a été racontée.
var told := 0
## Points du Marathon, et meilleur score au départ de la partie.
var score := 0
var score_to_beat := 0
var hero := ""
var turn := 1
var hp := START_HP
var gold := 3
var gold_bonus := 0
## Or reçu au début du prochain tour (Banquier, Mineur, Aubergiste...).
var gold_next := 0
var free_rerolls := 0
var level := 1
var upgrade_cost := 5
var frozen := false
var shop: Array = []
var shop_spell: CardInst = null
var board: Array = []
var hand: Array = []
var power_used := false
## Puissance prêtée pour ce tour : ancien pouvoir du Djinn, encore rendu par les vieilles sauvegardes. Léo : serviteurs vendus depuis le dernier cadeau.
var lent := 0
var sold := 0
const SOLD_FOR := 5
## Puissance : ajoutée à chaque bonus de stats donné par vos cartes et sorts.
var power_atk := 0
var power_hp := 0
## Forêt : bonus de tous vos Arbres. Fléau : ATQ et PV en plus de tous vos Morts-vivants.
var forest_atk := 0
var forest_hp := 0
var plague := 0
var plague_hp := 0
## Entraînement : monte à chaque fusion d'un Humain, qui gagne alors autant d'ATQ et de PV.
var drill := 0
var sell_bonus := 0
var won := false
## Force du Marathon qui suit une campagne gagnée : il reprend là où la difficulté s'est arrêtée.
var endless_k := 1.0
## Bonus et souhaits choisis pendant la partie, pour l'affichage.
var perks: Array = []
## Tous les choix faits entre les combats (bonus, souhaits, rencontres), dans l'ordre.
var picks: Array = []
## Rencontres qui durent : {code: tours ou combats restants}. forge_turn : tour où « Réparer l'armure » a commencé.
var boons := {}
var forge_turn := 0
## Donner son sang : rien à jouer ce tour-ci, tout change au suivant.
var blocked := false
## Le premier effet « Une fois posé » du tour est passé.
var cried := false
var over := false
var run_seed := 0
## File des choix à faire : [{"kind": "bonus"|"wish", "options": [ids]}]
var choices: Array = []
## Cris de guerre qui attendent leur cible : [{"uid": carte, "times": n}].
var pending: Array = []
var last_outcome := ""
var rng := RandomNumberGenerator.new()
## Coupé par les tests d'équilibrage.
var autosave := true
## Robot et tests : les cris de guerre visent tout seuls.
var auto_aim := false

# Compteurs du tour et de la partie
var spells_turn := 0
## Dernier sort lancé, pour le Colporteur.
var last_spell := ""
var spells_last_turn := 0
var tech_turn := 0
var tech_total := 0
var spent := 0
var froze_once := false
var echo := 0
var chief := false
## Appel de la Jungle : +1/+1 de plus à la Loi de la meute par lancer.
var jungle := 0
## Morts du dernier combat : vos Bêtes, et tous vos serviteurs.
var last_beasts := 0
var last_dead := 0
## Compteurs de toute la partie (voir CombatSim.tally).
var tally := {}
## Cartes gagnées main pleine : elles attendent une place (codes de carte).
var waiting: Array = []
## Actifs au prochain combat : Rituel Noir, Profanation, Réveil des Morts, Transmutation (nombre de
## lancers) et Pousse Sauvage.
var rite := 0
var profane := 0
var awakening := 0
var mirror := 0
var sprout := false
## Morts-vivants morts au dernier combat (Festin des Vers), cartes Nature posées ce tour.
var last_fallen: Array = []
var nature_turn := 0
var _flushing := false
## Cartes promises pour un prochain tour : [[tour, nombre, description comprise par random_card]].
var seeds: Array = []
var last_sim: CombatSim = null


func _ready() -> void:
	rng.randomize()
	_clear()
	changed.connect(_flush)


func _clear() -> void:
	board = []
	board.resize(BOARD)
	hand = []
	shop = []
	shop_spell = null
	choices = []
	pending = []
	seeds = []
	waiting = []
	last_fallen = []
	boons = {}
	forge_turn = 0
	blocked = false
	cried = false
	tally = {"allies": 0, "foes": 0, "shields": 0, "summons": 0}


func new_run(hero_id: String, run_mode := "survie", run_difficulty := "moyen", run_sets: Array = [], run_removed: Array = []) -> void:
	_clear()
	mode = run_mode
	difficulty = run_difficulty
	results = []
	endless_k = 1.0
	perks = []
	picks = []
	sets = Sets.clean(run_sets)
	removed = run_removed.duplicate() if sets.size() > 1 else []
	run_xp = 0
	told = 0
	score = 0
	score_to_beat = int(Profile.marathon[0]["score"]) if not Profile.marathon.is_empty() else 0
	start_level = Profile.level()
	hero = hero_id
	turn = 1
	max_hearts = Campaign.DIFFICULTIES[difficulty]["hearts"] if mode == "campagne" else START_HP
	hp = max_hearts
	gold_bonus = 0
	gold_next = 0
	free_rerolls = 0
	level = 1
	upgrade_cost = TAVERN_COSTS[1]
	frozen = false
	power_used = false
	lent = 0
	sold = 0
	power_atk = 0
	power_hp = 0
	forest_atk = 0
	forest_hp = 0
	_fusions_held = false
	closing = false
	held_toasts.clear()
	plague = 0
	plague_hp = 0
	drill = 0
	sell_bonus = 0
	won = false
	over = false
	last_outcome = ""
	spells_turn = 0
	last_spell = ""
	treasure_turn = 0
	half_gold = 0
	spells_last_turn = 0
	tech_turn = 0
	tech_total = 0
	spent = 0
	froze_once = false
	echo = 0
	chief = false
	jungle = 0
	last_beasts = 0
	last_dead = 0
	rite = 0
	profane = 0
	awakening = 0
	mirror = 0
	sprout = false
	run_seed = rng.randi() % 1000000
	gold = max_gold()
	if autosave and mode != "tuto" and Profile.unlocked("perk", "bourse"):
		free_rerolls += 2
	_roll_shop()
	if mode == "tuto":
		_tuto_shop()
	_auto_power()
	if autosave and mode != "tuto":
		Profile.runs += 1
	save()
	changed.emit()


## Or du premier tour : de quoi acheter deux serviteurs. Le tutoriel garde son propre départ.
const START_GOLD := 6

func max_gold() -> int:
	return clampi(2 + turn, 0 if mode == "tuto" else START_GOLD, 10) + gold_bonus + (int(Campaign.DIFFICULTIES[difficulty]["gold"]) if mode == "campagne" else floori(turn / 10.0) if mode == "marathon" else 0)


func enemy_team() -> Array[CardInst]:
	if mode == "marathon":
		return Marathon.team(turn, run_seed, endless_k)
	return Campaign.team(turn, difficulty, run_seed) if mode == "campagne" else Waves.team(turn, run_seed)


## Boss de ce tour, ou "".
func boss_id() -> String:
	if mode == "marathon":
		return Marathon.boss(turn, run_seed)
	if mode == "campagne":
		return Campaign.boss(turn, run_seed)
	return Waves.boss(turn, run_seed) if mode != "tuto" else ""


func is_boss() -> bool:
	return boss_id() != ""


func wave_name() -> String:
	if is_boss():
		return Bosses.LIST[boss_id()]["name"]
	if mode == "marathon":
		return Marathon.step_name(turn)
	return Campaign.round_name(turn) if mode == "campagne" else Waves.wave_name(turn)


## Boss de ce tour : [id, nom, pouvoir], ou vide.
func boss_rule() -> Array:
	var b := boss_id()
	return [] if b == "" else [b, Bosses.LIST[b]["name"], Bosses.LIST[b]["power"] + (" " + Campaign.rage_text(difficulty, b) if mode == "campagne" and Campaign.has_rage(turn) else "")]


## Dernier tour du mode, ou 0 s'il n'y en a pas.
func final_turn() -> int:
	if mode == "marathon":
		return 0
	return Campaign.ROUNDS if mode == "campagne" else Waves.FINAL_TURN


## « Manche 4 / 20 » ou « Tour 4 / 15 ». Le Marathon n'a pas de dernier tour.
func turn_word() -> String:
	return {"campagne": "Manche", "marathon": "Étape"}.get(mode, "Tour")


func turn_text() -> String:
	return "%s %d%s" % [turn_word(), turn, " / %d" % final_turn() if turn <= final_turn() and mode != "tuto" else ""]


# --- Cartes ---------------------------------------------------------------------------------

func _rnd(arr: Array) -> Variant:
	return null if arr.is_empty() else arr[rng.randi() % arr.size()]


## Carte neuve : les Arbres reçoivent la Forêt, les Morts-vivants le Fléau.
## Carte reçue sans l'acheter : elle se vend moitié prix.
func _created(id: String) -> CardInst:
	var c := _new_card(id)
	c.made = true
	return c


func _new_card(id: String) -> CardInst:
	var c := CardInst.make(id)
	_dress(c)
	return c


func _dress(c: CardInst) -> void:
	if Cards.is_tree(c.id):
		c.buff(forest_atk * Cards.tree_mult(c.stars, c.id), forest_hp * Cards.tree_mult(c.stars, c.id))
	elif c.genre() == "mort" and not c.is_spell():
		c.buff(plague, plague_hp)
	if c.id == "mecafeu":
		c.buff(int(tally["shields"]), int(tally["shields"]))


## Serviteurs de la partie entre deux niveaux. `neutral` : neutres seulement (true),
## sets seulement (false) ou les deux (null). Si rien ne sort, on élargit vers le bas.
func _pool(from: int, to: int, neutral: Variant = null) -> Array[String]:
	var out: Array[String] = []
	while from >= 1:
		if neutral == null:
			out = Cards.minions(from, to, sets)
		elif neutral:
			out = Cards.minions(from, to, ["-"], true)
		else:
			out = Cards.minions(from, to, sets, false)
		out = out.filter(func(id: String) -> bool: return not id in removed)
		if not out.is_empty():
			return out
		from -= 1
	# Rien dans ces niveaux : on prend tout le deck, et seulement si le deck est vide, tout le set.
	var all := Cards.minions(1, to, sets).filter(func(id: String) -> bool: return not id in removed)
	if all.is_empty() and neutral != null:
		all = _pool(1, to)
	return all if not all.is_empty() else Cards.minions(1, to, sets)


func _random_spell(max_tier: int) -> String:
	var all := Cards.spells(maxi(1, max_tier), sets)
	var kept := all.filter(func(id: String) -> bool: return not id in removed)
	var list: Array = kept if not kept.is_empty() else all
	var id: String = _rnd(list)
	# Le Temple est rare : trois fois sur quatre, on tire un autre sort.
	if id == "s_temple" and rng.randf() < 0.75:
		id = _rnd(list)
	return id


## Carte tirée au hasard par une autre carte. Jamais une carte qui en crée d'autres.
##   "spell|"        : un sort de la partie        "spell|humain" : un sort Technologie
##   "bete|rale"     : une Bête avec Râle          "|cri"         : n'importe quel serviteur avec Cri
##   "arbre"         : un Arbre                    "tier:4"       : un serviteur de niveau 4
##   "up"            : un serviteur d'un niveau au-dessus de la taverne
##   "neutre"        : un serviteur neutre         "special"      : une carte spéciale
##   "id:chat"       : cette carte précise
func random_card(kind: String) -> String:
	if kind == "arbre":
		return "arbre"
	if kind == "special":
		return _rnd(Cards.specials(sets))
	if kind == "dernier_sort":
		return last_spell if Cards.exists(last_spell) else random_card("spell|")
	if kind.begins_with("id:"):
		return kind.substr(3)
	var top := mini(level, 8)
	var pool: Array[String] = []
	if kind.begins_with("tier:") or kind == "up":
		var t := mini(level + 1, 8) if kind == "up" else int(kind.substr(5))
		pool = _pool(t, t).filter(func(id: String) -> bool: return not id in Cards.MAKERS)
	elif kind == "neutre":
		pool = _pool(1, top, true).filter(func(id: String) -> bool: return not id in Cards.MAKERS)
	elif kind.begins_with("spell|"):
		var g := kind.substr(6)
		for s: String in Cards.spells(top, sets):
			if (g == "" or Cards.genre(s) == g) and not s in Cards.MAKERS:
				pool.append(s)
		if pool.is_empty():
			pool.append(_random_spell(top))
	else:
		var parts := kind.split("|")
		var g: String = parts[0]
		var tag: String = parts[1] if parts.size() > 1 else ""
		for id: String in (Cards.minions(1, top, [g], false) if g != "" else _pool(1, top)):
			if (tag == "" or tag in Cards.tags(id)) and not id in Cards.MAKERS:
				pool.append(id)
		if pool.is_empty():
			pool = _pool(1, top).filter(func(id: String) -> bool: return not id in Cards.MAKERS)
	return _rnd(pool) if not pool.is_empty() else "arbre"


## Nombre de serviteurs d'un genre sur le plateau.
func count_set(id: String) -> int:
	return minions_on_board().filter(func(c: CardInst) -> bool: return c.genre() == id).size()


## Synergies actives : {genre: palier}.
func synergies() -> Dictionary:
	var out := {}
	for s: String in (sets if not sets.is_empty() else Sets.LIST.keys()):
		var step := Sets.step(count_set(s), s)
		if step > 0:
			out[s] = step
	return out


func _syn(set_id: String) -> int:
	return Sets.value(set_id, int(synergies().get(set_id, 0)))


## Discipline : cette fusion compte-t-elle double ? À demander avant que les copies quittent le plateau.
func _lucky_fusion() -> bool:
	return int(synergies().get("humain", 0)) >= 1 and rng.randf() < 0.25


func _double_fusion(c: CardInst) -> void:
	if not c.can_level():
		return
	_level_up(c, 1)
	toast.emit("Discipline : fusion doublée, %s passe niveau %d !" % [c.title(), c.stars], true)


# --- Taverne --------------------------------------------------------------------------------

func _roll_shop() -> void:
	shop = []
	var mixed := _pool(1, level)
	var own := _pool(1, level, false)
	var plain := _pool(1, level, true)
	for i in mini(level + 2, 7):
		var pool := mixed
		if not sets.is_empty():
			pool = own if rng.randf() < SET_SHARE else plain
		# Les cartes de haut niveau sortent un peu plus souvent que celles du début.
		var a: String = _rnd(pool)
		if level >= 3 and Cards.tier(a) <= level - 2 and rng.randf() < 0.4:
			a = _rnd(pool)
		shop.append(_new_card(a))
	shop_spell = _new_card(_random_spell(level))
	_price_shop()


## Étal gelé : on garde les cartes gelées, et les places vidées par un achat reçoivent de
## nouvelles cartes.
func _refill_shop() -> void:
	var old := shop.duplicate()
	var spell := shop_spell
	_roll_shop()
	for i in mini(old.size(), shop.size()):
		if old[i] != null:
			shop[i] = old[i]
	if spell != null:
		shop_spell = spell
	_price_shop()


func can_refresh() -> bool:
	return not blocked and (gold >= 1 or free_rerolls > 0)


func refresh() -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	if not can_refresh():
		return _fail("Pas assez d'or")
	if free_rerolls > 0:
		free_rerolls -= 1
	else:
		_spend(1)
	frozen = false
	_roll_shop()
	Sfx.play("refresh")
	changed.emit()
	return true


func can_upgrade() -> bool:
	return not blocked and level < MAX_LEVEL and gold >= upgrade_cost


func upgrade() -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	if level >= MAX_LEVEL:
		return false
	if gold < upgrade_cost:
		return _fail("Pas assez d'or")
	_spend(upgrade_cost)
	_set_level(level + 1)
	Sfx.play("upgrade")
	toast.emit("Shop niveau %d" % level, true)
	changed.emit()
	return true


func _set_level(l: int) -> void:
	level = l
	upgrade_cost = TAVERN_COSTS.get(level, 0)


func toggle_freeze() -> void:
	frozen = not frozen
	if frozen and not froze_once:
		froze_once = true
	Sfx.play("freeze" if frozen else "click")
	changed.emit()


## Compteur d'une carte en taverne (voir Cards.progress).
func progress(c: CardInst) -> Vector2i:
	var all := tally.duplicate()
	all["spent"] = spent
	all["tech"] = tech_total
	return Cards.progress(c, all)


## Dépense de l'or : Thor compte chaque tranche de 10.
func _spend(n: int) -> void:
	gold -= n
	var before := floori(spent / 10.0)
	spent += n
	for i in floori(spent / 10.0) - before:
		for c in minions_on_board():
			if c.id == "thor":
				_give_all(minions_on_board(), c, 1, 1)


func buy(card: CardInst) -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	var i := shop.find(card)
	if i < 0 and card != shop_spell:
		return false
	if hand.size() >= HAND:
		return _fail("Votre main est pleine")
	if gold < card.cost:
		return _fail("Pas assez d'or")
	_spend(card.cost)
	if i >= 0:
		shop[i] = null
	else:
		shop_spell = null
	card.cost = Cards.cost(card.id)
	hand.append(card)
	Sfx.play("buy")
	_check_fusion(card)
	changed.emit()
	return true


## Prix de vente en demi-pièces : 1 or, 2 pour un serviteur fusionné. Une carte créée (reçue sans
## l'acheter) vaut moitié prix : avec Brann, vendre les cartes offertes payait sans fin les suivantes.
func sell_halves(card: CardInst = null) -> int:
	var v := 1 + sell_bonus
	if card and not card.is_spell() and card.stars >= 2:
		v += 1
	if card and card.id == "x_tirelire":
		v += card.stars * card.turns
	return v if card and card.made else v * 2


## Demi-pièce gardée jusqu'à la prochaine vente du tour : deux cartes créées rapportent 1 or.
var half_gold := 0
## Dernier tour où un Trésorier Royal a payé : 1 or maximum par tour, tous Trésoriers confondus.
var treasure_turn := 0


## Pièces entières que cette vente ajoute tout de suite.
func sell_value(card: CardInst = null) -> int:
	return (sell_halves(card) + half_gold) / 2


## Prix affiché, toujours en pièces entières : ce que la bourse gagne vraiment, ou « 1 or pour 2 »
## quand il faut encore vendre une autre carte créée pour toucher la pièce.
func sell_text(card: CardInst = null) -> String:
	var n := sell_value(card)
	return "+%d or" % n if n > 0 else "1 or pour 2"


func sell(card: CardInst) -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	var i := board.find(card)
	if i >= 0:
		board[i] = null
	elif card in hand:
		hand.erase(card)
	else:
		return false
	var halves := sell_halves(card) + half_gold
	gold += halves / 2
	half_gold = halves % 2
	Sfx.play("sell")
	if hero == "leo" and not card.is_spell():
		sold += 1
		if sold >= SOLD_FOR:
			sold = 0
			var gift := _add(_rnd(_pool(1, mini(level, 8))))
			toast.emit("Rugissement : %s rejoint votre main" % gift.title() if gift else "Rugissement : un serviteur attend une place en main", true)
	var m := Cards.mult(card.stars, card.id)
	match card.id:
		"nuage":
			_forest_add(card, 1, 1)
		"ifrit":
			var mine := minions_on_board()
			if not mine.is_empty():
				_buff(mine[-1], card.atk, card.max_hp)
		"x_decouv3", "x_decouv7":
			for k in Cards.targets(card.stars):
				discover(Cards.tier(card.id))
		"x_banquier":
			gold_next += 5 * m
			toast.emit("+%d or au prochain tour" % (5 * m), true)
		_:
			if card.id.begins_with("reroll"):
				for k in m:
					_add(random_card("tier:%d" % Cards.tier(card.id)))
	changed.emit()
	return true


func _fail(text: String) -> bool:
	Sfx.play("error")
	toast.emit(text, false)
	return false


## Ajoute une carte neuve à la main. Sans place, elle attend qu'une place se libère.
func _add(id: String) -> CardInst:
	if hand.size() >= HAND:
		if waiting.size() < 20:
			waiting.append(id)
			toast.emit("Main pleine : %s attend une place" % Cards.card_name(id), false)
		return null
	var c := _created(id)
	hand.append(c)
	_check_fusion(c)
	return c


## Les cartes en attente entrent dans la main dès qu'une place se libère.
func _flush() -> void:
	if _flushing or waiting.is_empty() or hand.size() >= HAND:
		return
	_flushing = true
	while not waiting.is_empty() and hand.size() < HAND:
		var c := _created(waiting.pop_front())
		hand.append(c)
		_check_fusion(c)
	_flushing = false
	changed.emit()


# --- Plateau --------------------------------------------------------------------------------

func minions_on_board() -> Array[CardInst]:
	var out: Array[CardInst] = []
	for c: CardInst in board:
		if c != null:
			out.append(c)
	return out


## Invoque un serviteur dans la première case vide. Plateau plein : rien, sinon un Corbeau vendu
## puis rejoué rapporterait de l'or sans fin.
func _invoke(id: String) -> CardInst:
	return _settle_in(_created(id))


func _settle_in(c: CardInst, counted := false) -> CardInst:
	var slot := board.find(null)
	if slot < 0:
		return null
	board[slot] = c
	fx.emit(c.uid, "play")
	if not counted:
		tally["summons"] += 1
		for v in minions_on_board():
			if v.id == "vlad" and v != c:
				var gift := bonus(v.id, v.stars, 2, 2, c)
				var more := floori(int(tally["summons"]) / 5.0)
				_buff(c, gift.x + more, gift.y + more)
		for v in minions_on_board():
			if v.id == "vampire" and v != c:
				_give(v, v, 1, 1)
	_check_fusion(c, true)
	return c


## Donne un Bouclier pour toute la partie.
func _shield_up(c: CardInst) -> void:
	if c == null or (c.shield and not c.stacks_shields()) or not c.add_shields():
		return
	fx.emit(c.uid, "buff")


## Donne une charge de Renaissance pour toute la partie.
func _life(c: CardInst) -> void:
	if c and c.add_lives():
		fx.emit(c.uid, "buff")


## Renaissance à des serviteurs au hasard : d'abord à ceux qui n'en ont pas, puis une 2e charge.
func _life_random(n: int) -> void:
	for i in n:
		var all := minions_on_board()
		var bare := all.filter(func(a: CardInst) -> bool: return not a.reborn)
		if bare.is_empty():
			bare = all.filter(func(a: CardInst) -> bool: return a.can_gain_life())
		_life(_rnd(bare))


func _gold_max(n: int) -> void:
	if n > 0:
		gold_bonus += n
		toast.emit("+%d or maximum" % n, true)


## Renvoie un serviteur posé dans la main, avec ses stats. Sans place, il reste où il est.
func _return(c: CardInst) -> void:
	var i := board.find(c)
	if i < 0 or hand.size() >= HAND:
		return
	board[i] = null
	hand.append(c)
	fx.emit(c.uid, "cast")


## Brann, Titus, Horloger : 1 effet de plus, 2 à partir du niveau de fusion 5.
func _repeat(id: String) -> int:
	var best := 0
	for c in minions_on_board():
		if c.id == id:
			best = maxi(best, Cards.repeats(id, c.stars) - 1)
	return 1 + best


## Nombre de déclenchements d'un « Une fois posé » : Brann, et le premier du tour avec Cri de Guerre Général.
func _cry_times(card: CardInst) -> int:
	# L'Éclaireur ne donne jamais plus de 1 or maximum.
	if card.id == "x_eclaireur":
		return 1
	var times := _repeat("brann")
	# Le Clone et le Doppelgänger deviennent une autre carte : les répéter ne changerait rien.
	if not cried and not card.id in ["clone", "sp_double"]:
		cried = true
		times += perks.count("all_atk")
	return times


## Paladin, Archimage, Dieu Nature : 1 effet de plus par niveau, 3 au maximum.
func _aura(id: String) -> int:
	var best := 0
	for c in minions_on_board():
		if c.id == id:
			best = maxi(best, Cards.amount(id, 1, c.stars))
	return best


## Pose un serviteur. slot -1 : première case libre.
func play_minion(card: CardInst, slot := -1) -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	if card.is_spell() or not card in hand:
		return false
	if slot < 0 or slot >= BOARD or board[slot] != null:
		slot = _nearest_free(slot)
	if slot < 0:
		return _fail("Le plateau est plein")
	hand.erase(card)
	board[slot] = card
	Sfx.play("place")
	fx.emit(card.uid, "play")
	if "cri" in Cards.tags(card.id):
		_battlecry(card, _cry_times(card))
	if card.genre() == "nature":
		nature_turn += 1
	if card.id == "arbre":
		add_forest(1, 1)
	if card.genre() == "meca":
		for c in minions_on_board():
			if c.id == "k_boulon" and c != card:
				_give(card, c, 2, 2)
	_price_shop()
	_check_fusion(card)
	if hero == "raph":
		_auto_power()
	changed.emit()
	return true


## Mère Forêt : les cartes Nature de l'étal coûtent moins cher.
func _price_shop() -> void:
	var off := 0
	for c in minions_on_board():
		if c.id == "n_mere":
			off += Cards.mult(c.stars, c.id)
	for c: CardInst in shop:
		if c and not c.is_spell():
			c.cost = maxi(0, Cards.cost(c.id) - (off if c.genre() == "nature" else 0))


func _nearest_free(wanted: int) -> int:
	if wanted < 0:
		return board.find(null)
	for d in BOARD:
		for s: int in [wanted - d, wanted + d]:
			if s >= 0 and s < BOARD and board[s] == null:
				return s
	return -1


func move(card: CardInst, slot: int) -> void:
	var from := board.find(card)
	if from < 0 or slot < 0 or slot >= BOARD or from == slot:
		return
	board[from] = board[slot]
	board[slot] = card
	Sfx.play("place", -4.0)
	changed.emit()


func _buff(c: CardInst, a: int, h: int) -> void:
	if c == null:
		return
	c.buff(a, h)
	fx.emit(c.uid, "buff")


## Bonus {a/h} donné par une carte ou un sort : fusion, Puissance et Arcanes.
func bonus(src_id: String, stars: int, a: int, h: int, target: CardInst = null) -> Vector2i:
	var v := Vector2(a * Cards.mult(stars, src_id) + power_atk, h * Cards.mult(stars, src_id) + power_hp)
	if Cards.genre(src_id) == "sorcier":
		v *= 1.0 + _syn("sorcier") / 100.0
	return Vector2i(ceili(v.x), ceili(v.y))


func _give(target: CardInst, src: CardInst, a: int, h: int) -> void:
	if target == null:
		return
	var v := bonus(src.id, src.stars, a, h, target)
	_buff(target, v.x, v.y)


func _give_all(list: Array, src: CardInst, a: int, h: int, except: CardInst = null) -> void:
	for c: CardInst in list:
		if c != except:
			_give(c, src, a, h)


func _kin(set_id: String) -> Array[CardInst]:
	return minions_on_board().filter(func(c: CardInst) -> bool: return c.genre() == set_id)


func _best(list: Array) -> CardInst:
	var best: CardInst = null
	for c: CardInst in list:
		if best == null or c.atk + c.max_hp > best.atk + best.max_hp:
			best = c
	return best


## Le serviteur à vendre le plus fort, ou null.
func _star_of_shop() -> CardInst:
	return _best(shop.filter(func(c: CardInst) -> bool: return c != null and not c.is_spell()))


## Forêt : tous vos Arbres, partout, gagnent le bonus (selon leur fusion, voir Cards.tree_mult).
## La Puissance des sorts ne s'y ajoute pas : la Forêt ne monte qu'avec les cartes Nature.
func _forest_add(src: CardInst, a: int, h: int) -> void:
	var m := Cards.forest_mult(src.stars, src.id)
	add_forest(a * m, h * m)


func add_forest(a: int, h: int) -> void:
	var times := 1 + _aura("dieu_nature")
	a *= times
	h *= times
	if a <= 0 and h <= 0:
		return
	forest_atk += a
	forest_hp += h
	for c: CardInst in minions_on_board() + hand + shop:
		if c != null and Cards.is_tree(c.id):
			_buff(c, a * Cards.tree_mult(c.stars, c.id), h * Cards.tree_mult(c.stars, c.id))


## Fléau : tous vos Morts-vivants, partout, gagnent cette ATQ et ces PV pour toute la partie.
func add_plague(n: int, h := 0) -> void:
	if n <= 0 and h <= 0:
		return
	plague += n
	plague_hp += h
	for c: CardInst in minions_on_board() + hand + shop:
		if c != null and not c.is_spell() and c.genre() == "mort":
			_buff(c, n, h)


func add_power(a: int, h: int) -> void:
	power_atk += a
	power_hp += h
	if a + h > 0:
		toast.emit("Puissance %s" % Cards.stat_text(a, h), true)


# --- Cris de guerre -------------------------------------------------------------------------

func valid_targets(src: CardInst) -> Array[CardInst]:
	# Fée des Bois : sans serviteur à vendre, il n'y a rien à donner.
	if src.id == "n_fee" and _star_of_shop() == null:
		return []
	var g: String = Cards.AIMED.get(src.id, "")
	var all := minions_on_board().filter(func(c: CardInst) -> bool:
		return c != src and (g == "" or c.genre() == g) and not (src.id in ["m_rat", "x_sacrificateur"] and not c.has_rale()) and not (src.id == "heraut" and c.id == "heraut"))
	# Les effets qui ne servent qu'une fois par serviteur passent au suivant tant qu'il en reste un.
	if src.id in ONE_EACH:
		var done: Array = []
		for p: Dictionary in pending:
			if p["uid"] == src.uid:
				done = p.get("done", [])
		var fresh := all.filter(func(c: CardInst) -> bool: return not c.uid in done)
		if not fresh.is_empty():
			return fresh
	if src.id == "x_maitre_etoiles":
		var open := all.filter(func(c: CardInst) -> bool: return c.can_level())
		if not open.is_empty():
			return open
	return all


## Cible, Renaissance : viser deux fois le même serviteur serait perdu.
const ONE_EACH := ["x_porte", "x_pretresse", "m_pretre"]


## Brann s'illumine quand il répète un effet, pour que ça se voie.
func _show_repeat(id: String, times: int) -> void:
	if times < 2:
		return
	for c in minions_on_board():
		if c.id == id:
			fx.emit(c.uid, "repeat%d" % times)
			return


func _battlecry(card: CardInst, times: int) -> void:
	_show_repeat("brann", times)
	if Cards.AIMED.has(card.id):
		# Une cible par déclenchement : 2 une fois fusionné, encore multipliées par Brann.
		# Le Clone devient une autre carte : le répéter ne changerait rien.
		pending.append({"uid": card.uid, "times": 1 if card.id in ["clone", "sp_double"] else times * Cards.targets(card.stars), "done": []})
		var n := valid_targets(card).size()
		# Renvoyer ou détruire un serviteur n'est pas forcément voulu : le joueur choisit toujours.
		if auto_aim or n == 0 or (n == 1 and not card.id in Cards.OPTIONAL):
			_settle()
		else:
			target_needed.emit()
		return
	for i in times:
		_cry(card)


## Le cri de guerre en attente de cible, ou null.
func pending_card() -> CardInst:
	while not pending.is_empty():
		for c in minions_on_board():
			if c.uid == pending[0]["uid"]:
				return c
		pending.pop_front()
	return null


func pick_target(target: CardInst) -> bool:
	var src := pending_card()
	if src == null or not target in valid_targets(src):
		return false
	_hit(src, target)
	if pending_card() == src and valid_targets(src).size() <= int(not src.id in Cards.OPTIONAL):
		_settle()
	changed.emit()
	if not pending.is_empty():
		target_needed.emit()
	return true


## Les cris en attente visent tout seuls la meilleure cible (avant toute autre action).
func _settle() -> void:
	while pending_card() != null:
		var src := pending_card()
		var targets := valid_targets(src)
		if targets.is_empty() or src.id in Cards.OPTIONAL:
			# Sans choix du joueur, personne n'est renvoyé ni détruit.
			pending.pop_front()
		else:
			# Tout seul, l'effet évite les serviteurs qui ont déjà ce qu'il donne.
			var useful := targets.filter(func(c: CardInst) -> bool:
				return not (src.id in ["x_pretresse", "m_pretre"] and c.reborn) and not (src.id == "x_porte" and c.taunt))
			_hit(src, _best(targets if useful.is_empty() else useful))


## Applique un déclenchement de l'effet en attente, et le retire quand il n'en reste plus.
func _hit(src: CardInst, target: CardInst) -> void:
	var p: Dictionary = pending[0]
	var again: bool = target.uid in p["done"]
	p["done"].append(target.uid)
	p["times"] -= 1
	if p["times"] <= 0:
		pending.pop_front()
	_aimed(src, target, again)


## Nombre de cibles qu'il reste à choisir.
func targets_left() -> int:
	return 0 if pending_card() == null else int(pending[0]["times"])


func _aimed(card: CardInst, t: CardInst, again := false) -> void:
	match card.id:
		"b_corbeau":
			_give(t, card, 1, 1)
		"x_porte":
			t.taunt = true
			_give(t, card, 0, 2)
		"x_pretresse":
			_life(t)
			_give(t, card, 0, 2)
		"m_pretre":
			_life(t)
		"k_condensateur":
			_shield_up(t)
		"n_fee":
			var star := _star_of_shop()
			if star:
				_buff(t, star.atk, star.max_hp)
				toast.emit("%s reçoit +%d/+%d de %s" % [t.title(), star.atk, star.max_hp, star.title()], true)
		"heraut":
			_return(t)
		"h_garde_nuit":
			_devour(t)
		"x_sacrificateur":
			# Deux fois l'effet « À sa mort », puis le serviteur est détruit.
			toast.emit("%s est sacrifié : son effet « À sa mort » se déclenche 2 fois" % t.title(), true)
			_rattle(t)
			_rattle(t)
			var at := board.find(t)
			if at >= 0:
				board[at] = null
		"sp_double":
			# Copie exacte : stats, fusion, charges et bonus.
			var copy := CardInst.from_dict(t.to_dict())
			for k: String in ["id", "atk", "hp", "max_hp", "stars", "shields", "lives", "eternal", "temp_lives", "taunt", "focus", "wolves", "trees", "recruits", "memo", "turns", "extra_rale"]:
				card.set(k, copy.get(k))
			fx.emit(card.uid, "fusion")
			_check_fusion(card)
		"x_maitre_etoiles":
			_level_up(t, 1)
			_give(t, card, 3, 3)
		"clone":
			# Devient l'autre Humain, mais garde ses propres stats.
			card.id = t.id
			var tags := Cards.tags(t.id)
			card.shield = card.shield or "bouclier" in tags
			card.taunt = card.taunt or "provocation" in tags
			fx.emit(card.uid, "fusion")
			_check_fusion(card)


## Détruit un serviteur : son ATQ et ses PV passent à un serviteur restant, au hasard.
func _devour(t: CardInst) -> void:
	var left := minions_on_board().filter(func(c: CardInst) -> bool: return c != t)
	var heir: CardInst = _rnd(left)
	if heir == null:
		return
	board[board.find(t)] = null
	_buff(heir, t.atk, t.max_hp)
	toast.emit("%s reçoit +%d/+%d de %s" % [heir.title(), t.atk, t.max_hp, t.title()], true)


func _cry(card: CardInst) -> void:
	var m := Cards.mult(card.stars, card.id)
	if GENERATORS.has(card.id):
		var g: Array = GENERATORS[card.id]
		for i in g[1] * m:
			_add(random_card(g[0] + "|"))
		return
	if card.id == "x_decouv6":
		for i in m:
			_discover_spell()
		return
	if card.id.begins_with("x_decouv"):
		for i in m:
			discover(Cards.tier(card.id))
		return
	match card.id:
		"h_medecin", "forgeron":
			var others := minions_on_board().filter(func(c: CardInst) -> bool: return c != card)
			for i in mini(Cards.targets(card.stars), others.size()):
				var t: CardInst = _rnd(others)
				others.erase(t)
				if card.id == "forgeron":
					_give(t, card, 3, 0)
				else:
					_give(t, card, 1, 1)
		"h_recruteur":
			for i in m:
				_add(random_card("humain|cri"))
		"h_general":
			_give_all(minions_on_board(), card, 2, 2, card)
		"b_sanglier":
			var others := minions_on_board().filter(func(c: CardInst) -> bool: return c != card)
			var tough := others.filter(func(c: CardInst) -> bool: return c.reborn or c.has_rale())
			_give_all(tough, card, 2, 2)
			_give_all(others.filter(func(c: CardInst) -> bool: return not c in tough), card, 1, 1)
		"champi":
			_forest_add(card, 1, 1)
		"chamane":
			_forest_add(card, 2, 2)
		"m_rat":
			for i in Cards.targets(card.stars):
				if _invoke("main") == null:
					break
		"n_dryade":
			_forest_add(card, 0, 4)
		"b_corbeau", "feu_follet":
			for i in m:
				_invoke(card.id)
		"m_fossoyeur":
			for i in m:
				_add(random_card("mort|rale"))
		"k_boulon":
			# Jamais un autre Boulon : ils s'appelleraient sans fin.
			var small := Cards.minions(1, 1, ["meca"], false).filter(func(id: String) -> bool: return id != "k_boulon" and not id in removed)
			if not small.is_empty():
				for i in Cards.mult(card.stars, card.id):
					_add(small[rng.randi() % small.size()])
		"k_assembleur":
			for i in m:
				_add(random_card("meca|"))
		"k_reacteur":
			for i in m:
				_add(random_card("spell|"))
			add_power(m, m)
		"photocopieuse":
			var others := minions_on_board().filter(func(c: CardInst) -> bool: return not c.id in ["photocopieuse", "heraut"])
			for i in (0 if others.is_empty() else m):
				_add(_rnd(others).id)
		"ours_alpha":
			for i in m:
				_add(random_card("bete|"))
		"grimoire":
			for i in m:
				_add(random_card("spell|"))
		"w_invocatrice":
			for i in m:
				_add(random_card("sorcier|cri"))
		"genie":
			for i in m:
				_offer("wish", Bonuses.WISHES.keys())
		"w_enchanteresse":
			_give_all(minions_on_board(), card, 3, 3, card)
		"marchande":
			gold += m
		"x_maitre_armes":
			add_power(m, 0)
		"w_alchimiste":
			add_power(0, m)
		"x_crieur":
			add_power(m, m)
		"x_medium":
			for i in m:
				_add(random_card("|rale"))
		"x_eclaireur":
			# Une seule fois par carte, même renvoyée en main puis reposée.
			if card.memo == 0:
				card.memo = 1
				_gold_max(1)
		"x_collectionneuse":
			for i in m:
				discover(mini(level + 1, 8))


## Rat Pestiféré : l'effet « À sa mort » se joue tout de suite, et tout ce qu'il donne reste.
func _rattle(t: CardInst) -> void:
	var sim := _new_sim()
	sim.rattle(board, t.uid)
	_collect(sim)
	for u: CardInst in sim.sides[0]:
		var mine: CardInst = null
		for c in minions_on_board():
			if c.uid == u.uid:
				mine = c
		if mine:
			mine.shields = maxi(mine.shields, u.shields)
			mine.lives = maxi(mine.lives, u.lives - mine.temp_lives)
		else:
			var fresh := u.battle_copy(0, 0)
			fresh.uid = CardInst.fresh_uid()
			fresh.made = true
			_settle_in(fresh, true)




# --- Fusions --------------------------------------------------------------------------------

## Un serviteur gagne des niveaux de fusion. Les Humains font monter l'Entraînement et le reçoivent,
## et 50 % de plus en évoluant aux niveaux 5 et 10.
func _level_up(c: CardInst, n: int, chain := true) -> void:
	n = mini(n, Cards.max_stars(c.id) - c.stars)
	if n <= 0:
		return
	# Championne : un niveau de plus (2 au niveau 5, 3 au niveau 10), sans relancer son effet.
	if chain and c.genre() == "humain":
		for s in minions_on_board():
			if s.id == "h_championne" and s != c:
				n += 1 + int(s.stars >= 5) + int(s.stars >= 10)
		n = mini(n, Cards.max_stars(c.id) - c.stars)
	for i in n:
		c.stars += 1
		if c.eternal:
			c.add_lives()
		if c.id == "h_capitaine" and c.stars == 5:
			_life(c)
		if c.genre() == "humain":
			drill += Cards.DRILL_STEP
			c.buff(drill, drill)
			if c.stars == 5 or c.stars == 10:
				c.buff(ceili(c.atk * 0.5), ceili(c.max_hp * 0.5))
			if Cards.EVOLUTIONS.has(c.id) and (c.stars == 5 or c.stars == 10):
				toast.emit("Évolution : %s !" % c.title(), true)
		if Cards.is_tree(c.id):
			var step := Cards.tree_mult(c.stars, c.id) - Cards.tree_mult(c.stars - 1, c.id)
			c.buff(forest_atk * step, forest_hp * step)
	fx.emit(c.uid, "fusion")
	for s in minions_on_board():
		if s.id == "megastattam":
			_give_all(minions_on_board(), s, 3 * n, 3 * n)
		elif s.id == "x_investisseur":
			_invest(s, n)


## Investisseur : +1 or maximum toutes les 3 fusions, une fois par tour. Les fusions de trop
## rechargent le compteur jusqu'à 2 sur 3. memo : 10 × dernier tour payé + charges.
func _invest(c: CardInst, n: int) -> void:
	var paid := floori(c.memo / 10.0)
	var charges := c.memo % 10 + n
	if charges >= 3 and paid != turn:
		charges -= 3
		paid = turn
		_gold_max(1)
		fx.emit(c.uid, "buff")
	c.memo = paid * 10 + mini(charges, 2)


## Une copie de niveau 1 rejoint l'exemplaire déjà fusionné ; trois copies de niveau 1 fusionnent.
## `quiet` : une copie invoquée ne redéclenche pas « Une fois posé », sinon le Corbeau s'invoquerait sans fin.
func _check_fusion(fresh: CardInst = null, quiet := false) -> void:
	if _fusions_held:
		return
	# La carte posée a pu fusionner pendant son propre effet.
	if fresh and not fresh in board and not fresh in hand:
		fresh = null
	if fresh:
		var host := _host_for(fresh)
		if host:
			_absorb(host, fresh, quiet)
			return
	var trio := _trio()
	if not trio.is_empty():
		_fuse(trio)
		_check_fusion()


## Exemplaire déjà fusionné que cette copie de niveau 1 peut rejoindre, le plus haut d'abord.
func _host_for(copy: CardInst) -> CardInst:
	if copy.is_spell() or copy.stars != 1 or not Cards.can_fuse(copy.id):
		return null
	var host: CardInst = null
	for c: CardInst in minions_on_board() + hand:
		if c != copy and c.id == copy.id and c.stars >= 2 and c.can_level() and (host == null or c.stars > host.stars):
			host = c
	return host


## Trois copies de niveau 1 de la même carte, ou rien.
func _trio() -> Array:
	var groups := {}
	for c: CardInst in minions_on_board() + hand:
		if c.is_spell() or c.stars != 1 or not Cards.can_fuse(c.id):
			continue
		if not groups.has(c.id):
			groups[c.id] = []
		groups[c.id].append(c)
		if groups[c.id].size() == 3:
			return groups[c.id]
	return []


## Vrai du lancement du combat au début du tour suivant : une carte reçue en fin de tour ne doit
## pas retirer du plateau les serviteurs qui vont se battre, et la taverne montre ensuite ces
## fusions une par une.
var _fusions_held := false


func fusions_waiting() -> bool:
	return _fusions_held and (not _trio().is_empty() or (hand + minions_on_board()).any(func(c: CardInst) -> bool: return _host_for(c) != null))


## Fait une seule des fusions en attente. Faux s'il n'y en a plus.
func fuse_next() -> bool:
	for c: CardInst in hand + minions_on_board():
		var host := _host_for(c)
		if host:
			_absorb(host, c, c in board)
			return true
	var trio := _trio()
	if trio.is_empty():
		return false
	_fuse(trio)
	return true


## Fait d'un coup toutes les fusions encore en attente.
func release_fusions() -> void:
	if not _fusions_held:
		return
	while fuse_next():
		pass
	_fusions_held = false


func _take(c: CardInst) -> void:
	hand.erase(c)
	var i := board.find(c)
	if i >= 0:
		board[i] = null


func _absorb(host: CardInst, copy: CardInst, quiet := false) -> void:
	var twice := _lucky_fusion()
	_take(copy)
	var f := _forest_part(copy)
	host.buff(copy.atk - f.x, copy.max_hp - f.y)
	_inherit(host, copy)
	_level_up(host, 1)
	fused.emit([copy.uid], host.uid)
	Sfx.play("fusion")
	toast.emit("%s passe niveau %d !" % [host.title(), host.stars], true)
	if twice:
		_double_fusion(host)
	if not quiet and host in board and "cri" in Cards.tags(host.id):
		_battlecry(host, _cry_times(host))


## Ce qu'une carte garde de celles qu'elle absorbe : charges, Cible, Loups et compteurs.
func _inherit(c: CardInst, from: CardInst) -> void:
	c.shields = maxi(c.shields, from.shields)
	c.lives = maxi(c.lives, from.lives)
	c.temp_lives = maxi(c.temp_lives, from.temp_lives)
	c.eternal = c.eternal or from.eternal
	c.taunt = c.taunt or from.taunt
	c.wolves += from.wolves
	c.trees += from.trees
	c.recruits += from.recruits
	c.memo = maxi(c.memo, from.memo)


## Part de Forêt d'un Arbre : elle ne s'additionne pas quand deux Arbres fusionnent,
## sinon chaque copie apporterait toute la Forêt.
func _forest_part(c: CardInst) -> Vector2i:
	if not Cards.is_tree(c.id):
		return Vector2i.ZERO
	var k := Cards.tree_mult(c.stars, c.id)
	return Vector2i(mini(forest_atk * k, maxi(0, c.atk - 1)), mini(forest_hp * k, maxi(0, c.max_hp - 1)))


func _fuse(trio: Array) -> void:
	var twice := _lucky_fusion()
	var c := CardInst.make(trio[0].id)
	# Une seule copie achetée suffit pour que la fusion garde son plein prix.
	c.made = trio.all(func(t: CardInst) -> bool: return t.made)
	c.atk = 0
	c.hp = 0
	c.max_hp = 0
	for t: CardInst in trio:
		var f := _forest_part(t)
		c.buff(t.atk - f.x, t.max_hp - f.y)
		_inherit(c, t)
		_take(t)
	if Cards.is_tree(c.id):
		c.buff(forest_atk * Cards.tree_mult(1, c.id), forest_hp * Cards.tree_mult(1, c.id))
	hand.append(c)
	_level_up(c, 1)
	fused.emit(trio.map(func(t: CardInst) -> int: return t.uid), c.uid)
	gold += 3
	Sfx.play("fusion")
	toast.emit("Fusion : %s ! +3 or" % c.title(), true)
	if twice:
		_double_fusion(c)


# --- Sorts et pouvoir du héros --------------------------------------------------------------

func spell_targets(spell: CardInst) -> Array[CardInst]:
	var k := Cards.target_kind(spell.id)
	var all := minions_on_board()
	# La Métamorphose vise aussi les serviteurs à vendre.
	if spell.id == "s_metamorphose":
		for c: CardInst in shop:
			if c != null and not c.is_spell():
				all.append(c)
	# Héritage : sans autre serviteur, les stats seraient perdues.
	if spell.id in ["s_heritage", "b_os"] and all.size() < 2:
		return []
	# Un niveau de fusion serait perdu sur une carte déjà au maximum.
	if spell.id in ["t_exo", "s_fusion"]:
		all = all.filter(func(c: CardInst) -> bool: return c.can_level())
	return all.filter(func(c: CardInst) -> bool:
		return k == "any" or (k == "arbre" and c.id == "arbre") or c.genre() == k)


func cast(card: CardInst, target: CardInst = null) -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	if not card.is_spell() or not card in hand:
		return false
	if Cards.needs_target(card.id) and (target == null or not target in spell_targets(card)):
		var k := Cards.target_kind(card.id)
		if card.id in ["s_heritage", "b_os"] and minions_on_board().size() < 2:
			return _fail("Il faut au moins 2 serviteurs sur le plateau")
		return _fail("Choisissez un de vos serviteurs" if k == "any" else "Choisissez un de vos %s" % (Sets.LIST[k]["name"] if Sets.LIST.has(k) else "Arbres"))
	hand.erase(card)
	Sfx.play("spell")
	var tech := card.genre() == "humain"
	var more := {} if card.id in ONCE else _spell_repeats(card, target)
	var times := 1
	for id: String in more:
		times += more[id]
	if more.has("w_echo"):
		echo = 0
	if times > 1:
		# On dit toujours pourquoi un sort est lancé plusieurs fois.
		toast.emit("%s ×%d : %s" % [card.title(), times, ", ".join(more.keys().map(Cards.card_name))], true)
		for c in minions_on_board():
			if more.has(c.id):
				fx.emit(c.uid, "repeat%d" % mini(times, 3))
	for i in times:
		_spell(card, target)
	spells_turn += 1
	last_spell = card.id
	if tech:
		tech_turn += 1
		tech_total += 1
	for c in minions_on_board():
		match c.id:
			"naga", "w_apprentie":
				c.memo += 1
				if c.memo % 5 == 0:
					_give(c, c, int(c.id == "naga"), 1)
			"w_archonte":
				_give(c, c, 6, 6)
			"w_runiste":
				if target != null and target in board:
					_give(target, c, 3, 3)
			"poseidon":
				c.memo += 1
				if c.memo % 5 == 0:
					_give_all(minions_on_board(), c, 1, 1)
			"chene":
				c.memo += 1
				if c.memo % 4 == 0:
					var grow := Cards.amount(c.id, 1, c.stars)
					add_forest(grow, grow)
			"jason":
				if tech:
					_give(c, c, 4, 4)
	_check_fusion()
	changed.emit()
	return true


## Sorts toujours lancés une seule fois : niveaux de fusion, Métamorphose et Héritage.
const ONCE := ["t_exo", "s_fusion", "s_metamorphose", "s_heritage", "b_os"]


## Ce qui relance ce sort : {carte: nombre de fois en plus}.
func _spell_repeats(card: CardInst, target: CardInst) -> Dictionary:
	var out := {"w_echo": echo}
	if card.genre() == "humain":
		for c in minions_on_board():
			if c.id == "paladin":
				out["paladin"] = maxi(out.get("paladin", 0), 1 + int(c.stars >= 5) + int(c.stars >= 10))
	if "{" in Cards.SPELLS[card.id][4]:
		out["w_archimage"] = _aura("w_archimage")
	out["w_sorciere"] = _first_spells("w_sorciere", 1)
	out["sp_merlin"] = _first_spells("sp_merlin", 3)
	for id: String in out.keys():
		if out[id] <= 0:
			out.erase(id)
	return out


## Sorcière et Merlin : 1 effet de plus sur les premiers sorts de chaque tour.
func _first_spells(id: String, base: int) -> int:
	for c in minions_on_board():
		if c.id == id and spells_turn < Cards.amount(id, base, c.stars):
			return 1
	return 0


func _spell(card: CardInst, t: CardInst) -> void:
	if SET_SPELLS.has(card.id):
		var sp: Array = SET_SPELLS[card.id]
		if sp[1] == "add":
			for i in (sp[2] if sp.size() > 2 else 1):
				_add(random_card(sp[0] + "|"))
		else:
			for i in 2:
				var id := random_card(sp[0] + "|")
				if _invoke(id) == null:
					_add(id)
		return
	match card.id:
		# Technologie
		"t_lame": _give_all(minions_on_board(), card, 3, 0)
		"t_gilet": _give_all(minions_on_board(), card, 0, 3)
		"t_recrutement": _add(random_card("humain|"))
		"t_exo":
			var up: CardInst = _rnd(minions_on_board().filter(func(c: CardInst) -> bool: return c.can_level()))
			if up:
				_level_up(up, 1)
				toast.emit("Exosquelette : %s gagne 1 niveau de fusion" % up.title(), true)
		"t_drone": _give_all(minions_on_board(), card, 2, 2)
		"t_clonage":
			_add(t.id)
			for i in 2:
				seeds.append([turn + 1 + i, 1, "id:" + t.id])
		"t_super":
			_give(t, card, 6, 6)
			_shield_up(t)
		"t_omega":
			var extra := floori(tech_total / 5.0)
			for c in minions_on_board():
				_give(c, card, 3, 3)
				_buff(c, extra, extra)
		# Bêtes
		"b_os": _devour(t)
		"k_huile": _add(random_card(t.genre() + "|" if t.genre() != "" else "neutre"))
		"b_traque":
			t.temp_lives = 1
			fx.emit(t.uid, "buff")
		"b_oeuf": _add(random_card("bete|"))
		"b_instinct":
			_give(t, card, 2, 2)
			var n := floori(int(tally["allies"]) / 4.0)
			_buff(t, n, n)
		"b_rage", "s_buff_double": add_power(3, 3)
		"b_sang": _buff(t, last_beasts + power_atk, last_beasts + power_hp)
		"b_cri_chef": chief = true
		"b_jungle": jungle += 1
		# Nature
		"n_engrais": _forest_add(card, 1, 1)
		"n_graine_s":
			var loot := shop.filter(func(c: CardInst) -> bool: return c != null and not c.is_spell())
			loot.shuffle()
			for c: CardInst in loot.slice(0, 2):
				shop[shop.find(c)] = null
				_add(c.id)
		"s_botanique": _add("arbre")
		"n_rosee": gold += 3
		"n_seve": _add(random_card("nature|"))
		"n_pousse": sprout = true
		"n_pluies":
			var n := nature_turn
			add_forest(n, n)
		"n_reboise":
			for i in BOARD:
				if board[i] == null:
					_invoke("arbre")
		# Morts-vivants
		"m_offrande":
			_life(t)
		"m_profanation": profane += 1
		"m_fosse": seeds.append([turn + 2, 3, "spell|"])
		"m_exhume":
			_discover(_pool_of("mort"))
		"m_reveil": awakening += 1
		"m_souffle": t.extra_rale += 1
		"m_linceul":
			_life_random(1)
		"m_rituel": add_plague(2, 2)
		"m_festin":
			for id: String in last_fallen:
				_add(id)
			last_fallen = []
		"m_nuit":
			t.eternal = true
			_life(t)
		# Mécas
		"k_piece", "s_bouclier": _shield_up(t)
		"k_plan": _add(random_card("meca|"))
		"k_blindage":
			t.taunt = true
			_shield_up(t)
		"k_court": t.extra_rale += 2
		"k_chaine":
			for i in 2:
				_give_all(minions_on_board(), card, 4, 4)
		"k_surcharge":
			for i in 3:
				_give_all(minions_on_board(), card, 3, 3)
		"k_reacteur_s":
			for i in HAND - hand.size():
				_add(random_card("meca|"))
		# Sorciers
		"w_etincelle": _give(t, card, 2, 2)
		"w_inversion":
			_give(t, card, 2, 2)
			_buff(t, spells_turn, spells_turn)
		"w_pacte": _give(t, card, 4, 4)
		"w_echo": echo += 1
		"w_pluie": _give_all(minions_on_board(), card, 2, 2)
		"w_transmut": mirror += 1
		"w_sacrifice":
			if t in board:
				var best := _best(minions_on_board().filter(func(c: CardInst) -> bool: return c != t))
				board[board.find(t)] = null
				if best:
					_buff(best, t.atk, t.max_hp)
		"w_rituel", "x_ordre": add_power(2, 2)
		# Neutres
		"s_canard": gold += 2
		"s_pluie_or":
			gold_bonus += 3
			toast.emit("+3 or maximum", true)
		"s_benediction": _give(t, card, 1, 1)
		"s_fortification":
			t.taunt = true
			_give(t, card, 3, 3)
		"s_frappe": _give(t, card, 5, 5)
		"s_nain":
			gold_bonus += 1
			toast.emit("+1 or maximum", true)
		"s_buff_vie": add_power(0, 1)
		"s_buff_degats": add_power(1, 0)
		"x_provoc":
			t.taunt = true
			_give(t, card, 0, 2)
		"s_resurrection": _life(t)
		"s_speciale": _add(random_card("special"))
		"s_grimoire":
			for i in 3:
				_add(_random_spell(3))
		"s_metamorphose": _morph(t)
		"s_heritage": _devour(t)
		"s_imprimante": _add(t.id)
		"s_maitres": _offer("discover", ["brann", "titus", "x_horloger"])
		"s_fusion":
			_level_up(t, 1)
		"s_sabbat":
			shop = []
			shop_spell = null
			for i in 7:
				var s := CardInst.make(_random_spell(6))
				s.cost = 1
				shop.append(s)
		"s_temple":
			if level < 8:
				_set_level(8)
				_roll_shop()
				toast.emit("Shop légendaire : niveau 8 !", true)


## `into` : la carte voulue, ou "" pour une au hasard du niveau au-dessus.
func _morph(target: CardInst, into := "") -> void:
	var at_shop := shop.find(target)
	var at_hand := hand.find(target)
	if not target in board and at_shop < 0 and at_hand < 0:
		return
	var t := mini(Cards.tier(target.id) + 1, 8)
	var fresh := _new_card(into if into != "" else _rnd(_pool(t, t)))
	var base: Array = Cards.row(target.id)
	fresh.buff(target.atk - int(base[1]), target.max_hp - int(base[2]))
	fresh.atk = maxi(0, fresh.atk)
	fresh.max_hp = maxi(1, fresh.max_hp)
	fresh.hp = fresh.max_hp
	fresh.stars = mini(target.stars, Cards.max_stars(fresh.id))
	_inherit(fresh, target)
	fresh.made = target.made
	fresh.memo = 0
	if at_shop >= 0:
		shop[at_shop] = fresh
		_price_shop()
	elif at_hand >= 0:
		hand[at_hand] = fresh
	else:
		board[board.find(target)] = fresh
	fx.emit(fresh.uid, "fusion")


func power_text() -> String:
	return Heroes.text(hero, turn)


## Pouvoirs qui agissent tout seuls au début du tour. Raph attend le premier serviteur posé.
func _auto_power() -> void:
	if power_used or mode == "" or not Heroes.is_auto(hero):
		return
	match hero:
		"raph":
			var all := minions_on_board()
			if all.is_empty():
				return
			var c: CardInst = _rnd(all)
			_buff(c, turn, turn)
			toast.emit("Galvaniser : %s gagne +%d/+%d" % [c.title(), turn, turn], true)
		"djinn":
			add_power(1, 1)
			if turn % 2 == 0:
				add_power(1, 1)
		"gingerina":
			if turn % 2 == 1:
				_add(_random_spell(mini(level, 6)))
		"shen":
			if turn % 3 == 0:
				var ids := []
				for c in minions_on_board():
					if not c.id in ids and not Cards.is_token(c.id):
						ids.append(c.id)
				ids.shuffle()
				if not ids.is_empty():
					_offer("discover", ids.slice(0, 2))
	power_used = true


func can_power() -> bool:
	return not blocked and not Heroes.is_auto(hero) and not power_used and gold >= int(Heroes.LIST[hero]["cost"])


func use_power() -> bool:
	_settle()
	if blocked:
		return _fail("Vous ne pouvez rien jouer ce tour-ci")
	if Heroes.is_auto(hero):
		return _fail("Ce pouvoir agit tout seul")
	if power_used:
		return _fail("Pouvoir déjà utilisé ce tour-ci")
	var price: int = Heroes.LIST[hero]["cost"]
	if gold < price:
		return _fail("Pas assez d'or")
	var all := minions_on_board()
	if hero in ["sylva", "tek", "morgane", "mortis"]:
		if all.is_empty():
			return _fail("Aucun serviteur sur le plateau")
		match hero:
			"sylva":
				for c in all:
					_buff(c, 0, turn)
			"morgane":
				for c in all:
					_buff(c, turn, 0)
			"tek":
				var open := all.filter(func(c: CardInst) -> bool: return not c.shield)
				all = open if not open.is_empty() else all.filter(func(c: CardInst) -> bool: return c.stacks_shields() and c.can_gain_shield())
				if all.is_empty():
					return _fail("Tous vos serviteurs ont un Bouclier")
				_shield_up(_rnd(all))
			"mortis":
				var bare := all.filter(func(c: CardInst) -> bool: return not c.reborn)
				all = bare if not bare.is_empty() else all.filter(func(c: CardInst) -> bool: return c.can_gain_life())
				if all.is_empty():
					return _fail("Tous vos serviteurs ont Renaissance")
				var c: CardInst = _rnd(all)
				_life(c)
	elif hero == "lucky":
		gold += rng.randi() % 3
	else:
		if hand.size() >= HAND:
			return _fail("Votre main est pleine")
		match hero:
			"sultan":
				var t := mini(level + 1, 8)
				_add(_rnd(_pool(t, t)))
			"vlady": _add("ours")
			"mira": _add(_rnd(Cards.minions(mini(level, 8), mini(level, 8))))
	_spend(price)
	power_used = true
	Sfx.play("power")
	changed.emit()
	return true


# --- Choix (bonus de tour, souhaits du Génie, Découvertes) ----------------------------------

## Découverte : deux serviteurs d'un niveau sont proposés, le joueur en garde un.
func discover(t: int) -> void:
	_discover(_pool(t, t))


## Découverte d'un sort, de votre niveau de taverne ou moins.
func _discover_spell() -> void:
	_discover(Cards.spells(level, sets).filter(func(id: String) -> bool: return not id in removed))


func _discover(pool: Array) -> void:
	pool = pool.filter(func(id: String) -> bool: return not id in Cards.MAKERS and not id.begins_with("x_decouv"))
	pool.shuffle()
	if pool.size() >= 1:
		_offer("discover", pool.slice(0, 2))


## Serviteurs d'un set, de votre niveau de taverne ou moins.
func _pool_of(set_id: String) -> Array:
	return Cards.minions(1, mini(level, 8), [set_id], false).filter(func(id: String) -> bool: return not id in removed)


func _offer(kind: String, options: Array) -> void:
	choices.append({"kind": kind, "options": options})
	choice_needed.emit()


func choose(id: String) -> void:
	if choices.is_empty() or not id in choices[0]["options"]:
		return
	var kind: String = choices.pop_front()["kind"]
	if kind == "discover":
		_add(id)
		Sfx.play("buy")
		save()
		changed.emit()
		if not choices.is_empty():
			choice_needed.emit()
		return
	picks.append(id)
	if Bonuses.LIST.has(id) or Bonuses.WISHES.has(id):
		perks.append(id)
	var all := minions_on_board()
	match id:
		"spell_atk": add_power(1, 0)
		"spell_hp": add_power(0, 1)
		"tavern_up": upgrade_cost = maxi(0, upgrade_cost - 2)
		"sell": sell_bonus += 1
		"gift":
			var mine := (all + hand).filter(func(c: CardInst) -> bool: return not c.is_spell() and not Cards.is_token(c.id)).map(func(c: CardInst) -> String: return c.id)
			for i in 3:
				_add(_rnd(_pool(1, level) if mine.is_empty() else mine))
		"w_gold": gold += 7
		"w_cap": gold_bonus += 1
		"ev_card":
			gold -= 1
			_add(_rnd(_pool(mini(level + 1, 8), mini(level + 1, 8))))
		"ev_spells":
			gold -= 1
			for i in 2:
				_add(_random_spell(mini(level, 6)))
		"ev_barrel": gold += 3
		"ev_wait": seeds.append([turn + 4, 10, "gold"])
		"ev_blood": blocked = true
		"ev_pray": add_power(3, 3)
		"ev_chest": boons[id] = int(boons.get(id, 0)) + 5
		"ev_bag":
			_boon(id)
			boons[id] = int(boons.get(id, 0)) + 2
		"ev_relic":
			_boon(id)
			boons[id] = int(boons.get(id, 0)) + 2
		"ev_heal": hp = mini(max_hearts, hp + 1)
		"ev_train": perks.append(id)
		"ev_forge":
			if not id in perks:
				forge_turn = turn
			perks.append(id)
			_forge()
		"ev_bet": _discover(Cards.specials(sets))
		"ev_twin":
			for i in 3:
				_add(_random_spell(mini(level, 6)))
		"ev_safe":
			for i in 2:
				_add(random_card("special"))
		"w_card":
			for i in 2:
				_discover(Cards.specials(sets))
	Sfx.play("power")
	save()
	changed.emit()
	if not choices.is_empty():
		choice_needed.emit()


## Choix encore actifs, sans doublon : [[code, ce qu'il en reste], ...].
func active_picks() -> Array:
	var out := []
	for id: String in picks + boons.keys():
		if out.any(func(a: Array) -> bool: return a[0] == id):
			continue
		var left := ""
		if boons.has(id):
			left = "Encore %d %s%s" % [boons[id], "combat" if id == "ev_chest" else "tour", "s" if boons[id] > 1 else ""]
		elif id in ["ev_wait", "ev_safe"]:
			var kind := "gold" if id == "ev_wait" else "special"
			var due := seeds.filter(func(s: Array) -> bool: return s.size() > 2 and s[2] == kind).map(func(s: Array) -> String: return str(int(s[0])))
			if due.is_empty():
				continue
			left = "Arrive au tour " + " et ".join(due)
		elif id == "ev_blood":
			if not blocked:
				continue
			left = "Ce tour-ci"
		elif id in Bonuses.INSTANT or id in Events.TIMED:
			continue
		else:
			var n := picks.count(id)
			left = "Toute la partie" + (" · choisi %d fois" % n if n > 1 else "")
		out.append([id, left])
	return out


## Cadeau de début de tour d'une rencontre qui dure.
func _boon(id: String) -> void:
	match id:
		"ev_bag":
			var ids := minions_on_board().map(func(c: CardInst) -> String: return c.id).filter(func(s: String) -> bool: return not Cards.is_token(s))
			if not ids.is_empty():
				_add(_rnd(ids))
		"ev_relic": _add(_rnd(_pool(level, level)))


## Réparer l'armure : un serviteur au hasard invoquera un niveau 1 de plus à sa mort.
func _forge() -> void:
	var c: CardInst = _rnd(minions_on_board())
	if c:
		c.recruits += 1
		fx.emit(c.uid, "buff")
		toast.emit("%s gagne « À sa mort : invoque un serviteur de niveau 1 »" % c.title(), true)


## Donner son sang : plateau et main se changent en serviteurs de ce niveau, tous différents si possible.
func _transform_all(t: int) -> void:
	var left := []
	for c: CardInst in minions_on_board() + hand.filter(func(h: CardInst) -> bool: return not h.is_spell()):
		if left.is_empty():
			left = _pool(t, t)
		var id: String = _rnd(left)
		left.erase(id)
		_morph(c, id)
	toast.emit("Le sang a parlé : tous vos serviteurs ont changé", true)


## Rencontre de campagne ou de Marathon, tirée sans répétition. Les choix impossibles ne sont pas proposés.
func _encounter(index: int) -> void:
	var order := RandomNumberGenerator.new()
	order.seed = run_seed
	var ids := Events.LIST.keys()
	for i in range(ids.size() - 1, 0, -1):
		var j := order.randi() % (i + 1)
		var t: String = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	var id: String = ids[index % ids.size()]
	var options: Array = Events.LIST[id]["options"].filter(_possible)
	if options.is_empty():
		options = ["ev_safe"]
	_offer(id, options)


func _possible(option: String) -> bool:
	match option:
		"ev_card": return gold >= 1
		"ev_spells": return gold >= 1
		"ev_blood": return not minions_on_board().is_empty()
		"ev_heal": return hp < max_hearts
		"ev_train", "ev_forge", "ev_bag": return not minions_on_board().is_empty()
	return true


# --- Enchaînement des tours -----------------------------------------------------------------

## Fin du tour : ces effets se déclenchent quand le combat est lancé (Horloger : 2 ou 3 fois).
## Les effets de fin de tour, dans l'ordre : [[uid de la carte ou -1, effet à appeler]].
func _endings() -> Array:
	var out := []
	var times := _repeat("x_horloger")
	for c in minions_on_board():
		if "fin" in Cards.tags(c.id):
			out.append([c.uid, func() -> void:
				for i in times:
					_finale(c)])
	if not out.is_empty():
		_show_repeat("x_horloger", times)
	# Fortification Générale : un de ces effets au hasard joue une fois de plus.
	for i in perks.count("all_hp"):
		out.append([-1, func() -> void:
			var lucky: CardInst = _rnd(minions_on_board().filter(func(c: CardInst) -> bool: return "fin" in Cards.tags(c.id)))
			if lucky:
				fx.emit(lucky.uid, "repeat2")
				_finale(lucky)])
	if "w_buff" in perks and not minions_on_board().is_empty():
		out.append([-1, func() -> void:
			for c in minions_on_board():
				var n := 5 * perks.count("w_buff")
				_buff(c, n, n)])
	return out


func end_of_turn() -> void:
	_settle()
	for step: Array in _endings():
		step[1].call()
	changed.emit()


## Vrai entre l'appui sur Combat et le combat : la taverne joue elle-même les effets de fin de tour.
## Rien n'est sauvegardé pendant ce temps, pour ne jamais les jouer deux fois.
var closing := false


## La taverne appelle chaque effet renvoyé, puis fight() ne les rejoue pas.
func start_closing() -> Array:
	_settle()
	closing = true
	_fusions_held = true
	return _endings()


## Messages des gains d'un combat déjà calculé, gardés pour sa fin.
var holding := false
var held_toasts: Array = []


func _finale(c: CardInst) -> void:
	var m := Cards.mult(c.stars, c.id)
	match c.id:
		"h_sentinelle":
			for a: CardInst in minions_on_board().slice(0, 4 if c.stars >= 5 else 2):
				_give(a, c, 1, 1)
				_buff(a, c.memo, c.memo)
			if c.stars >= 10:
				c.memo += 1
		"h_instructeur":
			for i in m:
				_add("h_renforts")
		"m_reine":
			add_plague(m, m)
		"w_dame":
			var k := Cards.amount(c.id, 1, c.stars)
			_buff(c, power_atk * k, power_hp * k)
		"b_chef":
			for i in m:
				_add(random_card("spell|"))
		"n_jardinier":
			var n := mini(minions_on_board().filter(func(a: CardInst) -> bool: return a.id == "arbre").size(), 3)
			for i in n:
				_forest_add(c, 1, 1)
		"m_goule":
			for i in m:
				_add(random_card("up"))
		"lion":
			_life_random(m)
		"bonzai":
			_forest_add(c, 1, 1)
		"k_grue":
			for i in Cards.repeats(c.id, c.stars):
				_give_all(minions_on_board().filter(func(a: CardInst) -> bool: return a.shield), c, 1, 1)
		"w_temps":
			_give_all(minions_on_board(), c, 1 + spells_turn, 1 + spells_turn)
		"x_aubergiste", "sp_maitre":
			for i in m:
				_add(random_card("special"))
		"x_menestrel":
			for i in Cards.amount(c.id, 1, c.stars):
				_add(random_card("|cri"))
		"x_dragon_or":
			var lucky: CardInst = _rnd(minions_on_board())
			if lucky:
				lucky.wolves += m
				fx.emit(lucky.uid, "buff")
		"chope":
			var others := minions_on_board().filter(func(a: CardInst) -> bool: return a != c)
			var gift := Vector2i(4, 4) if c.stars >= 10 else Vector2i(2, 2) if c.stars >= 5 else Vector2i(0, 1)
			for i in others.size() if c.stars >= 10 else mini(4 if c.stars >= 5 else 2, others.size()):
				var lucky: CardInst = _rnd(others)
				others.erase(lucky)
				_give(lucky, c, gift.x, gift.y)
		"moine":
			for i in 1 + int(c.stars >= 5) + int(c.stars >= 10):
				_give_all(minions_on_board(), c, 1, 1)
		"h_scientifique":
			for i in 1 + int(c.stars >= 5):
				_add(random_card("spell|humain"))
			if c.stars >= 10:
				add_power(1, 1)
		"k_usine":
			_give_all(minions_on_board(), c, 1, 1)
			_give_all(minions_on_board().filter(func(a: CardInst) -> bool: return a.shield), c, 1, 1)
		"x_tresorier":
			if treasure_turn != turn:
				treasure_turn = turn
				_gold_max(1)
		"b_berger":
			for i in m:
				_add(random_card("bete|"))
		"b_hurleur":
			if last_dead > 0:
				# Sans la Puissance.
				for a in minions_on_board():
					_buff(a, last_dead, last_dead)
		"n_druide_lune":
			for i in m:
				_add(random_card("nature|"))
		"m_croque":
			var others := minions_on_board().filter(func(a: CardInst) -> bool: return a != c)
			for i in (0 if others.is_empty() else Cards.amount(c.id, 1, c.stars)):
				_add(_rnd(others).id)
		"m_glas":
			_give_all(minions_on_board(), c, 1 + last_dead, 1 + last_dead)
		"k_soudeur":
			var open := minions_on_board().filter(func(a: CardInst) -> bool: return (not a.shield or a.stacks_shields()) and a.can_gain_shield())
			if not open.is_empty():
				_shield_up(_rnd(open))
		"k_generateur":
			var lucky: CardInst = _rnd(_kin("meca").filter(func(a: CardInst) -> bool: return a.can_gain_shield()))
			_shield_up(lucky)
			for a in _kin("meca"):
				_buff(a, a.shields * (m + c.memo), a.shields * (m + c.memo))
			c.memo += 1
		"k_turbine":
			for i in m:
				# Les copies peuvent fusionner et quitter le plateau pendant la boucle.
				var mecas := _kin("meca")
				_add(c.id if mecas.is_empty() else _rnd(mecas).id)
			add_power(1, 1)
		"w_astrologue":
			add_power(m, m)
		"w_sablier":
			add_power(m, m)
			if spells_turn >= 2:
				add_power(m, m)
		"x_veilleur":
			c.memo += 1
			if c.memo % 3 == 0:
				_gold_max(m)
		"x_tavernier":
			add_power(0, Cards.amount(c.id, 2, c.stars))
		"x_contrebandier":
			add_power(3 * m, 3 * m)


## Calcule le combat du tour. L'écran de combat rejoue sim.events puis appelle end_combat().
func fight(enemies: Array[CardInst] = enemy_team()) -> CombatSim:
	_fusions_held = true
	if not closing:
		end_of_turn()
	closing = false
	# S'entraîner : un effet « À sa mort » au hasard joue une fois de plus pendant ce combat.
	for i in perks.count("ev_train"):
		var lucky: CardInst = _rnd(minions_on_board().filter(func(c: CardInst) -> bool: return c.has_rale()))
		if lucky:
			lucky.extra_rale += 1
	var sim := _new_sim()
	sim.chief = chief
	sim.rite = rite
	sim.profane = profane
	sim.awakening = awakening
	sim.mirror = mirror
	sim.sprout = sprout
	last_outcome = sim.run(board, enemies, rng.randi() % 1000000000)
	last_sim = sim
	holding = true
	_keep_gains(sim)
	holding = false
	return sim


func _new_sim() -> CombatSim:
	var sim := CombatSim.new()
	sim.synergies = synergies()
	sim.power = Vector2i(power_atk, power_hp)
	sim.blade = hero == "kaito"
	sim.plague = plague
	sim.plague_hp = plague_hp
	sim.drill = drill
	sim.forest = Vector2i(forest_atk, forest_hp)
	sim.jungle = jungle
	sim.tier = level
	sim.sets = sets
	sim.tally = tally.duplicate()
	sim.tally["spent"] = spent
	sim.tally["spells"] = spells_turn
	return sim


## Après un combat : ses gains restent, et les effets « au prochain combat » s'arrêtent.
func _keep_gains(sim: CombatSim) -> void:
	_collect(sim)
	chief = false
	rite = 0
	profane = 0
	awakening = 0
	mirror = 0
	sprout = false
	last_beasts = sim.beast_deaths
	last_dead = sim.ally_deaths
	last_fallen = sim.fallen_undead.slice(maxi(0, sim.fallen_undead.size() - 2))
	for c in minions_on_board():
		c.extra_rale = 0
		c.temp_lives = 0


## Tout ce qui a été gagné reste : stats, fusions, Fléau, Forêt, Puissance, cartes et or.
func _collect(sim: CombatSim) -> void:
	for c in minions_on_board():
		c.memo = int(sim.memos.get(c.uid, c.memo))
		if sim.gains.has(c.uid):
			var g: Array = sim.gains[c.uid]
			c.buff(g[0], g[1])
			c.atk = maxi(0, c.atk)
			c.max_hp = maxi(1, c.max_hp)
			c.hp = c.max_hp
	add_plague(sim.plague_gain, sim.plague_hp_gain)
	add_forest(sim.forest_gain.x, sim.forest_gain.y)
	gold_next += sim.gold_next
	for what in sim.loot:
		_add(random_card(what))
	_gold_max(sim.gold_max_gain)
	if sim.power_gain != Vector2i.ZERO:
		add_power(sim.power_gain.x, sim.power_gain.y)
	# Chaque Bouclier perdu fait grandir tous les Brasiers, partout.
	var lost := int(sim.tally["shields"]) - int(tally["shields"])
	if int(boons.get("ev_chest", 0)) > 0:
		var won_gold := 0
		for i in int(sim.tally["foes"]) - int(tally["foes"]):
			won_gold += int(rng.randf() < 0.5)
		gold_next += won_gold
		_use_boon("ev_chest")
		if won_gold > 0:
			toast.emit("Le coffre : +%d or au prochain tour" % won_gold, true)
	tally = sim.tally
	for c: CardInst in minions_on_board() + hand + shop:
		if c != null and c.id == "mecafeu" and lost > 0:
			var n := lost * Cards.mult(c.stars, c.id)
			c.buff(n, n)
	for c in minions_on_board():
		if sim.levels.has(c.uid):
			_level_up(c, sim.levels[c.uid])


func _use_boon(id: String) -> void:
	boons[id] = int(boons[id]) - 1
	if boons[id] <= 0:
		boons.erase(id)


## Applique le résultat. Renvoie "next", "victory" (Satan vaincu) ou "over".
## `live` : la taverne montrera elle-même les fusions en attente (voir GameScreen._reveal_fusions).
func end_combat(live := false) -> String:
	var outcome := last_outcome
	results.append(outcome)
	for t: Array in held_toasts:
		toast.emit(t[0], t[1])
	held_toasts.clear()
	# « Donner son sang » change toutes les cartes au tour suivant : les fusions se font avant.
	if mode == "tuto" or blocked:
		release_fusions()
	if mode == "tuto":
		return _end_tuto_turn()
	_earn((Progress.WIN_XP + (Progress.BOSS_XP if is_boss() else 0)) if outcome == "win" else Progress.LOSE_XP)
	if outcome == "lose":
		hp = maxi(0, hp - defeat_cost())
	if hp <= 0:
		release_fusions()
		over = true
		_finish(false)
		return "over"
	if mode == "marathon" and outcome == "win":
		_marathon_win()
	if turn == final_turn():
		# Satan doit tomber : un échec coûte un cœur, et on retente le tour.
		if outcome != "win":
			_next_turn(false)
			if not live:
				release_fusions()
			return "next"
		# Une ancienne partie de survie peut avoir déjà touché sa récompense.
		release_fusions()
		var first := not won
		won = true
		over = true
		if first:
			_earn(Progress.VICTORY_XP[difficulty] if mode == "campagne" else Progress.SURVIVAL_VICTORY_XP)
		_finish(first)
		return "victory"
	_next_turn(true)
	if not live:
		release_fusions()
	return "next"


func _next_turn(advance: bool) -> void:
	if advance:
		turn += 1
	gold = max_gold() + gold_next
	gold_next = 0
	power_atk -= lent
	power_hp -= lent
	lent = 0
	power_used = false
	spells_last_turn = spells_turn
	spells_turn = 0
	half_gold = 0
	nature_turn = 0
	tech_turn = 0
	spent = 0
	froze_once = false
	cried = false
	if blocked:
		blocked = false
		_transform_all(5)
	if level < MAX_LEVEL:
		upgrade_cost = maxi(0, upgrade_cost - maxi(1, 3 * perks.count("tavern_up")))
	if not frozen:
		_roll_shop()
	else:
		_refill_shop()
	frozen = false
	_start_of_turn()
	if advance and (turn % 5 == 1 if mode == "marathon" else turn in Bonuses.ROUNDS):
		var pool := Bonuses.LIST.keys()
		if level >= MAX_LEVEL:
			pool.erase("tavern_up")
		var opts := []
		while opts.size() < 4:
			var o: String = _rnd(pool)
			pool.erase(o)
			opts.append(o)
		_offer("bonus", opts)
	if advance and mode == "campagne" and turn - 1 in Events.AFTER:
		_encounter(Events.AFTER.find(turn - 1))
	elif advance and mode == "marathon" and turn % 5 == 4:
		_encounter(floori(turn / 5.0))
	_record(false)
	save()
	changed.emit()


## Cœurs perdus par défaite. Au Marathon, les défaites coûtent plus cher en avançant.
## Les premières manches ne coûtent rien : on n'y a qu'une ou deux cartes.
func defeat_cost() -> int:
	if turn <= Campaign.EVEN:
		return 0
	return Marathon.defeat_cost(turn) if mode == "marathon" else 1


func _marathon_win() -> void:
	var before := score
	score += Marathon.points(turn)
	if is_boss() and hp < max_hearts:
		hp += 1
		toast.emit("Boss vaincu : +1 cœur", true)
	if score_to_beat > 0 and before <= score_to_beat and score > score_to_beat:
		toast.emit("Nouveau record !", true)


func _earn(n: int) -> void:
	if not autosave:
		return
	run_xp += n
	Profile.earn(n)


func _start_of_turn() -> void:
	var up := Vector2i(perks.count("spell_atk"), perks.count("spell_hp"))
	if up != Vector2i.ZERO:
		add_power(up.x, up.y)
	for id: String in ["ev_bag", "ev_relic"]:
		if int(boons.get(id, 0)) > 0:
			_boon(id)
			_use_boon(id)
	if turn > forge_turn and (turn - forge_turn) % 2 == 0:
		for i in perks.count("ev_forge"):
			_forge()
	# Germination : une carte Nature gratuite, selon le palier.
	var chance := _syn("nature")
	if chance > 0 and rng.randf() * 100.0 < chance:
		_add(random_card("nature|"))
	for s: Array in seeds.duplicate():
		if s[0] <= turn:
			seeds.erase(s)
			if s.size() > 2 and s[2] == "gold":
				gold += int(s[1])
				toast.emit("Votre patience paie : +%d or !" % int(s[1]), true)
				continue
			for i in int(s[1]):
				_add(random_card(s[2] if s.size() > 2 else "arbre"))
	for c in minions_on_board():
		c.turns += 1
		var m := Cards.mult(c.stars, c.id)
		match c.id:
			"x_mecene":
				for i in Cards.amount(c.id, 1, c.stars):
					_discover_spell()
			"n_goutte":
				# Jamais plus de +1 PV, même fusionnée.
				add_forest(1, 1)
			"x_herboriste":
				add_power(0, m)
			"x_grand_maitre":
				add_power(m, m)
			"l":
				_gold_max(m)
				gold += m
				toast.emit("L : « %s »" % _rnd(L_QUOTES), true)
	_auto_power()


## Campagne gagnée : la même partie continue en mode infini, avec tout son jeu.
## Les ennemis repartent de la force du dernier boss de la difficulté, puis grandissent sans fin.
func continue_endless() -> void:
	# Une créature de la dernière manche, rapportée à celle du Marathon.
	var unit := Campaign.budget(Campaign.ROUNDS, difficulty) / Campaign.size(Campaign.ROUNDS, difficulty)
	endless_k = unit / ((Campaign.ATK[Campaign.ROUNDS - 1] + Campaign.HP[Campaign.ROUNDS - 1]) * Marathon.START_POWER * Marathon.GROWTH)
	mode = "marathon"
	over = false
	score = 0
	score_to_beat = int(Profile.marathon[0]["score"]) if not Profile.marathon.is_empty() else 0
	hp = maxi(hp, 1)
	_next_turn(true)
	save()


func _finish(victory: bool) -> void:
	if not autosave:
		return
	Profile.set_run(mode, {})
	_record(victory)


func _record(victory: bool) -> void:
	if not autosave or mode == "tuto":
		return
	if mode == "campagne":
		Profile.record_campaign(Missions.record_key(mission, difficulty), Campaign.ROUNDS if victory else turn - 1, victory, hp)
	elif mode == "marathon":
		if score > 0:
			Profile.record_marathon(run_seed, score, turn, hero, sets)
	else:
		Profile.record(hero, turn, victory)


# --- Tutoriel -------------------------------------------------------------------------------

## Étal arrangé : au deuxième tour, deux Champis complètent celui du premier et fusionnent.
func _tuto_shop() -> void:
	var ids := ["champi", "chat", "tombe"] if turn == 1 else ["champi", "champi", "robot"]
	shop = ids.map(func(id: String) -> CardInst: return _new_card(id))
	shop_spell = CardInst.make("s_canard")


func _end_tuto_turn() -> String:
	if turn >= 2:
		over = true
		if not Profile.tuto_done and autosave:
			Profile.tuto_done = true
			_earn(Progress.TUTO_XP)
			Profile.save_file()
		return "victory"
	turn = 2
	gold = 10
	upgrade_cost = 4
	power_used = false
	frozen = false
	_tuto_shop()
	changed.emit()
	return "next"


func abandon() -> void:
	over = true
	_finish(false)


# --- Sauvegarde -----------------------------------------------------------------------------

const SAVED_INTS := ["turn", "hp", "gold", "gold_bonus", "gold_next", "free_rerolls", "level", "upgrade_cost",
	"power_atk", "power_hp", "forest_atk", "forest_hp", "plague", "plague_hp", "drill", "sell_bonus", "run_seed", "spells_turn",
	"spells_last_turn", "tech_turn", "tech_total", "spent", "echo", "last_beasts", "last_dead", "nature_turn",
	"jungle", "rite", "profane", "awakening", "mirror", "lent", "sold", "forge_turn", "half_gold", "treasure_turn"]
const SAVED_BOOLS := ["frozen", "power_used", "won", "froze_once", "chief", "sprout", "blocked", "cried", "_fusions_held"]


func save() -> void:
	if not autosave or over or closing or hero == "" or mode == "tuto":
		return
	_settle()
	var pack := func(arr: Array) -> Array:
		return arr.map(func(c: CardInst) -> Variant: return null if c == null else c.to_dict())
	var d := {
		"version": 2, "endless_k": endless_k, "perks": perks, "picks": picks, "boons": boons, "mode": mode, "difficulty": difficulty, "mission": mission, "last_spell": last_spell, "results": results, "max_hearts": max_hearts,
		"sets": sets, "removed": removed, "run_xp": run_xp, "start_level": start_level, "told": told,
		"score": score, "score_to_beat": score_to_beat, "hero": hero, "choices": choices, "seeds": seeds, "waiting": waiting, "last_fallen": last_fallen, "tally": tally,
		"shop": pack.call(shop), "board": pack.call(board), "hand": pack.call(hand),
		"shop_spell": null if shop_spell == null else shop_spell.to_dict(),
	}
	for k: String in SAVED_INTS + SAVED_BOOLS:
		d[k] = get(k)
	Profile.set_run(mode, d)
	Profile.save_file()


func has_save(which := "survie") -> bool:
	var d := Profile.get_run(which)
	return Heroes.LIST.has(d.get("hero", "")) and d.get("board", []).size() == BOARD and int(d.get("version", 1)) >= 2


func resume(which := "survie") -> bool:
	if not has_save(which):
		return false
	var d := Profile.get_run(which)
	_clear()
	over = false
	hero = d["hero"]
	mode = which
	difficulty = d.get("difficulty", "moyen")
	mission = d.get("mission", Missions.SATAN)
	last_spell = d.get("last_spell", "")
	results = d.get("results", [])
	max_hearts = int(d.get("max_hearts", START_HP))
	sets = Sets.clean(d.get("sets", []))
	endless_k = float(d.get("endless_k", 1.0))
	perks = d.get("perks", [])
	# Une sauvegarde plus ancienne ne connaît que les bonus permanents.
	picks = d.get("picks", perks.duplicate())
	for k: String in d.get("boons", {}):
		boons[k] = int(d["boons"][k])
	removed = d.get("removed", [])
	run_xp = int(d.get("run_xp", 0))
	start_level = int(d.get("start_level", Profile.level()))
	told = int(d.get("told", 9))
	score = int(d.get("score", 0))
	score_to_beat = int(d.get("score_to_beat", 0))
	for k: String in SAVED_INTS:
		set(k, int(d.get(k, 0)))
	for k: String in SAVED_BOOLS:
		set(k, bool(d.get(k, false)))
	# La Survie continuait autrefois après Satan : ces parties reviennent l'affronter.
	if mode == "survie":
		turn = mini(turn, Waves.FINAL_TURN)
	shop = d["shop"].map(CardInst.from_dict)
	board = d["board"].map(CardInst.from_dict)
	for c: Variant in d["hand"]:
		var card := CardInst.from_dict(c)
		if card:
			hand.append(card)
	shop_spell = CardInst.from_dict(d["shop_spell"])
	choices = d["choices"]
	# Bonus retirés du jeu depuis cette sauvegarde.
	for c: Dictionary in choices:
		c["options"] = c["options"].filter(func(o: String) -> bool: return not Bonuses.RETIRED.has(o))
	seeds = d.get("seeds", [])
	waiting = d.get("waiting", [])
	last_fallen = d.get("last_fallen", [])
	for k: String in d.get("tally", {}):
		tally[k] = int(d["tally"][k])
	changed.emit()
	return true
