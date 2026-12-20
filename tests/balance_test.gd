extends Node
## Fait jouer des centaines de parties à un robot simple pour mesurer la difficulté.
##   godot --headless --path . res://tests/balance_test.tscn -- --runs=200

##   ajouter --sets=humain,bete pour choisir les sets (sinon trois au hasard)
##   ajouter --marathon pour voir jusqu'où va le Marathon
##   ajouter --campagne=facile, moyen ou difficile pour mesurer la campagne

var CAP := 30


func _ready() -> void:
	var runs := 100
	var difficulty := ""
	var sets: Array = []
	var by_set := {}
	var marathon := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		if a.begins_with("--campagne="):
			difficulty = a.trim_prefix("--campagne=")
		if a == "--marathon":
			marathon = true
			CAP = 200
		if a.begins_with("--sets="):
			sets = a.trim_prefix("--sets=").split(",")
	Game.autosave = false
	Game.auto_aim = true
	for h: String in Heroes.LIST:
		var reached := []
		var wins := 0
		var losses := {}
		for r in runs:
			Game.rng.seed = r * 7919 + 13
			var pick: Array = Sets.LIST.keys() if sets.is_empty() else sets
			while sets.is_empty() and pick.size() > 3:
				pick.remove_at(Game.rng.randi() % pick.size())
			Game.new_run(h, "marathon" if marathon else "campagne" if difficulty != "" else "survie", difficulty if difficulty != "" else "moyen", pick)
			while not Game.over and Game.turn < CAP:
				_play_turn()
				var t := Game.turn
				Game.fight()
				if Game.last_outcome == "lose":
					losses[t] = int(losses.get(t, 0)) + 1
				Game.end_combat()
				while not Game.choices.is_empty():
					_choose()
			reached.append(Game.turn)
			wins += int(Game.won)
			for s: String in pick:
				var b: Array = by_set.get(s, [0, 0])
				by_set[s] = [b[0] + 1, b[1] + int(Game.won)]
		reached.sort()
		print("%-10s victoires %3d%%  tour médian %d  (min %d, max %d)  défaites/tour %s" % [
			h, wins * 100 / runs, reached[runs / 2], reached[0], reached[-1], _fmt(losses, runs)])
	for s: String in by_set:
		print("%-8s %3d%% de victoires sur %d parties" % [s, by_set[s][1] * 100 / by_set[s][0], by_set[s][0]])
	get_tree().quit()


func _fmt(losses: Dictionary, runs: int) -> String:
	var s := ""
	for t in range(1, CAP):
		if losses.has(t):
			s += "%d:%d%% " % [t, losses[t] * 100 / runs]
	return s


func _choose() -> void:
	Game.choose(Game.choices[0]["options"][Game.rng.randi() % Game.choices[0]["options"].size()])


func _value(c: CardInst) -> float:
	var same := 0
	for o: CardInst in Game.minions_on_board() + Game.hand:
		if o.id == c.id and o != c:
			same += 1
	return c.atk + c.max_hp + Cards.tier(c.id) * 2.5 + same * 5.0 + (3.0 if Sets.of(c.id) != "" and Game.count_set(Sets.of(c.id)) in [1, 2, 3, 5] else 0.0) + (4.0 if c.id in ["ours", "ours_alpha", "bonzai"] else 0.0)


func _play_turn() -> void:
	if Game.can_upgrade() and (Game.upgrade_cost <= 2 or (Game.turn >= 3 and Game.upgrade_cost <= Game.gold - 2) or Game.gold > 9):
		if Game.level < 1 + Game.turn / 2:
			Game.upgrade()
	for guard in 40:
		_deploy()
		if Game.can_power() and not Game.minions_on_board().is_empty() and Game.hand.size() < 8:
			# Un joueur recrute d'abord : les pouvoirs chers attendent qu'il reste de l'or.
			var price := int(Heroes.LIST[Game.hero]["cost"])
			if price <= 1 or Game.gold >= price + 3 or not Game.board.has(null):
				if Game.use_power():
					continue
		var best: CardInst = null
		for c: CardInst in Game.shop:
			if c and not c.is_spell() and c.cost <= Game.gold and (best == null or _value(c) > _value(best)):
				best = c
		var weakest := _weakest()
		var room: bool = Game.board.has(null)
		if best and Game.hand.size() < 8 and (room or _value(best) > _value(weakest) + 3):
			Game.buy(best)
		elif Game.shop_spell and Game.shop_spell.cost <= Game.gold and Game.hand.size() < 8:
			Game.buy(Game.shop_spell)
		elif Game.gold >= 4:
			Game.refresh()
		else:
			break
	_deploy()


func _weakest() -> CardInst:
	var w: CardInst = null
	for c in Game.minions_on_board():
		if w == null or _value(c) < _value(w):
			w = c
	return w


func _deploy() -> void:
	for c: CardInst in Game.hand.duplicate():
		if not c in Game.hand:
			continue
		if c.is_spell():
			var t: CardInst = null
			for m in Game.spell_targets(c):
				if t == null or _value(m) > _value(t):
					t = m
			if c.id in ["w_sacrifice", "w_inversion", "s_heritage"]:
				t = _weakest()
			if not Cards.needs_target(c.id) or t:
				Game.cast(c, t)
			elif Game.hand.size() > 6:
				Game.sell(c)
			continue
		if not Game.board.has(null):
			var w := _weakest()
			if _value(c) > _value(w):
				Game.sell(w)
			else:
				Game.sell(c)
				continue
		Game.play_minion(c)
		while not Game.choices.is_empty():
			_choose()
