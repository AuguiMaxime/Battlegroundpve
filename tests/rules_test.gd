extends Node
## Vérifie les règles : fusion, Puissance, Forêt, Fléau, cris, fins de tour, combats et boss.
##   godot --headless --path . res://tests/rules_test.tscn

var _fails := 0


func _ready() -> void:
	# Jamais la vraie sauvegarde du joueur, du premier au dernier test.
	Profile.path = "user://rules_profile.json"
	Game.autosave = false
	_fusion()
	_power()
	_cries()
	_targets()
	_amplifiers()
	_fused_cries()
	_afternoon()
	_heroes()
	_sets_v2()
	_limits()
	_boons()
	_closing()
	_late_fusions()
	_first_turn()
	_big_units()
	_titanic_fixes()
	_requests()
	_turns()
	_economy()
	_combat()
	_bosses()
	_pack_and_discover()
	_modes()
	_new_rules()
	_specials()
	_every_card()
	_synergy_fuzz()
	if FileAccess.file_exists(Profile.path):
		DirAccess.remove_absolute(Profile.path)
	print("Tout est bon" if _fails == 0 else "%d échec(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _expect(ok: bool, what: String) -> void:
	print("OK    " if ok else "ÉCHEC ", what)
	_fails += int(not ok)


func _fresh(sets: Array = []) -> void:
	Game.auto_aim = false
	# Lucky : un pouvoir qui ne se déclenche jamais tout seul.
	Game.new_run("lucky", "survie", "moyen", sets)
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


func _boulon() -> void:
	for id: String in Cards.MINIONS.keys() + Cards.SPECIALS.keys():
		var hp: int = Cards.row(id)[2]
		_expect(hp == 1 if "rale" in Cards.tags(id) else hp >= 3, "PV de base de %s (%d)" % [id, hp])
	_fresh(["meca"])
	var bolt := _hand("k_boulon")
	Game.play_minion(bolt)
	_expect(Game.hand.size() == 1 and Game.hand[0].genre() == "meca" and Cards.tier(Game.hand[0].id) == 1 and Game.hand[0].id != "k_boulon", "Boulon : ajoute un autre Méca de niveau 1")
	_expect(bolt.atk == 2 and bolt.max_hp == 3, "Boulon ne se renforce pas lui-même")
	Game.hand.clear()
	var dog := _hand("dogmeca")
	Game.play_minion(dog)
	_expect(dog.atk == 5 and dog.max_hp == 3 and Game.hand.is_empty(), "Boulon : +2/+2 au Méca joué, sans nouvelle carte")
	var bear := _hand("ours")
	var was := bear.atk
	Game.play_minion(bear)
	_expect(bear.atk == was, "Boulon : rien pour les autres sets")
	print("Boulon : ", Cards.describe("k_boulon", 1), " / ", Cards.describe("k_boulon", 3))


func _scaling() -> void:
	# Humains : l'Entraînement monte à chaque fusion, et l'Humain qui fusionne le reçoit.
	_fresh(["humain"])
	var h := _put("sniper", 0)
	var mate := _put("martyr", 1)
	h.atk = 100
	h.max_hp = 100
	h.hp = 100
	var d := Cards.DRILL_STEP
	Game._level_up(h, 1)
	_expect(Game.drill == d and h.atk == 100 + d and h.max_hp == 100 + d, "1re fusion d'un Humain : Entraînement +%d" % d)
	Game._level_up(h, 2)
	_expect(Game.drill == 3 * d and h.atk == 100 + 6 * d, "puis chaque fusion donne tout le compteur (%d)" % h.atk)
	var fresh_atk := mate.atk
	Game._level_up(mate, 1)
	_expect(mate.atk == fresh_atk + 4 * d and h.atk == 100 + 6 * d, "un autre Humain profite du compteur déjà monté")
	Game._level_up(_put("robot", 2), 1)
	_expect(Game.drill == 4 * d, "les autres sets ne font pas monter l'Entraînement")
	# Un seul Humain nourri toute la partie ne devient plus un monstre.
	_fresh(["humain"])
	h = _put("sniper", 0)
	Game._level_up(h, 17)
	_expect(h.stars == 18 and h.atk < 800, "un Humain niveau 18 reste raisonnable (%d)" % h.atk)
	# Niveaux gagnés en combat : même calcul pendant et après.
	_fresh(["humain"])
	Game.drill = 10
	var ring := Game._new_sim()
	ring._place([_unit("sniper", 1000, 1000)], 0)
	ring.sides[0][0].origin = 5
	ring._raise(ring.sides[0][0], 3)
	_expect(ring.sides[0][0].atk == 1030 + 6 * d and ring.drill == 10 + 3 * d, "3 niveaux d'un coup en combat suivent le compteur (%d)" % ring.sides[0][0].atk)
	# Mécas : 5 Boucliers au maximum, les autres s'arrêtent à 3.
	_fresh(["meca"])
	var bot := _put("robot", 0)
	var man := _put("chope", 1)
	for i in 6:
		Game._shield_up(bot)
		man.add_shields()
	_expect(bot.shields == 5 and man.shields == 3, "les Mécas cumulent 5 Boucliers (%d et %d)" % [bot.shields, man.shields])
	var other := _put("dogmeca", 2)
	var cell := _hand("k_condensateur")
	Game.play_minion(cell)
	_expect(Game.pending_card() == cell and Game.valid_targets(cell) == [bot, other], "Condensateur : attend le choix d'un autre Méca")
	bot.shields = 4
	Game.pick_target(bot)
	_expect(bot.shields == 5 and other.shields == 0 and man.shields == 3 and Game.pending_card() == null, "Condensateur : un Bouclier à un seul Méca")
	Game.board.fill(null)
	var g := _put("k_generateur", 0)
	Game.end_of_turn()
	_expect(g.shields == 1 and g.atk == 5 + 1 and g.max_hp == 8 + 1, "Générateur : une charge, puis +1/+1 par charge (%d/%d)" % [g.atk, g.max_hp])
	Game.end_of_turn()
	_expect(g.shields == 2 and g.atk == 6 + 2 * 2 and g.max_hp == 9 + 2 * 2, "puis +2/+2 par charge au tour suivant (%d/%d)" % [g.atk, g.max_hp])
	g.stars = 4
	Game.end_of_turn()
	_expect(g.shields == 3, "Générateur fusionné : toujours 1 seule charge")
	var arena := CombatSim.new()
	arena.run([bot], [_unit("chope", 1, 5000)], 1)
	_expect(arena.events.filter(func(e: Dictionary) -> bool: return e["t"] == "shield" and e["u"] == bot.uid).size() == 5, "chaque charge de Bouclier annule un coup")
	# Forêt : jamais de Puissance, même en combat, et une fusion qui compte.
	_fresh(["nature"])
	Game.add_power(50, 50)
	_expect(Cards.forest_mult(1, "champi") == 1 and Cards.forest_mult(5, "champi") == 2 and Cards.forest_mult(3, "bonzai") > 2 and Cards.forest_mult(10, "bonzai") > Cards.mult(10, "bonzai"), "la Forêt monte à chaque niveau de fusion")
	_expect("+1/+1" in Cards.describe("champi", 1, 50, 50), "le texte de la Forêt ignore la Puissance")
	var seed_card := _put("n_cerf", 0)
	seed_card.hp = 1
	seed_card.max_hp = 1
	var fight := Game.fight([_unit("chope", 5, 5000)] as Array[CardInst])
	_expect(fight.forest_gain == Vector2i(3, 3), "la Forêt gagnée en combat ignore la Puissance %s" % fight.forest_gain)


## Une carte reçue en fin de tour ne retire personne du plateau avant le combat.
func _held_fusions() -> void:
	_fresh(["meca"])
	var one := _put("robot", 0)
	var two := _put("robot", 1)
	var host := _put("aigle", 2)
	host.stars = 3
	_put("k_turbine", 3)
	Game._fusions_held = true
	Game._add("robot")
	Game._add("aigle")
	Game._fusions_held = false
	var sim := Game.fight([_unit("chope", 1, 50)] as Array[CardInst])
	_expect(one in Game.board and two in Game.board, "les 2 Robots restent sur le plateau pour le combat")
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "attack" and e["a"] in [one.uid, two.uid]), "et ils se battent")
	_expect(host.stars == 3, "l'Aigle attend aussi la fin du combat")
	Game.end_combat()
	_expect(not one in Game.board and Game.hand.any(func(c: CardInst) -> bool: return c.id == "robot" and c.stars >= 2), "après le combat, les 3 Robots fusionnent")
	_expect(host.stars >= 4 and host in Game.board, "et l'Aigle absorbe sa copie")
	_expect(not Game._fusions_held, "les fusions reprennent normalement")


## « Une fois posé » : niveau de fusion 2 au maximum, d'où que vienne le niveau.
func _cry_cap() -> void:
	for id: String in Cards.MINIONS:
		_expect((Cards.max_stars(id) == 2) == ("cri" in Cards.tags(id)), "limite de fusion de %s" % id)
	_fresh()
	for i in 4:
		Game._add("marchande")
	var got := Game.hand.filter(func(c: CardInst) -> bool: return c.id == "marchande").map(func(c: CardInst) -> int: return c.stars)
	got.sort()
	_expect(got == [1, 2], "la 4e Marchande reste à part %s" % [got])
	for i in 2:
		Game._add("marchande")
	got = Game.hand.filter(func(c: CardInst) -> bool: return c.id == "marchande").map(func(c: CardInst) -> int: return c.stars)
	_expect(got == [2, 2], "3 autres Marchandes forment une deuxième carte de niveau 2 %s" % [got])
	var top := _put("marchande", 0)
	Game._level_up(top, 5)
	_expect(top.stars == 2 and not top in Game.spell_targets(CardInst.make("s_fusion")) and not top in Game.spell_targets(CardInst.make("t_exo")), "aucun sort ne dépasse le niveau 2")
	top.stars = 9
	_expect(CardInst.from_dict(top.to_dict()).stars == 2, "une ancienne partie est ramenée au niveau 2")
	top.stars = 2
	var sim := CombatSim.new()
	sim._place([top], 0)
	sim._raise(sim.sides[0][0], 3)
	_expect(sim.sides[0][0].stars == 2 and sim.levels.is_empty(), "ni un effet de combat")


func _fusion() -> void:
	_cry_cap()
	_held_fusions()
	_scaling()
	_boulon()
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
	Game._level_up(h, 1)
	var raw := CardInst.make("sniper")
	_expect(h.atk == raw.atk + Cards.DRILL_STEP and h.max_hp == raw.max_hp + Cards.DRILL_STEP, "la première fusion donne l'Entraînement")
	# Le même niveau gagné en combat donne autant.
	var fight := CombatSim.new()
	fight._place([_unit("sniper", 10, 10)], 0)
	fight._raise(fight.sides[0][0], 1)
	_expect(fight.sides[0][0].atk == 10 + Cards.DRILL_STEP and fight.sides[0][0].max_hp == 10 + Cards.DRILL_STEP, "même en combat")
	_fresh()
	h = _put("sniper", 0)
	var before := h.atk
	Game._level_up(h, 4)
	_expect(h.stars == 5 and h.atk > before * 2 and h.title() == "Tireur d'Élite", "un Humain évolue au niveau 5")


func _power() -> void:
	_fresh()
	_put("x_grand_maitre", 0)
	_put("x_herboriste", 1)
	Game._start_of_turn()
	_expect(Game.power_atk == 1 and Game.power_hp == 2, "Début du tour : Grand Maître +1/+1, Herboriste +1 PV")
	Game.power_hp = 1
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
	var zhp := zombie.max_hp
	Game.add_plague(1, 2)
	_expect(zombie.max_hp == zhp + 2 and Game._new_card("main").max_hp == int(Cards.row("main")[2]) + 2, "le Fléau donne aussi des PV")
	_expect(Game.plague == 1 and zombie.atk == 3 and Game._new_card("main").atk == 3, "le Fléau donne de l'ATQ à tous les Morts-vivants")


func _cries() -> void:
	_fresh()
	Game.play_minion(_hand("brann"))
	var gold := Game.gold
	Game.play_minion(_hand("marchande"))
	_expect(Game.gold == gold + 2, "Brann double les cris de guerre")
	Game.board[0].stars = 5
	gold = Game.gold
	Game.play_minion(_hand("marchande"))
	_expect(Game.gold == gold + 3, "Brann niveau 5 les triple")
	# Cri de guerre ciblé
	_fresh(["humain"])
	var a := _put("sniper", 0)
	var b := _put("chope", 1)
	Game.play_minion(_hand("x_maitre_etoiles"))
	_expect(Game.pending_card() != null and Game.pending_card().id == "x_maitre_etoiles", "le Maître des Étoiles attend sa cible")
	Game.pick_target(b)
	_expect(b.atk >= (Cards.row("chope")[1] as int) + 3 and a.atk == Cards.row("sniper")[1], "la cible choisie reçoit le bonus (Discipline comprise)")
	Game.play_minion(_hand("x_maitre_etoiles"))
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
	_put("x_tavernier", 0)
	Game.end_of_turn()
	_expect(Game.power_hp == 2, "Fin du tour : le Tavernier donne Puissance +2 PV")
	_expect(Cards.amount("x_tavernier", 2, 6) == 7 and "+7 PV" in Cards.describe("x_tavernier", 6), "Tavernier : +1 par niveau de fusion, soit +7 au niveau 6")
	Game.power_hp = 0
	_put("x_horloger", 1)
	Game.end_of_turn()
	_expect(Game.power_hp == 4, "l'Horloger double les fins de tour")
	Game.power_hp = 0
	Game.board[1].stars = 5
	Game.end_of_turn()
	_expect(Game.power_hp == 6, "l'Horloger niveau 5 les triple")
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
	_put("l", 0)
	Game.last_outcome = "lose"
	Game._next_turn(true)
	_expect(Game.gold_bonus == 1 and Game.gold == Game.max_gold(), "Début du tour : L donne 1 or maximum")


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
	sim.mirror = 0
	sim._place([_unit("demon", 1, 1), _unit("chope", 1, 90)], 0)
	sim._place([_unit("chope", 1, 90)], 1)
	sim._fallen[0].append(_unit("liche", 7, 8))
	sim.sides[0][0].hp = 0
	sim._resolve_deaths()
	_expect(sim._alive(0).any(func(u: CardInst) -> bool: return u.id == "liche" and u.atk == 7 and u.hp == 8), "le Démon invoque une copie du premier Mort-vivant tombé")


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
	_expect(Sets.LIST.keys().all(func(s: String) -> bool: return Sets.steps(s) == [1, 3, 5]), "paliers à 1, 3 et 5 cartes pour tous les sets")
	_expect(wolves.size() == floori(sim._deaths / 5.0) and (wolves[0]["card"] as CardInst).atk == 6, "Loi de la meute : un Loup 6/6 (niveau 3) arrive toutes les 5 morts")
	# Armée éternelle : 8 ennemis tombent, puis 5 alliés.
	_expect(Sets.step(2, "mort") == 1 and Sets.step(3, "mort") == 2 and Sets.step(5, "mort") == 3, "le palier des Morts-vivants suit leur nombre")
	for army in [0, 1, 2, 3]:
		sim = CombatSim.new()
		sim.synergies = {"mort": army}
		var dead_foes: Array = []
		for i in 8:
			dead_foes.append(_unit("chope", 1, 1))
		var fodder: Array = []
		for i in 5:
			fodder.append(_unit("chope", 1, 1))
		sim._place(fodder, 0)
		sim._place(dead_foes, 1)
		for s in [1, 0]:
			for u in sim.sides[s]:
				u.hp = 0
			sim._resolve_deaths()
		_expect(sim._all_deaths == 13 and sim.plague_gain == [0, 8, 8, 9][army] and sim.plague_hp_gain == [0, 8, 8, 8][army] and sim.loot.count("mort|") == [0, 0, 1, 1][army], "Armée éternelle, palier %d : Fléau +%d" % [army, sim.plague_gain])
	# Cartes de set : elles ajoutent ou invoquent des serviteurs de leur set.
	_fresh(["bete", "mort"])
	Game.level = 3
	Game.hand.clear()
	_put("b_maitre", 0)
	Game._cry(Game.board[0])
	_expect(Game.hand.size() == 2 and Game.hand.all(func(c: CardInst) -> bool: return c.genre() == "bete" and Cards.tier(c.id) <= 3), "le Maître des Bêtes ajoute 2 Bêtes de niveau 3 ou moins")
	Game.hand.clear()
	Game._spell(CardInst.make("b_ruee"), null)
	_expect(Game.minions_on_board().filter(func(c: CardInst) -> bool: return c.genre() == "bete").size() == 3, "Ruée Sauvage invoque 2 Bêtes")
	_fresh()
	_put("ours", 0)
	_put("x_maitre_etoiles", 1)
	_expect(Game.board[0] in Game.valid_targets(Game.board[1]), "le Maître des Étoiles peut viser une Bête")
	# Médecin et Forgeron : un autre serviteur au hasard, 2 une fois fusionné.
	for kind: Array in [["h_medecin", 1, 1], ["h_medecin", 2, 1], ["forgeron", 1, 3], ["forgeron", 2, 3]]:
		var stars: int = kind[1]
		_fresh()
		for i in 3:
			_put(["ours", "chat", "croco"][i], i)
		var full: int = Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.atk, 0)
		var medic := _hand(kind[0])
		medic.stars = stars
		Game.play_minion(medic)
		var now: int = Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.atk, 0)
		_expect(Game.pending_card() == null and now - full - medic.atk == stars * int(kind[2]) and medic.atk == int(Cards.row(kind[0])[1]), "%s niveau %d : +%d ATQ à %d autre(s) au hasard" % [medic.title(), stars, kind[2], stars])
	# Éclaireur : jamais plus de 1 or maximum.
	_fresh()
	_put("brann", 0).stars = 5
	var scout := _hand("x_eclaireur")
	scout.stars = 2
	var cap_gold: int = Game.gold_bonus
	Game.play_minion(scout)
	Game._return(scout)
	Game.play_minion(scout)
	_expect(Game.gold_bonus == cap_gold + 1, "Éclaireur fusionné, avec Brann et reposé : +1 or maximum (%d)" % [Game.gold_bonus - cap_gold])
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


## Fusionné puis reposé, chaque « Une fois posé » vaut le double.
func _fused_cries() -> void:
	var bad := []
	for id: String in Cards.MINIONS:
		if not "cri" in Cards.tags(id) or id in ["clone", "sp_double", "heraut", "h_garde_nuit", "x_sacrificateur", "b_corbeau", "feu_follet", "x_eclaireur"]:
			continue
		var got := []
		for stars in [1, 2]:
			_fresh()
			Game.auto_aim = true
			Game.gold = 5
			for i in 3:
				_put(["ours", "zombie", "arbre"][i], i)
			if id == "m_rat":
				_put("w_familier", 0)
				_put("robot", 1)
			var c := _hand(id)
			c.stars = stars
			var before := _worth()
			before[0] += c.atk + c.max_hp
			before[1] += c.shields
			before[2] += c.lives
			# La carte quitte la main pour le plateau : son propre poids ne compte pas.
			Game.play_minion(c)
			var after := _worth()
			var diff := []
			for i in before.size():
				diff.append(after[i] - before[i])
			diff[3] += int(stars > 1)
			diff[5] -= 3 * int(stars > 1)
			got.append(diff)
		for i in got[0].size():
			if got[0][i] > 0 and got[1][i] < 2 * got[0][i]:
				bad.append("%s %s" % [id, [i, got[0][i], got[1][i]]])
	_expect(bad.is_empty(), "un « Une fois posé » fusionné et reposé vaut le double %s" % [bad])
	# Par le vrai chemin : trois copies, la fusion arrive en main, on la pose, on la renvoie, on la repose.
	_fresh()
	for i in 3:
		_hand("marchande")
	Game._check_fusion()
	var f: CardInst = Game.hand[0]
	var gold := Game.gold
	Game.play_minion(f)
	_expect(f.stars == 2 and Game.gold == gold + 2, "la Marchande fusionnée donne 2 or")
	Game._return(f)
	gold = Game.gold
	Game.play_minion(f)
	_expect(Game.gold == gold + 2, "reposée, elle redonne 2 or")
	Game.auto_aim = false


## Les demandes du 19 décembre après-midi.
func _afternoon() -> void:
	_fresh()
	var all := [_put("chope", 0), _put("ours", 1)]
	var atk: int = all[1].atk
	Game._spell(CardInst.make("t_super"), all[0])
	_expect(all[0].atk == CardInst.make("chope").atk + 6 and all[0].shields == 1 and all[1].atk == atk, "Super-Soldat : +6/+6 et Bouclier à un seul serviteur")
	# Les cartes qui relancent les sorts ne doublent pas les niveaux de fusion.
	_put("paladin", 3)
	var exo := _hand("t_exo")
	Game.cast(exo, all[0])
	_expect(all[0].stars == 2, "Exosquelette donne toujours 1 seul niveau")
	var said := [""]
	var hear := func(t: String, _good: bool) -> void: said[0] += t + "\n"
	Game.toast.connect(hear)
	Game.cast(_hand("t_super"), all[1])
	Game.toast.disconnect(hear)
	_expect("Paladin" in said[0] and "×2" in said[0], "un message dit pourquoi un sort est relancé")
	# Métamorphose à la taverne
	_fresh()
	Game.shop.resize(5)
	Game.shop[0] = CardInst.make("chope")
	Game.shop[0].buff(7, 7)
	var morph := _hand("s_metamorphose")
	_expect(Game.shop[0] in Game.spell_targets(morph), "la Métamorphose vise les cartes à vendre")
	Game.cast(morph, Game.shop[0])
	_expect(Game.shop[0] != null and Cards.tier(Game.shop[0].id) == Cards.tier("chope") + 1 and not morph in Game.hand and Game.minions_on_board().is_empty(), "la carte à vendre change et reste à vendre")
	_expect(Game.buy(Game.shop[0]) and Game.hand.size() == 1, "elle s'achète ensuite normalement")
	# Boucher
	_fresh()
	var sim := CombatSim.new()
	var butcher := _unit("boucher", 5, 1)
	sim.run([butcher], [_unit("chope", 5, 900), _unit("chope", 5, 900), _unit("chope", 5, 900)], 1)
	var shots := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "shot")
	_expect(shots.size() == 1, "le Boucher touche un seul ennemi à sa mort")
	for stars in [1, 2, 10]:
		sim = CombatSim.new()
		var wail := _unit("m_banshee", 5, 1)
		wail.stars = stars
		sim.run([wail], [_unit("chope", 5, 900)], 1)
		_expect(sim.loot.count("mort|") == mini(stars, 2), "Banshee niveau %d : %d Morts-vivants" % [stars, sim.loot.size()])
	# Le Boucher aux 26 Renaissances d'une ancienne partie est ramené à 5.
	var old := CardInst.from_dict({"id": "boucher", "reborn": 26, "shield": 9, "atk": 5, "hp": 1})
	sim = CombatSim.new()
	old.temp_lives = 1
	sim.run([old], [_unit("chope", 5, 90000)], 1)
	_expect(old.lives == 5 and old.shields == 5 and _count(sim, "revive") == 5, "5 Renaissances au maximum, même avec Traque (%d)" % _count(sim, "revive"))
	# Bonus entre deux combats
	_expect(not Bonuses.LIST.has("gold_cap") and Bonuses.LIST.keys().all(func(id: String) -> bool: return not "or maximum" in Bonuses.info(id)[1]), "plus d'or maximum dans les bonus")
	for e: String in Events.LIST:
		_expect(Events.LIST[e]["options"].all(func(id: String) -> bool: return not "or maximum" in Bonuses.info(id)[1]), "ni dans la rencontre %s" % e)
	# Zones des ennemis de campagne
	var waves := 0
	var with_area := 0
	for d: String in Campaign.DIFFICULTIES:
		for t in range(1, 21):
			var foes := Campaign.team(t, d, 5)
			var n := foes.filter(func(c: CardInst) -> bool: return c.area != "").size()
			if t < Campaign.AREA_FROM:
				_expect(n == 0, "pas de zone à la manche %d" % t)
			else:
				waves += 1
				with_area += int(n > 0 or foes.any(func(c: CardInst) -> bool: return c.id in Campaign.AREA_OWN or c.id.begins_with("boss_")))
	_expect(with_area >= waves * 0.9, "presque toutes les vagues ont une attaque de zone (%d sur %d)" % [with_area, waves])
	var cut := _unit("chope", 10, 900)
	cut.area = "fente"
	cut.area_k = 0.5
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 900), _unit("chope", 1, 900), _unit("chope", 1, 900)], [cut], 1)
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "wave" and e["a"] == cut.uid), "le Coup large touche les voisins")
	var boom := _unit("chope", 10, 1)
	boom.area = "explosion"
	boom.area_k = 0.5
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 900), _unit("chope", 1, 900), _unit("chope", 1, 900)], [boom], 1)
	_expect(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "shot" and e["a"] == boom.uid).size() == 2, "l'Explosion touche 2 serviteurs")


func _hero(id: String, sets: Array = []) -> void:
	Game.auto_aim = false
	Game.new_run(id, "survie", "moyen", sets)
	Game.gold = 100


## Les pouvoirs corrigés par Max.
func _heroes() -> void:
	_hero("raph")
	var base := CardInst.make("chope")
	var a := _hand("chope")
	Game.play_minion(a)
	_expect(a.atk == base.atk + 2 and a.max_hp == base.max_hp + 2 and not Game.can_power(), "Raph : +2/+2 au tour 1, dès le premier serviteur posé")
	Game.play_minion(_hand("ours"))
	_expect(a.atk + Game.board[1].atk == base.atk + 2 + CardInst.make("ours").atk, "Raph n'agit qu'une fois par tour")
	var sum := func() -> int: return Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.atk, 0)
	var before: int = sum.call()
	Game._next_turn(true)
	_expect(sum.call() == before + 3, "Raph : +3/+3 au tour 2, tout seul")
	_hero("sultan")
	Game.last_outcome = "win"
	var normal := Game.max_gold()
	Game._next_turn(false)
	_expect(Game.gold == normal, "le Sultan n'a plus d'or en plus après une victoire")
	_hero("gingerina")
	_expect(Game.hand.size() == 1 and Game.hand[0].is_spell(), "Gingerina : un sort dès le tour 1")
	Game._next_turn(true)
	_expect(Game.hand.size() == 2 and Game.hand[1].is_spell(), "Gingerina : un sort à chaque tour")
	_hero("leo")
	for i in 5:
		_expect(Game.hand.is_empty(), "Léo attend 5 ventes")
		Game.sell(_hand("chat"))
	_expect(Game.hand.size() == 1 and not Game.hand[0].is_spell() and Game.sold == 0, "Léo : un serviteur à la 5e vente")
	_hero("kaito")
	a = _put("chope", 0)
	a.atk = 10
	var sim := Game.fight([_unit("chope", 1, 500)] as Array[CardInst])
	_expect(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["u"] == a.uid and e["atk"] == 20) and a.atk == 10, "Kaito double l'ATQ du premier serviteur pour le combat seulement")
	_hero("sylva")
	Game.turn = 4
	a = _put("chope", 0)
	Game.gold = 0
	_expect(Game.use_power() and a.max_hp == base.max_hp + 4, "Sylva : gratuit, +4 PV au tour 4")
	_hero("morgane")
	Game.turn = 4
	a = _put("chope", 0)
	_expect(Game.use_power() and a.atk == base.atk + 4 and Game.gold == 99, "Morgane : +4 ATQ au tour 4 pour 1 or")
	_hero("mira", ["humain"])
	Game.level = 3
	var kinds := {}
	for i in 60:
		Game.power_used = false
		Game.gold = 10
		Game.hand.clear()
		Game.use_power()
		kinds[Cards.genre(Game.hand[0].id)] = true
		_expect(Cards.tier(Game.hand[0].id) == 3, "Mira : un serviteur du niveau de la taverne") if Cards.tier(Game.hand[0].id) != 3 else null
	_expect(kinds.size() >= 5, "Mira pioche dans tous les sets %s" % [kinds.keys()])
	_hero("djinn")
	_expect(Game.power_atk == 1 and Game.power_hp == 1 and not Game.can_power(), "Djinn : +1/+1 de Puissance dès le tour 1, sans rien payer")
	for i in 4:
		Game._next_turn(true)
	_expect(Game.power_atk == 5 and Game.power_hp == 5, "Djinn : la Puissance grandit à chaque tour et reste")
	_hero("shen")
	_put("chope", 0)
	_put("ours", 1)
	Game._next_turn(true)
	_expect(Game.choices.size() == 1 and Game.choices[0]["options"].all(func(id: String) -> bool: return id in ["chope", "ours"]), "Shen : au tour 2, un choix parmi son plateau")
	Game.choose("ours")
	_expect(Game.hand.size() == 1 and Game.hand[0].id == "ours", "et la carte choisie arrive en main")
	Game._next_turn(true)
	_expect(Game.choices.is_empty(), "Shen : rien au tour 3")


## La taverne joue les effets de fin de tour avant le combat : une seule fois, dans le même ordre.
func _closing() -> void:
	var ends := []
	for early in [false, true]:
		_fresh()
		Game.rng.seed = 7
		for i in 4:
			_put(["chope", "moine", "x_horloger", "x_tresorier"][i], i)
		Game.perks.append_array(["all_hp", "w_buff", "w_buff"])
		if early:
			var steps := Game.start_closing()
			_expect(steps.size() == 5 and steps[0][0] == Game.board[0].uid and steps[4][0] == -1, "une étape par carte, puis les bonus (%d)" % steps.size())
			for s: Array in steps:
				s[1].call()
		var seen := Game.gold_bonus
		Game.fight([_unit("zombie3", 1, 1)] as Array[CardInst])
		_expect(not Game.closing and (not early or seen == Game.gold_bonus), "le combat ne rejoue pas la fin du tour")
		ends.append([Game.gold_bonus, Game.minions_on_board().map(func(c: CardInst) -> Array: return [c.atk, c.max_hp])])
	_expect(ends[0] == ends[1], "même résultat en taverne ou juste avant le combat %s" % [ends])


## Les unités de taverne 5, 6 et 7 ajoutées le 20/12, et le Démolisseur.
func _big_units() -> void:
	var big := {"bete": ["b_matriarche", "b_fenrir", "b_hydre"], "humain": ["h_instructeur", "h_ingenieure", "h_stratege"], "meca": ["k_forteresse", "k_colosse", "k_vaisseau"],
		"mort": ["m_reine", "m_abomination", "m_roi_os"], "nature": ["n_gardienne", "n_treant", "n_gaia"], "sorcier": ["w_runiste", "w_archonte", "w_dame"]}
	for g: String in big:
		_expect(range(3).all(func(i: int) -> bool: return Cards.tier(big[g][i]) == 5 + i and Cards.genre(big[g][i]) == g), "%s : une unité de plus en taverne 5, 6 et 7" % g)
	# Gain d'ATQ de u après `what`, dans un camp qui contient aussi `mates`.
	var arena := func(id: String, mates: Array, set_up: Callable, what: Callable) -> Array:
		var sim := CombatSim.new()
		sim._plague_now = [0, 0]
		var all: Array = [_unit(id, 5, 5000)]
		for m: String in mates:
			all.append(_unit(m, 1, 50))
		sim._place(all, 0)
		sim._place([_unit("chope", 1, 9000), _unit("chope", 1, 1)], 1)
		set_up.call(sim)
		var before: Array = sim.sides[0].map(func(c: CardInst) -> int: return c.atk)
		var team: Array = sim.sides[0].duplicate()
		what.call(sim)
		var out := []
		for i in team.size():
			out.append(team[i].atk - before[i])
		return [out, sim]
	var none := func(_s: CombatSim) -> void: pass
	var start := func(s: CombatSim) -> void: s._start_of_combat()
	var r: Array = arena.call("b_fenrir", ["chat"], none, func(s: CombatSim) -> void:
		s.sides[1][1].hp = 0
		s._resolve_deaths()
		s.sides[0][1].hp = 0
		s._resolve_deaths())
	_expect(r[0][0] >= 2, "Fenrir : +1/+1 à chaque mort, des deux camps %s" % [r[0]])
	r = arena.call("b_hydre", [], none, func(s: CombatSim) -> void: s._side_attack(0))
	_expect(r[0] == [12] and r[1].events.filter(func(e: Dictionary) -> bool: return e["t"] == "attack").size() == 2, "Hydre : deux attaques, +6/+6 chacune")
	r = arena.call("b_matriarche", ["chope"], none, func(s: CombatSim) -> void:
		s.sides[0][0].hp = 0
		s._resolve_deaths())
	_expect(r[0][1] == 2 and r[1]._alive(0).any(func(c: CardInst) -> bool: return c.id == "b_loup" and c.atk == 4), "Matriarche : +2/+2 et un Loup 4/4")
	_expect(Cards.tier("h_championne") == 7, "Championne en taverne 7")
	r = arena.call("h_stratege", ["chope"], none, func(s: CombatSim) -> void:
		s.sides[0][0].hp = 0
		s._resolve_deaths())
	_expect(r[1].loot == ["special"], "Stratège : une carte spéciale à sa mort %s" % [r[1].loot])
	r = arena.call("x_roi_voleurs", ["chope"], func(s: CombatSim) -> void: s.power = Vector2i(50, 50), func(s: CombatSim) -> void:
		s._on_death(s.sides[0][0])
		s._on_death(s.sides[0][0])
		s.sides[0][0].dead = true)
	_expect(r[0][1] == 1 + 2, "Roi des Voleurs : +1/+1, puis +2/+2, sans la Puissance %s" % [r[0]])
	# Découvertes à la vente, sorts découverts, Trésorier limité.
	for row: Array in [["x_decouv3", 3], ["x_decouv7", 7]]:
		_fresh()
		Game.choices.clear()
		Game.sell(_hand(row[0]))
		_expect(Game.choices.size() == 1 and Game.choices[0]["options"].all(func(o: String) -> bool: return Cards.tier(o) == row[1]), "%s : découvre un serviteur de niveau %d à la vente" % row)
	_fresh()
	Game.choices.clear()
	Game.level = 3
	Game.play_minion(_hand("x_decouv6"))
	_expect(Game.choices.size() == 1 and Game.choices[0]["options"].all(func(o: String) -> bool: return Cards.is_spell(o) and Cards.tier(o) <= 3), "Chasseur de Trésors : découvre un sort de la taverne ou moins")
	for row: Array in [[1, 1], [10, 3]]:
		_fresh()
		Game.choices.clear()
		_put("x_mecene", 0).stars = row[0]
		Game._start_of_turn()
		_expect(Game.choices.size() == row[1], "Mécène niveau %d : %d sort(s) à découvrir" % row)
	_fresh()
	_put("x_tresorier", 0).stars = 6
	_put("x_tresorier", 1)
	_put("x_horloger", 2)
	var vault: int = Game.gold_bonus
	Game.end_of_turn()
	_expect(Game.gold_bonus == vault + 1, "Trésorier Royal : 1 or maximum par tour au plus")
	Game.turn += 1
	Game.end_of_turn()
	_expect(Game.gold_bonus == vault + 2, "et de nouveau 1 au tour suivant")
	r = arena.call("k_colosse", ["robot"], func(s: CombatSim) -> void:
		s.sides[0][0].shields = 2
		s.sides[0][1].shields = 3, start)
	_expect(r[0][0] == 10, "Colosse : +2 par charge de Bouclier %s" % [r[0]])
	r = arena.call("k_forteresse", ["dogmeca", "chope"], func(s: CombatSim) -> void: s.sides[0][0].shields = 1, func(s: CombatSim) -> void: s._damage(s.sides[0][0], 3, s.sides[1][0]))
	_expect(r[0] == [0, 3, 0], "Forteresse : +3/+3 aux autres Mécas quand elle perd un Bouclier %s" % [r[0]])
	r = arena.call("k_vaisseau", ["dogmeca", "chope"], func(s: CombatSim) -> void: s.sides[0][1].shields = 1, func(s: CombatSim) -> void:
		s.sides[0][0].hp = 0
		s._resolve_deaths())
	_expect(r[0][1] == 3 and r[0][2] == 0 and r[1].sides[0][0].shields == 2, "Vaisseau-Mère : un Bouclier et +3/+3 aux Mécas")
	r = arena.call("m_abomination", ["m_roi_os", "titus"], none, func(s: CombatSim) -> void:
		s.sides[0][1].hp = 0
		s._resolve_deaths())
	# Titus : 2 effets. Abomination : 2 × 3, et 2 × 2 de Fléau.
	_expect(r[0][0] == 10 and r[1].plague_gain == 4, "Abomination : +3/+3 par effet « À sa mort », Titus compris %s" % [r[0]])
	r = arena.call("n_gardienne", ["arbre"], none, func(s: CombatSim) -> void:
		s.sides[0][1].hp = 0
		s._resolve_deaths())
	_expect(r[1].forest_gain == Vector2i(2, 2), "Gardienne : Forêt +2/+2 quand un Arbre meurt")
	r = arena.call("n_gaia", ["chope"], func(s: CombatSim) -> void: s.forest = Vector2i(20, 10), start)
	_expect(r[0] == [10, 10] and r[1].gains.is_empty(), "Gaïa : la moitié de la Forêt à tous, pour ce combat")
	r = arena.call("demolisseur", ["robot"], none, func(s: CombatSim) -> void:
		for i in 7:
			s._give_shield(s.sides[0][1])
			s._damage(s.sides[0][1], 1, s.sides[1][0]))
	_expect(r[0][0] == 4, "Démolisseur : +2/+2 tous les 3 Boucliers perdus, rien quand ils sont donnés %s" % [r[0]])
	# En taverne
	_fresh(["humain"])
	var champ := _put("h_championne", 0)
	var pal := _put("sniper", 1)
	var was := champ.atk
	Game._level_up(pal, 2)
	_expect(champ.atk == was + 3 * Cards.DRILL_STEP, "Championne : gagne l'Entraînement quand un autre Humain fusionne")
	var keep := Game.drill
	Game.hand.clear()
	_put("h_instructeur", 2)
	Game.end_of_turn()
	_expect(Game.drill == keep and Game.hand.size() == 1 and Game.hand[0].id == "h_renforts", "Instructeur : un sort Renforts en fin de tour")
	var seer := CombatSim.new()
	var oracle := _unit("x_oracle", 1, 1)
	oracle.stars = 6
	seer._place([oracle], 0)
	seer._place([_unit("chope", 1, 900)], 1)
	oracle.hp = 0
	seer.sides[0][0].hp = 0
	seer._resolve_deaths()
	_expect(seer.power_gain == Vector2i(2, 2), "Oracle niveau 6 : +2/+2 de Puissance %s" % seer.power_gain)
	_fresh(["nature"])
	Game.add_forest(3, 4)
	_hand("chope")
	var old := Game._new_card("n_treant")
	_expect(old.atk == int(Cards.row("n_treant")[1]) + 9 and old.max_hp == int(Cards.row("n_treant")[2]) + 12 and "(×3)" in Cards.describe("n_treant", 1) and "(×6)" in Cards.describe("n_treant", 5) and not "(×3)" in Cards.describe("n_treant", 5), "Tréant : la Forêt en triple, même la passée")
	_fresh(["mort"])
	_put("m_reine", 0)
	Game.end_of_turn()
	_expect(Game.plague == 1 and Game.plague_hp == 1, "Reine Morte : Fléau +1/+1")
	_fresh(["sorcier"])
	var arch := _put("w_archonte", 0)
	_put("w_runiste", 1)
	var hit := _put("chope", 2)
	was = arch.atk
	var hit0 := hit.atk
	for i in 2:
		Game.cast(_hand("x_provoc"), hit)
	# Arcanes (+20 %) arrondit au-dessus : 6 devient 8, et 3 devient 4.
	_expect(arch.atk == was + 16 and hit.atk == hit0 + 8, "Archonte : +6/+6 à chaque sort ; Runiste : +3/+3 à la cible %s" % [[arch.atk - was, hit.atk - hit0]])
	_fresh(["sorcier"])
	var lady := _put("w_dame", 0)
	was = lady.atk
	Game.power_atk = 7
	Game.end_of_turn()
	_expect(lady.atk == was + 7, "Dame des Arcanes : gagne la Puissance")


## Équilibrage après le test de Max en Titanesque (20/12).
func _titanic_fixes() -> void:
	# Cartes créées : moitié prix. Deux ventes font 1 or, et la demi-pièce se voit.
	_fresh(["meca"])
	Game.gold = 0
	var gold_steps := []
	for i in 4:
		var free := Game._add(["k_drone", "robot", "bombe", "k_mine"][i])
		_expect(free.made and Game.sell_halves(free) == 1 and Game.sell_text(free) == ["1 or pour 2", "+1 or"][i % 2], "le prix d'une carte créée s'affiche sans virgule")
		Game.sell(free)
		gold_steps.append([Game.gold, Game.half_gold])
	_expect(gold_steps == [[0, 1], [1, 0], [1, 1], [2, 0]], "deux cartes créées vendues font 1 or %s" % [gold_steps])
	Game.gold = 50
	Game.shop = [Game._new_card("robot")]
	var paid := Game.shop[0] as CardInst
	Game.buy(paid)
	_expect(not paid.made and Game.sell_text(paid) == "+1 or", "une carte achetée se vend 1 or")
	Game.hand.clear()
	for i in 3:
		Game._add("k_drone")
	_expect(Game.hand.size() == 1 and Game.hand[0].made and Game.sell_text(Game.hand[0]) == "+1 or", "fusion de 3 cartes créées : 1 or")
	Game.hand.clear()
	_hand("k_drone")
	for i in 2:
		Game._add("k_drone")
	_expect(Game.hand.size() == 1 and Game.sell_text(Game.hand[0]) == "+2 or", "fusion avec une carte achetée : 2 or")
	_expect(CardInst.from_dict(Game._add("bombe").to_dict()).made, "la sauvegarde garde le prix d'une carte créée")
	# Plus de limite par tour.
	Game.gold = 0
	for i in 30:
		Game.sell(_hand("k_mine"))
	_expect(Game.gold == 30, "30 cartes vendues : 30 or, sans limite")
	# Un serviteur fusionné se vend 2 or, quel que soit son niveau.
	_fresh(["meca"])
	for pair: Array in [[1, 1], [2, 2], [7, 2]]:
		var old := _put("robot", 0)
		old.stars = pair[0]
		Game.gold = 0
		Game.sell(old)
		_expect(Game.gold == pair[1], "vendre un Robot niveau %d rapporte %d or" % pair)
	# Loup-Garou : +1/+1, puis +1/+1 de plus tous les 3 alliés morts, sans la Puissance.
	var pack := CombatSim.new()
	pack.power = Vector2i(50, 50)
	var dying: Array = [_unit("loup_garou", 1, 500)]
	for i in 6:
		dying.append(_unit("chope", 1, 1))
	pack._place(dying, 0)
	pack._place([_unit("chope", 1, 9000)], 1)
	var wolf: CardInst = pack.sides[0][0]
	var gains := []
	for i in 6:
		var had := wolf.atk
		pack.sides[0][1].hp = 0
		pack._resolve_deaths()
		gains.append(wolf.atk - had)
	_expect(Cards.current(wolf) == 3, "Loup-Garou : le montant affiché est celui du prochain allié mort (%d)" % Cards.current(wolf))
	_expect(gains == [1, 1, 2, 2, 2, 3] and Cards.progress(wolf, {}) == Vector2i(0, 3), "Loup-Garou : le bonus grandit tous les 3 morts, sans la Puissance %s" % [gains])
	# Fenrir, Croco et Dragon : sans la Puissance.
	var lair := CombatSim.new()
	lair.power = Vector2i(100, 100)
	var prey: Array = [_unit("b_fenrir", 1, 500), _unit("croco", 1, 500), _unit("dragon", 1, 500)]
	for i in 6:
		prey.append(_unit("b_louveteau", 1, 1))
	lair._place(prey, 0)
	lair._place([_unit("chope", 1, 9000)], 1)
	var trio: Array = lair.sides[0].slice(0, 3)
	var fen := []
	for i in 6:
		var had_atk: int = trio[0].atk
		lair.sides[0][3].hp = 0
		lair._resolve_deaths()
		fen.append(trio[0].atk - had_atk)
	_expect(fen == [1, 1, 1, 1, 2, 2] and Cards.progress(trio[0], {}) == Vector2i(1, 5), "Fenrir : +1/+1 par mort, +1/+1 de plus tous les 5, sans la Puissance %s" % [fen])
	_expect(trio[1].atk == 1 and trio[1].max_hp == 512 and trio[2].atk == 25 and trio[2].max_hp == 524, "Croco +2 PV et Dragon +4/+4 par Bête morte, sans la Puissance %s" % [[trio[1].max_hp, trio[2].atk]])
	# Porkipic, T-Rex, Rhyno et Léviathan : sans la Puissance.
	for row: Array in [["porkipic", 1, 0], ["trex", 6, 15], ["rhyno", 4, 10], ["leviathan", 9, 18]]:
		var den := CombatSim.new()
		den.power = Vector2i(100, 100)
		den._place([_unit(row[0], 1, 500), _unit("b_louveteau", 1, 500)], 0)
		den._place([_unit("chope", 1, 900)], 1)
		var hero: CardInst = den.sides[0][0]
		if row[0] == "porkipic":
			den._on_damaged(hero, 1, false)
			_expect(hero.atk == 2 and den.sides[0][1].atk == 2, "Porkipic : +1/+1 à l'équipe, sans la Puissance")
			continue
		den._on_kill(hero, den.sides[1][0])
		var first_kill := hero.atk - 1
		den._on_kill(hero, den.sides[1][0])
		_expect(first_kill == row[1] and hero.atk - 1 == row[2], "%s : bonus sans la Puissance (%d puis %d)" % [row[0], first_kill, hero.atk - 1])
	_expect("25 %" in Cards.describe("mecagodzilla", 1) and "50 %" in Cards.describe("dino", 1), "Mécagodzilla 25 %, Dino Méca 50 %")
	_fresh(["humain"])
	var champ := _put("jason", 0)
	var champ_atk: int = champ.atk
	var other := _put("sniper", 1)
	Game.cast(_hand("t_lame"), other)
	_expect(champ.atk == champ_atk + 4, "Jason : +4/+4 par sort Technologie (%d)" % [champ.atk - champ_atk])
	_fresh(["mort"])
	_put("vlad", 0)
	var called: CardInst = Game._invoke("squelette")
	_expect(called.atk == Cards.row("squelette")[1] + 2, "Vlad : +2/+2 par serviteur invoqué (%d)" % called.atk)
	# Thor : une fois tous les 10 or. Usine : une seule fois. Turbine : +1/+1 de Puissance.
	_fresh(["sorcier"])
	Game.spent = 0
	var storm := _put("thor", 0)
	var storm_atk: int = storm.atk
	Game._spend(9)
	_expect(storm.atk == storm_atk, "Thor attend 10 or dépensés")
	Game._spend(1)
	_expect(storm.atk == storm_atk + Game.bonus("thor", 1, 1, 1, storm).x, "Thor : son bonus une seule fois tous les 10 or")
	_fresh(["meca"])
	var plant := _put("k_usine", 0)
	plant.stars = 3
	var plant_atk: int = plant.atk
	Game.end_of_turn()
	_expect(plant.atk == plant_atk + Cards.mult(3, "k_usine"), "Usine fusionnée : une seule fois")
	_fresh(["meca"])
	_put("k_turbine", 0).stars = 4
	var old_power: int = Game.power_atk
	Game.end_of_turn()
	_expect(Game.power_atk == old_power + 1, "Turbine fusionnée : +1/+1 de Puissance")
	_fresh(["meca"])
	var gen := _put("k_generateur", 0)
	gen.stars = 4
	Game.end_of_turn()
	Game.end_of_turn()
	_expect(gen.memo == 2, "Générateur fusionné : son bonus monte de 1 par tour")
	# Mammouth : +3/+3, puis +1/+1 de plus à chaque déclenchement, sans la Puissance.
	var herd := CombatSim.new()
	herd.power = Vector2i(50, 50)
	herd._place([_unit("b_mammouth", 6, 1), _unit("chope", 1, 500)], 0)
	var steps_up := []
	for i in 3:
		var was_at: int = herd.sides[0][1].atk
		herd._on_death(herd.sides[0][0])
		steps_up.append(herd.sides[0][1].atk - was_at)
	_expect(steps_up == [3, 4, 5] and herd.memos.values() == [3], "Mammouth : +3, +4, +5, sans la Puissance, et gardé pour la partie %s" % [steps_up])
	# Assassin : sans la Puissance.
	var sim := CombatSim.new()
	sim.power = Vector2i(50, 50)
	sim._place([_unit("assassin", 10, 10)], 0)
	sim._place([_unit("chope", 1, 1)], 1)
	sim._attack(sim.sides[0][0], sim.sides[1][0])
	sim._resolve_deaths()
	_expect(sim.sides[0][0].atk == 12, "Assassin : +2/+2 par victime, sans la Puissance")
	for id: String in ["brann", "titus", "x_horloger"]:
		_expect(Cards.tier(id) == 5 and range(1, 8).map(func(n: int) -> int: return Cards.repeats(id, n)) == [2, 2, 2, 2, 3, 3, 3], "%s : taverne 5, triple à partir du niveau de fusion 5" % id)
		_expect("se déclenchent 2 fois (3 fois à partir du niveau de fusion 5)" in Cards.describe(id, 4) and "3 fois." in Cards.describe(id, 5), "et son texte le dit %s" % Cards.describe(id, 5))
	_expect(Cards.tier("m_croque") == 6 and Cards.cost("clone") == 6 and "clone" in Cards.MAKERS, "Croque-mort en taverne 6, Clone à 6 or et jamais offert")
	_fresh(["bete"])
	_put("poseidon", 0)
	var pal := _put("chope", 1)
	var was := pal.atk
	for i in 5:
		Game.cast(_hand("s_canard"))
		if i == 3:
			_expect(pal.atk == was, "Poséidon : rien avant le 5e sort")
	_expect(pal.atk > was, "Poséidon : un bonus au 5e sort")
	_fresh(["bete"])
	pal = _put("chope", 1)
	was = pal.atk
	for i in 3:
		Game.cast(_hand("s_canard"))
	Game.cast(_hand("w_inversion"), pal)
	_expect(pal.atk == was + 5, "Résonance : +2/+2, et +1/+1 par sort déjà lancé")


## Au premier tour, on peut toujours acheter deux serviteurs, dans tous les modes.
func _first_turn() -> void:
	for m: String in ["campagne", "marathon", "survie"]:
		for d: String in Campaign.DIFFICULTIES if m == "campagne" else ["moyen"]:
			for set_id: String in Sets.LIST:
				Game.new_run("leo", m, d, [set_id])
				var start := Game.gold
				var units := Game.shop.filter(func(c: CardInst) -> bool: return c != null and not c.is_spell())
				_expect(start >= 6 and units.size() >= 2 and Game.buy(units[0]) and Game.buy(units[1]), "%s %s, %s : deux serviteurs au tour 1 (%d or)" % [m, d, set_id, start])
	# Même avec toutes les récompenses de niveau : 6 or, et la Bourse donne 2 relances.
	var xp := Profile.xp
	Profile.xp = 10000000
	Game.autosave = true
	for m: String in ["campagne", "marathon"]:
		Game.new_run("leo", m, "titan", ["humain"])
		_expect(Profile.unlocked("perk", "bourse") and Game.gold == 6 and Game.free_rerolls == 2, "%s, Bourse pleine : %d or et %d relances gratuites" % [m, Game.gold, Game.free_rerolls])
	Game.autosave = false
	Profile.xp = xp
	Game.new_run("leo", "campagne", "moyen", ["humain"])
	var golds := []
	for t in range(1, 11):
		Game.turn = t
		golds.append(Game.max_gold())
	_expect(golds == [6, 6, 6, 6, 7, 8, 9, 10, 10, 10], "l'or ne baisse jamais ensuite %s" % [golds])


## Les fusions des cartes gagnées en combat attendent la taverne, une par une.
func _late_fusions() -> void:
	var setup := func() -> void:
		_fresh()
		Game.turn = 4
		_put("golem", 0).buff(500, 5000)
		_put("chope", 1).stars = 2
		for id: String in ["chope", "x_mineur", "x_mineur", "x_mineur", "chat", "chat"]:
			Game.hand.append(CardInst.make(id))
		Game._fusions_held = true
		Game.last_outcome = "win"
	var ends := []
	for live in [true, false]:
		setup.call()
		_expect(Game.end_combat(live) == "next" and Game.turn == 5, "le tour suivant commence")
		if live:
			_expect(Game.fusions_waiting() and Game.hand.size() == 6 and Game.board[1].stars == 2, "les fusions attendent la taverne")
			_expect(Game.fuse_next() and Game.board[1].stars >= 3 and Game.hand.size() == 5, "d'abord la copie rejoint sa carte")
			var gold := Game.gold
			_expect(Game.fuse_next() and Game.hand.size() == 3 and Game.gold == gold + 3, "puis les trois copies fusionnent, avec 3 or")
			_expect(not Game.fusions_waiting() and not Game.fuse_next(), "puis plus rien")
			Game.release_fusions()
		_expect(not Game._fusions_held and Game.hand.size() == 3, "toutes les fusions sont faites")
		ends.append(Game.gold)
	_expect(ends[0] == ends[1], "même or avec ou sans la taverne %s" % [ends])
	# Quitter avant de les avoir vues ne les perd pas.
	setup.call()
	Game.mode = "campagne"
	Game.autosave = true
	Game.end_combat(true)
	Game.save()
	_expect(Game.resume("campagne") and Game.fusions_waiting(), "les fusions en attente sont sauvegardées")
	Game.release_fusions()
	_expect(not Game.fusions_waiting() and Game.board[1].stars >= 3, "et se font à la reprise")
	Game.autosave = false


## Bonus, rencontres et souhaits de la version finale de Max.
func _boons() -> void:
	var take := func(id: String) -> void:
		Game.choices.clear()
		Game._offer("bonus", [id])
		Game.choose(id)
	_fresh()
	take.call("spell_atk")
	take.call("spell_hp")
	Game._start_of_turn()
	_expect(Game.power_atk == 2 and Game.power_hp == 2, "Grimoires : +1 maintenant, puis +1 à chaque tour")
	_fresh()
	take.call("ev_pray")
	_expect(Game.power_atk == 3 and Game.power_hp == 3, "Prier : Puissance +3/+3")
	_fresh()
	take.call("all_atk")
	_put("chope", 0)
	var before := Game.gold
	Game.play_minion(_hand("marchande"), 1)
	_expect(Game.gold == before + 2, "Cri de Guerre Général : le premier « Une fois posé » du tour compte 2 fois")
	Game.play_minion(_hand("marchande"), 2)
	_expect(Game.gold == before + 3, "et seulement le premier")
	_fresh()
	take.call("all_hp")
	_put("x_tavernier", 0)
	before = Game.power_hp
	Game.end_of_turn()
	_expect(Game.power_hp == before + 4, "Fortification Générale : une Fin du tour de plus")
	_fresh()
	Game.upgrade_cost = 9
	take.call("tavern_up")
	Game._next_turn(false)
	_expect(Game.upgrade_cost == 4, "Taverne Accélérée : 3 or de moins par tour")
	_fresh()
	_put("naga", 0)
	_put("croco", 1)
	take.call("gift")
	_expect(Game.hand.size() >= 1 and Game.hand.all(func(c: CardInst) -> bool: return c.id in ["naga", "croco"]), "Don des Dieux : des copies de vos serviteurs")
	_fresh()
	var a := _put("chope", 0)
	take.call("w_buff")
	var hp_before := a.max_hp
	Game.end_of_turn()
	_expect(a.atk == int(Cards.row("chope")[1]) + 1 and a.max_hp == hp_before + 1, "Souhait Puissance : +1/+1 à chaque fin de tour")
	# Donner son sang
	_fresh()
	Game.level = 7
	a = _put("chope", 0)
	a.stars = 3
	a.buff(10, 10)
	_hand("naga")
	take.call("ev_blood")
	Game.gold = 50
	_expect(not Game.play_minion(Game.hand[0]) and not Game.refresh() and not Game.sell(a) and not Game.upgrade() and Game.gold == 50, "Donner son sang : rien à jouer ce tour-ci")
	Game._next_turn(true)
	a = Game.board[0]
	_expect(not Game.blocked and Cards.tier(a.id) == 5 and a.stars == mini(3, Cards.max_stars(a.id)) and a.atk >= int(Cards.row(a.id)[1]) + 10 and Cards.tier(Game.hand[0].id) == 5, "au tour suivant, plateau et main passent au niveau 5 avec leurs bonus")
	# Promesses
	_fresh()
	take.call("ev_wait")
	take.call("ev_safe")
	for i in 2:
		Game._next_turn(true)
	_expect(Game.hand.size() == 2 and Game.hand.all(func(c: CardInst) -> bool: return Cards.SPECIALS.has(c.id)), "Suivre la route : 2 cartes spéciales au bout de 2 tours")
	Game._next_turn(true)
	Game._next_turn(true)
	_expect(Game.gold == Game.max_gold() + 20, "L'autel : 20 or au bout de 4 tours")
	# Cadeaux qui durent
	_fresh()
	_put("sp_midas", 0)
	take.call("ev_relic")
	var got := Game.hand.size()
	for i in 5:
		Game._start_of_turn()
	_expect(got == 1 and Game.hand.size() + Game.waiting.size() >= 2 and not Game.boons.has("ev_relic"), "Fouiller dessous : 4 tours, puis plus rien")
	_fresh()
	# L'Arbre ne fusionne pas : ses copies se comptent une à une. Tirages fixes : la synergie Nature peut en offrir un de plus.
	Game.rng.seed = 11
	_put("arbre", 0)
	take.call("ev_bag")
	for i in 5:
		Game._start_of_turn()
	var copies := Game.hand.filter(func(c: CardInst) -> bool: return c.id == "arbre").size()
	_expect(copies == 3 and Game.boons.is_empty(), "Prendre la bourse : 3 copies (%d)" % copies)
	_fresh()
	a = _put("chope", 0)
	a.buff(500, 500)
	take.call("ev_chest")
	var foes: Array[CardInst] = []
	for i in 12:
		foes.append(_unit("golem", 1, 1))
	Game.fight(foes)
	_expect(Game.gold_next >= 1 and Game.gold_next <= 11 and Game.boons["ev_chest"] == 4, "Tout ouvrir : environ 1 or pour 2 ennemis tués (%d sur 12)" % Game.gold_next)
	_fresh()
	a = _put("chope", 0)
	take.call("ev_forge")
	_expect(a.recruits == 1, "Réparer l'armure : tout de suite")
	for i in 4:
		Game._next_turn(true)
	_expect(a.recruits == 3 and CardInst.from_dict(a.to_dict()).recruits == 3, "puis tous les 2 tours, sans limite")
	var sim := CombatSim.new()
	sim.run([a], [_unit("golem", 900, 900)], 5)
	_expect(sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "summon" and Cards.tier((e["card"] as CardInst).id) == 1).size() >= 3, "il invoque 3 serviteurs de niveau 1 à sa mort")
	_fresh()
	_put("x_oracle", 0)
	take.call("ev_train")
	Game.fight([_unit("golem", 900, 900)] as Array[CardInst])
	_expect(Game.power_atk == 4 and Game.board[0].extra_rale == 0, "S'entraîner : un « À sa mort » joue une fois de plus")
	# Appel des Maîtres
	_fresh()
	Game.cast(_hand("s_maitres"))
	_expect(Game.choices.size() == 1 and Game.choices[0]["options"] == ["brann", "titus", "x_horloger"] and Cards.tier("s_maitres") == 6, "Appel des Maîtres : Brann, Titus ou l'Horloger")
	Game.choose("titus")
	_expect(Game.hand.size() == 1 and Game.hand[0].id == "titus", "le maître choisi rejoint la main")
	# Bonus affichés dans la taverne
	_fresh()
	_put("chope", 0)
	for id: String in ["sell", "sell", "w_gold", "ev_pray", "ev_chest", "ev_wait", "ev_blood"]:
		take.call(id)
	var shown := Game.active_picks()
	_expect(shown.map(func(a: Array) -> String: return a[0]) == ["sell", "ev_pray", "ev_chest", "ev_wait", "ev_blood"] and "2 fois" in shown[0][1] and "5 combats" in shown[2][1] and "tour 5" in shown[3][1], "les bonus actifs, avec ce qu'il en reste")
	for i in 4:
		Game._next_turn(true)
	_expect(Game.active_picks().map(func(a: Array) -> String: return a[0]) == ["sell", "ev_pray", "ev_chest"] and Game.picks.size() == 7, "un bonus terminé n'est plus actif mais reste dans la liste")
	# Sauvegarde
	for id: String in Bonuses.LIST.keys() + Bonuses.WISHES.keys() + Events.OPTIONS.keys():
		_fresh()
		_put("chope", 0)
		Game.gold = 20
		take.call(id)
		Game._next_turn(true)
		Game.fight([_unit("golem", 1, 1)] as Array[CardInst])
		_expect(Game.minions_on_board().size() + Game.hand.size() >= 1, "choix %s : la partie continue" % id)


## Swat, Chope, Garde de Nuit et Sacrificateur.
func _requests() -> void:
	for step: Array in [[1, 0.25, 1], [5, 0.5, 2], [10, 1.0, 2]]:
		var won := 0
		for i in 200:
			var sim := CombatSim.new()
			var cop := _unit("swat", 50, 500)
			cop.stars = step[0]
			sim.run([cop], [_unit("golem", 0, 1), _unit("golem", 0, 1)], i + 1)
			won += sim.gold_next
		var hoped: float = 400 * step[1] * step[2]
		_expect(absf(won - hoped) <= hoped * (0.3 if step[0] < 10 else 0.0), "Swat niveau %d : %d or pour 400 ennemis, %d attendus" % [step[0], won, hoped])
	for step: Array in [[1, 2, 0, 1], [5, 4, 2, 2], [10, 6, 4, 4]]:
		_fresh()
		var beer := _put("chope", 0)
		beer.stars = step[0]
		var row: Array = Cards.row("x_tirelire")
		for i in 6:
			_put("x_tirelire", i + 1)
		Game.end_of_turn()
		var served := Game.minions_on_board().filter(func(c: CardInst) -> bool: return c != beer and c.max_hp > int(row[2])).size()
		_expect(served == step[1], "Chope niveau %d : %d serviteurs servis (%d)" % [step[0], step[1], served])
	# Fée des Bois et Dryade
	_fresh()
	var lucky := _put("chope", 0)
	_put("ours", 1)
	Game.shop = [_unit("champi", 2, 2), _unit("golem", 30, 40), null, _unit("chat", 9, 9)] as Array
	var had := Vector2i(lucky.atk, lucky.max_hp)
	var fairy := _hand("n_fee")
	Game.play_minion(fairy)
	_expect(Game.pending_card() == fairy and Game.pick_target(lucky), "Fée des Bois : attend le choix d'un serviteur")
	_expect(Vector2i(lucky.atk, lucky.max_hp) == had + Vector2i(30, 40) and Game.shop[1] != null, "Fée des Bois : donne les stats du plus fort à vendre, qui reste à vendre")
	fairy = _hand("n_fee")
	fairy.stars = 2
	Game.play_minion(fairy)
	_expect(Game.targets_left() == 2, "Fée des Bois fusionnée : 2 serviteurs")
	Game._settle()
	_fresh()
	_put("chope", 0)
	_put("ours", 1)
	Game.shop = [null, null]
	Game.play_minion(_hand("n_fee"))
	_expect(Game.pending_card() == null, "Fée des Bois : rien à choisir quand le shop est vide")
	_fresh()
	Game.play_minion(_hand("n_dryade"))
	_expect(Game.forest_atk == 1 and Game.forest_hp == 1 and Game.hand.is_empty(), "Dryade : Forêt +1/+1, sans Arbre")
	_fresh()
	_put("n_goutte", 0).stars = 6
	Game._start_of_turn()
	_expect(Game.forest_atk == 0 and Game.forest_hp == 1, "Goutte de Rosée niveau 6 : +1 PV au début du tour")
	Game.end_of_turn()
	_expect(Game.forest_hp == 1, "et rien à la fin du tour")
	for row: Array in [[1, 1], [2, 2], [10, 2]]:
		_fresh()
		_put("chene", 0).stars = row[0]
		Game.cast(_hand("s_canard"))
		_expect(Game.forest_atk == row[1] and Game.forest_hp == row[1], "Vieux Chêne niveau %d : Forêt +%d par sort lancé" % row)
	var tide := CombatSim.new()
	tide._place([_unit("vague", 3, 50)], 0)
	tide._place([_unit("chope", 1, 50)], 1)
	var surge: CardInst = tide.sides[0][0]
	var rise := []
	for i in 6:
		tide._on_kill(surge, tide.sides[1][0])
		rise.append(tide.forest_gain.x)
	_expect(rise == [0, 0, 1, 1, 1, 2] and Cards.progress(surge, {}) == Vector2i(0, 3), "Raz-de-marée : Forêt +1/+1 tous les 3 ennemis tués %s" % [rise])
	var hunt := CombatSim.new()
	hunt._place([_unit("alien", 3, 50)], 0)
	hunt._place([_unit("chope", 1, 50)], 1)
	var hunter: CardInst = hunt.sides[0][0]
	var rose := []
	for i in 6:
		hunt._victim(hunter, hunt.sides[1][0])
		rose.append(hunt.power_gain.x)
	_expect(rose == [0, 0, 1, 1, 1, 2] and Cards.progress(hunter, {}) == Vector2i(0, 3), "Alien : Puissance +1/+1 tous les 3 ennemis tués %s" % [rose])
	_fresh(["meca"])
	Game.hand.clear()
	Game.play_minion(_hand("k_contremaitre"))
	_expect(Game.hand.size() == 1 and Game.hand[0].genre() == "meca", "Contremaître : un seul Méca")
	_fresh(["sorcier"])
	Game.hand.clear()
	Game.play_minion(_hand("w_convocateur"))
	_expect(Game.hand.size() == 1 and Game.hand[0].genre() == "sorcier", "Mage Convocateur : un seul Sorcier")
	_fresh(["nature"])
	Game.hand.clear()
	Game.play_minion(_hand("n_semeuse"))
	_expect(Game.hand.size() == 1, "Semeuse : une carte Nature")
	_expect([Cards.amount("n_ecureuil", 1, 10), Cards.amount("sylvain", 2, 10), Cards.amount("sapin", 1, 10)] == [2, 3, 2], "Arbres invoqués : Écureuil 2, Sylvain 3, Sapin 2 au maximum")
	# Sort Héritage : mêmes règles, et jamais perdu faute d'héritier.
	_fresh()
	var elder := _put("ours", 0)
	elder.buff(20, 30)
	var will := _hand("s_heritage")
	_expect(Cards.tier("s_heritage") == 4 and Cards.cost("s_heritage") == 4, "Héritage : taverne 4, 4 or")
	_expect(not Game.cast(will, elder) and elder in Game.board and will in Game.hand, "Héritage : refusé avec un seul serviteur")
	_put("chope", 1)
	_put("zombie", 2)
	Game.echo = 1
	var wealth := func() -> int: return Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.atk + c.max_hp, 0)
	var fortune: int = wealth.call()
	_expect(Game.cast(will, elder) and not elder in Game.board and Game.minions_on_board().size() == 2 and wealth.call() == fortune and Game.echo == 1, "Héritage : la cible disparaît, toutes ses stats passent à un autre, une seule fois")
	for id: String in ["h_garde_nuit"]:
		_fresh()
		var a := _put("ours", 0)
		a.buff(20, 30)
		_put("chope", 1)
		_put("zombie", 2)
		var sum := func() -> int: return Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.atk + c.max_hp, 0)
		var card := _hand(id)
		var before: int = sum.call() + card.atk + card.max_hp
		Game.play_minion(card)
		_expect(Game.pending_card() == card and Game.pick_target(a) and not a in Game.board and sum.call() == before and Game.pending_card() == null, "%s : détruit la cible, et toutes ses stats passent à un autre" % id)
		card = _hand(id)
		card.stars = 2
		Game.play_minion(card)
		_expect(Game.targets_left() == 2 and Game.pick_target(Game.board[1]) and Game.pending_card() == card, "%s fusionné : deux serviteurs à détruire" % id)
		var left := Game.minions_on_board().size()
		Game.refresh()
		_expect(Game.minions_on_board().size() == left and Game.pending_card() == null, "%s : on peut passer" % id)


## Combien de cartes ou d'invocations une carte donne vraiment, à ce niveau de fusion.
func _really(id: String, stars: int) -> int:
	if "rale" in Cards.tags(id) and not "cri" in Cards.tags(id):
		var sim := CombatSim.new()
		sim.rng.seed = 3
		var x := _unit(id, 5, 5)
		x.stars = stars
		x.lives = 0
		# Assez de Morts-vivants tombés pour le Démon.
		for i in 9:
			sim._fallen[0].append(_unit("zombie3", 2, 2))
		sim._place([x], 0)
		sim._place([_unit("golem", 1, 9000)], 1)
		sim.sides[0][0].dead = true
		sim._on_death(sim.sides[0][0])
		return sim.loot.size() + sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "summon").size()
	_fresh()
	Game.level = 3
	_put("sniper", 0)
	var c := _put(id, 3)
	c.stars = stars
	var all := func() -> int: return Game.waiting.size() + Game.hand.size() + Game.minions_on_board().size()
	# Les copies données peuvent fusionner : on recompte celles qui disparaissent.
	var lost := [0]
	var melt := func(gone: Array, _into: int) -> void: lost[0] += 2 if gone.size() == 3 else 1
	var before: int = all.call()
	Game.fused.connect(melt)
	if "cri" in Cards.tags(id):
		Game._battlecry(c, 1)
	else:
		Game._finale(c)
	Game.fused.disconnect(melt)
	return all.call() - before + lost[0]


## Chaque limite écrite est respectée par le texte affiché et par l'effet, à tous les niveaux de fusion.
func _limits() -> void:
	var says := RegEx.create_from_string("jusqu'à (\\d+)")
	var token := RegEx.create_from_string("[\\[<](\\d+)[\\]>]")
	var first := RegEx.create_from_string("(?:invoque|ajoute)[^.(\\d]*?(\\d+) ")
	var bad := []
	var limited := 0
	var measured := 0
	for id: String in Cards.MINIONS.keys() + Cards.SPECIALS.keys():
		var raw: String = Cards.row(id)[6]
		var cap := says.search(raw)
		var has_cap: bool = cap != null and token.search(raw) != null
		if has_cap:
			limited += 1
			var known: int = Cards.CAPS.get(id, Cards.COUNT_CAPS.get(id, -1))
			if known != int(cap.get_string(1)):
				bad.append("%s : limite écrite %s, appliquée %d" % [id, cap.get_string(1), known])
		for stars in [1, 2, 3, 4, 5, 7, 10, 25]:
			var text := Cards.describe(id, stars, 0, 0, false)
			var top: int = Cards.CAPS.get(id, 0)
			if top > 0:
				var shown := Cards.amount(id, int(token.search(raw).get_string(1)), stars)
				if shown > top or not (str(shown) in text or (shown == 1 and "votre premier" in text)):
					bad.append("%s niveau %d : %s" % [id, stars, text])
			# Les nombres d'invocations et de cartes écrits sont ceux du jeu.
			var m := first.search(text)
			if m and token.search(raw) and ("rale" in Cards.tags(id) or "fin" in Cards.tags(id) or "cri" in Cards.tags(id)) and not id in UNMEASURED:
				measured += 1
				var got := _really(id, stars)
				if got != int(m.get_string(1)):
					bad.append("%s niveau %d : écrit %s, donné %d" % [id, stars, m.get_string(1), got])
	# Aucun signe réservé aux données ne doit arriver jusqu'au joueur.
	var raw_sign := RegEx.create_from_string("[‹›|§{}<>\\[\\]]| 1 (premiers|dernières)|  ")
	for id: String in Cards.MINIONS.keys() + Cards.SPECIALS.keys() + Cards.TOKENS.keys() + Cards.SPELLS.keys():
		for stars in [1, 2, 5, 10]:
			if raw_sign.search(Cards.describe(id, stars)):
				bad.append("%s niveau %d : %s" % [id, stars, Cards.describe(id, stars)])
	_expect(limited >= 12 and bad.is_empty(), "limites et nombres écrits = ceux du jeu (%d cartes limitées, %d mesures) %s" % [limited, measured, bad])
	_expect("invoque 3 Arbres (maximum atteint)" in Cards.describe("sylvain", 7) and "invoque 2 Arbres (jusqu'à 3 en fusionnant)" in Cards.describe("sylvain", 1), "le Sylvain s'arrête à 3 Arbres, et le dit")
	_expect("invoque 3 Destriers" in Cards.describe("m_cavalier", 10), "le Cavalier s'arrête à 3 Destriers")
	for id: String in ["dieu_nature", "w_archimage"]:
		for stars in [1, 2, 3, 4, 10]:
			_fresh()
			_put(id, 0).stars = stars
			if not (" %d fois de plus" % Game._aura(id)) in Cards.describe(id, stars) or Game._aura(id) > 3:
				_expect(false, "%s niveau %d : aura différente du texte" % [id, stars])


## Cartes dont le nombre écrit ne se compte pas en cartes ou en invocations ici.
const UNMEASURED := ["x_dragon_or", "gorille"]


## Les synergies corrigées par Max, et le Caméléon.
func _sets_v2() -> void:
	# Humains
	var doubled := 0
	for i in 400:
		_fresh(["humain"])
		Game.rng.seed = i * 977
		_put("martyr", 0)
		_put("sniper", 1)
		for k in 3:
			_hand("chope")
		Game._check_fusion()
		doubled += int(Game.hand[0].stars == 3)
	_expect(doubled > 60 and doubled < 140, "1 Humain : environ 25 %% des fusions doublées (%d sur 400)" % doubled)
	var dodged := 0
	var shot_all := 0
	for i in 60:
		var sim := CombatSim.new()
		sim.synergies = {"humain": 3}
		sim.run([_unit("chope", 3, 60)], [_unit("golem", 3, 60), _unit("golem", 3, 60)], i + 1)
		dodged += int(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "say" and e["text"] == "Esquivé !"))
		shot_all += int(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "wave"))
	_expect(dodged > 40 and shot_all > 40, "Humains : esquives et coups sur un voisin (%d, %d sur 60)" % [dodged, shot_all])
	# Nature
	_fresh(["nature"])
	_put("champi", 0)
	_put("chamane", 1)
	Game.add_forest(1, 1)
	_put("n_fee", 2)
	_expect(Game.forest_atk == 1, "3 Nature : la Forêt n'est plus doublée")
	_put("n_dryade", 3)
	_put("chene", 4)
	Game._start_of_turn()
	Game._start_of_turn()
	var roots := Game.minions_on_board().reduce(func(n: int, c: CardInst) -> int: return n + c.trees, 0) as int
	_expect(roots == 0, "5 Nature : plus d'« À sa mort » gratuit")
	for step in [0, 1, 2, 3]:
		var wood := CombatSim.new()
		wood.synergies = {"nature": step}
		var dead: Array = []
		for i in 5:
			dead.append(_unit("chope", 1, 1))
		wood._place(dead, 0)
		wood._place(dead.map(func(c: CardInst) -> CardInst: return _unit("chope", 1, 1)), 1)
		for s in 2:
			for u in wood.sides[s]:
				u.hp = 0
		wood._resolve_deaths()
		_expect(wood.loot.count("nature|") == int(step >= 2), "Germination, palier %d : une carte Nature toutes les 10 morts" % step)
		# Un Sapin meurt : son Arbre frappe avant la prochaine attaque d'un autre.
		wood = CombatSim.new()
		wood.synergies = {"nature": step}
		wood.forest = Vector2i(9, 9)
		wood.run([_unit("sapin", 1, 1)], [_unit("golem", 1, 5000)], 1)
		var born: CardInst
		var next := {}
		for e: Dictionary in wood.events:
			if born == null and e["t"] == "summon":
				born = e["card"]
			elif born and next.is_empty() and e["t"] == "attack":
				next = e
		var gained: int = wood.events.filter(func(e: Dictionary) -> bool: return e["t"] == "buff" and e.get("u", -1) == born.uid).size()
		_expect(gained == (2 if step >= 3 else 1) and (step < 3 or next["a"] == born.uid), "Germination, palier %d : l'Arbre invoqué (%d bonus)" % [step, gained])
	var tree := _unit("chope", 1, 1)
	tree.trees = 2
	_expect(CardInst.from_dict(tree.to_dict()).trees == 2, "ces effets sont sauvegardés")
	var s2 := CombatSim.new()
	s2.run([tree], [_unit("golem", 5, 500)], 1)
	_expect(s2.events.filter(func(e: Dictionary) -> bool: return e["t"] == "summon" and (e["card"] as CardInst).id == "arbre").size() == 2, "il invoque 2 Arbres à sa mort")
	_fresh()
	for i in 4:
		Game.play_minion(_hand("arbre"))
	Game._check_fusion()
	_expect(Game.minions_on_board().size() == 4 and Game.minions_on_board().all(func(c: CardInst) -> bool: return c.stars == 1), "quatre Arbres posés restent quatre Arbres")
	# Caméléon
	_fresh()
	var head := _put("chat", 0)
	head.stars = 4
	var cham := _put("cameleon", 1)
	cham.buff(5, 5)
	var atk := cham.atk
	var s3 := Game.fight([_unit("golem", 1, 900)] as Array[CardInst])
	_expect(s3.events.any(func(e: Dictionary) -> bool: return e["t"] == "morph" and e["id"] == "chat" and e["stars"] == 4), "le Caméléon copie aussi le niveau de fusion")
	_expect(cham.id == "cameleon" and cham.stars == 1 and cham.atk >= atk, "après le combat, il redevient Caméléon")


## Les règles venues de la liste corrigée du 19 décembre.
func _new_rules() -> void:
	_fresh(["nature", "mort"])
	Game.add_forest(5, 5)
	Game.add_plague(4)
	var sim := Game._new_sim()
	sim._plague_now = [4, 0]
	sim._place([_put("arbre", 0), _put("zombie", 1), _put("chene", 2)], 0)
	_expect(sim.sides[0].all(func(u: CardInst) -> bool: return u.atk == Game.board[u.slot].atk) and Game.board[2].atk == 8, "Forêt et Fléau ne comptent qu'une fois au combat, et le Vieux Chêne profite de la Forêt")
	# Charges de Renaissance
	_fresh()
	var a := _put("chope", 0)
	for i in 3:
		Game._spell(CardInst.make("m_offrande"), a)
	_expect(a.lives == 2, "Renaissance s'arrête à 2 charges")
	var z := _put("chair", 1) if Cards.exists("chair") else _put("zombie3", 1)
	var had := z.lives
	for i in 3:
		Game._spell(CardInst.make("m_offrande"), z)
	_expect(z.lives == had + 3, "un Mort-vivant cumule les Renaissances")
	a = z
	Game._spell(CardInst.make("m_nuit"), a)
	Game._level_up(a, 2)
	_expect(a.lives == 5 and not a.can_gain_life() and not a.add_lives(), "Nuit Éternelle donne une charge par fusion, 5 au maximum")
	_expect(not Game.board[0] in Game.spell_targets(CardInst.make("m_nuit")) and a in Game.spell_targets(CardInst.make("m_nuit")), "Nuit Éternelle ne vise que les Morts-vivants")
	var back := CardInst.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	_expect(back.lives == 5 and back.eternal, "les charges sont sauvegardées")
	_expect(CardInst.from_dict({"id": "chat", "reborn": true, "shield": true}).lives == 1, "les anciennes sauvegardes se lisent")
	sim = CombatSim.new()
	var many := _unit("chope", 1, 1)
	many.lives = 3
	sim.run([many], [_unit("chope", 5, 500)], 1)
	_expect(_count(sim, "revive") == 3, "trois charges, trois retours")
	var wall := _unit("chope", 1, 10)
	wall.shields = 3
	sim = CombatSim.new()
	sim.run([wall], [_unit("chope", 100, 500)], 1)
	_expect(_count(sim, "shield") == 3 and sim.tally["shields"] == 3, "trois charges de Bouclier annulent trois coups")
	# Traque : un seul combat
	_fresh()
	a = _put("chope", 0)
	Game._spell(CardInst.make("b_traque"), a)
	sim = Game.fight([_unit("chope", 100, 500)] as Array[CardInst])
	_expect(_count(sim, "revive") == 1 and a.temp_lives == 0 and a.lives == 0, "Traque ne sert qu'au prochain combat")
	_expect(Game.last_dead == 2 and Game.tally["allies"] == 2, "les morts d'alliés sont comptées")
	# Cartes copiées par un sort ou une pose
	_fresh()
	Game.play_minion(_hand("b_corbeau"))
	_expect(Game.count_set("bete") == 2, "le Corbeau en invoque un autre")
	Game.play_minion(_hand("b_corbeau"))
	var crow: Array = (Game.minions_on_board() + Game.hand).filter(func(c: CardInst) -> bool: return c.id == "b_corbeau")
	_expect(crow.size() <= 2 and crow.any(func(c: CardInst) -> bool: return c.stars >= 2), "deux Corbeaux posés fusionnent, sans boucle")
	_fresh()
	for i in 6:
		_put("ours", i).stars = 2 + i
	Game.play_minion(_hand("feu_follet"))
	_expect(Game.hand.is_empty(), "plateau plein : rien n'est invoqué")
	# Rat Pestiféré
	_fresh(["nature"])
	Game.auto_aim = true
	a = _put("sapin", 0)
	Game.play_minion(_hand("m_rat"))
	_expect(a in Game.board and Game.minions_on_board().any(func(c: CardInst) -> bool: return c.id == "arbre" and c.atk == 2) and Game.forest_atk == 1, "le Rat déclenche le Sapin en taverne : l'Arbre reste, Forêt comprise")
	_fresh()
	Game.auto_aim = true
	a = _put("sp_martyr", 0)
	var b := _put("chope", 1)
	Game.play_minion(_hand("m_rat"))
	# Le Rat, « Une fois posé », ne peut prendre qu'un des deux niveaux.
	_expect((b.stars == 3 or Game.board[2].stars == 2) and a.stars == 1, "les fusions données par un effet « À sa mort » restent")
	# Sacrificateur : 2 fois l'effet « À sa mort », puis il détruit le serviteur.
	_fresh()
	a = _put("dogmeca", 0)
	_put("chope", 1)
	Game.play_minion(_hand("x_sacrificateur"))
	_expect(Game.valid_targets(Game.pending_card()).size() == 1 and Game.pick_target(a), "le Sacrificateur ne vise que les serviteurs avec « À sa mort »")
	var bots := Game.minions_on_board().filter(func(c: CardInst) -> bool: return c.id == "robot").size()
	_expect(not a in Game.board and bots == 2, "le Sacrificateur détruit le Chien Méca et déclenche 2 fois son effet (%d Robots)" % bots)
	# Golem : un Arbre qui protège.
	_fresh()
	a = _put("golem", 0)
	Game._forest_add(a, 2, 2)
	_expect(a.atk == 4 and a.max_hp == 9 and a.taunt, "le Golem reçoit la Forêt et protège (%d/%d)" % [a.atk, a.max_hp])
	# Colporteur : le dernier sort lancé.
	var sp: String = Cards.SPELLS.keys()[0]
	Game.last_spell = sp
	_expect(Game.random_card("dernier_sort") == sp, "le Colporteur rend le dernier sort lancé")
	Game.last_spell = ""
	_expect(Cards.SPELLS.has(Game.random_card("dernier_sort")), "sans sort lancé, le Colporteur donne un sort au hasard")
	# Héraut
	_fresh()
	a = _put("ours", 0)
	a.buff(5, 5)
	Game.play_minion(_hand("heraut"))
	_expect(Game.pending_card() != null and a in Game.board, "le Héraut laisse choisir")
	Game.pick_target(a)
	_expect(a in Game.hand and a.atk == 7 and Game.pending_card() == null, "le Héraut renvoie le serviteur avec ses bonus")
	Game.play_minion(a)
	Game.play_minion(_hand("heraut"))
	Game.refresh()
	_expect(a in Game.board and Game.pending_card() == null, "sans choix, le Héraut ne renvoie personne")
	_expect(not Game.board[1] in Game.valid_targets(Game.board[2]), "un Héraut ne renvoie pas un Héraut")
	# Clone
	_fresh()
	Game.auto_aim = true
	a = _put("sniper", 0)
	_put("sniper", 1)
	Game.play_minion(_hand("clone"))
	_expect(Game.hand.size() == 1 and Game.hand[0].id == "sniper" and Game.hand[0].stars >= 2, "le Clone fusionne avec l'Humain qu'il copie")
	# Sorts relancés
	_fresh()
	a = _put("chope", 0)
	_put("w_sorciere", 1)
	Game.cast(_hand("s_benediction"), a)
	Game.cast(_hand("s_benediction"), a)
	_expect(a.atk == (Cards.row("chope")[1] as int) + 3, "la Sorcière relance seulement le premier sort du tour")
	# Sorts à retardement
	_fresh()
	Game.hand.clear()
	a = _put("sniper", 0)
	Game._spell(CardInst.make("t_clonage"), a)
	_expect(Game.hand.size() == 1, "Clonage donne une copie tout de suite")
	Game.last_outcome = "win"
	Game._next_turn(true)
	Game._next_turn(true)
	Game._next_turn(true)
	_expect(Game.hand.is_empty() or Game.hand.size() == 1, "puis une à chaque tour")
	_expect(Game.minions_on_board().size() + Game.hand.size() == 1 and Game.seeds.is_empty(), "les trois copies et l'original fusionnent, puis Clonage s'arrête")
	_fresh(["bete", "meca"])
	Game.level = 4
	a = _put("chat", 0)
	for i in 10:
		Game.hand.clear()
		Game.waiting.clear()
		Game._spell(CardInst.make("k_huile"), a)
		if Game.hand.size() != 1 or Game.hand[0].genre() != "bete":
			_expect(false, "Huile de Moteur suit le set du serviteur choisi")
	Game.hand.clear()
	Game._spell(CardInst.make("k_reacteur_s"), null)
	_expect(Game.hand.size() >= 4 and Game.hand.all(func(c: CardInst) -> bool: return c.genre() == "meca"), "Réacteur remplit la main de Mécas")
	# Au prochain combat
	_fresh()
	a = _put("chope", 0)
	a.buff(0, 3)
	Game.awakening = 1
	Game.mirror = 1
	sim = Game.fight([_unit("chope", 500, 5000)] as Array[CardInst])
	_expect(_count(sim, "summon") == 2 and Game.awakening == 0 and Game.mirror == 0, "Réveil des Morts et Transmutation invoquent chacun une copie, une fois")
	_fresh()
	for i in 6:
		_put("robot" if i < 3 else "chope", i).shield = false
	Game.rite = 1
	Game.profane = 1
	sim = Game.fight([_unit("chope", 9999, 99999)] as Array[CardInst])
	_expect(Game.plague == 4, "Rituel Noir et Profanation : Fléau +1 chacun toutes les 3 morts")
	# Compteurs de la partie
	_fresh()
	a = _put("mecafeu", 0)
	b = _put("robot", 1)
	var fire := a.atk
	sim = Game.fight([_unit("chope", 1, 60)] as Array[CardInst])
	_expect(Game.tally["shields"] == 2 and a.atk == fire + 2 and Game._new_card("mecafeu").atk == fire + 2, "le Brasier gagne +1/+1 par Bouclier perdu, même les suivants")
	_fresh()
	_put("gobelin", 0).max_hp = 9999
	_put("chope", 1).buff(500, 9999)
	Game.tally["foes"] = 500
	Game.board[0].memo = 19
	Game.fight([_unit("zombie3", 1, 1)] as Array[CardInst])
	_expect(Game.gold_bonus == 1, "Gobelin : +1 or maximum au 20e ennemi mort depuis qu'il est posé")
	_fresh()
	for row: Array in [[1, 1], [10, 3]]:
		var tomb := CombatSim.new()
		tomb.power = Vector2i(50, 50)
		var hand := _unit("main", 2, 1)
		hand.stars = row[0]
		tomb._place([hand, _unit("m_goule", 5, 50), _unit("chope", 5, 50)], 0)
		tomb._place([_unit("chope", 1, 50)], 1)
		var kin: Array = tomb.sides[0].duplicate()
		kin[0].hp = 0
		tomb._resolve_deaths()
		_expect(kin[1].atk == 5 + row[1] and kin[1].hp == 50 and kin[2].atk == 5 and tomb.gold_max_gain == 0, "Main Maudite niveau %d : +%d ATQ aux Morts-vivants seulement" % row)
	# Compteurs affichés sur les cartes.
	_fresh()
	var seen_counts := {}
	for id: String in ["vlad", "m_faucheuse", "gobelin", "x_veilleur", "x_ange", "sp_scribe", "sp_midas", "sp_bourreau", "thor", "naga", "w_apprentie", "poseidon", "demolisseur", "loup_garou", "b_fenrir"]:
		var need: Vector2i = Game.progress(CardInst.make(id))
		var said := Cards.describe(id, 1, 0, 0)
		seen_counts[id] = need.x == 0 and need.y > 0 and (" %d " % need.y) in said
	_expect(seen_counts.values().all(func(ok: bool) -> bool: return ok), "chaque compteur suit le nombre écrit sur sa carte %s" % seen_counts)
	_expect(Game.progress(CardInst.make("chope")) == Vector2i.ZERO, "pas de compteur sur les autres cartes")
	var caster := [_put("naga", 0), _put("w_apprentie", 1)]
	# +1 devient +2 : Arcanes (+20 %) arrondit au-dessus.
	var grown: Array = []
	for i in 10:
		# Un sort sans effet sur leurs stats.
		_hand("s_canard")
		Game.cast(Game.hand.back())
		grown.append([caster[0].atk - int(Cards.row("naga")[1]), caster[1].max_hp - int(Cards.row("w_apprentie")[2]), Game.progress(caster[0]).x])
	_expect(grown == [[0, 0, 1], [0, 0, 2], [0, 0, 3], [0, 0, 4], [2, 2, 0], [2, 2, 1], [2, 2, 2], [2, 2, 3], [2, 2, 4], [4, 4, 0]], "Naga et Apprentie : un bonus tous les 5 sorts %s" % [grown])
	_fresh()
	var gob := _put("gobelin", 0)
	gob.buff(50, 9999)
	gob.memo = 18
	sim = Game.fight([_unit("chope", 1, 1), _unit("chope", 1, 1), _unit("chope", 1, 1)] as Array[CardInst])
	var steps := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "count" and e["u"] == gob.uid).map(func(e: Dictionary) -> int: return e["n"].x)
	_expect(steps == [18, 19, 0, 1] and Game.progress(gob) == Vector2i(1, 20), "le compteur avance pendant le combat et repart à 0 %s" % [steps])
	_fresh()
	_put("b_chef", 0)
	Game.end_of_turn()
	_expect(Game.power_atk == 0 and Game.power_hp == 0 and Game.hand.size() == 1 and Game.hand[0].is_spell(), "Chef de Meute : un sort, sans Puissance")
	_fresh()
	# Ménestrel et Esprit du Marais : 2 cartes au plus.
	for stars in [1, 2, 5, 10]:
		_fresh()
		_put("x_menestrel", 0).stars = stars
		Game.end_of_turn()
		var most := mini(stars, 2)
		_expect(Game.hand.size() + Game.waiting.size() == most, "Ménestrel niveau %d : %d carte(s)" % [stars, Game.hand.size()])
		var swamp := _unit("n_marais", 1, 1)
		swamp.stars = stars
		var bog := CombatSim.new()
		bog.run([swamp], [_unit("chope", 50, 500)], 3)
		_expect(bog.loot.size() == most, "Esprit du Marais niveau %d : %d carte(s)" % [stars, bog.loot.size()])
		_expect(stars < 5 or "2 cartes" in Cards.describe("x_menestrel", stars) and "2 cartes" in Cards.describe("n_marais", stars), "leur texte affiche 2 cartes au niveau %d" % stars)
	_fresh()
	var watch := _put("x_veilleur", 0)
	for i in 6:
		Game.end_of_turn()
	_expect(Game.gold_bonus == 2 and watch.memo == 6, "Veilleur : +1 or maximum tous les 3 tours")
	_fresh()
	var banker := _put("x_investisseur", 0)
	var fed := _put("robot", 1)
	var seen := []
	for i in 8:
		Game._level_up(fed, 1)
		seen.append([Game.gold_bonus, Game.progress(banker).x])
	_expect(seen == [[0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [1, 2], [1, 2], [1, 2]], "Investisseur : +1 or maximum à la 3e fusion, une fois par tour %s" % [seen])
	Game._next_turn(true)
	Game._level_up(fed, 1)
	_expect(Game.gold_bonus == 2 and Game.progress(banker) == Vector2i(0, 3), "Investisseur : de nouveau prêt au tour suivant")
	# Combat
	_fresh()
	var zeus := _put("zeus", 0)
	for stars in [1, 2]:
		zeus.stars = stars
		sim = Game.fight([_unit("chope", 0, 5)] as Array[CardInst])
		var up := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["u"] == zeus.uid)
		_expect(up.size() == 1 and up[0]["atk"] == 7 * (stars + 1) and up[0]["max"] == 10 * (stars + 1), "Zeus : stats ×%d au début du combat" % (stars + 1))
		Game._start_of_turn()
		_expect(zeus.atk == 7 and zeus.max_hp == 10, "Zeus retrouve ses stats après le combat")
	zeus.buff(CardInst.MAX_STAT, CardInst.MAX_STAT)
	zeus.buff(CardInst.MAX_STAT, CardInst.MAX_STAT)
	_expect(zeus.atk == CardInst.MAX_STAT and zeus.max_hp == CardInst.MAX_STAT, "les stats s'arrêtent avant de déborder")
	sim = CombatSim.new()
	sim._place([_unit("gorille", 1, 1), _unit("b_louve", 1, 1), _unit("vlad", 1, 900), _unit("vampire", 1, 900)], 0)
	sim._place([_unit("chope", 1, 900)], 1)
	sim.sides[0][0].hp = 0
	sim._resolve_deaths()
	sim.sides[0][0].hp = 0
	sim._resolve_deaths()
	var cubs := sim._alive(0).filter(func(u: CardInst) -> bool: return u.id == "b_louveteau")
	_expect(cubs.size() == 2 and cubs[0].atk == 4 and sim._alive(0).any(func(u: CardInst) -> bool: return u.id == "vampire" and u.atk == 3), "Gorille double les Louveteaux, Vlad leur donne +2/+2, le Vampire grandit")
	sim = CombatSim.new()
	sim.run([_unit("geant_glace", 1, 60)], [_unit("chope", 2, 60)], 1)
	_expect(_count(sim, "stun") >= 1, "le Géant de Glace gèle")
	sim = CombatSim.new()
	var clowns := [_unit("clown", 3, 2), _unit("clown", 3, 2), _unit("clown", 3, 2)]
	_expect(sim.run(clowns, [_unit("chope", 50, 99999)], 1) == "lose", "trois Clowns ne se relèvent pas sans fin")
	_expect(Game.random_card("special") in Cards.SPECIALS and not "sp_peste" in Cards.specials(["bete"]), "le Roi des Pestes demande les Morts-vivants")


func _specials() -> void:
	# Jamais à la taverne ni tirées au hasard.
	_fresh()
	Game.level = 8
	var leak := false
	for i in 200:
		Game._roll_shop()
		leak = leak or Game.shop.any(func(c: CardInst) -> bool: return Cards.SPECIALS.has(c.id)) or Cards.SPECIALS.has(Game.random_card(["up", "|cri", "|rale"][i % 3]))
	_expect(not leak, "les cartes spéciales ne sortent jamais à la taverne")
	Game.hand.clear()
	Game.cast(_hand("s_speciale"))
	_expect(Game.hand.size() == 1 and Cards.SPECIALS.has(Game.hand[0].id), "le sort Spéciale donne une carte spéciale")
	for pair: Array in [["sp_midas", "or"], ["sp_bourreau", "puissance"]]:
		_fresh()
		_put(pair[0], 0).buff(100, 5000)
		Game.fight([_unit("zombie3", 1, 1), _unit("zombie3", 1, 1), _unit("zombie3", 1, 1)] as Array[CardInst])
		_expect((Game.gold_bonus == 1) if pair[1] == "or" else (Game.power_atk == 1 and Game.power_hp == 1), "%s récompense 3 victimes" % Cards.card_name(pair[0]))
	_fresh()
	var kings := [_put("sp_midas", 0), _put("sp_midas", 1)]
	for king: CardInst in kings:
		king.stars = 5
		king.buff(100, 50000)
	for round_n in [1, 2]:
		# 11 victimes chacun : les deux sont prêts à payer.
		for king: CardInst in kings:
			king.memo = 11
		var crowd: Array[CardInst] = []
		for i in 7:
			crowd.append(_unit("zombie3", 1, 1))
		Game.fight(crowd)
		_expect(Game.gold_bonus == round_n, "Roi Midas : +1 or maximum par combat, même à deux et au niveau 5 (%d)" % Game.gold_bonus)
	_expect(kings.all(func(k: CardInst) -> bool: return Game.progress(k).y == 3), "Roi Midas garde son compteur")
	var sim := CombatSim.new()
	var thief := _unit("sp_ravisseur", 50, 1)
	sim.run([thief, _unit("chope", 0, 5000)], [_unit("ours", 5, 5), _unit("chope", 0, 900)], 3)
	var stolen := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "summon" and e["side"] == 0 and (e["card"] as CardInst).id == "ours")
	_expect(stolen.size() == 1 and (stolen[0]["card"] as CardInst).atk == 5, "le Ravisseur d'Âmes ramène sa victime dans votre camp")
	_fresh()
	_put("sp_maitre", 0)
	Game.end_of_turn()
	_expect(Cards.SPECIALS.has(Game.hand[0].id), "le Maître du Jeu donne une carte spéciale")
	_fresh()
	_put("sp_scribe", 0).buff(500, 5000)
	Game.fight([_unit("zombie3", 1, 1), _unit("zombie3", 1, 1), _unit("zombie3", 1, 1)] as Array[CardInst])
	_expect(Game.hand.size() == 1 and Game.hand[0].is_spell(), "le Scribe des Morts donne un sort toutes les 3 morts")
	_fresh()
	Game.auto_aim = true
	var model := _put("vlad", 0)
	model.buff(30, 40)
	model.stars = 4
	model.lives = 2
	var twin := _hand("sp_double")
	Game.play_minion(twin)
	_expect(twin.id == "vlad" and twin.atk == model.atk and twin.max_hp == model.max_hp and twin.stars == 4 and twin.lives == 2, "le Doppelgänger est une copie exacte")
	sim = CombatSim.new()
	sim.run([_unit("w_familier", 0, 900), _unit("chope", 0, 900), _unit("b_hyene", 0, 900), _unit("sp_echo", 1, 1)], [_unit("chope", 1, 50)], 4)
	if not "spell|" in sim.loot:
		sim = CombatSim.new()
		sim._place([_unit("w_familier", 0, 900), _unit("chope", 0, 900), _unit("b_hyene", 0, 900), _unit("sp_echo", 1, 1)], 0)
		sim._place([_unit("chope", 1, 50)], 1)
		sim._start_of_combat()
		sim.sides[0][3].hp = 0
		sim._resolve_deaths()
	_expect("spell|" in sim.loot and "bete|rale" in sim.loot, "l'Écho d'Outre-Tombe rejoue les 2 effets « À sa mort » de gauche")
	_expect(CardInst.make("sp_martyr").taunt, "le Grand Sacrifié a Cible")
	_fresh(["mort"])
	var z := _put("zombie", 1)
	_put("sp_peste", 0)
	Game.add_power(6, 0)
	sim = Game.fight([_unit("chope", 1, 500)] as Array[CardInst])
	_expect(z.atk == 2 + sim.plague_gain and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["u"] == z.uid and e["a"] == 6), "le Roi des Pestes ajoute la Puissance au Fléau, en combat seulement")
	_fresh()
	var a := _put("chope", 0)
	_put("sp_merlin", 1)
	for i in 4:
		Game.cast(_hand("s_benediction"), a)
	_expect(a.atk == (Cards.row("chope")[1] as int) + 7, "Merlin relance les 3 premiers sorts")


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
	# Manches 1 à 3 : 2, 2 puis 3 ennemis 1/1, de quoi tuer deux « À sa mort », et aucun cœur perdu.
	for turn in [1, 2, 3]:
		for foes: Array[CardInst] in [Campaign.team(turn, "facile", 3), Campaign.team(turn, "cauchemar", 3), Marathon.team(turn, 3), Waves.team(turn, 3)]:
			_expect(foes.size() == [2, 2, 3][turn - 1] and foes.all(func(c: CardInst) -> bool: return c.atk == 1 and c.max_hp == 1 and Cards.tags(c.id).is_empty()), "manche %d : %d ennemis 1/1" % [turn, foes.size()])
	var rales := Cards.minions(1, 2).filter(func(i: String) -> bool: return "rale" in Cards.tags(i))
	for x: String in rales:
		for y: String in rales:
			var duel := CombatSim.new()
			var pair := [CardInst.make(x), CardInst.make(y)]
			duel.run(pair, Campaign.team(1, "moyen", 1), 5)
			var gone := duel.events.filter(func(e: Dictionary) -> bool: return e["t"] == "death").map(func(e: Dictionary) -> int: return e["u"])
			# La Bombe, ou une créature invoquée ou revenue, peut tuer le dernier ennemi à la place du second serviteur.
			var helped := "bombe" in [x, y] or duel.events.any(func(e: Dictionary) -> bool: return e["t"] in ["summon", "revive"])
			_expect(helped or pair.all(func(c: CardInst) -> bool: return c.uid in gone), "%s et %s meurent à la manche 1" % [x, y])
	for m: String in ["campagne", "marathon", "survie"]:
		_fresh()
		Game.mode = m
		var hearts := Game.hp
		for turn in [1, 2, 3, 4]:
			Game.turn = turn
			Game.hp = hearts
			Game.last_outcome = "lose"
			_expect(hearts - Game.defeat_cost() == hearts - int(turn > 3), "%s, manche %d : cœurs perdus" % [m, turn])
	Game.mode = "campagne"
	var sizes := [Campaign.size(1, "facile"), Campaign.size(20, "facile"), Campaign.size(1, "titan"), Campaign.size(20, "titan")]
	_expect(sizes == [2, 6, 2, 13] and Campaign.size(3, "titan") == 3 and Campaign.size(4, "titan") == 3, "les mêmes ennemis partout les 3 premières manches, puis les vagues grossissent avec la difficulté")
	var powers: Array = Campaign.DIFFICULTIES.keys().map(func(d: String) -> float: return Campaign.budget(20, d))
	_expect(powers.size() == 5 and range(1, 5).all(func(i: int) -> bool: return powers[i] > powers[i - 1]), "chaque difficulté est plus forte que la précédente, jusqu'au Cauchemar")
	_expect(Campaign.size(20, "cauchemar") == CombatSim.MAX_UNITS and Campaign.DIFFICULTIES.keys().all(func(d: String) -> bool: return Campaign.AREA.has(d)), "le Cauchemar finit avec une ligne pleine")
	for d: String in Campaign.DIFFICULTIES:
		var satan: CardInst = Campaign.team(20, d, 3).filter(func(c: CardInst) -> bool: return c.id == "boss_satan")[0]
		_expect(satan.atk + satan.hp > 1000 and satan.hp > satan.atk * 3 and satan.rage > 0.0, "Satan est un sac à PV en %s (%d/%d)" % [d, satan.atk, satan.hp])
	_expect(Campaign.team(20, "difficile", 3).any(func(c: CardInst) -> bool: return c.atk == 840 and c.max_hp == 14000), "Satan : 840/14000 en Difficile")
	var rise := [1.0, 1.2, 1.25, 1.3, 1.35, 1.4]
	_expect(range(15, 21).map(func(n: int) -> float: return Campaign.late(n, 20)) == rise and range(10, 16).map(func(n: int) -> float: return Campaign.late(n, 15)) == rise and Campaign.late(4, 20) == 1.0, "seules les 5 dernières vagues sont renforcées, en campagne et en Survie")
	for d: String in Campaign.DIFFICULTIES:
		_expect(Campaign.budget(5, d) <= Campaign.PLAYER[4] * 1.2 and Campaign.budget(10, d) <= Campaign.PLAYER[9] * 2.5, "préparation : pas de mur avant le 2e boss en %s" % d)
	var devil := _unit("boss_satan", 100, 1000)
	sim = CombatSim.new()
	sim.run([_unit("chope", 350, 5000)], [devil], 1)
	var hits := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["u"] == devil.uid)
	_expect(not hits.is_empty() and hits[0]["a"] == 45, "Satan : +15 %% d'ATQ tous les 10 %% de PV perdus (%s)" % [hits.slice(0, 2)])
	var angry := _unit("boss_croco", 10, 5000)
	angry.rage = 0.05
	sim = CombatSim.new()
	sim.run([_unit("chope", 1, 1), _unit("chope", 1, 1)], [angry], 1)
	var grown := sim.events.filter(func(e: Dictionary) -> bool: return e["t"] == "buff" and e["u"] == angry.uid)
	_expect(grown.size() >= 3 and grown[0]["h"] == 250, "Colère : le boss grandit à chaque attaque et à chaque serviteur mort (%d fois)" % grown.size())
	for row: Array in [["boss_satan", "zombie", 1], ["boss_satan", "chope", 3], ["boss_croco", "zombie", 3]]:
		var fury := CombatSim.new()
		var lord := _unit(row[0], 10, 100000)
		lord.rage = 0.05
		var many := _unit(row[1], 1, 1)
		many.lives = 2
		fury._place([many, _unit("chope", 1, 500)], 0)
		fury._place([lord], 1)
		fury._boss = fury.sides[1][0]
		fury._boss_base = Vector2i(10, 100000)
		for i in 3:
			for a: CardInst in fury._alive(0):
				if a.uid == many.uid:
					a.hp = 0
			fury._resolve_deaths()
		var fed: int = roundi((fury._boss.max_hp - 100000) / 5000.0)
		_expect(fed == row[2], "Colère de %s : %s compté %d fois (%d)" % [row[0], row[1], row[2], fed])
	var t12 := Campaign.team(12, "difficile", 3)
	_expect(t12.any(func(c: CardInst) -> bool: return c.chief != "") and t12.any(func(c: CardInst) -> bool: return c.taunt), "en Difficile, le Chef a un garde avec Cible")


func _modes() -> void:
	_expect(Campaign.DIFFICULTIES.keys().all(func(d: String) -> bool: return Progress.VICTORY_XP.has(d)), "chaque difficulté a sa récompense de victoire")
	_expect(Campaign.boss(20, 1) == "boss_satan" and Waves.boss(15, 77) == "boss_satan", "Satan ferme la campagne et la survie")
	_expect(Missions.ids().size() == 10 and Missions.ids().back() == Missions.SATAN, "10 missions, Satan en dernier")
	for id: String in Missions.ids():
		Game.mission = id
		var m := Missions.get_mission(id)
		var plan := Missions.rounds(id)
		var ok: bool = plan.size() == 20 and Bosses.LIST.has(m["final"]) and Campaign.boss(20, 3) == m["final"] and Campaign.chapters().size() == 4
		for t in [5, 10, 15]:
			for s in 12:
				var b := Campaign.boss(t, s)
				ok = ok and b != m["final"] and Bosses.LIST.has(b) and (not m.has("bosses") or b in m["bosses"][t / 5 - 1])
		for r: Array in plan:
			var th := Campaign.theme_info(r[1])
			ok = ok and Campaign.THEMES.has(Campaign.aura_kind(r[1])) and Campaign.AREA_KINDS.has(r[1]) and Cards.exists(th["chief"]) and Cards.exists(th["guard"]) and (th["troops"] as Array).all(func(x: String) -> bool: return Cards.exists(x))
		for d: String in Campaign.DIFFICULTIES:
			for t in [4, 9, 12, 20]:
				ok = ok and not Campaign.team(t, d, 3).is_empty()
		var last: CardInst = Campaign.team(20, "titan", 3).filter(func(c: CardInst) -> bool: return c.id == m["final"])[0]
		_expect(ok and last.hp > 5000, "mission %s : 20 manches, ses boss, des ennemis qui existent (boss final %d/%d en Titanesque)" % [id, last.atk, last.hp])
	Game.mission = Missions.SATAN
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
	var ids: Array = Cards.MINIONS.keys() + Cards.SPECIALS.keys() + Cards.TOKENS.keys()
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
	var ids: Array = Cards.MINIONS.keys() + Cards.SPECIALS.keys() + Cards.TOKENS.keys()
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
		sim.blade = n % 2 == 0
		sim.plague = rng.randi() % 5
		sim.chief = n % 2 == 0
		sim.rite = n % 2
		sim.profane = n % 3
		sim.awakening = n % 2
		sim.mirror = n % 3
		for c: CardInst in mine:
			c.wolves = rng.randi() % 2
			c.trees = rng.randi() % 3
			c.lives = rng.randi() % 3
			c.shields = rng.randi() % 4
		sim.jungle = n % 3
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
	Game.board[3].stars = 5
	var atk0 := b.atk
	Game.play_minion(_hand("x_maitre_etoiles"))
	for i in 3:
		Game.pick_target(b)
	_expect(b.atk == atk0 + 9 and Game.pending_card() == null, "Brann fusionné : 3 bonus, même sur un seul serviteur")
	_fresh()
	for stars in [1, 2]:
		_fresh()
		var brewer := _hand("w_alchimiste")
		brewer.stars = stars
		Game.play_minion(brewer)
		_expect(Game.pending_card() == null and Game.power_hp == stars and Game.power_atk == 0, "Alchimiste niveau %d : Puissance +%d PV" % [stars, stars])


## Mesure tout ce qu'un effet de taverne peut changer.
func _worth() -> Array:
	var stats := 0
	var shields := 0
	var reborn := 0
	for c in Game.minions_on_board():
		stats += c.atk + c.max_hp
		shields += c.shields + c.wolves
		reborn += c.lives
	var cards := Game.waiting.size()
	for c in Game.minions_on_board():
		cards += c.stars
	var fusions := 0
	for c: CardInst in Game.hand:
		cards += 1 if c.stars == 1 else c.stars + 1
		fusions += int(c.stars > 1)
	return [stats, shields, reborn, cards, Game.choices.size(), Game.gold - 3 * fusions, Game.gold_next, Game.gold_bonus,
		Game.free_rerolls, Game.power_atk + Game.power_hp, Game.plague, Game.forest_atk + Game.forest_hp, Game.drill]


## stars : 0 = l'aura ne fait rien (témoin), 1 = elle double, 2 = elle triple.
func _tavern_gain(id: String, amp: String, stars: int) -> Array:
	_fresh()
	Game.auto_aim = true
	Game.gold = 5
	Game.plague = 3
	Game.last_beasts = 2
	Game.last_dead = 2
	Game.spells_turn = 1
	Game.tech_turn = 1
	for i in 3:
		_put(["ours", "zombie", "arbre"][i], i)
	if id == "m_rat":
		_put("w_familier", 0)
		_put("robot", 1)
	_put(amp, 3).stars = stars
	if id == "w_dame":
		Game.power_atk = 4
	if id == "n_fee":
		Game.shop = [_unit("golem", 5, 5)]
	if id == "k_condensateur":
		_put("robot", 1)
	if id == "k_grue":
		Game.board[0].shield = true
	var c: CardInst
	if amp == "brann":
		c = _hand(id)
	else:
		Game.board[6] = null
		c = _put(id, 6)
	var before := _worth()
	if amp == "brann":
		before[0] += c.atk + c.max_hp
		before[1] += c.shields
		before[2] += c.lives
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
	# Un allié que son effet peut viser.
	var hurt := _unit({"k_vaisseau": "robot", "main": "m_goule"}.get(id, "golem"), 1, 500)
	hurt.stars = 2
	sim._place([x, titus, hurt, _unit("golem", 1, 500)], 0)
	for i in 3:
		sim._fallen[0].append(_unit("zombie", 2, 2))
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
		var extra := 0
		for u in sim._alive(0):
			if u != me and u.origin > 0:
				extra += u.shields + u.lives
		var up := 0
		for k: int in sim.levels:
			up += sim.levels[k]
		return [extra, up, sim._beast_boost[0], sim.power_gain.x, foes, mine, sim._alive(0).size() - int(not me.dead), sim.loot.size(), sim.plague_gain, sim.forest_gain.x + sim.forest_gain.y, sim.gold_next, sim.gold_max_gain]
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
			if not set_up[0] in Cards.tags(id) or id in ["clone", "heraut", "h_garde_nuit", "x_sacrificateur", "x_veilleur", "x_eclaireur", "x_tresorier"]:
				continue
			count += 1
			var got := []
			# Sans l'aura, au niveau 1, puis au niveau 5 qui triple.
			for stars: int in [0, 1, 5]:
				got.append(_death_gain(id, stars) if set_up[1] == "titus" else _tavern_gain(id, set_up[1], stars))
			if got[0].all(func(v: int) -> bool: return v <= 0):
				mute.append(id)
			for i in got[0].size():
				var one: int = got[0][i]
				# Leurs copies fusionnent : les stats quittent le plateau avec elles.
				if i == 0 and id in ["b_corbeau", "feu_follet", "k_turbine"]:
					continue
				if one > 0 and (got[1][i] < 2 * one or got[2][i] < 3 * one):
					bad.append("%s %s" % [id, [one, got[1][i], got[2][i]]])
		_expect(bad.is_empty(), "%s double puis triple ses %d cartes %s" % [set_up[1], count, bad])
		_expect(mute.is_empty(), "%s : effet mesuré sur chaque carte %s" % [set_up[1], mute])
	Game.auto_aim = false
