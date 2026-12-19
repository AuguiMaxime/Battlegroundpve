extends Node
## Parcourt le vrai jeu avec des gestes simulés et prend des captures de chaque écran.
##   godot --path . --resolution 1280x720 res://tests/ui_shots.tscn -- --out=DOSSIER
## Utilise un profil à part : la sauvegarde du joueur n'est pas touchée.

var _out := "user://shots"
var _main: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	Profile.path = "user://test_profile.json"
	Profile.run = {}
	Profile.records = {}
	Profile.seen_help = true
	Profile.settings = Profile.DEFAULT_SETTINGS.duplicate()
	Profile.settings["music"] = 0.0
	Profile.settings["sfx"] = 0.0
	Game.rng.seed = 42
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _pause(1.6)
	await _snap("01_menu")
	_main.go("collection")
	await _pause(0.8)
	await _snap("02_collection")
	_main.go("heroes")
	await _pause(0.9)
	await _snap("03_heros")
	_main.go("shop")
	await _pause(0.9)
	await _snap("03b_boutique")
	_main.next_sets = ["humain", "meca"]
	Profile.last_sets = ["humain", "meca"]
	Profile.decks[Profile.deck_key(["humain", "meca"])] = ["sniper", "h_medecin", "k_mine"]
	_main.go("sets")
	await _pause(0.9)
	await _snap("03c_sets_melanges")
	_main.go("deck")
	await _pause(0.9)
	await _snap("03d_deck")
	Profile.decks.erase(Profile.deck_key(["humain", "meca"]))

	Game.new_run("raph")
	_main.go("game")
	await _pause(0.9)
	await _snap("04_taverne_tour1")
	var gs: GameScreen = _main.screen
	# Achat au toucher, puis pose au glisser-déposer.
	var first: CardInst = Game.shop[0]
	await _click(gs._views[first.uid].center())
	await _pause(0.5)
	_expect(first in Game.hand, "un toucher achète la carte")
	await _drag(gs._views[first.uid].center(), gs._slot_pos(3) + Vector2(50, 80))
	await _pause(0.5)
	_expect(Game.board[3] == first, "glisser pose la carte dans la bonne case")
	await _drag(gs._views[first.uid].center(), gs._slot_pos(1) + Vector2(50, 80))
	await _pause(0.4)
	_expect(Game.board[1] == first, "glisser déplace la carte sur le plateau")
	await _snap("05_carte_posee")

	# Milieu de partie
	Game.gold = 10
	Game.turn = 8
	Game.level = 5
	Game._set_level(5)
	Game.power_atk = 2
	Game.power_hp = 1
	for id in ["ours", "s_frappe", "s_bouclier", "martyr", "liche", "s_canard"]:
		Game._add(id)
	var ids := ["golem", "swat", "zeus", "mecagodzilla", "phenix", "kamikaz"]
	for i in ids.size():
		var c := CardInst.make(ids[i])
		c.buff(i * 2, i * 3)
		Game.board[[0, 2, 3, 4, 5, 6][i]] = c
	Game.board[3].stars = 2
	Game._roll_shop()
	Game.changed.emit()
	await _pause(0.6)
	await _snap("06_taverne_tour8")
	# Sort ciblé : toucher le sort puis la cible
	var spell: CardInst = Game.hand.filter(func(c: CardInst) -> bool: return c.id == "s_frappe")[0]
	var target: CardInst = Game.board[0]
	var atk := target.atk
	await _click(gs._views[spell.uid].position + Vector2(20, 60))
	await _pause(0.3)
	await _snap("07_ciblage")
	await _click(gs._views[target.uid].center())
	await _pause(0.3)
	_expect(target.atk == atk + 7, "le sort ciblé donne +5 et le bonus de +2")
	# Vente au glisser
	var sold: CardInst = Game.board[1]
	var gold := Game.gold
	await _drag(gs._views[sold.uid].center(), Vector2(600, 150), "08_vente")
	await _pause(0.4)
	_expect(not sold in Game.board and Game.gold == gold + 1, "glisser vers la taverne vend la carte")
	# Fusion
	for i in 2:
		Game._add("ours")
	Game.changed.emit()
	await _pause(0.25)
	await _snap("09_fusion")
	_expect(Game.hand.any(func(c: CardInst) -> bool: return c.id == "ours" and c.stars == 2), "trois Ours fusionnent")
	gs._details(Game.board[3])
	await _pause(0.5)
	await _snap("10_fiche")
	_main.close()
	var evo := CardInst.make("swat")
	evo.stars = 5
	gs._details(evo)
	await _pause(0.5)
	await _snap("10b_fiche_evolution")
	_main.close()
	await _pause(0.3)
	gs._show_wave()
	await _pause(0.5)
	await _snap("11_vague")
	_main.close()
	Game._offer("bonus", ["sell", "all_hp", "tavern_up", "gift"])
	await _pause(0.5)
	await _snap("12_bonus")
	Game.choose("all_hp")
	_main.close_all()
	Game._offer("discover", ["brann", "titus", "x_horloger"])
	await _pause(1.0)
	await _snap("12b_maitres")
	Game.choose("brann")
	_main.close_all()
	Overlays.pause()
	await _pause(0.5)
	await _snap("13_pause")
	_main.close_all()
	Overlays.help()
	await _pause(0.5)
	await _snap("14_aide")
	_main.close_all()

	gs._toggle_freeze()
	await _pause(0.5)
	await _snap("15_gel")
	Game.refresh()
	await _pause(0.22)
	await _snap("16_relance")
	await _pause(0.8)

	# Sauvegarde et reprise
	Game.save()
	Profile.save_file()
	var before := [Game.gold, Game.turn, Game.hand.size(), Game.board[3].atk]
	Profile.load_file()
	_expect(Game.resume() and before == [Game.gold, Game.turn, Game.hand.size(), Game.board[3].atk], "la partie se recharge à l'identique")

	gs = _main.screen
	var turn_before := Game.turn
	gs._start_fight()
	for i in 24:
		await _pause(0.33)
		await _snap("2%02d_combat" % i)

	for i in 400:
		if not _main.screen is CombatScreen or _main.screen._skip_b.disabled:
			break
		await _pause(0.1)
	await _pause(0.6)
	await _snap("25_victoire")
	await _pause(2.6)
	_expect(_main.screen is GameScreen and Game.turn == turn_before + 1, "le combat revient à la taverne au tour suivant")
	await _pause(0.6)
	await _snap("30_apres_combat")
	# Plateau plein : 14 cartes de chaque côté, qui ne doivent jamais toucher le bord.
	_main.go("combat")
	await _pause(3.0)
	var cs: CombatScreen = _main.screen
	for side in 2:
		while cs._lines[side].size() < 14:
			cs._spawn(CardInst.make("chat").battle_copy(side, 0), side, cs._lines[side].size())
		cs._relayout(side, 0.0)
	for v: CardView in cs._views.values():
		v.modulate.a = 1.0
	await _pause(0.3)
	var edge := cs.size.x
	var right := 0.0
	for v: CardView in cs._views.values():
		edge = minf(edge, v.position.x)
		right = maxf(right, v.position.x + v.size.x)
	_expect(edge >= 20.0 and right <= cs.size.x - 20.0, "avec 14 cartes, une marge reste de chaque côté")
	await _snap("26_combat_plein")
	await _pause(0.2)
	# Défaite : une équipe faible face à Satan, en vitesse maximale, pour voir la fin complète.
	Game.turn = 15
	for i in Game.BOARD:
		if i > 2:
			Game.board[i] = null
	Profile.settings["speed"] = 2
	var hp := Game.hp
	_main.go("combat")
	await _pause(0.75)
	await _snap("40_boss")
	for i in 120:
		await _pause(0.25)
		if _main.screen is CombatScreen and _main.screen._skip_b.disabled:
			break
	await _pause(0.75)
	await _snap("41_defaite")
	await _pause(2.6)
	_expect(_main.screen is GameScreen and Game.hp == hp - 1, "perdre contre Satan coûte un cœur")
	_main.go("menu")
	await _pause(1.4)
	await _snap("31_menu_continuer")
	Overlays.finish(false)
	await _pause(0.5)
	await _snap("32_fin")
	_main.close_all()
	_main.go("campaign")
	await _pause(0.9)
	await _snap("50_difficultes")
	Game.new_run("raph", "campagne", "titan", ["humain", "meca"])
	Game.turn = 12
	_main.go("map")
	await _pause(1.2)
	_main.close_all()
	_main.screen._show(12)
	await _pause(0.5)
	await _snap("51_carte_chef")
	for i in 5:
		var c := CardInst.make(["robot", "swat", "zombie", "phenix", "chope"][i])
		c.buff(40, 60)
		c.shield = i % 2 == 0
		c.reborn = i >= 2
		Game.board[i] = c
	_main.go("combat")
	await _pause(1.6)
	await _snap("52_combat_chef")
	_main.go("menu")
	await _pause(0.5)
	Game.mode = "campagne"
	Game.difficulty = "titan"
	Overlays.finish(true)
	await _pause(0.6)
	await _snap("53_victoire_infini")
	_main.close_all()
	Game.new_run("raph", "survie", "moyen", ["humain", "bete"])
	Game.gold = 20
	Game.board[0] = Game._new_card("lion")
	Game.board[1] = Game._new_card("ours")
	Game.board[2] = Game._new_card("b_corbeau")
	_main.go("game")
	await _pause(1.0)
	Game.pending.append({"uid": Game.board[2].uid, "times": 2, "done": []})
	Game.changed.emit()
	await _pause(0.7)
	await _snap("54_cible_une_fois_pose")
	Game.pending.clear()
	Game.changed.emit()
	Game.discover(4)
	await _pause(1.0)
	await _snap("55_decouverte")
	_main.close_all()
	Game.choices.clear()
	var syn := 0
	for i in 7:
		Game.board[i] = Game._new_card(Sets.cards("bete")[i])
	Game.changed.emit()
	await _pause(0.6)
	await _snap("56_meute_7")
	# Cartes spéciales, et nombre de charges affiché sur les cartes.
	var mix := ["sp_midas", "sp_ravisseur", "sp_merlin", "sp_peste", "robot", "chope", "demolisseur"]
	for i in 7:
		Game.board[i] = Game._new_card(mix[i])
	Game.board[4].shields = 3
	Game.board[5].eternal = true
	Game.board[5].lives = 4
	Game.board[5].wolves = 2
	Game.changed.emit()
	await _pause(0.6)
	await _snap("57_speciales")
	Overlays.card_info(Game.board[5], [])
	await _pause(0.7)
	await _snap("58_charges")
	_main.close_all()
	mix = ["main", "x_veilleur", "gobelin", "vlad", "m_faucheuse", "sp_midas", "x_ange"]
	for i in 7:
		Game.board[i] = Game._new_card(mix[i])
		Game.board[i].buff(3, 40)
	Game.board[1].memo = 2
	Game.tally = {"allies": 4, "foes": 12, "mains": 9, "shields": 0, "summons": 3}
	Game.changed.emit()
	await _pause(0.6)
	await _snap("60_compteurs")
	Overlays.card_info(Game.board[1], [])
	await _pause(0.6)
	await _snap("61_compteur_fiche")
	_main.close_all()
	_main.go("combat")
	await _pause(2.2)
	await _snap("62_compteurs_combat")
	_main.go("collection")
	await _pause(0.8)
	_main.screen._tabs["Spéciales"].pressed.emit()
	await _pause(0.6)
	await _snap("59_collection_speciales")
	DirAccess.remove_absolute(Profile.path)
	print("Captures : ", ProjectSettings.globalize_path(_out))
	get_tree().quit()


func _expect(ok: bool, what: String) -> void:
	print("OK    " if ok else "ÉCHEC ", what)


func _pause(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _snap(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))


func _mouse(p: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = p
	e.global_position = p
	get_viewport().push_input(e, true)


func _click(p: Vector2) -> void:
	_mouse(p, true)
	await get_tree().process_frame
	_mouse(p, false)
	await get_tree().process_frame


func _drag(from: Vector2, to: Vector2, shot := "") -> void:
	_mouse(from, true)
	var last := from
	for i in range(1, 11):
		var e := InputEventMouseMotion.new()
		e.position = from.lerp(to, i / 10.0)
		e.global_position = e.position
		e.relative = e.position - last
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		last = e.position
		get_viewport().push_input(e, true)
		await get_tree().process_frame
	if shot != "":
		await _snap(shot)
	_mouse(to, false)
	await get_tree().process_frame
