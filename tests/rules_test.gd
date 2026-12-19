extends Node
## Vérifie les règles : fusion, Puissance, Forêt, Fléau, cris, fins de tour, combats et boss.
##   godot --headless --path . res://tests/rules_test.tscn

var _fails := 0


func _ready() -> void:
	Game.autosave = false
	_fusion()
	_power()
	_cries()
	_targets()
	_amplifiers()
	_turns()
	_economy()
	_combat()
	_bosses()
	_pack_and_discover()
	_modes()
	_every_card()
	_synergy_fuzz()
	print("Tout est bon" if _fails == 0 else "%d échec(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _expect(ok: bool, what: String) -> void:
	print("OK    " if ok else "ÉCHEC ", what)
	_fails += int(not ok)


func _fresh(sets: Array = []) -> void:
	Game.auto_aim = false
	Game.new_run("raph", "survie", "moyen", sets)
	Game.shop = []
	Game.gold = 100


func _put(id: String, slot: int) -> CardInst:
	var c := Game._new_card(id)
	Game.board[slot] = c
	return c


func _hand(id: String) -> CardInst:
	var c := Game._new_card(id)
	Game.hand.append(c)
	return c


func _fusion() -> void:
	_fresh()
	for i in 3:
		Game._add("chat")
	var f: Array = Game.hand.filter(func(c: CardInst) -> bool: return c.id == "chat")
	_expect(f.size() == 1 and f[0].stars == 2 and Game.gold == 103, "trois copies fusionnent au niveau 2, avec 3 or")
	var uid: int = f[0].uid
	Game._add("chat")
	f = Game.hand.filter(func(c: CardInst) -> bool: return c.id == "chat")
	_expect(f.size() == 1 and f[0].stars == 3 and f[0].uid == uid, "une copie de plus fait monter d'un niveau")
	_fresh()
	var h := _put("sniper", 0)
	var before := h.atk
	Game._level_up(h, 4)
	_expect(h.stars == 5 and h.atk > before * 2 and h.title() == "Tireur d'Élite", "un Humain évolue au niveau 5")


func _power() -> void:
	_fresh()
	Game.play_minion(_hand("x_grand_maitre"))
	_expect(Game.power_atk == 1 and Game.power_hp == 1, "le Grand Maître donne Puissance +1/+1")
	var t := _put("chat", 3)
	Game.cast(_hand("s_benediction"), t)
	_expect(t.atk == 1 + 2 and t.max_hp == 1 + 2, "la Puissance s'ajoute aux sorts de stats")
	_expect(Cards.describe("s_benediction", 1, 1, 1).contains("+2/+2"), "les textes montrent les vrais bonus")
	_expect(Cards.describe("t_lame", 1, 0, 3).contains("+3/+3"), "un bonus d'ATQ prend aussi la Puissance en PV")
	# Forêt et Fléau
	_fresh(["nature", "mort"])
	var tree := _hand("arbre")
	Game.play_minion(_hand("champi"))
	_expect(Game.forest_atk == 1 and tree.atk == 2, "la Forêt fait grandir les Arbres de la main")
	_expect(Game._new_card("arbre").atk == 2, "un nouvel Arbre reçoit la Forêt")
	var zombie := _hand("zombie")
	Game.play_minion(_hand("m_rat"))
	_expect(Game.plague == 1 and zombie.atk == 3 and Game._new_card("main").atk == 3, "le Fléau donne de l'ATQ à tous les Morts-vivants")


func _cries() -> void:
	_fresh()
	Game.play_minion(_hand("brann"))
	var gold := Game.gold
	Game.play_minion(_hand("marchande"))
	_expect(Game.gold == gold + 6, "Brann double les cris de guerre")
	Game.board[0].stars = 2
	gold = Game.gold
	Game.play_minion(_hand("marchande"))
	_expect(Game.gold == gold + 9, "Brann fusionné les triple")
	# Cri de guerre ciblé
	_fresh(["humain"])
	var a := _put("sniper", 0)
	var b := _put("chope", 1)
	Game.play_minion(_hand("forgeron"))
	_expect(Game.pending_card() != null and Game.pending_card().id == "forgeron", "le Forgeron attend sa cible")
	Game.pick_target(b)
	_expect(b.atk >= 2 + 3 and a.atk == 4, "la cible choisie reçoit le bonus (Discipline comprise)")
	Game.play_minion(_hand("forgeron"))
	Game.refresh()
	_expect(Game.pending_card() == null, "une autre action vise toute seule")
	# Provocation
	_fresh()
	var t := _put("chat", 0)
	Game.play_minion(_hand("x_porte"))
	_expect(t.taunt, "le Porte-Étendard donne Provocation")
	# Générateurs
	var ok := true
	for i in 300:
		var id := Game.random_card(["|cri", "|rale", "spell|", "up", "tier:3", "nature|cri"][i % 6])
		ok = ok and Cards.exists(id) and not id in Cards.MAKERS
	_expect(ok, "une carte créée par une autre n'en crée jamais à son tour")


func _turns() -> void:
	_fresh()
	# La Puissance des sorts ne monte pas la Forêt.
	Game.power_atk = 5
	Game.power_hp = 5
	Game._forest_add(CardInst.make("n_engrais"), 1, 1)
	_expect(Game.forest_atk == 1 and Game.forest_hp == 1, "la Puissance des sorts ne s'ajoute pas à la Forêt")
	_fresh()
	# Gel : les cartes gelées restent, les places achetées reçoivent de nouvelles cartes.
	Game.gold = 50
	Game._roll_shop()
	var kept: CardInst = Game.shop[1]
	Game.buy(Game.shop[0])
	Game.toggle_freeze()
	Game._next_turn(true)
	_expect(Game.shop[1] == kept and Game.shop[0] != null, "après un gel, la place achetée reçoit une nouvelle carte")
	_fresh()
	_put("x_aubergiste", 0)
	Game.end_of_turn()
	_expect(Game.gold_next == 1, "Fin du tour : l'Aubergiste prépare 1 or")
	Game.gold_next = 0
	_put("x_horloger", 1)
	Game.end_of_turn()
	_expect(Game.gold_next == 2, "l'Horloger double les fins de tour")
	Game.gold_next = 0
	Game.board[1].stars = 2
	Game.end_of_turn()
	_expect(Game.gold_next == 3, "l'Horloger fusionné les triple")
	# Toutes les cartes Fin du tour, ensemble sur le plateau.
	var fins: Array = Cards.MINIONS.keys().filter(func(id: String) -> bool: return "fin" in Cards.tags(id))
	for round in 2:
		_fresh()
		Game.plague = 3
		Game.last_beasts = 2
		Game.spells_turn = 1
		for i in 7:
			_put(fins[(i + round * 7) % fins.size()], i)
		var before := 0
		for c in Game.minions_on_board():
			before += c.atk + c.max_hp
		Game.end_of_turn()
	_expect(fins.size() >= 21, "%d cartes Fin du tour" % fins.size())
	_fresh()
	_put("gobelin", 0)
	Game.last_outcome = "lose"
	Game._next_turn(true)
	_expect(Game.gold == Game.max_gold() + 1, "Début du tour : le Gobelin donne 1 or")


func _economy() -> void:
	_expect([1, 2, 3, 5, 10].map(func(n: int) -> int: return Cards.mult(n)) == [1, 2, 3, 5, 10], "la fusion multiplie les effets par son niveau")
	_expect(Cards.mult(25) == 10 and Cards.tree_mult(10) == 3 and Cards.tree_mult(1) == 1, "le multiplicateur s'arrête au niveau 10, et les Arbres prennent la Forêt au plus ×3")
	_expect(Cards.mult(10, "main") == 3 and Cards.mult(2, "croco") == 2 and Cards.mult(10, "croco") == 5, "la fusion progresse à chaque niveau, sans excès pour la Main Maudite")
	var grows := Cards.MINIONS.keys().filter(func(id: String) -> bool: return not "cri" in Cards.tags(id)).all(func(id: String) -> bool: return Cards.mult(10, id) > Cards.mult(4, id) and Cards.mult(4, id) > Cards.mult(1, id))
	_expect(grows, "chaque carte gagne encore en puissance entre les niveaux 4 et 10")
	_expect(Cards.count(2, 1) == 2 and Cards.count(2, 9) == 4 and Cards.describe("b_serpent", 9).contains("invoque 4 Serpents"), "le Serpent à deux têtes invoque plus de serpents en fusionnant")
	var cri_id: String = Cards.MINIONS.keys().filter(func(k: String) -> bool: return "cri" in Cards.tags(k) and Cards.tier(k) >= 3)[0]
	_expect(Cards.mult(2, cri_id) == 2 and Cards.mult(10, cri_id) == 2, "un effet Une fois posé est doublé à la fusion, puis ne monte plus")
	# Deck d'un mélange : les cartes retirées ne sortent jamais à la taverne.
	var mixed := ["humain", "bete"]
	var gone: Array = DeckScreen.pool(mixed).filter(func(id: String) -> bool: return not Cards.is_spell(id) and Cards.tier(id) == 1).slice(1)
	Game.new_run("raph", "campagne", "moyen", mixed, gone)
	var seen := false
	for i in 40:
		Game._roll_shop()
		for c: CardInst in Game.shop:
			if c and c.id in gone:
				seen = true
	_expect(not seen and DeckScreen.pool(mixed).size() - gone.size() >= 1, "une carte retirée du deck ne sort plus à la taverne")
	Game.new_run("raph", "campagne", "moyen", ["humain"], gone)
	_expect(Game.removed.is_empty(), "avec un seul set, le deck est complet")
	# Boutique : les pièces viennent de l'expérience et des niveaux, un achat se fait une fois.
	var real_path := Profile.path
	Profile.path = "user://rules_profile.json"
	var keep := [Profile.xp, Profile.coins, Profile.owned.duplicate()]
	Profile.xp = 0
	Profile.coins = 0
	Profile.owned = []
	Profile.earn(Progress.need(1))
	_expect(Profile.coins == Progress.need(1) + int(Progress.REWARDS[2][1]), "monter de niveau donne des pièces")
	Profile.coins = 1000
	_expect(Profile.buy("set", "mort") and Profile.coins == 1000 - Progress.price("set", "mort"), "un set s'achète avec des pièces")
	_expect(not Profile.buy("set", "mort"), "un set ne s'achète qu'une fois")
	_expect(not Profile.buy("hero", "shen"), "sans assez de pièces, pas d'achat")
	Profile.xp = keep[0]
	Profile.coins = keep[1]
	Profile.owned = keep[2]
	DirAccess.remove_absolute(Profile.path)
	Profile.path = real_path
	_fresh()
	for i in Game.HAND:
		Game.hand.append(Game._new_card("x_eclaireur"))
	Game._add("chat")
	_expect(Game.waiting == ["chat"], "main pleine : la carte attend")
	Game.sell(Game.hand[0])
	_expect(Game.waiting.is_empty() and Game.hand.any(func(c: CardInst) -> bool: return c.id == "chat"), "une place libre : la carte arrive")
	_fresh(["nature"])
	_put("n_mere", 0)
	Game._roll_shop()
	_expect(Game.shop.all(func(c: CardInst) -> bool: return c.genre() != "nature" or c.cost == Cards.cost(c.id) - 1), "Mère Forêt : Nature à 1 or de moins")
	_fresh()
	Game.sell(_hand("x_banquier"))
	_expect(Game.gold_next == 5, "le Banquier vendu prépare 5 or")
	var r := _hand("reroll3")
	var n := Game.hand.size()
	Game.sell(r)
	_expect(Game.hand.size() == n and Cards.tier(Game.hand[-1].id) == 3, "Reroll III vendu donne un serviteur de niveau 3")
	_fresh()
	var piggy := _put("x_tirelire", 0)
	piggy.turns = 4
	_expect(Game.sell_value(piggy) == 5, "la Tirelire rend 1 or par tour passé")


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
	_expect(sim.run([_unit("tombe", 0, 5)], [_unit("tombe", 0, 5)], 1) == "draw", "deux camps sans attaque : égalité")
	# Provocation : tous les coups ennemis vont sur elle.
	var wall := _unit("chat", 0, 50000)
	wall.reborn = false
	wall.taunt = true
	var foe := _unit("demon", 3, 900)
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 500), wall, _unit("chope", 1, 500)], [foe], 1)
	var stray := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "attack" and e["a"] == foe.uid and e["d"] != wall.uid)
	_expect(stray.is_empty(), "les ennemis frappent la Provocation")
	# Gains permanents
	var rex := _unit("trex", 5, 50)
	sim = CombatSim.new()
	sim.run([rex], [_unit("zombie3", 1, 1), _unit("zombie3", 1, 1)], 1)
	_expect(sim.gains.has(rex.uid) and sim.gains[rex.uid][0] >= 4, "les gains de combat sont rendus à la carte")
	# Beaucoup d'invocations : plus de 7 unités, 14 au plus.
	var mine: Array = []
	for i in 7:
		mine.append(_unit("b_louve", 1, 1))
	sim = CombatSim.new()
	sim.run(mine, [_unit("zombie3", 1, 2000)], 1)
	var most := 0
	var line := 7
	for e in sim.events:
		if e["t"] in ["summon", "revive"] and e["side"] == 0:
			line += 1
		elif e["t"] == "death" and e["u"] != sim.sides[1][0].uid:
			line -= 1
		most = maxi(most, line)
	_expect(most > 7 and most <= CombatSim.MAX_UNITS, "plus de 7 unités en combat (%d au plus)" % most)
	_expect(sim.beast_deaths >= 7, "les Bêtes mortes sont comptées")
	sim = CombatSim.new()
	sim.run([_unit("demon", 1, 1)], [_unit("zombie3", 5, 50)], 1)
	_expect(sim.plague_gain == 2, "le Démon donne Fléau +2 en mourant")


func _pack_and_discover() -> void:
	# Loi de la meute au palier 3 : 8 ennemis tombent un par un.
	var sim := CombatSim.new()
	sim.synergies = {"bete": 3}
	sim.tier = 3
	var foes: Array = []
	for i in 8:
		foes.append(_unit("zombie", 1, 1))
	sim.run([_unit("lion", 50, 500)], foes, 1)
	var wolves := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "summon" and (e["card"] as CardInst).id == "b_loup")
	_expect("bete|" in sim.loot, "Loi de la meute : une Bête en main toutes les 7 morts")
	_expect(Sets.step(6, "bete") == 2 and Sets.step(7, "bete") == 3 and Sets.step(6, "nature") == 3, "les Bêtes ont leurs paliers à 2, 4 et 7 cartes")
	_expect(wolves.size() == floori(sim._deaths / 5.0) and (wolves[0]["card"] as CardInst).atk == 6, "Loi de la meute : un Loup 6/6 (niveau 3) arrive toutes les 5 morts")
	# Cartes de set : elles ajoutent ou invoquent des serviteurs de leur set.
	_fresh(["bete", "mort"])
	Game.level = 3
	Game.hand.clear()
	_put("b_maitre", 0)
	Game._cry(Game.board[0])
	_expect(Game.hand.size() == 2 and Game.hand.all(func(c: CardInst) -> bool: return c.genre() == "bete" and Cards.tier(c.id) <= 3), "le Maître des Bêtes ajoute 2 Bêtes de niveau 3 ou moins")
	Game.hand.clear()
	Game._spell(CardInst.make("m_reveil"), null)
	_expect(Game.minions_on_board().filter(func(c: CardInst) -> bool: return c.genre() == "mort").size() == 2, "Réveil des Morts invoque 2 Morts-vivants")
	_fresh()
	_put("ours", 0)
	_put("h_medecin", 1)
	_expect(Game.board[0] in Game.valid_targets(Game.board[1]), "le Médecin peut viser une Bête")
	# Découverte : deux serviteurs du bon niveau, le joueur en garde un.
	_fresh()
	Game.choices.clear()
	Game.hand.clear()
	_put("x_decouv4", 0)
	Game._cry(Game.board[0])
	var opts: Array = Game.choices[0]["options"] if not Game.choices.is_empty() else []
	_expect(opts.size() == 2 and opts.all(func(id: String) -> bool: return Cards.tier(id) == 4), "Découverte : deux serviteurs de niveau 4 proposés")
	if opts.size() == 2:
		Game.choose(opts[1])
		_expect(Game.hand.size() == 1 and Game.hand[0].id == opts[1] and Game.choices.is_empty(), "Découverte : le serviteur choisi rejoint la main")


func _bosses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var ok := true
	var ids: Array = Cards.MINIONS.keys()
	for id: String in Bosses.LIST:
		for n in 20:
			var boss := _unit(id, 20, 200)
			boss.foe = true
			var mine: Array = []
			for i in 7:
				mine.append(CardInst.make(ids[rng.randi() % ids.size()]))
				mine[-1].buff(10, 30)
			var sim := CombatSim.new()
			var foes := [_unit("demon", 5, 20), boss, _unit("demon", 5, 20)]
			sim.run(mine, foes, rng.randi() % 9999)
			if sim.events.size() >= 4000 or _orphans(sim, mine + foes) > 0:
				ok = false
				print("  boss en défaut : ", id, " ", sim.events.size(), " ", _orphans(sim, mine + foes))
				break
	_expect(ok, "les %d boss se battent sans blocage" % Bosses.LIST.size())
	var sim := CombatSim.new()
	sim.run([_unit("chope", 100, 1000)], [_unit("boss_phenix", 1, 10)], 1)
	_expect(_count(sim, "revive") == 2, "le Phénix Éternel renaît deux fois")
	# Le Briseur traverse les Boucliers.
	var wall := _unit("robot", 1, 30)
	wall.shield = true
	sim = CombatSim.new()
	sim.run([wall], [_unit("boss_briseur", 10, 1000)], 1)
	var cut := sim.events.slice(0, sim.events.find(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "attack_end")[0]))
	_expect(cut.any(func(e: Dictionary) -> bool: return e["t"] == "shield") and cut.any(func(e: Dictionary) -> bool: return e["t"] == "dmg" and e["u"] == wall.uid), "le Briseur frappe malgré le Bouclier")
	# Le Pilleur de Tombes vole les effets « À sa mort ».
	sim = CombatSim.new()
	sim.run([_unit("dogmeca", 1, 1)], [_unit("boss_pilleur", 5, 1000)], 1)
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "summon" and e["side"] == 1), "le Pilleur invoque le Robot du Dogméca pour lui")
	# Le Charognard grandit à chaque mort.
	var crow := _unit("boss_charognard", 10, 1000)
	sim = CombatSim.new()
	sim.run([_unit("zombie3", 1, 1), _unit("zombie3", 1, 1), _unit("zombie3", 1, 1)], [crow], 1)
	_expect(sim.sides[1][0].atk >= 13, "le Charognard gagne +10 % par mort")
	# Chefs de vague
	var necro := _unit("necromancien", 1, 5000)
	necro.chief = "morts"
	sim = CombatSim.new()
	sim.run([_unit("chope", 50, 5000)], [_unit("zombie3", 1, 10), necro], 1)
	_expect(_count(sim, "revive") >= 1, "le Chef des morts relève ses troupes une fois")
	var vamp := _unit("vampire", 1, 5000)
	vamp.chief = "ombres"
	var tiny := _unit("chope", 1, 3)
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 5000), tiny, _unit("chope", 1, 5000)], [vamp], 2)
	var first: Array = sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "attack" and e["a"] == vamp.uid)
	_expect(not first.is_empty() and first[0]["d"] == tiny.uid, "le Chef des Ombres fait viser le plus faible")
	var angel := _unit("mecaange", 1, 5000)
	angel.chief = "mecas"
	var bot := _unit("zombie3", 1, 10)
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 5000)], [bot, angel], 1)
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "shield_up" and e["u"] == bot.uid), "le Chef de la Forge donne des Boucliers")
	var sizes := [Campaign.size(1, "facile"), Campaign.size(20, "facile"), Campaign.size(1, "titan"), Campaign.size(20, "titan")]
	_expect(sizes == [1, 5, 1, 12] and Campaign.size(3, "titan") == 2 and Campaign.size(4, "titan") == 3, "à égalité les 3 premières manches, puis les vagues grossissent avec la difficulté")
	var t12 := Campaign.team(12, "difficile", 3)
	_expect(t12.any(func(c: CardInst) -> bool: return c.chief != "") and t12.any(func(c: CardInst) -> bool: return c.taunt), "en Difficile, le Chef a un garde avec Cible")


func _modes() -> void:
	_expect(Campaign.boss(20, 1) == "boss_satan" and Waves.boss(15, 77) == "boss_satan", "Satan ferme la campagne et la survie")
	_expect(Bosses.LIST[Campaign.boss(10, 5)]["when"] == "milieu", "la manche 10 a un boss de milieu de partie")
	var seen := {}
	for s in 40:
		seen[Campaign.boss(5, s)] = true
	_expect(seen.size() >= 4, "les boss changent d'une partie à l'autre (%d différents)" % seen.size())
	var all := {}
	for i in Bosses.LIST.size():
		all[Bosses.endless(i, 3)] = true
	_expect(all.size() == Bosses.LIST.size(), "au Marathon, tous les boss passent avant qu'un revienne")
	var ok := true
	for step in range(1, 80):
		var t := Marathon.team(step, 42)
		ok = ok and not t.is_empty() and (not Marathon.is_boss(step) or t.any(func(c: CardInst) -> bool: return c.id.begins_with("boss_")))
	_expect(ok, "le Marathon a une équipe et ses boss à chaque étape")
	_fresh()
	Game.sets = ["humain"]
	var only := true
	for i in 30:
		Game._roll_shop()
		for c: CardInst in Game.shop:
			only = only and c.genre() in ["", "humain"]
	_expect(only, "un seul set : seuls ce set et les neutres sortent")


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
			mine[0].stars = 1 + n % 4
			var before: int = mine[0].atk + mine[0].hp * 1000
			var sim := CombatSim.new()
			sim.power = Vector2i(n % 3, n % 2)
			sim.run(mine, foes, rng.randi() % 99999)
			longest = maxi(longest, sim.events.size())
			intact = intact and mine[0].atk + mine[0].hp * 1000 == before
			orphans += _orphans(sim, mine + foes)
	_expect(longest < 3000, "aucun combat interminable (le plus long : %d événements)" % longest)
	_expect(intact, "le combat ne modifie pas le plateau")
	_expect(orphans == 0, "aucun événement ne vise une carte absente de l'écran")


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
		var sim := CombatSim.new()
		sim.synergies = syn
		sim.discipline = rng.randi() % 50
		sim.plague = rng.randi() % 5
		sim.chief = n % 2 == 0
		sim.jungle = n % 3 == 0
		sim.run(mine, foes, 3)
		longest = maxi(longest, sim.events.size())
		orphans += _orphans(sim, mine + foes)
	_expect(longest < 4000, "synergies : aucun combat interminable (%d événements)" % longest)
	_expect(orphans == 0, "synergies : aucun événement orphelin")


func _orphans(sim: CombatSim, cards: Array) -> int:
	var alive := {}
	var bad := 0
	for c: CardInst in cards:
		alive[c.uid] = true
	for e in sim.events:
		if e["t"] in ["summon", "revive"]:
			alive[e["u"]] = true
		elif e.has("u") and e["t"] != "blast" and not alive.has(e["u"]):
			if bad == 0 and OS.has_environment("BG_DEBUG"):
				print("  orphelin : ", e)
			bad += 1
		if e["t"] == "death":
			alive.erase(e["u"])
	return bad


## Effets ciblés : une cible par déclenchement, deux une fois fusionnés, multipliées par Brann.
func _targets() -> void:
	_fresh()
	var a := _put("chat", 0)
	var b := _put("ours", 1)
	var d := _put("croco", 2)
	var flag := _hand("x_porte")
	flag.stars = 2
	Game.play_minion(flag)
	_expect(Game.targets_left() == 2, "le Porte-Étendard fusionné demande 2 cibles")
	Game.pick_target(a)
	_expect(a.taunt and not a in Game.valid_targets(flag), "la première cible ne peut pas être reprise")
	Game.pick_target(b)
	_expect(b.taunt and not d.taunt and Game.pending_card() == null, "les deux cibles choisies reçoivent Cible")
	_fresh()
	a = _put("chat", 0)
	b = _put("ours", 1)
	d = _put("croco", 2)
	_put("brann", 3)
	Game.play_minion(_hand("x_porte"))
	_expect(Game.targets_left() == 2, "avec Brann, le Porte-Étendard demande 2 cibles")
	Game.pick_target(a)
	Game.pick_target(d)
	_expect(a.taunt and d.taunt and not b.taunt, "avec Brann, les deux cibles reçoivent Cible")
	Game.board[3].stars = 2
	var hp0 := b.max_hp
	Game.play_minion(_hand("h_medecin"))
	for i in 3:
		Game.pick_target(b)
	_expect(b.max_hp == hp0 + 3 and Game.pending_card() == null, "Brann fusionné : 3 bonus, même sur un seul serviteur")
	_fresh()
	a = _put("ours", 0)
	a.atk = 2
	a.hp = 9
	a.max_hp = 9
	var swap := _hand("w_alchimiste")
	swap.stars = 2
	Game.play_minion(swap)
	_expect(a.atk == 15 and a.max_hp == 8, "l'Alchimiste ne défait pas son propre échange")


## Mesure tout ce qu'un effet de taverne peut changer.
func _worth() -> Array:
	var stats := 0
	var shields := 0
	var reborn := 0
	for c in Game.minions_on_board():
		stats += c.atk + c.max_hp
		shields += int(c.shield)
		reborn += int(c.reborn)
	var cards := Game.waiting.size()
	var fusions := 0
	for c: CardInst in Game.hand:
		cards += 1 if c.stars == 1 else c.stars + 1
		fusions += int(c.stars > 1)
	return [stats, shields, reborn, cards, Game.choices.size(), Game.gold - 3 * fusions, Game.gold_next, Game.gold_bonus,
		Game.free_rerolls, Game.power_atk + Game.power_hp, Game.plague, Game.forest_atk + Game.forest_hp]


## stars : 0 = l'aura ne fait rien (témoin), 1 = elle double, 2 = elle triple.
func _tavern_gain(id: String, amp: String, stars: int) -> Array:
	_fresh()
	Game.auto_aim = true
	Game.gold = 5
	Game.plague = 3
	Game.last_beasts = 2
	Game.last_undead = 2
	Game.spells_turn = 1
	Game.tech_turn = 1
	if id == "x_mecene":
		Game.gold = 0
	for i in 3:
		_put(["ours", "zombie", "arbre"][i], i)
	if id == "m_croque":
		for i in 3:
			_put("main", 4 + i)
	_put(amp, 3).stars = stars
	if id == "k_grue":
		Game.board[0].shield = true
	if id == "w_sablier":
		_hand("t_lame")
	var c: CardInst
	if amp == "brann":
		c = _hand(id)
	else:
		Game.board[6] = null
		c = _put(id, 6)
	if id == "h_capitaine":
		c.stars = 2
	var before := _worth()
	if amp == "brann":
		before[3] -= 1
		before[0] += c.atk + c.max_hp
		before[1] += int(c.shield)
		before[2] += int(c.reborn)
		Game.play_minion(c)
	else:
		Game.end_of_turn()
	var after := _worth()
	var out := []
	for i in before.size():
		out.append(after[i] - before[i])
	return out


func _death_gain(id: String, stars: int) -> Array:
	var sim := CombatSim.new()
	sim.rng.seed = 7
	sim._plague_now = [0, 0]
	var titus := _unit("titus", 1, 500)
	titus.stars = stars
	var x := _unit(id, 4, 5)
	var hurt := _unit("golem", 1, 500)
	sim._place([x, titus, hurt], 0)
	sim._place([_unit("golem", 1, 9000), _unit("golem", 1, 9000)], 1)
	var me: CardInst = sim.sides[0][0]
	me.counter = 3
	me.reborn = false
	var friend: CardInst = sim.sides[0][2]
	friend.hp = 100
	(sim.sides[0][1] as CardInst).hp = 100
	var total := func() -> Array:
		var foes := 0
		for u in sim._alive(1):
			foes -= u.hp
		var mine := 0
		for u in sim._alive(0):
			if u != me:
				mine += u.atk + u.hp
		return [foes, mine, sim._alive(0).size() - int(not me.dead), sim.loot.size(), sim.plague_gain, sim.forest_gain.x + sim.forest_gain.y, sim.gold_next, sim.gold_max_gain]
	var before: Array = total.call()
	me.hp = 0
	sim._resolve_deaths()
	var after: Array = total.call()
	var out := []
	for i in before.size():
		out.append(after[i] - before[i])
	return out


## Brann, Titus et l'Horloger, essayés avec chaque carte du jeu : ×2, puis ×3 une fois fusionnés.
func _amplifiers() -> void:
	for set_up: Array in [["cri", "brann"], ["fin", "x_horloger"], ["rale", "titus"]]:
		var bad := []
		var mute := []
		var count := 0
		for id: String in Cards.MINIONS:
			if not set_up[0] in Cards.tags(id) or id == "clone":
				continue
			count += 1
			var got := []
			for stars in 3:
				got.append(_death_gain(id, stars) if set_up[1] == "titus" else _tavern_gain(id, set_up[1], stars))
			if got[0].all(func(v: int) -> bool: return v <= 0):
				mute.append(id)
			for i in got[0].size():
				var one: int = got[0][i]
				# Un Bouclier ne se cumule pas sur un serviteur qui l'a déjà.
				if id == "k_reacteur" and i == 1:
					continue
				if one > 0 and (got[1][i] < 2 * one or got[2][i] < 3 * one):
					bad.append("%s %s" % [id, [one, got[1][i], got[2][i]]])
		_expect(bad.is_empty(), "%s double puis triple ses %d cartes %s" % [set_up[1], count, bad])
		_expect(mute.is_empty(), "%s : effet mesuré sur chaque carte %s" % [set_up[1], mute])
	Game.auto_aim = false
