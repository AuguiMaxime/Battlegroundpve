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

const BOARD := 7
const HAND := 10
const START_HP := 5
const MAX_LEVEL := 7
const TAVERN_COSTS := {1: 5, 2: 7, 3: 9, 4: 10, 5: 11, 6: 12}
const L_QUOTES := ["Je sais.", "Intéressant.", "Exactement comme prévu.", "Hmm...", "Vous avez fait une erreur."]

## "survie" (15 tours puis l'Abîme), "campagne" (20 manches) ou "tuto" (deux tours guidés).
var mode := "survie"
var difficulty := "moyen"
## Résultat de chaque manche jouée : "win", "lose" ou "draw".
var results: Array = []
var max_hearts := START_HP
var hero := ""
var turn := 1
var hp := START_HP
var gold := 3
var gold_bonus := 0
var level := 1
var upgrade_cost := 5
var frozen := false
var shop: Array = []
var shop_spell: CardInst = null
var board: Array = []
var hand: Array = []
var power_used := false
var spell_atk := 0
var spell_hp := 0
var tree_bonus := 0
var sell_bonus := 0
var won := false
var over := false
var run_seed := 0
## File des choix à faire : [{"kind": "bonus"|"wish", "options": [ids]}]
var choices: Array = []
var last_outcome := ""
var rng := RandomNumberGenerator.new()
## Coupé par les tests d'équilibrage.
var autosave := true


func _ready() -> void:
	rng.randomize()
	_clear()


func _clear() -> void:
	board = []
	board.resize(BOARD)
	hand = []
	shop = []
	shop_spell = null
	choices = []


func new_run(hero_id: String, run_mode := "survie", run_difficulty := "moyen") -> void:
	_clear()
	mode = run_mode
	difficulty = run_difficulty
	results = []
	hero = hero_id
	turn = 1
	max_hearts = Campaign.DIFFICULTIES[difficulty]["hearts"] if mode == "campagne" else START_HP
	hp = max_hearts
	gold_bonus = 0
	level = 1
	upgrade_cost = TAVERN_COSTS[1]
	frozen = false
	power_used = false
	spell_atk = 0
	spell_hp = 0
	tree_bonus = 0
	sell_bonus = 0
	won = false
	over = false
	last_outcome = ""
	run_seed = rng.randi() % 1000000
	gold = max_gold()
	_roll_shop()
	if mode == "tuto":
		_tuto_shop()
	if autosave and mode != "tuto":
		Profile.runs += 1
	save()
	changed.emit()


func max_gold() -> int:
	return mini(10, 2 + turn) + gold_bonus + (int(Campaign.DIFFICULTIES[difficulty]["gold"]) if mode == "campagne" else 0)


func enemy_team() -> Array[CardInst]:
	return Campaign.team(turn, difficulty) if mode == "campagne" else Waves.team(turn, run_seed)


func is_boss() -> bool:
	return Campaign.is_boss(turn) if mode == "campagne" else Waves.is_boss(turn)


func wave_name() -> String:
	return Campaign.round_name(turn) if mode == "campagne" else Waves.wave_name(turn)


func final_turn() -> int:
	return Campaign.ROUNDS if mode == "campagne" else Waves.FINAL_TURN


## « Manche 4 / 20 » ou « Tour 4 / 15 ». Dans l'Abîme, il n'y a plus de dernier tour.
func turn_text() -> String:
	var word := "Manche" if mode == "campagne" else "Tour"
	return "%s %d%s" % [word, turn, " / %d" % final_turn() if turn <= final_turn() and mode != "tuto" else ""]


# --- Taverne --------------------------------------------------------------------------------

func _rnd(arr: Array) -> Variant:
	return arr[rng.randi() % arr.size()]


func _new_card(id: String) -> CardInst:
	var c := CardInst.make(id)
	if id == "arbre":
		c.buff(tree_bonus, tree_bonus)
	return c


func _roll_shop() -> void:
	shop = []
	var pool := Cards.minions(1, level)
	for i in mini(level + 2, 7):
		# Les cartes de haut niveau sortent un peu plus souvent que celles du début.
		var a: String = _rnd(pool)
		if level >= 3 and Cards.tier(a) <= level - 2 and rng.randf() < 0.4:
			a = _rnd(pool)
		shop.append(_new_card(a))
	shop_spell = CardInst.make(_rnd(Cards.spells(level)))


func can_refresh() -> bool:
	return gold >= 1


func refresh() -> bool:
	if not can_refresh():
		return _fail("Pas assez d'or")
	gold -= 1
	frozen = false
	_roll_shop()
	Sfx.play("refresh")
	changed.emit()
	return true


func can_upgrade() -> bool:
	return level < MAX_LEVEL and gold >= upgrade_cost


func upgrade() -> bool:
	if level >= MAX_LEVEL:
		return false
	if gold < upgrade_cost:
		return _fail("Pas assez d'or")
	gold -= upgrade_cost
	_set_level(level + 1)
	Sfx.play("upgrade")
	toast.emit("Taverne niveau %d" % level, true)
	changed.emit()
	return true


func _set_level(l: int) -> void:
	level = l
	upgrade_cost = TAVERN_COSTS.get(level, 0)


func toggle_freeze() -> void:
	frozen = not frozen
	Sfx.play("freeze" if frozen else "click")
	changed.emit()


func buy(card: CardInst) -> bool:
	var i := shop.find(card)
	if i < 0 and card != shop_spell:
		return false
	if hand.size() >= HAND:
		return _fail("Votre main est pleine")
	if gold < card.cost:
		return _fail("Pas assez d'or")
	gold -= card.cost
	if i >= 0:
		shop[i] = null
	else:
		shop_spell = null
	card.cost = Cards.cost(card.id)
	hand.append(card)
	Sfx.play("buy")
	_check_fusion()
	changed.emit()
	return true


func sell_value() -> int:
	return 1 + sell_bonus


func sell(card: CardInst) -> bool:
	var i := board.find(card)
	if i >= 0:
		board[i] = null
	elif card in hand:
		hand.erase(card)
	else:
		return false
	gold += sell_value()
	Sfx.play("sell")
	match card.id:
		"reroll1": _add(_rnd(Cards.minions(1, 1)))
		"reroll3": _add(_rnd(Cards.minions(3, 3)))
		"reroll5": _add(_rnd(Cards.minions(5, 5)))
	changed.emit()
	return true


func _fail(text: String) -> bool:
	Sfx.play("error")
	toast.emit(text, false)
	return false


## Ajoute une carte neuve à la main. Sans place, elle est perdue et le joueur est prévenu.
func _add(id: String) -> CardInst:
	if hand.size() >= HAND:
		toast.emit("Main pleine : %s est perdu" % Cards.card_name(id), false)
		return null
	var c := _new_card(id)
	hand.append(c)
	_check_fusion()
	return c


# --- Plateau --------------------------------------------------------------------------------

func minions_on_board() -> Array[CardInst]:
	var out: Array[CardInst] = []
	for c: CardInst in board:
		if c != null:
			out.append(c)
	return out


func _has(id: String) -> bool:
	return minions_on_board().any(func(c: CardInst) -> bool: return c.id == id)


## Pose un serviteur. slot -1 : première case libre.
func play_minion(card: CardInst, slot := -1) -> bool:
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
	var times := 2 if card.id != "brann" and _has("brann") else 1
	for i in times:
		_battlecry(card, slot)
	if card.id == "arbre":
		tree_bonus += 4
		for c: CardInst in hand + shop:
			if c != null and c.id == "arbre":
				c.buff(4, 4)
	_check_fusion()
	changed.emit()
	return true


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
	c.buff(a, h)
	fx.emit(c.uid, "buff")


func _buff_all(a: int, h: int, except: CardInst = null) -> void:
	for c in minions_on_board():
		if c != except:
			_buff(c, a, h)


func _battlecry(card: CardInst, slot: int) -> void:
	var m := card.stars
	match card.id:
		"marchande":
			gold += 2 * m
		"heraut":
			_buff_all(m, m, card)
		"forgeron":
			var others := minions_on_board().filter(func(c: CardInst) -> bool: return c != card)
			if not others.is_empty():
				_buff(_rnd(others), 3 * m, 0)
		"lion":
			for s: int in [slot - 1, slot + 1]:
				if s >= 0 and s < BOARD and board[s] != null:
					_buff(board[s], 2 * m, 2 * m)
		"chamane":
			_buff_all(0, 3 * m, card)
		"genie":
			_offer("wish", Bonuses.WISHES.keys())


func _check_fusion() -> void:
	var groups := {}
	for c: CardInst in minions_on_board() + hand:
		if c.is_spell() or c.id.begins_with("reroll"):
			continue
		var key := "%s/%d" % [c.id, c.stars]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(c)
	for key: String in groups:
		if groups[key].size() >= 3:
			_fuse(groups[key].slice(0, 3))
			_check_fusion()
			return


func _fuse(trio: Array) -> void:
	var c := CardInst.make(trio[0].id)
	c.stars = trio[0].stars + 1
	c.atk = 0
	c.hp = 0
	c.max_hp = 0
	for t: CardInst in trio:
		c.buff(t.atk, t.max_hp)
		c.shield = c.shield or t.shield
		c.reborn = c.reborn or t.reborn
		hand.erase(t)
		var i := board.find(t)
		if i >= 0:
			board[i] = null
	if c.id == "arbre":
		c.buff(10, 10)
	hand.append(c)
	fused.emit(trio.map(func(t: CardInst) -> int: return t.uid), c.uid)
	gold += 3
	Sfx.play("fusion")
	fx.emit(c.uid, "fusion")
	toast.emit("Fusion : %s ! +3 or" % c.title(), true)


# --- Sorts et pouvoir du héros --------------------------------------------------------------

func cast(card: CardInst, target: CardInst = null) -> bool:
	if not card.is_spell() or not card in hand:
		return false
	if Cards.needs_target(card.id) and (target == null or not target in board):
		return _fail("Choisissez un de vos serviteurs sur le plateau")
	if card.id == "s_imprimante" and hand.size() > HAND:
		return _fail("Votre main est pleine")
	hand.erase(card)
	Sfx.play("spell")
	match card.id:
		"s_canard": gold += 2
		"s_pluie_or": gold += 3
		"s_benediction": _buff(target, 1 + spell_atk, 1 + spell_hp)
		"s_fortification": _buff(target, 3 + spell_atk, 3 + spell_hp)
		"s_frappe": _buff(target, 5 + spell_atk, 5 + spell_hp)
		"s_nain":
			gold_bonus += 1
			toast.emit("+1 or maximum", true)
		"s_buff_vie": spell_hp += 1
		"s_buff_degats": spell_atk += 1
		"s_buff_double":
			spell_atk += 1
			spell_hp += 1
		"s_bouclier":
			target.shield = true
			fx.emit(target.uid, "buff")
		"s_resurrection":
			target.reborn = true
			fx.emit(target.uid, "buff")
		"s_botanique": _add("arbre")
		"s_grimoire":
			for i in 3:
				_add(_rnd(Cards.spells(3)))
		"s_metamorphose": _morph(target)
		"s_imprimante": _add(target.id)
		"s_fusion":
			target.stars += 1
			_buff(target, target.atk, target.max_hp)
			_check_fusion()
		"s_sabbat":
			shop = []
			shop_spell = null
			for i in 7:
				var s := CardInst.make(_rnd(Cards.spells(6)))
				s.cost = 1
				shop.append(s)
		"s_temple":
			if level < Cards.tier("zombie"):
				_set_level(8)
				_roll_shop()
				toast.emit("Taverne légendaire : niveau 8 !", true)
	changed.emit()
	return true


func _morph(target: CardInst) -> void:
	var t := mini(Cards.tier(target.id) + 1, 8)
	var fresh := CardInst.make(_rnd(Cards.minions(t, t)))
	var base: Array = Cards.row(target.id)
	fresh.buff(target.atk - int(base[1]), target.max_hp - int(base[2]))
	fresh.max_hp = maxi(1, fresh.max_hp)
	fresh.hp = fresh.max_hp
	fresh.stars = target.stars
	fresh.shield = fresh.shield or target.shield
	fresh.reborn = fresh.reborn or target.reborn
	board[board.find(target)] = fresh
	fx.emit(fresh.uid, "fusion")
	_check_fusion()


func power_bonus() -> int:
	return 2 + floori((turn - 1) / 2.0)


func power_text() -> String:
	var d: String = Heroes.LIST[hero]["desc"]
	if hero == "raph":
		d = d.replace("+2/+2", "+%d/+%d" % [power_bonus(), power_bonus()])
	return d


func can_power() -> bool:
	return not power_used and gold >= int(Heroes.LIST[hero]["cost"])


func use_power() -> bool:
	if power_used:
		return _fail("Pouvoir déjà utilisé ce tour-ci")
	var price: int = Heroes.LIST[hero]["cost"]
	if gold < price:
		return _fail("Pas assez d'or")
	if hero == "raph":
		var pool := minions_on_board()
		if pool.is_empty():
			return _fail("Aucun serviteur sur le plateau")
		_buff(_rnd(pool), power_bonus(), power_bonus())
	else:
		if hand.size() >= HAND:
			return _fail("Votre main est pleine")
		match hero:
			"sultan":
				var t := mini(level + 1, 8)
				_add(_rnd(Cards.minions(t, t)))
			"gingerina": _add(_rnd(Cards.spells(level)))
			"vlady": _add("ours")
	gold -= price
	power_used = true
	Sfx.play("power")
	changed.emit()
	return true


# --- Choix (bonus de tour, souhaits du Génie) -----------------------------------------------

func _offer(kind: String, options: Array) -> void:
	choices.append({"kind": kind, "options": options})
	choice_needed.emit()


func choose(id: String) -> void:
	if choices.is_empty() or not id in choices[0]["options"]:
		return
	choices.pop_front()
	match id:
		"gold_cap":
			gold_bonus += 3
			gold += 3
		"spell_atk": spell_atk += 2
		"spell_hp": spell_hp += 2
		"all_atk": _buff_all(4, 0)
		"all_hp": _buff_all(0, 6)
		"tavern_up":
			if level < MAX_LEVEL:
				_set_level(level + 1)
		"sell": sell_bonus += 1
		"gift":
			for i in 3:
				_add(_rnd(Cards.minions(1, level)))
		"w_gold": gold += 6
		"w_cap": gold_bonus += 2
		"w_buff": _buff_all(3, 3)
		"w_card": _add(_rnd(Cards.minions(5, 7)))
	Sfx.play("power")
	save()
	changed.emit()
	if not choices.is_empty():
		choice_needed.emit()


# --- Enchaînement des tours -----------------------------------------------------------------

## Calcule le combat du tour. L'écran de combat rejoue sim.events puis appelle end_combat().
func fight(enemies: Array[CardInst] = enemy_team()) -> CombatSim:
	var sim := CombatSim.new()
	last_outcome = sim.run(board, enemies, rng.randi() % 1000000000)
	return sim


## Applique le résultat. Renvoie "next", "victory" (Satan vaincu) ou "over".
func end_combat() -> String:
	var outcome := last_outcome
	results.append(outcome)
	if mode == "tuto":
		return _end_tuto_turn()
	if outcome == "lose":
		hp -= 1
	if hp <= 0:
		over = true
		_finish(false)
		return "over"
	var victory := false
	if turn == final_turn() and not won:
		# Satan doit tomber : un échec coûte un cœur, et on retente le tour.
		if outcome != "win":
			_next_turn(false)
			return "next"
		won = true
		victory = true
		if mode == "campagne":
			# La campagne s'arrête là : pas d'Abîme après la vingtième manche.
			over = true
			_finish(true)
			return "victory"
		_record(true)
	_next_turn(true)
	return "victory" if victory else "next"


func _next_turn(advance: bool) -> void:
	if advance:
		turn += 1
	gold = max_gold()
	if hero == "sultan" and last_outcome == "win":
		gold += 1
	power_used = false
	if level < MAX_LEVEL:
		upgrade_cost = maxi(0, upgrade_cost - 1)
	if not frozen:
		_roll_shop()
	elif shop_spell == null:
		shop_spell = CardInst.make(_rnd(Cards.spells(level)))
	frozen = false
	_start_of_turn()
	if advance and turn in Bonuses.ROUNDS:
		var pool := Bonuses.LIST.keys()
		if level >= MAX_LEVEL:
			pool.erase("tavern_up")
		var opts := []
		while opts.size() < 4:
			var o: String = _rnd(pool)
			pool.erase(o)
			opts.append(o)
		_offer("bonus", opts)
	_record(false)
	save()
	changed.emit()


func _start_of_turn() -> void:
	for c in minions_on_board():
		var m := c.stars
		match c.id:
			"ours": _buff(c, 2 * m, 2 * m)
			"bonzai": _buff(c, m, m)
			"ours_alpha":
				_buff_all(m, m, c)
				_buff(c, 3 * m, 3 * m)
			"gobelin": gold += m
			"photocopieuse":
				for i in m:
					_add(_rnd(Cards.spells(mini(level, 6))))
			"l":
				gold += 2 * m
				toast.emit("L : « %s »" % _rnd(L_QUOTES), true)


func _finish(victory: bool) -> void:
	if not autosave:
		return
	Profile.set_run(mode, {})
	_record(victory)


func _record(victory: bool) -> void:
	if not autosave or mode == "tuto":
		return
	if mode == "campagne":
		Profile.record_campaign(difficulty, Campaign.ROUNDS if victory else turn - 1, victory, hp)
	else:
		Profile.record(hero, turn, victory)


# --- Tutoriel -------------------------------------------------------------------------------

## Étal arrangé : au deuxième tour, deux Champis complètent celui du premier et fusionnent.
func _tuto_shop() -> void:
	var ids := ["champi", "chat", "tombe"] if turn == 1 else ["champi", "champi", "robot"]
	shop = ids.map(func(id: String) -> CardInst: return CardInst.make(id))
	shop_spell = CardInst.make("s_canard")


func _end_tuto_turn() -> String:
	if turn >= 2:
		over = true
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

func save() -> void:
	if not autosave or over or hero == "" or mode == "tuto":
		return
	var pack := func(arr: Array) -> Array:
		return arr.map(func(c: CardInst) -> Variant: return null if c == null else c.to_dict())
	Profile.set_run(mode, {
		"mode": mode, "difficulty": difficulty, "results": results, "max_hearts": max_hearts,
		"hero": hero, "turn": turn, "hp": hp, "gold": gold, "gold_bonus": gold_bonus,
		"level": level, "upgrade_cost": upgrade_cost, "frozen": frozen, "power_used": power_used,
		"spell_atk": spell_atk, "spell_hp": spell_hp, "tree_bonus": tree_bonus,
		"sell_bonus": sell_bonus, "won": won, "run_seed": run_seed, "choices": choices,
		"shop": pack.call(shop), "board": pack.call(board), "hand": pack.call(hand),
		"shop_spell": null if shop_spell == null else shop_spell.to_dict(),
	})
	Profile.save_file()


func has_save(which := "survie") -> bool:
	var d := Profile.get_run(which)
	return Heroes.LIST.has(d.get("hero", "")) and d.get("board", []).size() == BOARD


func resume(which := "survie") -> bool:
	if not has_save(which):
		return false
	var d := Profile.get_run(which)
	_clear()
	over = false
	hero = d["hero"]
	mode = which
	difficulty = d.get("difficulty", "moyen")
	results = d.get("results", [])
	max_hearts = int(d.get("max_hearts", START_HP))
	for k in ["turn", "hp", "gold", "gold_bonus", "level", "upgrade_cost", "spell_atk", "spell_hp", "tree_bonus", "sell_bonus", "run_seed"]:
		set(k, int(d[k]))
	for k in ["frozen", "power_used", "won"]:
		set(k, bool(d[k]))
	shop = d["shop"].map(CardInst.from_dict)
	board = d["board"].map(CardInst.from_dict)
	for c: Variant in d["hand"]:
		var card := CardInst.from_dict(c)
		if card:
			hand.append(card)
	shop_spell = CardInst.from_dict(d["shop_spell"])
	choices = d["choices"]
	changed.emit()
	return true
