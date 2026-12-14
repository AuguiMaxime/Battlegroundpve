extends Node
## Vérifie les règles, en particulier les effets qui ne marchaient pas dans l'ancien jeu.
##   godot --headless --path . res://tests/rules_test.tscn

var _fails := 0


func _ready() -> void:
	Game.autosave = false
	_tavern()
	_combat()
	_sets()
	_marathon()
	_every_card()
	_synergy_fuzz()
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
	_expect(Game.end_combat() == "victory" and Game.over and Game.won and Game.turn == 15, "battre Satan termine la Survie")


func _sets() -> void:
	_expect(Progress.level_of(0)[0] == 1 and Progress.level_of(240)[0] == 3 and Progress.level_of(999999)[0] == 20, "les niveaux montent avec l'expérience")
	for s: String in Sets.LIST:
		_expect(Sets.LIST[s]["cards"].all(func(c: String) -> bool: return Cards.MINIONS.has(c)), "toutes les cartes du set %s existent" % s)
		_expect(not Cards.minions(1, 1, [s]).is_empty(), "le set %s a des cartes de niveau 1" % s)
	for id: String in Cards.MINIONS.keys() + Cards.TOKENS.keys() + Cards.SPELLS.keys():
		if not ResourceLoader.exists("res://assets/cards/%s.webp" % id):
			_expect(false, "illustration de %s" % id)
	for h: String in Heroes.LIST:
		Game.new_run(h, "survie", "moyen", ["humain", "bete"])
		Game.gold = 50
		_put("sniper", 0)
		_put("chat", 1)
		_expect(Heroes.art(h) != null and Game.use_power() and Game.power_used, "pouvoir de %s" % h)
	Game.new_run("raph", "survie", "moyen", ["nature", "bete"])
	for i in 60:
		Game._set_level(1 + i % 8)
		Game._roll_shop()
		if not Game.shop.all(func(c: CardInst) -> bool: return Sets.of(c.id) in ["", "nature", "bete"]):
			_expect(false, "carte hors set à l'étal")
	var a := _put("champi", 0)
	_put("bonzai", 1)
	Game.last_outcome = "win"
	Game.end_combat()
	_expect(a.atk == 2 and a.max_hp == 4, "Croissance : la Nature gagne +1/+1 par tour")
	# Combats avec synergies
	var sim := _with({"humain": 1}, [_unit("swat", 10, 10)], [_unit("zombie3", 1, 1)])
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["atk"] == 12), "Discipline : +15 %")
	sim = _with({"mort": 1}, [_unit("liche", 1, 10)], [_unit("zombie3", 99, 400)])
	_expect(_count(sim, "revive") == 1, "Sans repos : un mort se relève")
	sim = _with({"meca": 1}, [_unit("dino", 5, 10)], [_unit("zombie3", 1, 5)])
	_expect(_count(sim, "shield_up") == 1, "Blindage : un Bouclier")
	sim = _with({"mythe": 3}, [_unit("zeus", 100, 10)], [_unit("zombie3", 1, 20), _unit("zombie3", 1, 20)])
	_expect(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "dmg" and e["n"] == 35).size() == 2, "Foudre divine : 35 % à chaque ennemi")
	sim = _with({"bete": 2}, [_unit("chat", 10, 99)], [_unit("zombie3", 1, 25)])
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["a"] == 3), "Frénésie : +30 %")
	for r: String in ["crochet", "blizzard", "ecailles", "rage"]:
		sim = _with({}, [_unit("golem", 20, 60), _unit("swat", 8, 60), _unit("chat", 2, 9)], [_unit("demon", 4, 9), _unit("satan", 9, 120)], r)
		var kind: String = {"crochet": "say", "blizzard": "stun", "ecailles": "shield_up", "rage": "summon"}[r]
		_expect(_count(sim, kind) >= 1, "boss : %s" % r)
	# Chaque option de rencontre
	for e: String in Events.LIST:
		for o: String in Events.LIST[e]["options"]:
			Game.new_run("raph", "campagne", "moyen", ["humain", "meca"])
			_put("robot", 2)
			Game.gold = 9
			Game.hp = 3
			Game._offer(e, [o])
			Game.choose(o)
			_expect(Game.choices.is_empty() and Game.board[2].max_hp > 0, "rencontre : %s" % Events.OPTIONS[o][0])


func _marathon() -> void:
	for step in range(1, 401):
		var t := Marathon.team(step, 42)
		if t.size() < 2 or t.size() > 7 or t.any(func(c: CardInst) -> bool: return c.atk < 1 or c.max_hp < 1):
			_expect(false, "équipe de l'étape %d" % step)
	_expect(Marathon.scale(60) > Marathon.scale(50) * 2.0, "les ennemis deviennent toujours plus forts")
	_expect(Marathon.mutations(9, 7).is_empty() and Marathon.mutations(50, 7).values().reduce(func(a: int, b: int) -> int: return a + b) == 5, "une mutation toutes les dix étapes")
	Game.new_run("raph", "marathon", "moyen", ["humain", "bete"])
	_put("sniper", 0)
	Game.turn = 5
	Game.hp = 3
	Game.last_outcome = "win"
	_expect(Game.boss_rule()[0] == "crochet" and Game.end_combat() == "next", "le Marathon continue après un boss")
	_expect(Game.hp == 4 and Game.score == 150 and Game.turn == 6, "un boss rend un cœur et compte triple")
	_expect(Game.choices.size() == 1 and Game.choices[0]["kind"] == "bonus", "un bonus suit chaque boss")
	Game.choices.clear()
	Game.turn = 26
	Game.last_outcome = "lose"
	Game.end_combat()
	_expect(Game.hp == 2 and Game.score == 150, "après l'étape 25, une défaite coûte deux cœurs")
	Game.turn = 80
	Game.last_outcome = "lose"
	_expect(Game.end_combat() == "over" and Game.hp == 0, "le Marathon finit à zéro cœur")
	Game.new_run("raph", "marathon")
	var c := _put("sniper", 0)
	c.stars = 2
	c.atk = 100
	var s := CardInst.make("s_fusion")
	Game.hand.append(s)
	Game.cast(s, c)
	_expect(c.atk == 150 and c.stars == 3, "au Marathon, la Fusion ajoute une étoile de puissance")


func _with(syn: Dictionary, mine: Array, foes: Array, rule := "") -> CombatSim:
	var sim := CombatSim.new()
	sim.synergies = syn
	sim.boss_rule = rule
	sim.run(mine, foes, 3)
	return sim


func _synergy_fuzz() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var ids: Array = Cards.MINIONS.keys() + Cards.TOKENS.keys()
	var longest := 0
	var orphans := 0
	for n in 1500:
		var mine: Array = []
		var foes: Array = []
		for i in 7:
			mine.append(CardInst.make(ids[rng.randi() % ids.size()]))
			foes.append(CardInst.make(ids[rng.randi() % ids.size()]))
		var syn := {}
		for s: String in Sets.LIST:
			syn[s] = rng.randi() % 4
		var sim := _with(syn, mine, foes, ["", "crochet", "blizzard", "ecailles", "rage"][n % 5])
		longest = maxi(longest, sim.events.size())
		orphans += _orphans(sim, mine + foes)
	_expect(longest < 2500, "synergies : aucun combat interminable (%d événements)" % longest)
	_expect(orphans == 0, "synergies : aucun événement orphelin")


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
