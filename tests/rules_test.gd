extends Node
## Vérifie les règles, en particulier les effets qui ne marchaient pas dans l'ancien jeu.
##   godot --headless --path . res://tests/rules_test.tscn

var _fails := 0


func _ready() -> void:
	Game.autosave = false
	_tavern()
	_combat()
	_every_card()
	print("Tout est bon" if _fails == 0 else "%d échec(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _expect(ok: bool, what: String) -> void:
	print("OK    " if ok else "ÉCHEC ", what)
	_fails += int(not ok)


func _put(id: String, slot: int) -> CardInst:
	var c := CardInst.make(id)
	Game.board[slot] = c
	return c


func _play(id: String) -> CardInst:
	var c := CardInst.make(id)
	Game.hand.append(c)
	Game.play_minion(c)
	return c


func _cast(id: String, target: CardInst = null) -> void:
	var c := CardInst.make(id)
	Game.hand.append(c)
	Game.cast(c, target)


func _tavern() -> void:
	Game.new_run("raph")
	_expect(Game.gold == 3 and Game.shop.size() == 3 and Game.shop_spell != null, "départ : 3 or, 3 serviteurs et 1 sort")
	var ours := _put("ours", 0)
	_put("gobelin", 1)
	_put("photocopieuse", 2)
	Game.last_outcome = "win"
	Game.end_combat()
	_expect(ours.atk == 5 and ours.max_hp == 4, "Ours gagne +2/+2 au début du tour")
	_expect(Game.gold == Game.max_gold() + 1, "Gobelin donne +1 or au début du tour")
	_expect(Game.hand.size() == 1 and Game.hand[0].is_spell(), "Photocopieuse ajoute un sort")

	Game.new_run("raph")
	var ally := _put("golem", 0)
	_put("brann", 1)
	_play("heraut")
	_expect(ally.atk == 4 and ally.max_hp == 9, "Brann double le cri de guerre du Héraut")
	_play("genie")
	_expect(Game.choices.size() == 2 and Game.choices[0]["kind"] == "wish", "Génie propose ses souhaits (deux fois avec Brann)")
	var g := Game.gold
	Game.choose("w_gold")
	_expect(Game.gold == g + 6 and Game.choices.size() == 1, "le souhait Richesse donne 6 or")

	Game.new_run("raph")
	_play("arbre")
	var tree: CardInst = Game._add("arbre")
	_expect(tree.atk == 5, "un Arbre joué renforce les suivants de +4/+4")
	Game.play_minion(tree)
	Game._add("arbre")
	var fused: CardInst = Game.hand[0]
	_expect(fused.stars == 2 and fused.atk == 1 + 5 + 9 + 10, "fusion d'Arbres : somme et +10")

	Game.new_run("raph")
	Game.gold = Game.max_gold()
	_cast("s_canard")
	_expect(Game.gold == 5, "l'or des sorts n'est plus perdu quand la bourse est pleine")
	var t := _put("robot", 0)
	_cast("s_buff_double")
	_cast("s_benediction", t)
	_expect(t.atk == 4 and t.max_hp == 3, "les Sérums renforcent les sorts de bonus")
	_cast("s_metamorphose", t)
	_expect(Cards.tier(Game.board[0].id) == 2 and Game.board[0].atk == Cards.row(Game.board[0].id)[1] + 2, "Métamorphose garde les bonus")
	_cast("s_temple")
	_expect(Game.level == 8, "le Temple ouvre la taverne de niveau 8")
	for i in 20:
		Game._add("chat" if i % 2 else "robot")
	_expect(Game.hand.size() <= Game.HAND, "la main ne déborde jamais")
	Game.hp = 1
	Game.last_outcome = "lose"
	_expect(Game.end_combat() == "over", "le dernier cœur perdu termine la partie")
	Game.new_run("sultan")
	Game.turn = Waves.FINAL_TURN
	Game.last_outcome = "lose"
	Game.end_combat()
	_expect(Game.turn == Waves.FINAL_TURN and Game.hp == 4, "perdre contre Satan : un cœur en moins et on retente")
	Game.last_outcome = "win"
	_expect(Game.end_combat() == "victory" and Game.turn == 16, "battre Satan donne la victoire puis l'Abîme")


func _unit(id: String, atk: int, hp: int) -> CardInst:
	var c := CardInst.make(id)
	c.atk = atk
	c.hp = hp
	c.max_hp = hp
	return c


func _count(sim: CombatSim, type: String) -> int:
	return sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == type).size()


func _combat() -> void:
	var sim := CombatSim.new()
	sim.run([_unit("bombe", 1, 1), _unit("titus", 1, 50)], [_unit("zombie3", 1, 5), _unit("zombie3", 1, 5)], 1)
	_expect(_count(sim, "blast") == 2, "Titus double les râles")
	sim = CombatSim.new()
	_expect(sim.run([_unit("phenix", 5, 5)], [_unit("demon", 4, 9)], 1) == "win", "le Phénix renaît et gagne")
	_expect(_count(sim, "revive") == 1, "une seule renaissance")
	sim = CombatSim.new()
	sim.run([_unit("tombe", 0, 9)], [_unit("zombie3", 1, 60)], 1)
	_expect(_count(sim, "summon") >= 5, "la Tombe invoque à chaque coup")
	sim = CombatSim.new()
	_expect(sim.run([_unit("tombe", 0, 5)], [_unit("tombe", 0, 5)], 1) == "draw", "deux camps sans attaque : égalité")
	sim = CombatSim.new()
	_expect(sim.run([_unit("demon", 5, 5)], [_unit("demon", 5, 5)], 1) == "draw", "tout le monde tombe : égalité")


## Chaque serviteur se bat 30 fois dans une équipe au hasard : aucun combat ne doit se bloquer
## et le plateau du joueur ne doit pas être modifié.
func _every_card() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ids: Array = Cards.MINIONS.keys() + Cards.TOKENS.keys()
	var longest := 0
	var intact := true
	var orphans := 0
	for id: String in ids:
		for n in 30:
			var mine: Array = [CardInst.make(id)]
			var foes: Array = []
			for i in 6:
				mine.append(CardInst.make(ids[rng.randi() % ids.size()]))
				foes.append(CardInst.make(ids[rng.randi() % ids.size()]))
			var before: int = mine[0].atk + mine[0].hp * 1000
			var sim := CombatSim.new()
			sim.run(mine, foes, rng.randi() % 99999)
			longest = maxi(longest, sim.events.size())
			intact = intact and mine[0].atk + mine[0].hp * 1000 == before
			orphans += _orphans(sim, mine + foes)
	_expect(longest < 1500, "aucun combat interminable (le plus long : %d événements)" % longest)
	_expect(intact, "le combat ne modifie pas le plateau")
	_expect(orphans == 0, "aucun événement ne vise une carte absente de l'écran")


func _orphans(sim: CombatSim, cards: Array) -> int:
	var alive := {}
	var bad := 0
	for c: CardInst in cards:
		alive[c.uid] = true
	for e in sim.events:
		if e["t"] in ["summon", "revive"]:
			alive[e["u"]] = true
		elif e.has("u") and not alive.has(e["u"]):
			bad += 1
		if e["t"] == "death":
			alive.erase(e["u"])
	return bad
