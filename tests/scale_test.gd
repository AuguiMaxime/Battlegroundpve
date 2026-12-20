extends Node
## Un robot qui sait jouer : il suit ses sets, chasse les copies pour fusionner, garde les cartes
## qui montent (Fin du tour, auras), monte la taverne à un bon rythme et lance ses sorts sur sa
## meilleure carte. Il mesure comment chaque set fait grandir son plateau, manche après manche.
##   godot --headless --path . res://tests/scale_test.tscn -- --runs=20
##   --campagne=moyen       : joue la vraie campagne et donne les victoires par set
##   (sans --campagne)      : immortel, il joue les 20 manches pour mesurer la force du plateau
##   --sets=humain          : un seul groupe de sets (sinon chaque set seul, puis des mélanges)
##   --cartes[=5]           : chaque serviteur est posé au niveau 5 (ou autre) à la manche 6, et on
##                            regarde ce qu'il est devenu à la manche 16, lui et le plateau
##   --ids=chat,ours        : avec --cartes, seulement ces serviteurs

const ROUNDS := 20
const SHOW := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 16, 18, 20]

var _sets_of_run: Array = []
## Carte étudiée en mode --cartes : le robot ne la vend jamais.
var _kept: CardInst = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cartes"):
			_cards_mode(int(a.trim_prefix("--cartes=")) if a.contains("=") else 5)
			return
	var runs := 20
	var difficulty := ""
	var groups: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		if a.begins_with("--campagne="):
			difficulty = a.trim_prefix("--campagne=")
		if a.begins_with("--sets="):
			groups.append(Array(a.trim_prefix("--sets=").split(",")))
	if groups.is_empty():
		for s: String in Sets.LIST:
			groups.append([s])
		groups.append(["mix2"])
		groups.append(["mix3"])
	Game.autosave = false
	Game.auto_aim = true
	var heroes: Array = Heroes.LIST.keys()
	if difficulty == "":
		print("Force du plateau (ATQ + PV totaux, médiane), et plus grosse carte, par manche :")
		var head := "%-16s" % "sets"
		for t: int in SHOW:
			head += "%13s" % ("m%d" % t)
		print(head)
	for g: Array in groups:
		var totals := {}
		var tops := {}
		var wins := 0
		var losses := {}
		for r in runs:
			Game.rng.seed = r * 104729 + 7
			var pick: Array = g
			if g[0].begins_with("mix"):
				pick = Sets.LIST.keys()
				pick.shuffle()
				pick = pick.slice(0, int(g[0].trim_prefix("mix")))
			_sets_of_run = pick
			var hero: String = heroes[r % heroes.size()]
			Game.new_run(hero, "campagne", difficulty if difficulty != "" else "moyen", pick)
			var guard := 0
			while not Game.over and guard < 60:
				guard += 1
				if difficulty == "":
					Game.hp = 99
				_play_turn()
				var t := Game.turn
				if t in SHOW:
					var sum := 0
					var top := 0
					for c: CardInst in Game.minions_on_board():
						sum += c.atk + c.hp
						top = maxi(top, c.atk + c.hp)
					totals[t] = totals.get(t, []) + [sum]
					tops[t] = tops.get(t, []) + [top]
					if OS.get_cmdline_user_args().has("--debug") and t == 20:
						var ids := []
						for c: CardInst in Game.minions_on_board():
							ids.append("%s*%d %d/%d" % [c.id, c.stars, c.atk, c.hp])
						print("forêt %d/%d · " % [Game.forest_atk, Game.forest_hp], ", ".join(ids))
				Game.fight()
				if Game.last_outcome == "lose":
					losses[t] = int(losses.get(t, 0)) + 1
				Game.end_combat()
				while not Game.choices.is_empty():
					_choose()
			wins += int(Game.won)
		if difficulty == "":
			var line := "%-16s" % ",".join(g)
			for t: int in SHOW:
				line += "%13s" % ("%d/%d" % [_median(totals.get(t, [0])), _median(tops.get(t, [0]))])
			print(line)
		else:
			var where := ""
			for k in range(1, ROUNDS + 1):
				if losses.has(k):
					where += " %d:%d" % [k, losses[k]]
			print("%-16s %3d%% de victoires en %s   défaites par manche :%s" % [",".join(g), wins * 100 / runs, difficulty, where])
	get_tree().quit()


func _cards_mode(stars: int) -> void:
	Game.autosave = false
	Game.auto_aim = true
	var runs := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
	var ids: Array = Cards.MINIONS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="):
			ids = Array(a.trim_prefix("--ids=").split(","))
	var rows := []
	var heroes: Array = Heroes.LIST.keys()
	for id: String in ids:
		var own := []
		var board := []
		for r in runs:
			Game.rng.seed = r * 7717 + id.hash() % 1000
			var g := Cards.genre(id)
			var pick: Array = [g] if g != "" else [Sets.LIST.keys()[r % Sets.LIST.size()]]
			_sets_of_run = pick
			Game.new_run(heroes[r % heroes.size()], "campagne", "moyen", pick)
			_kept = null
			while Game.turn <= 16 and not Game.over:
				Game.hp = 99
				if Game.turn == 6:
					_plant(id, stars)
				_play_turn()
				if Game.turn == 16:
					if _kept in Game.board:
						own.append(_kept.atk + _kept.hp)
					var sum := 0
					for c: CardInst in Game.minions_on_board():
						sum += c.atk + c.hp
					board.append(sum)
				Game.fight()
				Game.end_combat()
				while not Game.choices.is_empty():
					_choose()
		rows.append([id, _median(own) if not own.is_empty() else 0, _median(board)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	print("carte (niveau %d posée manche 6) : ses stats / le plateau, manche 16" % stars)
	for row: Array in rows:
		print("%-18s %-22s %7d %8d" % [row[0], Cards.card_name(row[0]), row[1], row[2]])
	get_tree().quit()


## Pose la carte étudiée, déjà fusionnée, à la place de la plus faible.
func _plant(id: String, stars: int) -> void:
	var c := CardInst.make(id)
	c.buff(c.atk * (stars - 1), c.max_hp * (stars - 1))
	Game._level_up(c, stars - 1)
	Game._dress(c)
	var slot := Game.board.find(null)
	if slot < 0:
		slot = Game.board.find(_weakest())
	Game.board[slot] = c
	_kept = c


func _median(a: Array) -> int:
	var b := a.duplicate()
	b.sort()
	return int(b[b.size() / 2])


func _choose() -> void:
	# Prend l'option qui renforce le plus (les premières sont souvent des bonus de stats).
	var options: Array = Game.choices[0]["options"]
	# À l'autel, un joueur prend la Puissance plutôt que de perdre ses grosses cartes.
	Game.choose("ev_pray" if "ev_pray" in options else options[0])


## Combien de cette carte on possède déjà, et son meilleur niveau.
func _copies(id: String) -> int:
	var n := 0
	if not Cards.can_fuse(id):
		return 0
	for c: CardInst in Game.minions_on_board() + Game.hand:
		if c.id == id:
			n += c.stars if c.can_level() else 0
	return n


func _value(c: CardInst) -> float:
	if c.is_spell():
		return 6.0 + Cards.tier(c.id) * 2.0
	var v := float(c.atk + c.max_hp) + Cards.tier(c.id) * 3.0
	var g := Cards.genre(c.id)
	if g != "" and g in _sets_of_run:
		v += 6.0
	for t: String in Cards.tags(c.id):
		match t:
			"fin", "aura", "tour": v += 8.0
			"cri", "rale", "combat": v += 3.0
	v += (c.stars - 1) * 25.0
	return v


## Valeur d'achat : une copie de ce qu'on a déjà vaut cher, car chaque copie ajoute une étoile.
func _buy_value(c: CardInst) -> float:
	var v := _value(c)
	var have := _copies(c.id)
	if have >= 2:
		v += 45.0
	elif have == 1:
		v += 18.0
	return v


func _tavern_goal() -> int:
	return clampi(1 + (Game.turn + 1) / 2, 1, Game.MAX_LEVEL)


func _play_turn() -> void:
	# Donner son sang : rien à jouer ce tour-ci.
	if Game.blocked:
		return
	if Game.can_upgrade() and Game.level < _tavern_goal():
		Game.upgrade()
	for guard in 60:
		_deploy()
		if Game.can_power() and Game.gold >= int(Heroes.LIST[Game.hero]["cost"]) + 2:
			if Game.use_power():
				continue
		var best: CardInst = null
		for c: Variant in Game.shop + [Game.shop_spell]:
			if c and (c as CardInst).cost <= Game.gold and (best == null or _buy_value(c) > _buy_value(best)):
				best = c
		var weakest := _weakest()
		var room: bool = Game.board.has(null) or Game.hand.size() < 6
		if best and Game.hand.size() < Game.HAND - 1 and (room or weakest == null or _buy_value(best) > _value(weakest) + 4):
			Game.buy(best)
		elif Game.can_upgrade() and Game.level < _tavern_goal() + 1 and Game.gold >= Game.upgrade_cost:
			Game.upgrade()
		elif Game.gold >= 1 and Game.can_refresh():
			Game.refresh()
		else:
			break
	_deploy()


func _weakest() -> CardInst:
	var w: CardInst = null
	for c in Game.minions_on_board():
		if c == _kept:
			continue
		if w == null or _value(c) < _value(w):
			w = c
	return w


func _best_target(c: CardInst) -> CardInst:
	var t: CardInst = null
	for m in Game.spell_targets(c):
		if t == null or _value(m) > _value(t):
			t = m
	return t


func _deploy() -> void:
	for c: CardInst in Game.hand.duplicate():
		if not c in Game.hand:
			continue
		if c.is_spell():
			var t := _best_target(c)
			if c.id in ["w_sacrifice", "w_inversion", "s_heritage"]:
				t = _weakest()
			if not Cards.needs_target(c.id) or t:
				Game.cast(c, t)
			continue
		# Une carte qui attend sa troisième copie reste en main tant qu'il y a de la place.
		if c.stars == 1 and _copies(c.id) == 2 and Game.hand.size() < Game.HAND - 2 and not Game.board.has(null):
			continue
		if not Game.board.has(null):
			var w := _weakest()
			if w and _value(c) > _value(w) + 2:
				Game.sell(w)
			else:
				continue
		Game.play_minion(c)
		while not Game.choices.is_empty():
			_choose()
	# Main trop pleine : on vend ce qui ne sert à rien.
	while Game.hand.size() > Game.HAND - 2:
		var worst: CardInst = null
		for c: CardInst in Game.hand:
			if worst == null or _value(c) < _value(worst):
				worst = c
		Game.sell(worst)
