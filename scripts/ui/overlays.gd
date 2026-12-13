class_name Overlays
extends RefCounted
## Contenu des fenêtres : fiche de carte, choix de bonus, réglages, aide et fin de partie.


static func _panel(sep := 14) -> Array:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	p.add_child(v)
	return [p, v]


## actions : [[texte, icône, prix ou -1, Callable], ...]
static func card_info(card: CardInst, actions: Array = []) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(320, 480)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := CardView.make(card, 320)
	holder.add_child(view)
	row.add_child(holder)

	var pv := _panel(10)
	var v: VBoxContainer = pv[1]
	pv[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UiKit.label(card.title(), 32, UiKit.GOLD, true))
	var kind := "Sort" if card.is_spell() else ("Créature ennemie" if Cards.TOKENS.has(card.id) else "Serviteur")
	if not Cards.TOKENS.has(card.id):
		kind += " de niveau %d" % Cards.tier(card.id)
	if card.stars > 1:
		kind += " · %d étoiles" % card.stars
	v.add_child(UiKit.label(kind, 17, UiKit.MUTED))
	v.add_child(UiKit.paragraph(Cards.describe(card.id, card.stars, Game.spell_atk, Game.spell_hp), 430, 22))
	var words := Cards.tags(card.id).duplicate()
	if card.shield and not "bouclier" in words:
		words.append("bouclier")
	if card.reborn and not "renaissance" in words:
		words.append("renaissance")
	for t: String in words:
		v.add_child(UiKit.paragraph("%s : %s" % [Cards.KEYWORDS[t][0], Cards.KEYWORDS[t][1]], 430, 16, UiKit.MUTED))
	row.add_child(pv[0])
	var dim := Main.I.open(row)
	if not actions.is_empty():
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 10)
		v.add_child(bar)
		for a: Array in actions:
			var b := UiKit.NeonButton.make(a[0], a[1], 20, Vector2(0, 54))
			if a[2] >= 0:
				b.price(a[2])
			b.pressed.connect(func() -> void:
				Main.I.close(dim)
				a[3].call())
			bar.add_child(b)
	view.scale = Vector2.ONE * 0.85
	view.create_tween().tween_property(view, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func choice() -> void:
	if Game.choices.is_empty():
		return
	var c: Dictionary = Game.choices[0]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.title("Exaucez un souhait" if c["kind"] == "wish" else "Choisissez un bonus", 46, UiKit.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var dim := Main.I.open(v, false)
	for id: String in c["options"]:
		var info := Bonuses.info(id)
		var tint: Color = [UiKit.NEON, UiKit.ICE, UiKit.GOLD][info[3] - 1]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 290)
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UiKit.skin("panel", 40, 14, Color.WHITE.lerp(tint, 0.25) * (1.25 if st == "normal" else 1.7)))
		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 14)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		var icon := UiKit.Icon.make(info[2], 84, tint)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
		for line: Array in [[info[0], 23, tint.lightened(0.35)], [info[1], 18, UiKit.TEXT]]:
			var l := UiKit.paragraph(line[0], 215, line[1], line[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			inner.add_child(l)
		b.pressed.connect(func() -> void:
			if dim.has_meta("closing"):
				return
			Main.I.close(dim)
			Game.choose(id))
		row.add_child(b)
		b.pivot_offset = b.custom_minimum_size * 0.5
		b.scale = Vector2(0.02, 1.0)
		var tw := b.create_tween()
		tw.tween_interval(0.15 + 0.09 * row.get_child_count())
		tw.tween_property(b, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _slider(parent: Control, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := UiKit.label(text, 20)
	l.custom_minimum_size.x = 130
	h.add_child(l)
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(300, 44)
	s.max_value = 1.0
	s.step = 0.05
	s.value = Profile.settings[key]
	s.value_changed.connect(func(v: float) -> void:
		Profile.settings[key] = v
		Sfx.apply_volume())
	s.drag_ended.connect(func(_c: bool) -> void:
		Sfx.play("buy")
		Profile.save_file())
	h.add_child(s)
	parent.add_child(h)


static func _settings_rows(v: VBoxContainer) -> void:
	_slider(v, "Musique", "music")
	_slider(v, "Effets", "sfx")
	var vib := UiKit.NeonButton.make("", "", 18, Vector2(0, 54))
	var label := func() -> void: vib.caption("Vibrations : %s" % ("oui" if Profile.settings["vibration"] else "non"))
	label.call()
	vib.pressed.connect(func() -> void:
		Profile.settings["vibration"] = not Profile.settings["vibration"]
		Profile.save_file()
		label.call())
	v.add_child(vib)


static func settings() -> void:
	var pv := _panel()
	pv[1].add_child(UiKit.title("Réglages", 38))
	_settings_rows(pv[1])
	_close_button(pv[1])
	Main.I.open(pv[0])


static func pause() -> void:
	var pv := _panel()
	pv[1].add_child(UiKit.title("Pause", 38))
	_settings_rows(pv[1])
	var help_b := UiKit.NeonButton.make("Comment jouer", "help", 20, Vector2(0, 54)).paint("blue")
	help_b.pressed.connect(help)
	pv[1].add_child(help_b)
	var quit := UiKit.NeonButton.make("Menu principal (partie sauvegardée)", "home", 20, Vector2(0, 54)).paint("gray")
	quit.pressed.connect(func() -> void:
		Game.save()
		Main.I.go("menu"))
	pv[1].add_child(quit)
	_close_button(pv[1], "Reprendre")
	Main.I.open(pv[0])


static func _close_button(v: VBoxContainer, text := "Fermer") -> void:
	var b := UiKit.NeonButton.make(text, "", 20, Vector2(0, 54)).paint("green")
	b.pressed.connect(func() -> void: Main.I.close())
	v.add_child(b)


static func help() -> void:
	var pv := _panel(12)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.title("Comment jouer", 38))
	for line: Array in [
		["coin", "Achetez des cartes à l'étal : touchez-les, ou glissez-les vers le bas."],
		["up", "Posez vos serviteurs sur le plateau. Améliorez la taverne pour de meilleures cartes."],
		["star", "Trois serviteurs identiques fusionnent : puissance additionnée, effets renforcés et +3 or."],
		["bolt", "Les sorts s'utilisent depuis la main. Glissez-les sur un serviteur s'ils ont besoin d'une cible."],
		["sell", "Glissez un serviteur vers l'étal pour le vendre."],
		["eye", "Appui long (ou clic droit) sur une carte : tous ses détails."],
		["sword", "Le combat est automatique. Cinq défaites et c'est fini. Battez Satan au tour 15 !"],
	]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		h.add_child(UiKit.Icon.make(line[0], 34, UiKit.NEON_BRIGHT))
		h.add_child(UiKit.paragraph(line[1], 660, 19))
		v.add_child(h)
	_close_button(v, "Compris")
	Main.I.open(pv[0])
	Profile.seen_help = true
	Profile.save_file()


static func confirm(text: String, yes: String, action: Callable) -> void:
	var pv := _panel(18)
	pv[1].add_child(UiKit.paragraph(text, 460, 22))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	var no := UiKit.NeonButton.make("Annuler", "", 20, Vector2(0, 56)).paint("gray")
	no.pressed.connect(func() -> void: Main.I.close())
	h.add_child(no)
	var ok := UiKit.NeonButton.make(yes, "", 20, Vector2(0, 56)).paint("red")
	ok.pressed.connect(func() -> void:
		Main.I.close()
		action.call())
	h.add_child(ok)
	pv[1].add_child(h)
	Main.I.open(pv[0])


static func finish(victory: bool) -> void:
	var pv := _panel(16)
	var v: VBoxContainer = pv[1]
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.title("Satan est vaincu !" if victory else "Fin de partie", 56, UiKit.GOLD if victory else UiKit.BAD))
	var text := "Vous avez triomphé des 15 vagues avec %s." % Heroes.LIST[Game.hero]["name"]
	if not victory:
		text = "%s tombe au tour %d, face à « %s »." % [Heroes.LIST[Game.hero]["name"], Game.turn, Waves.wave_name(Game.turn)]
		if Game.won:
			text += "\nSatan avait déjà mordu la poussière. Bravo !"
	var l := UiKit.paragraph(text, 560, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var team := HBoxContainer.new()
	team.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in Game.minions_on_board():
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(92, 138)
		holder.add_child(CardView.make(c, 92))
		team.add_child(holder)
	v.add_child(team)
	v.add_child(_centered("Meilleur tour atteint : %d" % Profile.best_turn()))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var dim := Main.I.open(pv[0], false)
	var fx := Fx.new()
	dim.add_child(fx)
	dim.move_child(fx, 0)
	fx.rays(Main.I.size * 0.5, UiKit.GOLD if victory else UiKit.BAD, 60.0)
	var menu := UiKit.NeonButton.make("Menu", "home", 22, Vector2(170, 60)).paint("gray")
	menu.pressed.connect(func() -> void: Main.I.go("menu"))
	h.add_child(menu)
	var next := UiKit.NeonButton.make("Continuer dans l'Abîme" if victory else "Rejouer", "play" if victory else "replay", 22, Vector2(200, 60)).paint("green")
	next.pressed.connect(func() -> void:
		if victory:
			Main.I.close(dim)
		Main.I.go("game" if victory else "heroes"))
	h.add_child(next)


static func _centered(text: String) -> Label:
	var l := UiKit.label(text, 18, UiKit.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
