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
	var kind := "Sort" if card.is_spell() else ("Boss" if Bosses.LIST.has(card.id) else "Créature ennemie" if Cards.is_token(card.id) else "Serviteur")
	if not Cards.is_token(card.id):
		kind = "Carte spéciale" if Cards.SPECIALS.has(card.id) else kind + " de niveau %d" % Cards.tier(card.id)
	if card.stars > 1:
		kind += " · fusion niveau %d%s" % [card.stars, "" if card.foe or card.can_level() else " (maximum)"]
	var genre := Sets.of(card.id)
	v.add_child(UiKit.label(kind + (" · %s" % Sets.LIST[genre]["name"] if genre != "" else "" if card.is_spell() else " · Neutre"), 17, Sets.LIST[genre]["color"] if genre != "" else UiKit.MUTED))
	v.add_child(UiKit.paragraph(_text(card, false), 430, 22))
	_evolutions(v, card, 430, 18)
	var words := Cards.tags(card.id).duplicate()
	if card.shield and not "bouclier" in words:
		words.append("bouclier")
	if card.reborn and not "renaissance" in words:
		words.append("renaissance")
	if card.taunt and not "provocation" in words:
		words.append("provocation")
	if card.chief != "":
		v.add_child(UiKit.paragraph("Chef de vague. " + Campaign.aura_text(card.chief, card.aura), 430, 18, UiKit.GOLD))
	if card.focus != "":
		v.add_child(UiKit.paragraph("Vise toujours l'ennemi qui a %s." % ("le moins de PV" if card.focus == "faible" else "le plus d'ATQ"), 430, 18, UiKit.BAD))
	for t: String in words:
		v.add_child(UiKit.paragraph("%s : %s" % [Cards.KEYWORDS[t][0], Cards.KEYWORDS[t][1]], 430, 16, UiKit.MUTED))
	for g: Array in Cards.glossary(card.id, card.stars, words):
		v.add_child(UiKit.paragraph("%s : %s" % g, 430, 16, UiKit.MUTED))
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


## Texte d'une carte avec ses vrais nombres. Les ennemis ne profitent pas de votre Puissance.
static func _text(card: CardInst, evolutions := true) -> String:
	var t := Cards.describe(card.id, card.stars, 0, 0, evolutions) if card.foe or Cards.is_token(card.id) \
		else Cards.describe(card.id, card.stars, Game.power_atk, Game.power_hp, evolutions)
	# Ce que la carte possède en ce moment : Bouclier, Renaissance.
	var has := []
	if card.shield:
		has.append("Bouclier" + (" ×%d" % card.shields if card.shields > 1 else ""))
	if card.reborn:
		has.append("Renaissance" + (" ×%d" % card.lives if card.lives > 1 else "") + (", et une de plus par niveau de fusion" if card.eternal else ""))
	if card.temp_lives > 0:
		has.append("Renaissance au prochain combat")
	if card.id == "k_generateur" and card.memo > 0:
		has.append("bonus actuel de +%d/+%d par charge de Bouclier" % [Cards.mult(card.stars, card.id) + card.memo, Cards.mult(card.stars, card.id) + card.memo])
	if card.wolves > 0:
		has.append("« À sa mort : invoque %d Loup%s »" % [card.wolves, "s" if card.wolves > 1 else ""])
	if card.recruits > 0:
		has.append("« À sa mort : invoque %d serviteur%s de niveau 1 »" % [card.recruits, "s" if card.recruits > 1 else ""])
	if card.trees > 0:
		has.append("« À sa mort : invoque %d Arbre%s »" % [card.trees, "s" if card.trees > 1 else ""])
	if not has.is_empty():
		t = "Possède : %s.\n%s" % [", ".join(has), t]
	if card.area == "fente":
		t = "Coup large : inflige aussi %d %% de son ATQ aux voisins de sa cible.\n%s" % [roundi(card.area_k * 100), t]
	elif card.area == "explosion":
		t = "Explosion : à sa mort, inflige %d %% de son ATQ à 2 adversaires au hasard.\n%s" % [roundi(card.area_k * 100), t]
	if card.now > 0:
		t = "Prochain bonus : +%d/+%d.\n%s" % [card.now, card.now, t]
	if card.count.y > 0:
		t = "Compteur : %d / %d.\n%s" % [card.count.x, card.count.y, t]
	return t


## Évolutions : en or si la carte est assez fusionnée, grisées tant que le niveau n'est pas atteint.
static func _evolutions(box: Control, card: CardInst, width: float, fs: int) -> void:
	if not Cards.EVOLUTIONS.has(card.id):
		return
	for i in 2:
		var open := card.stars >= (5 if i == 0 else 10)
		var t := _fill(card, Cards.evolution(card.id, i))
		box.add_child(UiKit.paragraph(t if open else t + " (verrouillé)", width, fs, UiKit.GOLD if open else Color(0.5, 0.46, 0.42)))


static func _fill(card: CardInst, s: String) -> String:
	if card.foe or Cards.is_token(card.id):
		return Cards.fill(s, card.stars, 0, 0, card.id)
	return Cards.fill(s, card.stars, Game.power_atk, Game.power_hp, card.id)


## Petite fiche affichée tant que le doigt reste posé sur une carte.
static func tip(card: CardInst, atk: int, hp: int) -> Control:
	var pv := _panel(6)
	pv[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv[1].add_child(UiKit.label(card.title(), 25, UiKit.GOLD, true))
	pv[1].add_child(UiKit.label("%d d'attaque · %d points de vie" % [atk, hp], 16, UiKit.MUTED))
	pv[1].add_child(UiKit.paragraph(_text(card, false), 320, 19))
	_evolutions(pv[1], card, 320, 16)
	for t: String in Cards.tags(card.id):
		pv[1].add_child(UiKit.paragraph("%s : %s" % [Cards.KEYWORDS[t][0], Cards.KEYWORDS[t][1]], 320, 15, UiKit.MUTED))
	return pv[0]


## Question à deux boutons, le premier étant la réponse conseillée.
static func _ask(title: String, text: String, yes: Array, no: Array) -> void:
	var pv := _panel(18)
	pv[1].add_child(UiKit.title(title, 36, UiKit.GOLD))
	var l := UiKit.paragraph(text, 520, 21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv[1].add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	pv[1].add_child(h)
	for a: Array in [no + ["gray"], yes + ["green"]]:
		var b := UiKit.NeonButton.make(a[0], a[1], 20, Vector2(240, 60)).paint(a[3])
		b.pressed.connect(func() -> void:
			Main.I.close()
			a[2].call())
		h.add_child(b)
	Main.I.open(pv[0])


static func resume_or_new(text: String, resume: Callable, fresh: Callable) -> void:
	_ask("Reprendre ?", text, ["Reprendre", "play", resume], ["Nouvelle partie", "replay", fresh])


static func first_time(then: Callable) -> void:
	_ask("Première partie ?", "Le tutoriel vous apprend à jouer en deux tours, environ deux minutes.", ["Faire le tuto", "school", Guide.start],
		["Non merci", "close", func() -> void:
			Profile.seen_help = true
			Profile.save_file()
			then.call()])


static func tuto_done() -> void:
	_ask("Vous êtes prêt !", "Vous connaissez l'essentiel. Le reste s'apprend en jouant : testez des fusions, des sorts et des combinaisons.",
		["Campagne", "flag", func() -> void: Main.I.go("missions")], ["Menu", "home", func() -> void: Main.I.go("menu")])


## Page d'histoire : une illustration et quelques phrases.
static func story(title: String, text: String, art: Texture2D, caption: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiKit.portrait(art, caption, 270, "frame_enemy"))
	var pv := _panel(18)
	pv[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pv[1].add_child(UiKit.title(title, 34, color))
	pv[1].add_child(UiKit.paragraph(text, 560, 22))
	_close_button(pv[1], "Continuer")
	row.add_child(pv[0])
	Main.I.open(row)


static func records() -> void:
	var pv := _panel(14)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.title("Records", 40, UiKit.GOLD))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 50)
	v.add_child(cols)
	var lists := [["La Chute de Satan", []]]
	for id: String in Campaign.DIFFICULTIES:
		var r: Dictionary = Profile.campaign.get(id, {})
		lists[0][1].append([Campaign.DIFFICULTIES[id]["name"], "%d / %d" % [int(r.get("best", 0)), Campaign.ROUNDS], int(r.get("wins", 0))])
	var mara := []
	for r: Dictionary in Profile.marathon:
		mara.append([Heroes.LIST[r["hero"]]["name"] if Heroes.LIST.has(r["hero"]) else "?", "Étape %d" % int(r["step"]), -1, UiKit.short(int(r["score"]))])
	if mara.is_empty():
		mara.append(["-", "", -1, ""])
	lists.append(["Marathon", mara])
	for list: Array in lists:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		cols.add_child(col)
		col.add_child(UiKit.label(list[0], 24, UiKit.NEON_BRIGHT, true))
		for line: Array in list[1]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			col.add_child(h)
			var n := UiKit.label(line[0], 18)
			n.custom_minimum_size.x = 120
			h.add_child(n)
			var best := UiKit.label(line[1], 20, UiKit.GOLD, true)
			best.custom_minimum_size.x = 90
			h.add_child(best)
			if line[2] < 0:
				h.add_child(UiKit.label(line[3], 20))
				continue
			h.add_child(UiKit.Icon.make("trophy", 26, UiKit.GOLD if line[2] > 0 else Color("4a2c1a")))
			h.add_child(UiKit.label(str(line[2]), 20))
	_close_button(v)
	Main.I.open(pv[0])


## Fenêtre du choix en cours, et ce choix.
static var _choice_dim: Control
static var _choice_now: Dictionary


static func choice() -> void:
	if Game.choices.is_empty():
		return
	var c: Dictionary = Game.choices[0]
	# Plusieurs choix à la suite (Brann, fusion) : une seule fenêtre, les autres attendent leur tour.
	if is_instance_valid(_choice_dim) and not _choice_dim.is_queued_for_deletion() and not _choice_dim.has_meta("closing"):
		if is_same(_choice_now, c):
			return
		Main.I.close(_choice_dim)
	_choice_now = c
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	if Events.LIST.has(c["kind"]):
		var e: Dictionary = Events.LIST[c["kind"]]
		var top := HBoxContainer.new()
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_theme_constant_override("separation", 26)
		v.add_child(top)
		top.add_child(UiKit.portrait(Cards.art(e["art"]), {"marchand": "Gwen", "autel": "La Gemme", "tresor": "Le Coffre", "camp": "La Chope", "carrefour": "???"}.get(c["kind"], ""), 150))
		var words := VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(UiKit.title(e["name"], 42, UiKit.GOLD))
		var t := UiKit.paragraph(e["text"], 620, 21)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(t)
		top.add_child(words)
	elif c["kind"] == "discover":
		v.add_child(UiKit.title("Découverte : gardez un serviteur", 46, UiKit.GOLD))
	else:
		v.add_child(UiKit.title("Exaucez un souhait" if c["kind"] == "wish" else "Choisissez un bonus", 46, UiKit.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16 if c["kind"] != "discover" else 28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var dim := Main.I.open(v, false)
	_choice_dim = dim
	_peek_button(dim)
	if c["kind"] == "discover":
		# Trois cartes tiennent côte à côte si elles sont plus étroites.
		var slim: bool = c["options"].size() > 2
		var text_w := 210.0 if slim else 292.0
		for id: String in c["options"]:
			var b := Button.new()
			# La carte à gauche, sa description complète à droite : on lit avant de choisir.
			b.custom_minimum_size = Vector2(400 if slim else 600, 400)
			for st: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, UiKit.skin("panel", 40, 14, Color.WHITE * {"normal": 1.0, "hover": 1.25, "pressed": 0.8}[st]))
			var inst := CardInst.make(id)
			var card := CardView.make(inst, 130 if slim else 220)
			card.position = Vector2(22, 100) if slim else Vector2(32, 35)
			b.add_child(card)
			var words := VBoxContainer.new()
			words.mouse_filter = Control.MOUSE_FILTER_IGNORE
			words.alignment = BoxContainer.ALIGNMENT_CENTER
			words.add_theme_constant_override("separation", 8)
			words.position = Vector2(168 if slim else 274, 26)
			words.size = Vector2(text_w, 348)
			b.add_child(words)
			words.add_child(UiKit.label(inst.title(), 25, UiKit.GOLD, true))
			var genre := Sets.of(id)
			words.add_child(UiKit.label(Sets.LIST[genre]["name"] if genre != "" else "Neutre", 16, Sets.LIST[genre]["color"] if genre != "" else UiKit.MUTED))
			words.add_child(UiKit.paragraph(_text(inst, false), text_w, 18))
			_evolutions(words, inst, text_w, 14)
			for t: String in Cards.tags(id):
				words.add_child(UiKit.paragraph("%s : %s" % [Cards.KEYWORDS[t][0], Cards.KEYWORDS[t][1]], text_w, 14, UiKit.MUTED))
			b.pressed.connect(func() -> void:
				if dim.has_meta("closing"):
					return
				Sfx.play("click")
				Main.I.close(dim)
				Game.choose(id))
			row.add_child(b)
			b.pivot_offset = b.custom_minimum_size * 0.5
			b.scale = Vector2(0.02, 1.0)
			var tw := b.create_tween()
			tw.tween_interval(0.15 + 0.12 * row.get_child_count())
			tw.tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	for id: String in c["options"]:
		var info := Bonuses.info(id)
		var tint: Color = [UiKit.NEON, UiKit.ICE, UiKit.GOLD][info[3] - 1]
		var b := Button.new()
		# Trois choix au plus : des panneaux larges, pour les textes plus longs des rencontres.
		var wide := 340.0 if c["options"].size() <= 3 else 264.0
		b.custom_minimum_size = Vector2(wide, 330)
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UiKit.skin("panel", 40, 14, Color.WHITE.lerp(tint, 0.25) * (1.25 if st == "normal" else 1.7)))
		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 14)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
		var icon := UiKit.Icon.make(info[2], 84, tint)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
		for line: Array in [[info[0], 21, tint.lightened(0.35)], [info[1], 17, UiKit.TEXT]]:
			var l := UiKit.paragraph(line[0], wide - 54.0, line[1], line[2])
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


## Cache le choix pour revoir son plateau, puis le réaffiche. Pendant ce temps on ne peut rien
## jouer, mais toucher une carte montre sa description.
static func _peek_button(dim: ColorRect) -> void:
	var gs := Main.I.screen as GameScreen
	if gs == null:
		return
	var content: Control = dim.get_child(0)
	var shade := dim.color
	var hide := UiKit.NeonButton.make("Voir mon plateau", "eye", 20, Vector2(260, 54)).paint("blue")
	hide.set_meta("peek", "hide")
	dim.add_child(hide)
	# La largeur vient du texte, connue plus tard : le bouton grandit autour du milieu.
	hide.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide.offset_left = 0
	hide.offset_right = 0
	hide.offset_top = -24
	hide.offset_bottom = -24
	var show := UiKit.NeonButton.make("Revenir\nau choix", "eye", 22, gs._fight.size, true).paint("green")
	show.set_meta("peek", "show")
	dim.add_child(show)
	show.visible = false
	var peek := func(on: bool) -> void:
		if dim.has_meta("closing"):
			return
		Sfx.play("click")
		dim.color = Color(shade, 0.0) if on else shade
		content.visible = not on
		hide.visible = not on
		show.visible = on
		show.global_position = gs._fight.global_position
	hide.pressed.connect(peek.bind(true))
	show.pressed.connect(peek.bind(false))
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if show.visible and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			var v := gs._pick(e.position)
			if v:
				card_info(v.card, []))


static func _slider(parent: Control, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(UiKit.Icon.make(key if key == "music" else "sound", 34, UiKit.NEON_BRIGHT))
	var l := UiKit.label(text, 21, UiKit.TEXT, true)
	l.custom_minimum_size.x = 100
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
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		["star", "Trois serviteurs identiques fusionnent : leurs stats s'additionnent, leur effet devient plus fort et vous gagnez 3 or."],
		["bolt", "Les sorts s'utilisent depuis la main. Glissez-les sur un serviteur s'ils ont besoin d'une cible, ou touchez-les deux fois vite pour viser au hasard."],
		["sell", "Glissez une carte vers l'étal ou vers le bas de l'écran pour la vendre : 1 or, 2 si elle est fusionnée. Les cartes reçues sans les acheter rapportent 1 or pour 2 ventes."],
		["paw", "Posez plusieurs serviteurs du même set : leur synergie s'active. Touchez les jauges à droite pour la lire."],
		["eye", "Appui long (ou clic droit) sur une carte : tous ses détails."],
		["sword", "Le combat est automatique. Chaque défaite coûte un cœur. À zéro, la partie est finie."],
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


static func confirm(text: String, yes: String, action: Callable, color := "red") -> void:
	var pv := _panel(18)
	pv[1].add_child(UiKit.paragraph(text, 460, 22))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	var no := UiKit.NeonButton.make("Annuler", "", 20, Vector2(0, 56)).paint("gray")
	no.pressed.connect(func() -> void: Main.I.close())
	h.add_child(no)
	var ok := UiKit.NeonButton.make(yes, "", 20, Vector2(0, 56)).paint(color)
	ok.pressed.connect(func() -> void:
		Main.I.close()
		action.call())
	h.add_child(ok)
	pv[1].add_child(h)
	Main.I.open(pv[0])


static func finish(victory: bool) -> void:
	var campaign := Game.mode == "campagne"
	var marathon := Game.mode == "marathon"
	var record := marathon and Game.score > Game.score_to_beat
	var pv := _panel(16)
	var v: VBoxContainer = pv[1]
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.title("%s est vaincu !" % Bosses.LIST[Campaign.mission()["final"]]["name"] if victory else "Nouveau record !" if record else "Fin de partie", 56, UiKit.GOLD if victory or record else UiKit.BAD))
	var text := "Vous avez triomphé des %d %s avec %s." % [Game.final_turn(), "manches" if campaign else "tours", Heroes.LIST[Game.hero]["name"]]
	if not victory:
		text = "%s tombe %s %d, face à « %s »." % [Heroes.LIST[Game.hero]["name"], "à la manche" if campaign else "à l'étape" if marathon else "au tour", Game.turn, Game.wave_name()]
	if campaign and victory:
		text += "\n" + Campaign.ending()
	var l := UiKit.paragraph(text, 640, 21)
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
	if campaign:
		v.add_child(_centered("%s, %s : %d / %d manches" % [Campaign.mission()["name"], Campaign.DIFFICULTIES[Game.difficulty]["name"].to_lower(), int(Profile.campaign.get(Missions.record_key(Game.mission, Game.difficulty), {}).get("best", 0)), Campaign.ROUNDS]))
	elif marathon:
		v.add_child(UiKit.title("%s points" % UiKit.short(Game.score), 36, UiKit.GOLD))
		v.add_child(_centered("Meilleur score : %s points" % UiKit.short(maxi(Game.score, Game.score_to_beat))))
	else:
		v.add_child(_centered("Meilleur tour atteint : %d" % Profile.best_turn()))
	v.add_child(ProgressScreen.bar(Profile.xp, 640))
	var gains := _centered("+%d XP" % Game.run_xp)
	for l2 in range(Game.start_level + 1, Profile.level() + 1):
		var r := Progress.reward_info(l2)
		gains.text += "   ·   Niveau %d : %s" % [l2, r[0]]
	gains.add_theme_color_override("font_color", UiKit.GOLD)
	UiKit.fit(gains, 660, 20)
	v.add_child(gains)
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
	if campaign and victory:
		# On peut pousser son jeu plus loin : la partie continue en mode infini.
		var more := UiKit.NeonButton.make("Continuer en infini", "infinite", 22, Vector2(260, 60)).paint("purple")
		more.pressed.connect(func() -> void:
			Game.continue_endless()
			Main.I.go("game"))
		h.add_child(more)
	var next := UiKit.NeonButton.make("Campagne" if campaign else "Rejouer", "play" if campaign and victory else "replay", 22, Vector2(200, 60)).paint("green")
	next.pressed.connect(func() -> void:
		if campaign or marathon:
			Main.I.go("missions" if campaign else "marathon")
			return
		Main.I.next_mode = "survie"
		Main.I.go("sets"))
	h.add_child(next)


static func _centered(text: String) -> Label:
	var l := UiKit.label(text, 18, UiKit.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
