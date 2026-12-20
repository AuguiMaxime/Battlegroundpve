extends Node
## Menus, tutoriel, campagne et gestes au doigt (de vrais évènements tactiles, pas la souris).
##   godot --path . --resolution 1280x720 res://tests/flow_test.tscn -- --out=DOSSIER

var _out := "user://flow"
var _main: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	Profile.path = "user://flow_profile.json"
	Profile.reset_progress()
	Profile.settings = Profile.DEFAULT_SETTINGS.duplicate()
	Profile.settings["music"] = 0.0
	Profile.settings["sfx"] = 0.0
	Profile.settings["speed"] = 2
	Game.rng.seed = 42
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _pause(1.6)
	await _snap("01_menu")
	_main.screen._campaign()
	await _pause(0.6)
	await _snap("02_premiere_partie")
	_main.close_all()
	_main.go("options")
	await _pause(0.9)
	await _snap("03_options")
	await _tutorial()
	await _campaign()
	await _touch()
	await _numbers()
	await _survival_end()
	await _marathon()
	_main.go("menu")
	await _pause(1.2)
	await _snap("60_menu_en_cours")
	Overlays.records()
	await _pause(0.5)
	await _snap("61_records")
	DirAccess.remove_absolute(Profile.path)
	get_tree().quit()


func _survival_end() -> void:
	# Une partie d'avant, déjà au-delà de Satan, revient l'affronter sans double récompense.
	Game.new_run("leo", "survie", "moyen", ["nature", "bete", "humain"])
	Game.turn = 22
	Game.won = true
	Game.save()
	_expect(Game.resume() and Game.turn == 15 and Game.enemy_team().any(func(c: CardInst) -> bool: return c.id == "boss_satan"), "une ancienne partie revient à Satan")
	var xp := Profile.xp
	Game.last_outcome = "win"
	_expect(Game.end_combat() == "victory" and Profile.xp == xp + Progress.WIN_XP + Progress.BOSS_XP, "pas de double récompense")
	# Vraie fin : le combat contre Satan mène à l'écran de victoire.
	Game.new_run("leo", "survie", "moyen", ["nature", "bete", "humain"])
	Game.turn = 15
	for i in 7:
		var c := CardInst.make(["thor", "ours", "lion", "golem", "swat", "chat", "bonzai"][i])
		c.buff(900, 1500)
		Game.board[i] = c
	Profile.settings["speed"] = 2
	_main.go("combat")
	await _until(func() -> bool: return Game.over and _main._top() != null, 40)
	await _pause(0.8)
	_expect(Game.over and not Game.has_save() and int(Profile.records["leo"]["wins"]) == 1, "battre Satan termine la Survie")
	await _snap("69_fin_survie")
	_main.go("menu")
	await _pause(0.8)


func _marathon() -> void:
	_main.go("marathon")
	await _pause(0.9)
	_expect(_main.screen is MarathonScreen, "l'écran du Marathon s'ouvre")
	await _snap("70_marathon_vide")
	_main.screen._play()
	await _pause(0.9)
	_expect(_main.screen is SetsScreen, "le Marathon demande les sets")
	_main._back()
	await _pause(0.9)
	_expect(_main.screen is MarathonScreen, "retour au Marathon")
	Game.new_run("gingerina", "marathon", "moyen", ["nature", "bete", "humain"])
	for i in 4:
		Profile.record_marathon(-1 - i, 900 * (i + 1), 12 + i * 5, ["raph", "leo", "vlady", "sultan"][i], ["nature", "bete"])
	Game.score_to_beat = 3600
	Game.turn = 45
	Game.score = 3500
	for id: String in ["thor", "ours", "lion", "golem", "swat", "chat", "bonzai"]:
		var c := CardInst.make(id)
		c.buff(900, 1500)
		Game.board[Game.minions_on_board().size()] = c
	_main.go("game")
	await _pause(2.2)
	await _snap("71_marathon_taverne")
	_main.screen._show_wave()
	await _pause(0.6)
	await _snap("72_marathon_vague")
	_main.close_all()
	Game.save()
	var team := Game.enemy_team().map(func(c: CardInst) -> Array: return [c.id, c.atk, c.max_hp])
	_expect(Game.resume("marathon") and Game.turn == 45 and Game.score == 3500 and team == Game.enemy_team().map(func(c: CardInst) -> Array: return [c.id, c.atk, c.max_hp]), "le Marathon se recharge")
	Game.last_outcome = "win"
	Game.end_combat()
	_expect(int(Profile.marathon[0]["score"]) == 4850 and Profile.marathon.size() == 5, "le record est enregistré")
	Game.choices.clear()
	_main.go("marathon")
	await _pause(0.9)
	await _snap("73_marathon_records")
	Game.hp = 1
	Game.last_outcome = "lose"
	_expect(Game.end_combat() == "over" and not Game.has_save("marathon"), "fin de course")
	Overlays.finish(false)
	await _pause(0.8)
	await _snap("74_marathon_fin")


func _tutorial() -> void:
	Guide.start()
	await _pause(2.2)
	var gs: GameScreen = _main.screen
	var g: Guide = _guide(gs)
	_expect(g != null, "le tutoriel s'ouvre")
	await _snap("10_tuto_bienvenue")
	await _tap(g._next.global_position + g._next.size * 0.5)
	await _pause(0.4)
	await _snap("11_tuto_acheter")
	# Toucher hors de la zone éclairée ne doit rien faire.
	await _tap(gs._views[Game.shop[1].uid].center())
	await _pause(0.2)
	_expect(Game.hand.is_empty(), "le tutoriel bloque les touches hors de la zone")
	await _tap(gs._views[Game.shop[0].uid].center())
	await _pause(0.7)
	_expect(Game.hand.size() == 1, "tuto : acheter au doigt")
	await _snap("12_tuto_poser")
	await _swipe(gs._views[Game.hand[0].uid].center(), gs._slot_pos(3) + Vector2(50, 80))
	await _pause(0.6)
	_expect(Game.board[3] != null, "tuto : glisser au doigt")
	await _snap("13_tuto_appui_long")
	var at: Vector2 = gs._views[Game.board[3].uid].center()
	_finger(at, true)
	await _pause(0.7)
	_finger(at, false)
	await _pause(0.3)
	_expect(_main._top() != null, "tuto : l'appui long ouvre la description")
	await _snap("14_tuto_fiche")
	_main.close_all()
	await _pause(0.5)
	await _snap("15_tuto_ennemi")
	await _tap(g._next.global_position + g._next.size * 0.5)
	await _pause(0.4)
	await _snap("16_tuto_combat")
	await _tap(gs._fight.global_position + gs._fight.size * 0.5)
	await _until(func() -> bool: return _main.screen is GameScreen and Game.turn == 2, 40)
	_expect(Game.turn == 2 and _main.screen is GameScreen, "tuto : deuxième tour")
	await _pause(2.2)
	gs = _main.screen
	g = _guide(gs)
	await _tap(g._next.global_position + g._next.size * 0.5)
	await _pause(0.4)
	await _snap("17_tuto_fusion")
	for i in 2:
		for c: CardInst in Game.shop:
			if c and c.id == "champi":
				await _tap(gs._views[c.uid].center())
				break
		await _pause(0.9)
	await _pause(1.5)
	_expect(g._golden() != null, "tuto : la fusion se fait")
	await _snap("18_tuto_doree")
	if g._golden() in Game.hand:
		await _swipe(gs._views[g._golden().uid].center(), gs._slot_pos(3) + Vector2(50, 80))
	await _pause(0.7)
	await _snap("19_tuto_ameliorer")
	await _tap(gs._up.global_position + gs._up.size * 0.5)
	await _pause(0.6)
	_expect(Game.level == 2, "tuto : améliorer la taverne")
	for i in 2:
		await _snap("2%d_tuto" % i)
		await _tap(g._next.global_position + g._next.size * 0.5)
		await _pause(0.4)
	await _tap(gs._fight.global_position + gs._fight.size * 0.5)
	await _until(func() -> bool: return _main._top() != null, 40)
	await _pause(0.5)
	_expect(_main._top() != null and Game.over, "tuto : l'écran de fin s'affiche")
	await _snap("22_tuto_fin")
	_expect(Profile.runs == 0 and Profile.records.is_empty() and Profile.run.is_empty(), "le tuto ne compte pas dans les records")
	_main.close_all()


func _campaign() -> void:
	_main.go("campaign")
	await _pause(1.0)
	await _snap("30_difficulte")
	_main.screen._new("difficile")
	await _pause(1.0)
	await _snap("30b_sets_verrouilles")
	_main.screen._toggle("sorcier")
	if not Progress.TEST_UNLOCK:
		_expect(not "sorcier" in _main.screen._picked, "un set pas acheté ne se choisit pas")
	_expect(Profile.unlocked("set", "humain") and Profile.unlocked("hero", "raph"), "les sets et héros de départ sont ouverts")
	_main.go("sets")
	await _pause(1.0)
	var picker: SetsScreen = _main.screen
	picker._picked.clear()
	picker._update()
	_expect(picker._go.disabled, "il faut au moins un set")
	picker._toggle("bete")
	_expect(not picker._go.disabled, "un seul set suffit")
	picker._toggle("bete")
	for s in ["humain", "mort", "meca", "bete"]:
		picker._toggle(s)
	_expect(picker._picked == ["humain", "mort", "meca"], "trois sets au maximum")
	await _pause(0.4)
	await _snap("30c_sets")
	SetsScreen.show_cards("mort")
	await _pause(0.6)
	await _snap("30d_cartes_du_set")
	_main.close_all()
	picker._go.pressed.emit()
	await _pause(0.5)
	await _snap("30e_validation_sets")
	_main.close_all()
	picker._start()
	await _pause(1.0)
	await _snap("31_heros")
	_main.screen._show("shen")
	await _pause(0.3)
	await _snap("31b_heros_verrouille")
	Game.new_run("vlady", "campagne", "difficile", ["humain", "mort", "meca"])
	_expect(Game.shop.all(func(c: CardInst) -> bool: return Sets.of(c.id) in ["", "humain", "mort", "meca"]), "l'étal ne propose que les sets choisis")
	_expect(Game.hp == 3, "la campagne difficile commence avec trois cœurs")
	_main.go("map")
	await _pause(1.0)
	_expect(_main._top() != null and Game.told == 1, "le chapitre raconte son histoire")
	await _snap("31c_histoire")
	_main.close_all()
	await _pause(0.3)
	await _snap("32_carte_debut")
	await _tap(_main.screen._node(20))
	await _pause(0.5)
	_expect(_main.screen._picked == 20 and _main.screen._go.disabled, "toucher une étape montre son équipe")
	await _snap("33_carte_satan")
	# Milieu de campagne, puis un vrai combat qui revient à la carte.
	Game.turn = 7
	Game.results = ["win", "win", "lose", "win", "win", "win"]
	Game.hp = 2
	Game.told = 2
	for id in ["sniper", "swat", "mecagodzilla", "liche", "robot", "paladin", "moine"]:
		var c := CardInst.make(id)
		c.buff(20, 60)
		Game.board[Game.board.find(null)] = c
	_main.go("game")
	await _pause(1.6)
	await _snap("34_taverne_campagne")
	_expect(Game.synergies() == {"humain": 2, "mort": 1, "meca": 1}, "les synergies comptent les genres du plateau")
	_main.screen._show_set("humain")
	await _pause(0.5)
	await _snap("34b_synergie")
	_main.close_all()
	await _pause(0.2)
	_main.screen._start_fight()
	await _until(func() -> bool: return _main.screen is MapScreen, 60)
	_expect(_main.screen is MapScreen and Game.turn == 8, "après le combat, la carte avance")
	await _pause(1.1)
	await _snap("35_carte_avance")
	await _until(func() -> bool: return _main.screen is GameScreen, 8)
	_expect(_main.screen is GameScreen, "la manche suivante s'ouvre seule")
	await _pause(1.0)
	_expect(not Game.choices.is_empty() and Events.LIST.has(Game.choices[0]["kind"]), "une rencontre attend après la manche 7")
	await _snap("35b_rencontre")
	Game.choose(Game.choices[0]["options"][-1])
	_main.close_all()
	await _pause(0.3)
	await _discoveries()
	for id: String in Events.LIST:
		Game._offer(id, Events.LIST[id]["options"])
		await _pause(0.7)
		await _snap("35c_" + id)
		Game.choices.clear()
		_main.close_all()
		await _pause(0.2)
	Game.save()
	var r := Game.results.duplicate()
	Profile.save_file()
	Profile.load_file()
	_expect(Game.resume("campagne") and Game.picks.size() >= 1 and Game.turn == 8 and Game.results == r and Game.difficulty == "difficile", "la campagne se recharge")
	_expect(not Game.has_save("survie"), "la campagne n'écrase pas la partie de survie")
	# Appui long en plein combat
	Game.turn = 20
	Profile.settings["speed"] = 0
	_main.go("combat")
	await _until(func() -> bool: return _main.screen is CombatScreen and _main.screen._views.size() > 4, 10)
	await _pause(2.6)
	var cs: CombatScreen = _main.screen
	var v: CardView = cs._views.values()[0]
	# La carte la plus solide : elle ne mourra pas pendant l'appui.
	for w: CardView in cs._views.values():
		if w.is_inside_tree() and w.visible and w.hp > v.hp:
			v = w
	var at := v.center()
	_finger(at, true)
	await _pause(0.7)
	_expect(cs._tip != null, "appui long en combat : la description s'affiche")
	await _snap("36_appui_combat")
	_finger(at, false)
	await _pause(0.2)
	_expect(cs._tip == null, "relâcher referme la description")
	Profile.settings["speed"] = 2
	_main.go("menu")
	await _pause(0.6)
	# Fin de campagne
	Game.turn = 20
	Game.last_outcome = "win"
	Game.over = false
	Game.start_level = 5
	_expect(Game.end_combat() == "victory" and Game.over, "gagner la manche 20 termine la campagne")
	_expect(int(Profile.campaign["difficile"]["wins"]) == 1 and Profile.campaign_run.is_empty(), "la victoire est enregistrée")
	Overlays.finish(true)
	await _pause(0.6)
	await _snap("37_fin_campagne")
	_main.close_all()
	_main.go("campaign")
	await _pause(0.9)
	await _snap("38_difficulte_gagnee")
	_main.go("progress")
	await _pause(0.9)
	await _snap("39_progression")
	_main.go("collection")
	await _pause(0.9)
	await _snap("39b_collection")


## Gestes tactiles difficiles : second doigt, lâcher hors zone, retour à l'accueil.
func _touch() -> void:
	Game.new_run("raph", "survie", "moyen", ["nature", "bete", "sorcier"])
	_main.go("game")
	await _pause(1.6)
	var gs: GameScreen = _main.screen
	var c: CardInst = Game.shop[0]
	await _swipe(gs._views[c.uid].center(), gs._slot_pos(2) + Vector2(50, 80))
	await _pause(0.6)
	_expect(c in Game.hand or c in Game.board, "glisser depuis l'étal achète la carte")
	if c in Game.hand:
		await _swipe(gs._views[c.uid].center(), gs._slot_pos(2) + Vector2(50, 80))
		await _pause(0.5)
	_expect(c in Game.board, "la carte arrive sur le plateau")
	# Une carte Découverte ouvre son choix : on le ferme pour la suite des gestes.
	Game.choices.clear()
	_main.close_all()
	await _pause(0.3)
	var slot := Game.board.find(c)
	# Lâcher sur sa propre place
	await _swipe(gs._views[c.uid].center(), gs._views[c.uid].center() + Vector2(18, 22))
	await _pause(0.5)
	_expect(Game.board[slot] == c and gs._views[c.uid].position.distance_to(gs._slot_pos(slot)) < 12, "lâcher hors zone ramène la carte")
	# Second doigt pendant le glisser
	var from: Vector2 = gs._views[c.uid].center()
	_finger(from, true)
	await get_tree().process_frame
	for i in range(1, 6):
		_move(from, from.lerp(gs._slot_pos(5) + Vector2(50, 80), i / 10.0))
		await get_tree().process_frame
	var second: CardInst = Game.shop[1]
	_finger(gs._views[second.uid].center(), true, 1)
	await get_tree().process_frame
	_finger(gs._views[second.uid].center(), false, 1)
	await get_tree().process_frame
	for i in range(6, 11):
		_move(from, from.lerp(gs._slot_pos(5) + Vector2(50, 80), i / 10.0))
		await get_tree().process_frame
	_finger(gs._slot_pos(5) + Vector2(50, 80), false)
	await _pause(0.5)
	_expect(Game.board[5] == c and not second in Game.hand, "un second doigt ne perturbe pas le glisser")
	slot = Game.board.find(c)
	# L'appli passe en arrière-plan pendant le glisser
	from = gs._views[c.uid].center()
	_finger(from, true)
	await get_tree().process_frame
	for i in range(1, 6):
		_move(from, from + Vector2(-40 * i, -10 * i))
		await get_tree().process_frame
	gs.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_finger(from, false)
	await _pause(0.6)
	_expect(Game.board[slot] == c and gs._views[c.uid].position.distance_to(gs._slot_pos(slot)) < 12 and not gs._dragging, "un glisser interrompu ramène la carte")
	await _quick_gestures(gs)
	await _peek(gs)


## Vendre vers les quatre bords, et double appui sur un sort ciblé.
func _quick_gestures(gs: GameScreen) -> void:
	var kept := [Game.board.duplicate(), Game.hand.duplicate()]
	var mid: float = gs._hand_y() + 90
	var ends := {"shop": Vector2(640, 170), "left": Vector2(20, mid), "right": Vector2(gs.size.x - 20, mid), "bottom": Vector2(640, gs.size.y - 8)}
	for where: String in ends:
		for from_hand in [false, true]:
			Game.board.fill(null)
			Game.hand.clear()
			var c := Game._new_card("chope")
			if from_hand:
				Game.hand.append(c)
			else:
				Game.board[3] = c
			Game.changed.emit()
			await _pause(0.5)
			var gold := Game.gold
			var from: Vector2 = gs._views[c.uid].center()
			_finger(from, true)
			await get_tree().process_frame
			for i in range(1, 13):
				_move(from, from.lerp(ends[where], i / 12.0))
				await get_tree().process_frame
			if where == "right":
				await _pause(0.15)
				await _snap("27_vente_%s" % ("main" if from_hand else "plateau"))
			_finger(ends[where], false)
			await _pause(0.4)
			_expect(not c in Game.board and not c in Game.hand and Game.gold == gold + Game.sell_value(c), "glisser vers %s vend la carte %s" % [where, "de la main" if from_hand else "du plateau"])
	# À hauteur du plateau, les bords replacent la carte au lieu de la vendre.
	for edge: Array in [[20.0, 0], [gs.size.x - 20.0, Game.BOARD - 1]]:
		Game.board.fill(null)
		Game.hand.clear()
		var moved := Game._new_card("chope")
		Game.board[3] = moved
		Game.changed.emit()
		await _pause(0.5)
		await _swipe(gs._views[moved.uid].center(), Vector2(edge[0], gs._slot_pos(3).y + 90))
		await _pause(0.4)
		_expect(Game.board[edge[1]] == moved, "au bord, à hauteur du plateau : la carte est replacée, pas vendue")
	# Juste sous le plateau, rien ne se vend non plus.
	var near: CardInst = Game.board[Game.BOARD - 1]
	await _swipe(gs._views[near.uid].center(), Vector2(640, gs._table_top() + 14))
	await _pause(0.4)
	_expect(near in Game.board, "juste sous le plateau : la carte n'est pas vendue")
	# Un petit mouvement dans la main ne vend rien.
	Game.board.fill(null)
	Game.hand.clear()
	var safe := Game._new_card("chope")
	Game.hand.append(safe)
	Game.changed.emit()
	await _pause(0.5)
	await _swipe(gs._views[safe.uid].center() + Vector2(0, 40), gs._views[safe.uid].center() + Vector2(30, 60))
	await _pause(0.4)
	_expect(safe in Game.hand, "un petit glisser dans la main ne vend pas")
	# Double appui
	Game.hand.clear()
	# Trois cartes différentes : trois copies fusionneraient.
	for i in 3:
		Game.board[i] = Game._new_card(["chope", "golem", "chat"][i])
	for slow in [true, false]:
		Game.hand.clear()
		var spell := Game._new_card("s_bouclier")
		Game.hand.append(spell)
		Game.changed.emit()
		await _pause(0.5)
		var at: Vector2 = gs._views[spell.uid].center()
		await _tap(at)
		if slow:
			await _pause(0.6)
		await _tap(at)
		await _pause(0.4)
		var shielded := Game.minions_on_board().filter(func(m: CardInst) -> bool: return m.shield).size()
		if slow:
			_expect(spell in Game.hand and shielded == 0 and gs._targeting == null, "deux appuis lents annulent le sort")
		else:
			_expect(not spell in Game.hand and shielded == 1, "deux appuis rapides lancent le sort sur un serviteur au hasard")
	Game.board = kept[0]
	Game.hand = kept[1]
	Game.changed.emit()
	await _pause(0.4)


## Cacher un choix de bonus pour revoir son plateau, puis le réafficher.
func _peek(gs: GameScreen) -> void:
	var kept := [Game.board.duplicate(), Game.hand.duplicate()]
	for i in 3:
		Game.board[i] = Game._new_card(["chope", "golem", "chat"][i])
	Game.changed.emit()
	Game._offer("bonus", ["sell", "spell_atk", "spell_hp", "all_hp"])
	await _pause(1.0)
	var dim: Control = _main._top()
	var find := func(text: String) -> Control:
		for b: Node in dim.get_children():
			if b is UiKit.NeonButton and (b as Control).visible and text in str(b.get_meta("peek", "")):
				return b
		return null
	var hide: Control = find.call("hide")
	_expect(hide != null, "le choix a un bouton pour revoir le plateau")
	await _snap("28_choix")
	await _tap(hide.global_position + hide.size * 0.5)
	await _pause(0.3)
	await _snap("28_choix_cache")
	var show: Control = find.call("show")
	_expect(show != null and not dim.get_child(0).visible and Game.choices.size() == 1, "le choix est caché, pas perdu")
	# On peut lire une carte, pas jouer.
	var before := [Game.gold, Game.hand.size(), Game.minions_on_board().size()]
	await _tap(gs._views[Game.shop.filter(func(c: CardInst) -> bool: return c != null)[0].uid].center())
	await _pause(0.4)
	_expect(_main._top() != dim and before == [Game.gold, Game.hand.size(), Game.minions_on_board().size()], "toucher une carte montre sa description sans rien acheter")
	_main.close()
	await _pause(0.4)
	await _tap(show.global_position + show.size * 0.5)
	await _pause(0.3)
	_expect(_main._top() == dim and dim.get_child(0).visible and _main.screen == gs and not Game.closing, "le choix se réaffiche, sans lancer le combat")
	Game.choices.clear()
	_main.close_all()
	Game.board = kept[0]
	Game.hand = kept[1]
	Game.changed.emit()
	await _pause(0.5)


func _numbers() -> void:
	var wait := {999: "999", 1000: "1k", 1250: "1,2k", 15400: "15k", 999999: "999k", 1000000: "1M", -1500: "-1,5k"}
	_expect(wait.keys().all(func(n: int) -> bool: return UiKit.short(n) == wait[n]), "1000 devient 1k, 1250 devient 1,2k")
	var big := [999, 1000, 1250, 15400, 128000, 3400000, 98765]
	var ids := ["mecagodzilla", "ours_alpha", "golem", "necromancien", "zeus", "kamikaz", "swat"]
	for i in 7:
		Game.board[i] = null
	for i in 7:
		var c := CardInst.make(ids[i] if Cards.exists(ids[i]) else "golem")
		c.atk = big[i]
		c.hp = big[6 - i]
		Game.board[i] = c
	Game.gold = 1234
	Game.power_atk = 1500
	Game.power_hp = 1500
	Game.changed.emit()
	await _pause(0.8)
	await _snap("50_grands_nombres")
	Profile.board = "or"
	Profile.settings["speed"] = 0
	_main.go("combat")
	await _pause(5.0)
	await _snap("51_grands_combat")
	Profile.settings["speed"] = 2


func _guide(n: Node) -> Guide:
	for c in n.get_children():
		if c is Guide:
			return c
	return null


func _until(done: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not done.call():
		await _pause(0.1)
		t += 0.1


func _expect(ok: bool, what: String) -> void:
	print("OK    " if ok else "ÉCHEC ", what)


func _pause(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _snap(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))


## Les évènements passent par Input : Godot les convertit en souris, comme sur un téléphone.
func _screen(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p


func _finger(p: Vector2, pressed: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.pressed = pressed
	e.position = _screen(p)
	Input.parse_input_event(e)


var _last := Vector2.ZERO


func _move(_from: Vector2, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = _screen(p)
	e.relative = e.position - _last
	_last = e.position
	Input.parse_input_event(e)


func _tap(p: Vector2) -> void:
	_finger(p, true)
	await _pause(0.06)
	_finger(p, false)
	await _pause(0.06)


func _swipe(from: Vector2, to: Vector2) -> void:
	_finger(from, true)
	_last = _screen(from)
	await get_tree().process_frame
	for i in range(1, 13):
		_move(from, from.lerp(to, i / 12.0))
		await get_tree().process_frame
	_finger(to, false)
	await get_tree().process_frame


## Brann fusionné et un Cartographe fusionné : 6 Découvertes, une seule fenêtre à la fois, 6 cartes reçues.
func _discoveries() -> void:
	var kept := [Game.board.duplicate(), Game.hand.duplicate(), Game.waiting.duplicate(), Game.level]
	Game.board.fill(null)
	Game.hand.clear()
	Game.waiting.clear()
	var b := Game._new_card("brann")
	b.stars = 2
	Game.board[0] = b
	var f := Game._new_card("x_decouv3")
	f.stars = 2
	Game.hand.append(f)
	Game.cried = true
	Game.play_minion(f)
	var total := Game.choices.size()
	_expect(total == 6, "Brann et le Cartographe fusionnés : 6 Découvertes (%d)" % total)
	var got := 0
	for i in total:
		await _pause(0.7)
		var open := _main._overlays.get_children().filter(func(o: Node) -> bool: return not o.has_meta("closing"))
		_expect(open.size() == 1, "une seule fenêtre de Découverte (%d)" % open.size())
		if i == 0:
			await _snap("35d_decouverte_brann")
		var want: String = Game.choices[0]["options"][0]
		var count := func() -> int: return Game.hand.reduce(func(n: int, c: CardInst) -> int: return n + (1 if c.stars == 1 else c.stars + 1), 0)
		var had: int = count.call()
		open[0].find_children("*", "Button", true, false)[0].pressed.emit()
		_expect(Game.hand.any(func(c: CardInst) -> bool: return c.id == want), "la carte choisie arrive en main")
		got += int(count.call() > had)
	await _pause(0.4)
	_expect(got == total and Game.choices.is_empty() and _main._overlays.get_child_count() == 0, "autant de cartes que de Découvertes (%d)" % got)
	Game.board = kept[0]
	Game.hand = kept[1]
	Game.waiting = kept[2]
	Game.changed.emit()
