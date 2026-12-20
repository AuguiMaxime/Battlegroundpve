class_name GameScreen
extends Control
## La taverne : étal en bois en haut, plateau de pierre au milieu, main en éventail en bas. Toutes
## les cartes sont des enfants de `_cards` et glissent vers leur place : un achat « vole » de
## l'étal à la main.

const HOLD_TIME := 0.38
const DRAG_DIST := 14.0
## Deux appuis plus proches que ça (en ms) sur un sort ciblé : il part sur un serviteur au hasard.
const DOUBLE_TAP := 400
const GAP := 8.0
const AWNING := 62.0
## Largeur réservée de chaque côté de l'étal pour ses boutons.
const STALL_SIDE := 150.0
## Largeur réservée de chaque côté du plateau.
const BOARD_SIDE := 196.0

var _views := {}
var _table: Control
var _veil: Control
var _cards: Control
var _fx: Fx
## Flèches qui montrent les cibles quand une carte attend qu'on choisisse un serviteur.
var _aim: Control

var _hearts: HBoxContainer
var _gold: Label
var _gold_icon: UiKit.Icon
var _gold_shown := -1
var _half_shown := ""
var _sign: PanelContainer
var _level: Label
var _level_shown := 0
var _turn: Label
var _bonus: RunHud
var _up: UiKit.NeonButton
var _refresh: UiKit.NeonButton
var _freeze: UiKit.NeonButton
var _fight: UiKit.NeonButton
## Halo animé derrière le bouton Combat : flammes et braises.
var _fight_fx: Control
var _power: UiKit.NeonButton
var _hero_card: Control
var _wave_panel: PanelContainer
var _wave: Label
## Bonus choisis entre les combats, sous la prochaine vague.
var _picks: UiKit.NeonButton
var _preview: Control
var _hint: Label
## Jauges de synergie : {genre: [jauge, icône, texte]}
var _chips := {}
var _chip_box: HBoxContainer
## Les deux bouts de la barre du haut : les compteurs et les synergies se calent dessus.
var _top_left: HBoxContainer
var _top_right: HBoxContainer

var _margin := Vector2.ZERO
var _press_view: CardView
var _press_pos := Vector2.ZERO
var _press_time := 0.0
var _dragging := false
var _drag_offset := Vector2.ZERO
var _drag_pos := Vector2.ZERO
var _hover: CardView
var _targeting: CardInst
var _targeting_at := 0
var _first := true
var _leaving := false
var _time := 0.0
## Cartes nées d'une fusion, en attente de leur entrée en scène.
var _fusing := {}
## Moment où les copies sont parties se réunir : {uid de la carte fusionnée: ms}.
var _fused_at := {}


func _ready() -> void:
	Sfx.music("shop")
	mouse_filter = Control.MOUSE_FILTER_STOP
	_margin = UiKit.safe_margins(self)
	_table = Control.new()
	_table.draw.connect(_draw_table)
	_full(_table)
	_build_top()
	_build_side()
	_cards = Control.new()
	_full(_cards)
	_veil = Control.new()
	_veil.draw.connect(_draw_veil)
	_full(_veil)
	_veil.z_index = 2
	_fx = Fx.new()
	_full(_fx)
	_fx.z_index = 20
	_aim = Control.new()
	_aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim.draw.connect(_draw_aim)
	_full(_aim)
	_aim.z_index = 19
	Game.changed.connect(_refresh_all)
	Game.fx.connect(_on_fx)
	Game.fused.connect(_on_fused)
	Game.choice_needed.connect(_on_choice)
	resized.connect(_refresh_all)
	_refresh_all.call_deferred()
	_open_turn.call_deferred()
	if Game.mode == "tuto":
		add_child(Guide.new(self))


## Début du tour : d'abord les fusions des cartes gagnées en combat, puis les choix ou l'annonce.
func _open_turn() -> void:
	if Game.fusions_waiting():
		await _reveal_fusions()
	Game.release_fusions()
	if not Game.choices.is_empty():
		Overlays.choice()
	else:
		_announce()


## Les fusions en attente se font une par une sous les yeux du joueur, de plus en plus vite.
## Un appui n'importe où les fait toutes d'un coup.
func _reveal_fusions() -> void:
	var shield := _shield()
	await _rest(0.7)
	var n := 0
	while not _hurry and Game.fuse_next():
		Game.changed.emit()
		n += 1
		await _rest(1.15 if n <= 3 else 0.75 if n <= 7 else 0.5)
	Game.release_fusions()
	Game.changed.emit()
	await get_tree().create_timer(0.5).timeout
	shield.queue_free()


## Bloque les gestes pendant une petite scène. Un appui la termine : voir _hurry.
func _shield() -> Control:
	_set_hover(null)
	_hurry = false
	var shield := Control.new()
	_full(shield)
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	shield.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_hurry = true)
	return shield


func _announce() -> void:
	var boss := Game.is_boss()
	_fx.banner("%s %d" % [Game.turn_word(), Game.turn], ("Boss : " if boss else "") + Game.wave_name(), UiKit.BAD if boss else UiKit.GOLD, 0.55)


func _full(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# --- Construction ---------------------------------------------------------------------------

func _row(parent: Control, sep := 6) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", sep)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _build_top() -> void:
	var left := _row(self, 8)
	_top_left = left
	left.position = Vector2(12 + _margin.x, 3)
	var p := UiKit.plate()
	left.add_child(p)
	_hearts = _row(p, 1)
	for i in Game.max_hearts:
		_hearts.add_child(UiKit.Icon.make("heart", 30 if Game.max_hearts <= 5 else 24, UiKit.HP))
	p = UiKit.plate()
	left.add_child(p)
	_turn = UiKit.game_label("", 22)
	p.add_child(_turn)

	_sign = UiKit.plate("panel")
	add_child(_sign)
	_level = UiKit.game_label("", 23, UiKit.GOLD)
	_sign.add_child(_level)

	var right := _row(self, 8)
	_top_right = right
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -12 - _margin.y
	right.offset_left = right.offset_right
	right.offset_top = 3
	p = UiKit.plate("panel")
	right.add_child(p)
	var purse := _row(p, 7)
	_gold_icon = UiKit.Icon.make("coin", 34, UiKit.GOLD)
	purse.add_child(_gold_icon)
	_gold = UiKit.game_label("", 28, UiKit.GOLD)
	purse.add_child(_gold)
	var gear := UiKit.NeonButton.make("", "gear", 20, Vector2(58, 52)).paint("gray")
	gear.pressed.connect(Overlays.pause)
	right.add_child(gear)

	_up = UiKit.NeonButton.make("Améliorer", "up", 19, Vector2(130, 100), true).paint("green")
	_up.pressed.connect(func() -> void: Game.upgrade())
	add_child(_up)
	_refresh = UiKit.NeonButton.make("Relancer", "refresh", 18, Vector2(130, 70), true).paint("orange")
	_refresh.price(1)
	_refresh.pressed.connect(func() -> void:
		if Game.refresh():
			_fx.coins(_purse(), _refresh.position + _refresh.size * 0.5, 1))
	add_child(_refresh)
	_freeze = UiKit.NeonButton.make("Dégeler", "snow", 18, Vector2(130, 66), true).paint("blue")
	_freeze.pressed.connect(_toggle_freeze)
	add_child(_freeze)


func _build_side() -> void:
	_wave_panel = PanelContainer.new()
	_wave_panel.add_theme_stylebox_override("panel", UiKit.skin("panel_dark", 40, 16, Color.WHITE, 0.6))
	_wave_panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_show_wave())
	add_child(_wave_panel)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_panel.add_child(col)
	_wave = UiKit.game_label("", 18)
	_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_wave)
	_preview = Control.new()
	_preview.custom_minimum_size = Vector2(140, 68)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_preview)
	var see := UiKit.label("Toucher pour voir", 14, UiKit.MUTED)
	see.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(see)
	_picks = UiKit.NeonButton.make("Bonus", "star", 15, Vector2(148, 50)).paint("orange")
	_picks.pressed.connect(RunHud.picks)
	add_child(_picks)
	_fight_fx = Control.new()
	_fight_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_fx.draw.connect(_draw_fight_fx)
	add_child(_fight_fx)
	_fight = UiKit.NeonButton.make("COMBAT", "swords", 30, Vector2(176, 120), true).paint("red")
	_fight.pressed.connect(_start_fight)
	_fight.button_down.connect(func() -> void: Sfx.vibrate(20))
	add_child(_fight)
	_power = UiKit.NeonButton.make("Pouvoir", "bolt", 18, Vector2(112, 104), true).paint("purple")
	_power.price(-1 if Heroes.is_auto(Game.hero) else int(Heroes.LIST[Game.hero]["cost"]))
	_power.pressed.connect(_use_power)
	_power.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			_show_hero())
	add_child(_power)
	_bonus = RunHud.make()
	add_child(_bonus)
	_chip_box = HBoxContainer.new()
	_chip_box.add_theme_constant_override("separation", 5)
	_chip_box.visible = Game.mode != "tuto"
	add_child(_chip_box)
	for s: String in Game.sets:
		_build_chip(s)
	_hint = UiKit.game_label("", 18, UiKit.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.z_index = 3
	add_child(_hint)


## Une synergie dans la barre du haut : son icône, les cartes posées sur le prochain palier, et
## un trait par palier atteint.
func _build_chip(id: String) -> void:
	var s: Dictionary = Sets.LIST[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 48)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, UiKit.box(Color(0.08, 0.035, 0.015, 0.92), Color("6b4a2a"), 2, 10, 0))
	b.draw.connect(func() -> void:
		var n := Game.count_set(id)
		var step := Sets.step(n, id)
		var c: Color = s["color"] if step > 0 else Color(s["color"], 0.45)
		if step > 0:
			b.draw_style_box(UiKit.box(Color(s["color"], 0.16), s["color"], 2, 10, 0), Rect2(Vector2.ZERO, b.size))
		# Icône plus petite quand la barre manque de place.
		var edge := clampf(b.size.x * 0.43, 30, 40)
		UiKit.draw_icon(b, s["icon"], Vector2(edge * 0.55, b.size.y * 0.5), edge * 0.35, c)
		var marks: Array = Sets.steps(id)
		var goal: int = marks[mini(step, marks.size() - 1)]
		b.draw_string(UiKit.bold(), Vector2(edge - 2, 24), "%d/%d" % [n, goal], HORIZONTAL_ALIGNMENT_CENTER, b.size.x - edge - 2, 20 if b.size.x > 80 else 17, UiKit.TEXT if n > 0 else UiKit.MUTED)
		var bar := (b.size.x - edge - 9) / marks.size()
		for i in marks.size():
			b.draw_rect(Rect2(edge + 1 + i * bar, 32, bar - 3, 7), s["color"] if i < step else Color(1, 1, 1, 0.16)))
	b.pressed.connect(_show_set.bind(id))
	_chip_box.add_child(b)
	_chips[id] = [b, 0]


func _show_set(id: String) -> void:
	var s: Dictionary = Sets.LIST[id]
	var n := Game.count_set(id)
	var pv := Overlays._panel(10)
	pv[1].add_child(UiKit.label("%s · %s" % [s["name"], s["power"]], 29, s["color"], true))
	pv[1].add_child(UiKit.label("%d sur votre plateau" % n, 18, UiKit.MUTED))
	for i in 3:
		var on := Sets.step(n, id) == i + 1
		pv[1].add_child(UiKit.paragraph("%d cartes : %s" % [Sets.steps(id)[i], Sets.text(id, i + 1)], 620, 19, UiKit.GOLD if on else UiKit.TEXT))
	var see := UiKit.NeonButton.make("Voir les cartes", "eye", 19, Vector2(0, 54)).paint("blue")
	see.pressed.connect(SetsScreen.show_cards.bind(id))
	pv[1].add_child(see)
	Main.I.open(pv[0])


## Une jauge qui passe un palier clignote et le dit.
func _update_chips() -> void:
	for id: String in _chips:
		var b: Button = _chips[id][0]
		b.queue_redraw()
		var step := Sets.step(Game.count_set(id), id)
		if step > _chips[id][1] and not _first:
			b.pivot_offset = b.size * 0.5
			b.scale = Vector2.ONE * 1.25
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_fx.sparks(b.global_position - global_position + b.size * 0.5, Sets.LIST[id]["color"], 22, 360)
			Game.toast.emit("%s : palier %d" % [Sets.LIST[id]["power"], step], true)
		_chips[id][1] = step


func _show_hero() -> void:
	var h: Dictionary = Heroes.LIST[Game.hero]
	var pv := Overlays._panel(10)
	pv[1].add_child(UiKit.label(h["name"], 32, UiKit.GOLD, true))
	pv[1].add_child(UiKit.label("%s · %s%s" % [h["power"], Heroes.price_text(Game.hero), "" if Heroes.is_auto(Game.hero) else " · une fois par tour"], 18, UiKit.NEON_BRIGHT))
	pv[1].add_child(UiKit.paragraph(Game.power_text(), 460, 21))
	Main.I.open(pv[0])


func _show_wave() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.title(Game.wave_name(), 44, UiKit.BAD if Game.is_boss() else UiKit.NEON_BRIGHT))
	var r := Game.boss_rule()
	if not r.is_empty():
		var rl := UiKit.paragraph("%s : %s" % [r[1], r[2]], 900, 21, UiKit.GOLD)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rl)
	if Game.mode == "marathon":
		var mut := Marathon.mutations(Game.turn, Game.run_seed)
		var box := HFlowContainer.new()
		box.alignment = FlowContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("h_separation", 22)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for id: String in mut:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			h.add_child(UiKit.Icon.make(Marathon.MUTATIONS[id][1], 26, UiKit.BAD))
			h.add_child(UiKit.label("%s %d · %s" % [Marathon.MUTATIONS[id][0], mut[id], Marathon.mutation_text(id, mut[id])], 17))
			box.add_child(h)
		v.add_child(box)
	# Les grandes armées tiennent sur deux rangées, en cartes plus petites.
	var team := Game.enemy_team()
	var rows := 1 if team.size() <= 7 else 2
	var per_row := ceili(team.size() / float(rows))
	var w := 150.0 if rows == 1 else 112.0
	v.add_theme_constant_override("separation", 20 if rows == 1 else 8)
	var row: HBoxContainer
	for i in team.size():
		if i % per_row == 0:
			row = _row(v, 12 if rows == 1 else 22)
		var c := team[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(w, w * 1.5 + 8)
		holder.add_child(CardView.make(c, w))
		col.add_child(holder)
		# Le pouvoir du boss est déjà écrit en haut.
		if not c.id.begins_with("boss_"):
			var d := UiKit.paragraph(Cards.describe(c.id), w + (0 if rows == 1 else 14), 15 if rows == 1 else 11, UiKit.MUTED)
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(d)
		row.add_child(col)
	Main.I.open(v)


# --- Mise en page ---------------------------------------------------------------------------

func _card_w() -> float:
	return minf(size.y * 0.165, (size.x - _margin.x - _margin.y - STALL_SIDE * 2) / 8.0 - GAP)


func _board_w() -> float:
	return minf(size.y * 0.165, (_play_right() - _play_left() - GAP * 6) / 7.0)


func _hand_w() -> float:
	return minf(size.y * 0.195, size.x * 0.125)


func _shop_y() -> float:
	return AWNING + 8.0


## Bas de l'étal : sous cette ligne commence le plateau.
func _stall_bottom() -> float:
	return _shop_y() + _card_w() * 1.5 + 40.0


func _board_y() -> float:
	return (_stall_bottom() + _table_top()) * 0.5 - _board_w() * 0.75


## Bord de la table en bois où le joueur tient sa main.
func _table_top() -> float:
	return size.y - _hand_w() * 1.5 - 8.0


func _hand_y() -> float:
	return size.y - _hand_w() * 1.5 - 16.0


func _play_left() -> float:
	return BOARD_SIDE + _margin.x


func _play_right() -> float:
	return size.x - BOARD_SIDE - _margin.y


func _slot_pos(i: int) -> Vector2:
	var w := _board_w()
	var total := w * 7 + GAP * 6
	return Vector2((_play_left() + _play_right() - total) * 0.5 + i * (w + GAP), _board_y())


func _slot_at(p: Vector2) -> int:
	var w := _board_w()
	return clampi(int((p.x - _slot_pos(0).x + GAP * 0.5) / (w + GAP)), 0, 6)


func _purse() -> Vector2:
	return _gold_icon.global_position - global_position + _gold_icon.size * 0.5


func _refresh_all() -> void:
	if not is_inside_tree() or _leaving:
		return
	for i in _hearts.get_child_count():
		(_hearts.get_child(i) as UiKit.Icon).tint = UiKit.HP if i < Game.hp else Color("3a1a12")
	_turn.text = Game.turn_text() + (" · %s pts" % UiKit.short(Game.score) if Game.mode == "marathon" else "")
	_level.text = "Shop Niveau %d" % Game.level
	_count_gold()
	_up.visible = Game.level < Game.MAX_LEVEL
	_up.price(Game.upgrade_cost)
	_up.enable(Game.can_upgrade())
	_refresh.enable(Game.can_refresh())
	_freeze.caption("Dégeler" if Game.frozen else "Geler")
	_power.enable(Game.can_power() or Heroes.is_auto(Game.hero))
	if Heroes.is_auto(Game.hero):
		_power.caption("%d/%d" % [Game.sold, Game.SOLD_FOR] if Game.hero == "leo" else "Auto")
	_bonus.refresh()
	_update_chips()
	_layout_side()
	_layout_cards()
	_update_hint()
	if _level_shown > 0 and Game.level > _level_shown:
		_level_up()
	_level_shown = Game.level
	_table.queue_redraw()
	_veil.queue_redraw()
	_first = false


## Le compteur d'or défile et la pièce rebondit.
## Compteurs de la partie, toujours visibles : Puissance, et Forêt ou Fléau quand ils servent.
func _count_gold() -> void:
	# Une demi-pièce attend la prochaine vente : « 6,5 ».
	var tail := ",5" if Game.half_gold > 0 else ""
	if _gold_shown == Game.gold and _half_shown == tail:
		return
	_half_shown = tail
	var from := _gold_shown
	_gold_shown = Game.gold
	if from < 0:
		_gold.text = UiKit.short(Game.gold) + tail
		return
	create_tween().tween_method(func(v: float) -> void: _gold.text = UiKit.short(roundi(v)) + tail, float(from), float(Game.gold), 0.35)
	_gold_icon.pivot_offset = _gold_icon.size * 0.5
	_gold_icon.scale = Vector2.ONE * 1.45
	_gold_icon.create_tween().tween_property(_gold_icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _level_up() -> void:
	var at := Vector2(size.x * 0.5, _sign.position.y + _sign.size.y * 0.5)
	_sign.pivot_offset = _sign.size * 0.5
	_sign.scale = Vector2.ONE * 1.6
	_sign.create_tween().tween_property(_sign, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_fx.rays(at, UiKit.GOLD, 1.1)
	_fx.sparks(at, UiKit.GOLD, 40, 620)
	_fx.ring(at, UiKit.GOLD, 320, 0.6)
	Sfx.vibrate(30)


## Barre du haut, de gauche à droite : cœurs, manche, compteurs, niveau du shop, synergies, or.
func _layout_top() -> void:
	_top_left.reset_size()
	_sign.reset_size()
	var gold_x := _top_right.position.x + _top_right.size.x - _top_right.get_combined_minimum_size().x
	var from := 0.0
	var to := 0.0
	# Quand tout ne tient pas, les compteurs et les synergies se resserrent.
	for fit: Array in [[126.0, 92.0], [106.0, 76.0], [90.0, 64.0]]:
		_bonus.wide = fit[0]
		_bonus.reset_size()
		for id: String in _chips:
			(_chips[id][0] as Button).custom_minimum_size.x = fit[1]
		_chip_box.reset_size()
		_bonus.position = Vector2(_top_left.position.x + _top_left.size.x + 8, 29 - _bonus.size.y * 0.5)
		_chip_box.position = Vector2(gold_x - 8 - _chip_box.size.x, 4)
		from = _bonus.position.x + _bonus.size.x + 5
		to = (_chip_box.position.x if _chip_box.visible and not _chips.is_empty() else gold_x) - 5 - _sign.size.x
		if from <= to:
			break
	# L'enseigne reste au centre de l'écran quand elle y tient, sinon au milieu de la place libre.
	_sign.position = Vector2((from + to) * 0.5 if from > to else clampf((size.x - _sign.size.x) * 0.5, from, to), 2)


func _layout_side() -> void:
	_layout_top()
	var sh := _card_w() * 1.5 + 20
	var sy := _shop_y()
	var rx := size.x - 140.0 - _margin.y
	var uh := minf(sh - 30, 160)
	_up.size = Vector2(130, uh)
	_up.position = Vector2(10.0 + _margin.x, sy + (sh - uh) * 0.5)
	var bh := minf((sh - 8) * 0.5, 100)
	_refresh.position = Vector2(rx, sy)
	_refresh.size = Vector2(130, bh)
	_freeze.position = Vector2(rx, sy + bh + 6)
	_freeze.size = Vector2(130, bh)

	var mid := _board_y() + _board_w() * 0.75
	_wave.text = Game.wave_name()
	_wave.add_theme_color_override("font_color", UiKit.BAD if Game.is_boss() else UiKit.TEXT)
	for c in _preview.get_children():
		c.queue_free()
	var team := Game.enemy_team()
	var w := 42.0
	var step := minf(w + 4, (140 - w) / maxf(1, team.size() - 1))
	for i in team.size():
		var t := TextureRect.new()
		t.texture = Cards.art(team[i].id)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(w, w * 1.5)
		t.position.x = (140 - w - step * (team.size() - 1)) * 0.5 + i * step
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = CardView.SHADER
		mat.set_shader_parameter("card_size", t.size)
		mat.set_shader_parameter("radius", 6.0)
		mat.set_shader_parameter("fade_bottom", 0.0)
		t.material = mat
		_preview.add_child(t)
	# Le bouton des bonus se glisse sous la vague, qui remonte un peu pour lui laisser la place.
	_picks.visible = not Game.picks.is_empty()
	_picks.caption("Bonus : %d" % Game.active_picks().size())
	_wave_panel.size = Vector2(176, 160 if _picks.visible else 170)
	_wave_panel.position = Vector2(10 + _margin.x, mid - (102 if _picks.visible else 85))
	# Pas plus large que la carte du héros : le panneau des compteurs commence juste à côté.
	_picks.size = Vector2(148, 50)
	_picks.position = Vector2(10 + _margin.x, _wave_panel.position.y + _wave_panel.size.y - 2)
	_fight.size = Vector2(176, 124)
	_fight.position = Vector2(size.x - 186 - _margin.y, mid - 62)

	var hw := (size.y - _table_top()) * 0.95 / 1.5
	if _hero_card == null or absf(_hero_card.size.x - hw) > 1.0:
		if _hero_card:
			_hero_card.queue_free()
		_hero_card = UiKit.portrait(Heroes.art(Game.hero), Heroes.LIST[Game.hero]["name"], hw)
		_hero_card.mouse_filter = Control.MOUSE_FILTER_STOP
		_hero_card.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				_show_hero())
		add_child(_hero_card)
		move_child(_hero_card, _power.get_index())
	_hero_card.position = Vector2(14 + _margin.x, size.y - hw * 1.5 - 8)
	_power.size = Vector2(112, 108)
	_power.position = Vector2(_hero_card.position.x + hw + 8, size.y - 122)
	_hint.size = Vector2(_play_right() - _play_left(), 26)
	_hint.position = Vector2(_play_left(), _stall_bottom() - 13)


func _update_hint() -> void:
	var cry := Game.pending_card()
	if cry:
		var left := Game.targets_left()
		_hint.text = "%s : touchez la cible de son effet « Une fois posé »%s" % [cry.title(), ("" if left < 2 else " (encore %d)" % left) + (", ou jouez autre chose pour passer" if cry.id in Cards.OPTIONAL else "")]
		_hint.add_theme_color_override("font_color", UiKit.GOLD)
		return
	if _targeting:
		_hint.text = "%s : touchez un serviteur, ou ailleurs pour annuler (deux appuis rapides : au hasard)" % _targeting.title()
		_hint.add_theme_color_override("font_color", Color("e0a8ff"))
		return
	_hint.add_theme_color_override("font_color", UiKit.TEXT)
	if Game.blocked:
		_hint.text = "Vous ne pouvez rien jouer ce tour-ci : lancez le combat"
	elif Game.minions_on_board().is_empty():
		_hint.text = "Posez un serviteur sur le plateau pour combattre" if not Game.hand.is_empty() else "Touchez une carte de l'étal pour l'acheter"
	else:
		_hint.text = ""


func _layout_cards() -> void:
	var seen := {}
	var cw := _card_w()
	var stock: Array = Game.shop.duplicate()
	stock.append(Game.shop_spell)
	var total := stock.size() * (cw + GAP) - GAP
	var x0 := (size.x - total) * 0.5
	var fresh := 0
	for i in stock.size():
		var c: CardInst = stock[i]
		if c == null:
			continue
		var is_new := not _views.has(c.uid)
		var v := _view(c, Vector2(x0 + i * (cw + GAP), _shop_y()), cw, seen, 0.0, Vector2(0, -cw * 1.7), fresh * 0.045)
		if is_new:
			v.flip_in(fresh * 0.045 + (0.12 if _first else 0.0))
			fresh += 1
		v.show_cost = true
		v.frozen = Game.frozen
		v.affordable = Game.gold >= c.cost
		v.sync()
	for i in Game.BOARD:
		var c: CardInst = Game.board[i]
		if c:
			_view(c, _slot_pos(i), _board_w(), seen)
	_layout_hand(seen)
	for uid: int in _views.keys():
		if not seen.has(uid):
			_vanish(_views[uid])
			_views.erase(uid)


## La main est tenue en éventail : les cartes se chevauchent et s'inclinent autour d'un point bas.
func _layout_hand(seen: Dictionary) -> void:
	var w := _hand_w()
	var left := _power.position.x + _power.size.x + 30
	var right := size.x - 24.0 - _margin.y
	var n := Game.hand.size()
	var step := minf(w * 1.02, (right - left - w) / maxf(1, n - 1))
	var bend := minf(0.045, 0.3 / maxf(1, n - 1))
	var mid := (left + right) * 0.5
	# Les bords de l'éventail descendent : toute la main remonte d'autant pour rester lisible.
	var sag := (1.0 - cos((n - 1) * 0.5 * bend)) * step / bend
	for i in n:
		var t := i - (n - 1) * 0.5
		var rot := t * bend
		var drop := (1.0 - cos(rot)) * step / bend
		_view(Game.hand[i], Vector2(mid + t * step - w * 0.5, _hand_y() + drop - sag * 0.8), w, seen, rot)


func _view(c: CardInst, at: Vector2, width: float, seen: Dictionary, rot := 0.0, from := Vector2.ZERO, delay := 0.0) -> CardView:
	seen[c.uid] = true
	c.count = Game.progress(c)
	var v: CardView = _views.get(c.uid)
	if v == null:
		v = CardView.make(c, width)
		_cards.add_child(v)
		_views[c.uid] = v
		v.position = at + from
		v.modulate.a = 0.0
		if _fusing.has(c.uid):
			# La carte naît au centre, une fois les trois autres réunies.
			_fusing.erase(c.uid)
			v.position = size * 0.5 - v.size * 0.5
			delay = 0.95
			v.create_tween().tween_property(v, "modulate:a", 1.0, 0.1).set_delay(0.42)
		else:
			v.create_tween().tween_property(v, "modulate:a", 1.0, 0.18).set_delay(delay)
			if from == Vector2.ZERO and not _first:
				v.pop(1.25)
	elif absf(v.size.x - width) > 0.5:
		v.resize_to(width)
	v.show_cost = false
	v.frozen = false
	var cry := Game.pending_card()
	if cry:
		v.highlight = UiKit.GOLD if c == cry else UiKit.SPELL if c in Game.valid_targets(cry) else Color.TRANSPARENT
	else:
		v.highlight = UiKit.SPELL if _targeting and c in Game.spell_targets(_targeting) else Color.TRANSPARENT
	if v.card != c:
		v.bind(c)
	else:
		v.sync()
	_cards.move_child(v, -1)
	if v == _press_view and _dragging:
		v.home = at
		v.home_rot = rot
	else:
		v.glide(at, 0.0 if _first and from == Vector2.ZERO else 0.28, rot, delay)
	return v


func _vanish(v: CardView) -> void:
	if v == _press_view:
		_press_view = null
		_dragging = false
	if v == _hover:
		_hover = null
	v.stop_glide()
	v.z_index = 0
	var tw := v.create_tween().set_parallel()
	if v.show_cost:
		# Les invendus remontent sous l'auvent.
		tw.tween_property(v, "position:y", v.position.y - v.size.y * 0.8, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(v, "modulate:a", 0.0, 0.2)
	elif v.card.is_spell() and not v.has_meta("sold"):
		# Le sort s'élève et se consume.
		v.z_index = 8
		_fx.rune(v.center(), Color("c98bff"), 340, 0.7)
		_fx.sparks(v.center(), Color("d9a6ff"), 34, 520)
		v.flash(Color.WHITE, 1.0, 0.4)
		tw.tween_property(v, "position:y", v.position.y - 50, 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(v, "scale", Vector2.ONE * 1.25, 0.3)
		tw.tween_property(v, "modulate:a", 0.0, 0.22).set_delay(0.1)
	else:
		tw.tween_property(v, "modulate:a", 0.0, 0.16)
		tw.tween_property(v, "scale", Vector2.ONE * 0.7, 0.16)
	tw.chain().tween_callback(v.queue_free)


# --- Décor ----------------------------------------------------------------------------------

## Dessine une bande de décor sans la déformer : on recadre la texture au centre.
func _strip(on: Control, id: String, r: Rect2, tint := Color.WHITE) -> void:
	var t := UiKit.tex(id)
	var ts := t.get_size()
	var w := minf(ts.x, r.size.x * ts.y / r.size.y)
	on.draw_texture_rect_region(t, r, Rect2((ts.x - w) * 0.5, 0, w, ts.y), tint)


## Ombre portée en dégradé sous un bord horizontal.
func _shade(on: Control, y: float, h: float, alpha: float) -> void:
	var dark := Color(0, 0, 0, alpha)
	var clear := Color(0, 0, 0, 0)
	on.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, y + h), Vector2(0, y + h)]),
		PackedColorArray([dark, dark, clear, clear]))


func _draw_table() -> void:
	var t := _table
	var stall := _stall_bottom()
	var desk := _table_top()
	# Plateau de pierre
	_strip(t, "board_stone", Rect2(0, stall - 4, size.x, desk - stall + 16), Color(0.8, 0.86, 0.95) * (Progress.BOARDS.get(Profile.board, Progress.BOARDS["pierre"])[1] as Color))
	# Étal : mur de planches, auvent et étagère
	_strip(t, "tavern_wall", Rect2(0, 0, size.x, stall - 20), Color(0.78, 0.72, 0.68))
	_shade(t, AWNING - 6, 46, 0.6)
	_shade(t, stall, 34, 0.75)
	_strip(t, "shelf", Rect2(0, stall - 36, size.x, 40))
	_strip(t, "awning", Rect2(0, 0, size.x, AWNING))
	# Table du joueur
	_strip(t, "hand_table", Rect2(0, desk, size.x, size.y - desk))
	var drag_card: CardInst = _press_view.card if _dragging and _press_view else null
	var zone := _zone(_drag_pos) if drag_card else ""
	var hot := _slot_at(_drag_pos) if zone == "board" and not drag_card.is_spell() and (_in_shop(drag_card) or _sell_zone(drag_card, _drag_pos) == "") else -1
	for i in Game.BOARD:
		var r := Rect2(_slot_pos(i), Vector2(_board_w(), _board_w() * 1.5))
		if i == hot:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(UiKit.GOLD, 0.35)
			sb.set_corner_radius_all(14)
			sb.shadow_color = Color(UiKit.GOLD, 0.45)
			sb.shadow_size = 16
			t.draw_style_box(sb, r.grow(3))
		t.draw_texture_rect(UiKit.tex("slot"), r, false, Color(1.5, 1.35, 0.9) if i == hot else Color.WHITE)


## Pendant un glisser : les zones de vente, l'étal et les bords gauche, droit et bas de l'écran.
func _draw_veil() -> void:
	if not _dragging or _press_view == null or _in_shop(_press_view.card):
		return
	var c := _press_view.card
	var hot := _sell_zone(c, _drag_pos)
	var zones := _sell_rects(c)
	for id: String in zones:
		var r: Rect2 = zones[id]
		var on := id == hot
		_veil.draw_rect(r, Color(0.08, 0.04, 0, 0.78 if on else 0.4))
		if on:
			_veil.draw_rect(r.grow(-3), UiKit.GOLD, false, 4.0)
		var price := "+%s or" % Game.sell_text(c)
		if id in ["left", "right"]:
			_veil_text("Vendre", r.get_center() - Vector2(0, 18), 34 if on else 28, on)
			_veil_text(price, r.get_center() + Vector2(0, 22), 30 if on else 24, on)
		else:
			var fs := (58 if on else 46) if r.size.y > 80 else (32 if on else 26)
			_veil_text("Vendre  " + price, r.get_center(), fs, on)


func _veil_text(s: String, center: Vector2, fs: int, on: bool) -> void:
	var font := UiKit.bold()
	var at := center + Vector2(-font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.3)
	_veil.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0.09, 0.035, 0.01))
	_veil.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.GOLD if on else Color(UiKit.GOLD, 0.85))


## Zones où lâcher cette carte la vend : {nom: rectangle}.
func _sell_rects(c: CardInst) -> Dictionary:
	var out := {}
	var stall := _stall_bottom()
	if c.id != "s_metamorphose":
		out["shop"] = Rect2(0, AWNING - 4, size.x, stall - AWNING + 4)
	# Le tutoriel apprend d'abord à poser les cartes : seulement l'étal.
	if Game.mode == "tuto":
		return out
	var w := _board_w()
	var left := _slot_pos(0).x - w * 0.25
	var right := _slot_pos(Game.BOARD - 1).x + w * 1.25
	# À hauteur de la main seulement : à hauteur du plateau, on veut replacer la carte, pas la vendre.
	# Une carte posée garde en plus une marge sous le plateau.
	var posed := c in Game.board
	var low := _table_top() + (28.0 if posed else 0.0)
	out["left"] = Rect2(0, low, left, size.y - low)
	out["right"] = Rect2(right, low, size.x - right, size.y - low)
	# Une carte posée se vend n'importe où sur la table, une carte de la main tout en bas.
	var top := low if posed else size.y - 44.0
	out["bottom"] = Rect2(left, top, right - left, size.y - top)
	return out


## Zone de vente sous ce point, ou "". Une carte de la main à peine déplacée n'est jamais vendue.
func _sell_zone(c: CardInst, p: Vector2) -> String:
	if p.y < _stall_bottom():
		return "shop" if c.id != "s_metamorphose" else ""
	var zones := _sell_rects(c)
	for id: String in zones:
		var r: Rect2 = zones[id]
		# Un doigt qui sort de l'écran compte comme le bord.
		if not r.has_point(p.clamp(Vector2.ZERO, size - Vector2.ONE)):
			continue
		if c in Game.hand:
			if id == "bottom" and p.y - _press_pos.y < 50.0:
				return ""
			if id in ["left", "right"] and r.has_point(_press_pos) and p.x > 40.0 and p.x < size.x - 40.0:
				return ""
		return id
	return ""


func _zone(p: Vector2) -> String:
	if p.y < _stall_bottom():
		return "shop"
	return "board" if p.y < _table_top() else "hand"


func _in_shop(c: CardInst) -> bool:
	return c == Game.shop_spell or c in Game.shop


# --- Gestes ---------------------------------------------------------------------------------

func _pick(p: Vector2) -> CardView:
	for i in range(_cards.get_child_count() - 1, -1, -1):
		var v: CardView = _cards.get_child(i)
		if _views.get(v.card.uid) == v and v.contains(p):
			return v
	return null


func _gui_input(e: InputEvent) -> void:
	if _leaving:
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			var v := _pick(e.position)
			if v:
				_details(v.card)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press_view = _pick(e.position)
				_press_pos = e.position
				_press_time = 0.0
				_dragging = false
				_set_hover(_press_view)
				if _press_view == null and _targeting:
					_set_targeting(null)
			else:
				_release(e.position)
	elif e is InputEventMouseMotion:
		if _press_view:
			if not _dragging and e.position.distance_to(_press_pos) > DRAG_DIST:
				_begin_drag(e.position)
			if _dragging:
				_drag_pos = e.position
				_press_view.position = e.position - _drag_offset
				_press_view.rotation = lerpf(_press_view.rotation, clampf(e.relative.x * 0.02, -0.28, 0.28), 0.35)
				_mark_spell_target()
				_table.queue_redraw()
				_veil.queue_redraw()
		else:
			_set_hover(_pick(e.position))


func _process(delta: float) -> void:
	_time += delta
	var aiming := _aim_card() != null
	if aiming or _aim.has_meta("on"):
		_aim.queue_redraw()
		_hint.modulate.a = 0.65 + 0.35 * sin(_time * 6.0) if aiming else 1.0
		if aiming:
			_aim.set_meta("on", true)
		else:
			_aim.remove_meta("on")
	if not _leaving:
		# Les cartes de l'étal se balancent doucement, le bouton de combat respire.
		var mine := {}
		for c: CardInst in Game.hand + Game.board.filter(func(b: Variant) -> bool: return b != null):
			mine[c.id] = true
		for c: Variant in Game.shop + [Game.shop_spell]:
			var v: CardView = _views.get(c.uid) if c else null
			if v and v != _press_view and v != _hover and not v.gliding():
				v.rotation = sin(_time * 1.5 + v.home.x * 0.013) * 0.013
				if mine.has((c as CardInst).id):
					# Petit frétillement toutes les 1,6 s : vous avez déjà cette carte.
					var t := fmod(_time + v.home.x * 0.002, 1.6)
					if t < 0.45:
						v.rotation += sin(t * 42.0) * 0.07 * (1.0 - t / 0.45)
		if not Game.minions_on_board().is_empty():
			var glow := 1.1 + 0.14 * sin(_time * 4.0)
			_fight.self_modulate = Color(glow, glow, glow)
		_fight_fx.position = _fight.position
		_fight_fx.size = _fight.size
		_fight_fx.queue_redraw()
	if _press_view and not _dragging:
		# Une image en retard ne doit pas transformer un glisser en appui long.
		_press_time += minf(delta, 0.05)
		if _press_time >= HOLD_TIME:
			var c := _press_view.card
			_press_view = null
			_set_hover(null)
			Sfx.vibrate(15)
			_details(c)


## Carte sous le doigt ou la souris : elle se soulève. Celle de la main sort de l'éventail.
func _set_hover(v: CardView) -> void:
	if v == _hover:
		return
	if _hover and is_instance_valid(_hover):
		_hover.z_index = 0
		_hover.zoom(1.0, 0.14)
		_hover.raise(0.0)
		_hover.glide(_hover.home, 0.16, _hover.home_rot)
	_hover = v
	if v == null:
		return
	v.z_index = 4
	v.raise(0.8)
	if v.card in Game.hand:
		v.zoom(1.28)
		v.float_to(Vector2(v.home.x, size.y - v.size.y * 1.14 - 6))
	else:
		v.zoom(1.07)


func _begin_drag(p: Vector2) -> void:
	var v := _press_view
	_dragging = true
	_set_targeting(null)
	if _hover == v:
		_hover = null
	v.stop_glide()
	v.z_index = 5
	v.zoom(1.1)
	v.raise(1.0)
	# La carte vient se placer sous le doigt, là où on l'a attrapée.
	_drag_offset = (_press_pos - v.position).clamp(v.size * 0.15, v.size * 0.85)
	_drag_pos = p
	if v.card.id == "s_metamorphose" and not _in_shop(v.card):
		_hint.text = "Glissez sur un serviteur posé ou à vendre"
		_hint.add_theme_color_override("font_color", UiKit.GOLD)
	elif not _in_shop(v.card):
		_hint.text = "Glissez vers l'étal ou le bas de l'écran pour vendre (+%s or)" % Game.sell_text(v.card)
		_hint.add_theme_color_override("font_color", UiKit.GOLD)


func _release(p: Vector2) -> void:
	var v := _press_view
	var dragged := _dragging
	_press_view = null
	_dragging = false
	if v == null:
		return
	if dragged:
		v.z_index = 0
		v.zoom(1.0)
		v.raise(0.0, 0.2)
		_drop(v.card, p)
		_refresh_all()
	else:
		_set_hover(null)
		_tap(v.card)


func _buy(c: CardInst) -> bool:
	var v: CardView = _views.get(c.uid)
	var at := v.center() if v else size * 0.5
	var price := c.cost
	if not Game.buy(c):
		if v:
			v.shake()
		return false
	_fx.coins(_purse(), at, price)
	_fx.sparks(at, UiKit.GOLD, 18, 380)
	return true


func _drop(c: CardInst, p: Vector2) -> void:
	var zone := _zone(p)
	if _in_shop(c):
		if zone != "shop" and _buy(c) and zone == "board" and c in Game.hand:
			# Achat glissé directement sur le plateau.
			if not c.is_spell():
				Game.play_minion(c, _slot_at(p))
			elif Cards.needs_target(c.id) and Game.board[_slot_at(p)] != null:
				Game.cast(c, Game.board[_slot_at(p)])
		return
	var goods := _shop_target(c, p) if zone == "shop" else null
	if goods:
		Game.cast(c, goods)
	elif _sell_zone(c, p) != "":
		_sell(c)
	elif zone == "shop":
		# Métamorphose lâchée à côté d'une carte à vendre : elle revient en main.
		return
	elif c in Game.board:
		if zone == "board":
			Game.move(c, _slot_at(p))
	elif zone == "board":
		if c.is_spell():
			Game.cast(c, Game.board[_slot_at(p)])
		else:
			Game.play_minion(c, _slot_at(p))


## Serviteur à vendre sous ce point, si ce sort peut le viser.
func _shop_target(spell: CardInst, p: Vector2) -> CardInst:
	if not spell.is_spell() or not Cards.needs_target(spell.id) or not spell in Game.hand:
		return null
	for c: CardInst in Game.spell_targets(spell):
		var v: CardView = _views.get(c.uid)
		if c in Game.shop and v and v.contains(p):
			return c
	return null


func _tap(c: CardInst) -> void:
	var cry := Game.pending_card()
	if cry and c in Game.board:
		if not Game.pick_target(c):
			Game.toast.emit("Cette cible n'est pas valide", false)
		return
	if _targeting:
		var spell := _targeting
		var quick := c == spell and Time.get_ticks_msec() - _targeting_at < DOUBLE_TAP
		_set_targeting(null)
		if quick:
			_cast_random(spell)
			return
		if c in Game.spell_targets(spell) or c in Game.board:
			Game.cast(spell, c)
		return
	if _in_shop(c):
		_buy(c)
	elif c in Game.board:
		Sfx.play("click")
		_details(c)
	elif not c.is_spell():
		Game.play_minion(c)
	elif Cards.needs_target(c.id):
		if Game.spell_targets(c).is_empty():
			var alone: bool = c.id == "s_heritage" and not Game.minions_on_board().is_empty()
			Game.toast.emit("Il faut au moins 2 serviteurs sur le plateau" if alone else "Aucun serviteur à cibler", false)
		else:
			Sfx.play("click")
			_set_targeting(c)
			_targeting_at = Time.get_ticks_msec()
	else:
		Game.cast(c)


## Double appui : le sort part sur un de vos serviteurs au hasard parmi ses cibles possibles.
func _cast_random(spell: CardInst) -> void:
	var all := Game.spell_targets(spell)
	var mine := all.filter(func(t: CardInst) -> bool: return t in Game.board)
	var t: CardInst = Game._rnd(all if mine.is_empty() else mine)
	if t and Game.cast(spell, t):
		var v: CardView = _views.get(t.uid)
		if v:
			v.pop(1.25)
			_fx.ring(v.home + v.size * 0.5, UiKit.SPELL, v.size.x * 1.2, 0.4)


func _sell(c: CardInst) -> void:
	var v: CardView = _views.get(c.uid)
	if v == null:
		return
	var at := v.center()
	v.set_meta("sold", true)
	var value := Game.sell_value(c)
	var price := Game.sell_text(c)
	if Game.sell(c):
		_fx.coins(at, _purse(), value + 2)
		_fx.sparks(at, UiKit.GOLD, 26, 460)
		_fx.number(at, "+%s" % price, UiKit.GOLD, 48)


## Carte qui attend une cible : un effet « Une fois posé », sinon un sort.
func _aim_card() -> CardInst:
	var cry := Game.pending_card()
	return cry if cry else _targeting


func _aim_targets() -> Array:
	var cry := Game.pending_card()
	if cry:
		return Game.valid_targets(cry)
	return Game.spell_targets(_targeting) if _targeting else []


## Une flèche dorée qui rebondit au-dessus de chaque cible possible, un halo qui pulse autour,
## et un trait pointillé depuis la carte qui attend.
func _draw_aim() -> void:
	var src := _aim_card()
	if src == null:
		return
	var bounce := absf(sin(_time * 5.0)) * 12.0
	var pulse := 0.5 + 0.5 * sin(_time * 6.0)
	var from: CardView = _views.get(src.uid)
	for t: CardInst in _aim_targets():
		var v: CardView = _views.get(t.uid)
		if v == null or v.card == src:
			continue
		var r := Rect2(v.position, v.size).grow(4.0 + pulse * 6.0)
		_aim.draw_rect(r, Color(UiKit.GOLD, 0.25 + 0.45 * pulse), false, 3.0)
		var tip := Vector2(v.center().x, v.position.y - 8.0 - bounce)
		var w := 15.0
		var pts := PackedVector2Array([tip, tip + Vector2(-w, -w * 1.2), tip + Vector2(-w * 0.4, -w * 1.2),
			tip + Vector2(-w * 0.4, -w * 2.2), tip + Vector2(w * 0.4, -w * 2.2), tip + Vector2(w * 0.4, -w * 1.2), tip + Vector2(w, -w * 1.2)])
		_aim.draw_colored_polygon(pts, UiKit.GOLD)
		pts.append(tip)
		_aim.draw_polyline(pts, Color(0.2, 0.08, 0.0), 2.0)
		if from:
			var a := from.center()
			var b := v.center()
			var n := int(a.distance_to(b) / 18.0)
			for i in n:
				var k := fmod(i / float(maxi(n, 1)) + _time * 0.6, 1.0)
				_aim.draw_circle(a.lerp(b, k), 3.0, Color(UiKit.GOLD, 0.6))


func _set_targeting(c: CardInst) -> void:
	_targeting = c
	for v: CardView in _views.values():
		v.highlight = UiKit.SPELL if c and v.card in Game.spell_targets(c) else Color.TRANSPARENT
		if c and v.card == c:
			v.highlight = UiKit.GOLD
		v.redraw()
	_update_hint()


func _mark_spell_target() -> void:
	var c := _press_view.card
	if not Cards.needs_target(c.id):
		return
	var on: CardInst = Game.board[_slot_at(_drag_pos)] if _zone(_drag_pos) == "board" and (_in_shop(c) or _sell_zone(c, _drag_pos) == "") else null
	var ok := Game.spell_targets(c)
	if on == null:
		on = _shop_target(c, _drag_pos)
	for b: CardInst in Game.minions_on_board() + ok:
		var v: CardView = _views.get(b.uid)
		if v:
			v.highlight = UiKit.GOLD if b == on else UiKit.SPELL if b in ok else Color.TRANSPARENT
			v.redraw()


func _details(c: CardInst) -> void:
	_set_targeting(null)
	var actions := []
	if _in_shop(c):
		actions.append(["Acheter", "", c.cost, func() -> void: _buy(c)])
	else:
		if c in Game.hand:
			actions.append(["Utiliser" if c.is_spell() else "Poser", "", -1, func() -> void: _tap(c)])
		if Game.mode != "tuto":
			actions.append(["Vendre +%s" % Game.sell_text(c), "coin", -1, func() -> void: _sell(c)])
	Overlays.card_info(c, actions)


# --- Effets et combat -----------------------------------------------------------------------

func _toggle_freeze() -> void:
	Game.toggle_freeze()
	if not Game.frozen:
		return
	for c: Variant in Game.shop + [Game.shop_spell]:
		var v: CardView = _views.get(c.uid) if c else null
		if v:
			v.flash(Color("bfe9ff"), 0.9, 0.5)
			_fx.sparks(v.center(), Color("a8e0ff"), 12, 260)


func _use_power() -> void:
	if Heroes.is_auto(Game.hero):
		_show_hero()
		return
	if not Game.use_power():
		return
	var at := _hero_card.position + _hero_card.size * 0.5
	_fx.rune(at, Color("c98bff"), 380, 0.9)
	_fx.sparks(at, Color("d9a6ff"), 40, 560)
	_fx.ring(at, UiKit.SPELL, 240, 0.5)
	_hero_card.scale = Vector2.ONE * 1.15
	_hero_card.create_tween().tween_property(_hero_card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Les trois cartes convergent vers le centre, puis la carte fusionnée éclate au milieu.
func _on_fused(uids: Array, into: int) -> void:
	# Une copie de plus rejoint sa carte. Trois copies se réunissent au centre.
	var host: CardView = _views.get(into)
	var center := host.home + host.size * 0.5 if host else size * 0.5
	var found := 0
	for uid: int in uids:
		var v: CardView = _views.get(uid)
		if v == null:
			continue
		_views.erase(uid)
		if v == _press_view:
			_press_view = null
			_dragging = false
		if v == _hover:
			_hover = null
		v.z_index = 10
		v.stop_glide()
		v.flash(UiKit.GOLD, 0.7, 0.5)
		var side := Vector2.from_angle(TAU * found / 3.0 - PI * 0.5) * 150.0
		found += 1
		var tw := v.create_tween()
		tw.tween_property(v, "position", center + side - v.size * 0.5, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(v, "position", center - v.size * 0.5, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(v, "rotation", TAU * 0.5, 0.2)
		tw.parallel().tween_property(v, "scale", Vector2.ONE * 0.5, 0.2)
		tw.tween_callback(v.queue_free)
	if found > 0:
		_fused_at[into] = Time.get_ticks_msec()
		if host == null:
			_fusing[into] = true


func _on_fx(uid: int, kind: String) -> void:
	# La vue n'existe parfois qu'après le signal `changed`.
	await get_tree().process_frame
	# L'éclat attend que les copies se soient réunies.
	if Time.get_ticks_msec() - int(_fused_at.get(uid, -1000)) < 200:
		await get_tree().create_timer(0.42).timeout
	var v: CardView = _views.get(uid)
	if v == null or not is_instance_valid(v) or _leaving:
		return
	match kind:
		"repeat2", "repeat3":
			# Brann ou l'Horloger répète un effet : on le voit sur lui.
			v.flash(UiKit.GOLD, 0.6)
			v.pop(1.25)
			_fx.number(v.home + v.size * Vector2(0.5, 0.3), "×" + kind.right(1), UiKit.GOLD, 54)
			_fx.sparks(v.home + v.size * 0.5, UiKit.GOLD, 18, 320)
		"buff":
			v.flash(UiKit.GOOD, 0.45)
			_fx.pillar(v.home + v.size * 0.5, UiKit.GOOD, v.size.x)
			_fx.sparks(v.home + v.size * 0.5, UiKit.GOOD, 12, 240)
			Sfx.play("buff", -6.0)
		"fusion":
			var at := v.center()
			v.z_index = 9
			v.flash(Color.WHITE, 1.0, 0.6)
			v.pop(1.9)
			_fx.rays(at, UiKit.GOLD, 1.0)
			_fx.rune(at, UiKit.GOLD, 480, 0.9)
			_fx.ring(at, UiKit.GOLD, 360, 0.6)
			_fx.sparks(at, UiKit.GOLD, 60, 760)
			Sfx.vibrate(40)
			await get_tree().create_timer(0.9).timeout
			if is_instance_valid(v) and v != _press_view and v != _hover:
				v.z_index = 0
		"play":
			# La carte claque sur la pierre.
			v.flash(Color("ffd9a0"), 0.35)
			v.pop(1.22)
			await get_tree().create_timer(0.16).timeout
			if is_instance_valid(v):
				var foot := v.home + v.size * Vector2(0.5, 0.95)
				_fx.puff(foot + Vector2(-v.size.x * 0.35, 0), 4, 90)
				_fx.puff(foot + Vector2(v.size.x * 0.35, 0), 4, 90)
				_fx.ring(v.home + v.size * 0.5, Color("ffd9a0"), v.size.x, 0.35)


## Derrière le bouton Combat : un halo de feu qui bat et des braises qui montent.
func _draw_fight_fx() -> void:
	var c := _fight_fx
	var ready := not Game.minions_on_board().is_empty()
	var beat := 0.5 + 0.5 * sin(_time * 4.0)
	var halo := StyleBoxFlat.new()
	halo.bg_color = Color(0, 0, 0, 0)
	halo.set_corner_radius_all(22)
	halo.shadow_color = Color(1.0, 0.35 + 0.2 * beat, 0.05, (0.55 + 0.35 * beat) if ready else 0.25)
	halo.shadow_size = int(14 + 12 * beat) if ready else 8
	c.draw_style_box(halo, Rect2(Vector2.ZERO, c.size).grow(-4))
	if not ready:
		return
	for i in 14:
		var life := fmod(_time * 0.7 + i * 0.137, 1.0)
		var x := c.size.x * (0.08 + fmod(i * 0.381, 0.84)) + sin(_time * 3.0 + i) * 6.0
		var y := c.size.y * 0.9 - life * (c.size.y * 0.9 + 40.0)
		var a := (1.0 - life) * 0.9
		c.draw_circle(Vector2(x, y), 2.0 + 2.5 * (1.0 - life), Color(1.0, 0.55 + 0.4 * (1.0 - life), 0.15, a), true, -1, true)


func _start_fight() -> void:
	if Game.minions_on_board().is_empty():
		Overlays.confirm("Votre plateau est vide : vous allez perdre un cœur.", "Combattre quand même", _go_fight)
	else:
		_go_fight()


func _go_fight() -> void:
	if _leaving or Game.closing:
		return
	Game.save()
	var steps := Game.start_closing()
	if not steps.is_empty():
		await _play_endings(steps)
	_leaving = true
	Main.I.clear_toasts()
	Main.I.go("combat")


## Fin du tour : chaque carte joue son effet en taverne, puis une pause avant le combat.
## Un appui n'importe où passe à la suite.
var _hurry := false

func _play_endings(steps: Array) -> void:
	_shield()
	_fight.caption("Fin du tour")
	await _rest(0.2)
	# Plus il y a d'effets, plus ils s'enchaînent vite.
	var beat := clampf(2.2 / steps.size(), 0.2, 0.45)
	for step: Array in steps:
		var v: CardView = _views.get(step[0])
		if v and not _hurry:
			_ending_fx(v)
			await _rest(0.2)
		step[1].call()
		Game.changed.emit()
		await _rest(beat)
	await _rest(0.8)


func _rest(time: float) -> void:
	while time > 0.0 and not _hurry:
		await get_tree().process_frame
		time -= get_process_delta_time()


## La carte se soulève dans un éclat doré avant de donner son effet.
func _ending_fx(v: CardView) -> void:
	var at := v.home + v.size * 0.5
	v.z_index = 9
	v.flash(UiKit.GOLD, 0.6, 0.4)
	v.pop(1.35)
	_fx.rune(at, UiKit.GOLD, v.size.x * 2.0, 0.7)
	_fx.ring(at, UiKit.GOLD, v.size.x * 1.3, 0.45)
	_fx.sparks(at, UiKit.GOLD, 16, 300)
	Sfx.play("power", -8.0)
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(v):
		v.z_index = 0


## Doigt perdu en route (appel, retour à l'accueil) : la carte reprend sa place.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _press_view:
		_press_view.z_index = 0
		_press_view.zoom(1.0)
		_press_view.raise(0.0)
		_press_view = null
		_dragging = false
		_set_hover(null)
		_refresh_all()


func _on_choice() -> void:
	Overlays.choice()
