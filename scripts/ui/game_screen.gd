class_name GameScreen
extends Control
## La taverne : boutique en haut, plateau au milieu, main en bas. Toutes les cartes sont des
## enfants de `_cards` et glissent vers leur place : un achat « vole » de la taverne à la main.

const HOLD_TIME := 0.38
const DRAG_DIST := 14.0
const GAP := 8.0

var _views := {}
var _table: Control
var _cards: Control
var _fx: Fx

var _hearts: HBoxContainer
var _gold: Label
var _level: Label
var _turn: Label
var _bonus: Label
var _up: UiKit.NeonButton
var _refresh: UiKit.NeonButton
var _freeze: UiKit.NeonButton
var _fight: UiKit.NeonButton
var _power: UiKit.NeonButton
var _hero_art: TextureRect
var _wave: Label
var _preview: Control
var _hint: Label

var _margin := Vector2.ZERO
var _press_view: CardView
var _press_pos := Vector2.ZERO
var _press_time := 0.0
var _dragging := false
var _drag_offset := Vector2.ZERO
var _drag_pos := Vector2.ZERO
var _hover: CardView
var _targeting: CardInst
var _first := true
var _leaving := false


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
	_fx = Fx.new()
	_full(_fx)
	Game.changed.connect(_refresh_all)
	Game.fx.connect(_on_fx)
	Game.choice_needed.connect(_on_choice)
	resized.connect(_refresh_all)
	_refresh_all.call_deferred()
	if not Game.choices.is_empty():
		Overlays.choice.call_deferred()
	elif not Profile.seen_help:
		Overlays.help.call_deferred()


func _full(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# --- Construction ---------------------------------------------------------------------------

func _build_top() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 18 + _margin.x
	bar.offset_right = -18 - _margin.y
	bar.offset_top = 7
	bar.offset_bottom = 57
	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override("separation", 1)
	for i in Game.START_HP:
		_hearts.add_child(UiKit.Icon.make("heart", 27, UiKit.HP))
	bar.add_child(_hearts)
	_turn = UiKit.label("", 22, UiKit.TEXT, true)
	bar.add_child(_turn)
	bar.add_child(_spacer())
	_level = UiKit.label("", 22, UiKit.NEON_BRIGHT, true)
	bar.add_child(_level)
	_up = UiKit.NeonButton.make("Améliorer", "up", 19)
	_up.pressed.connect(func() -> void: Game.upgrade())
	bar.add_child(_up)
	_refresh = UiKit.NeonButton.make("Relancer", "refresh", 19)
	_refresh.price(1)
	_refresh.pressed.connect(func() -> void: Game.refresh())
	bar.add_child(_refresh)
	_freeze = UiKit.NeonButton.make("Dégeler", "snow", 19)
	_freeze.pressed.connect(func() -> void: Game.toggle_freeze())
	bar.add_child(_freeze)
	bar.add_child(_spacer())
	bar.add_child(UiKit.Icon.make("coin", 36, UiKit.GOLD))
	_gold = UiKit.label("", 30, UiKit.GOLD, true)
	bar.add_child(_gold)
	var gear := UiKit.NeonButton.make("", "gear", 19)
	gear.pressed.connect(Overlays.pause)
	bar.add_child(gear)


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _build_side() -> void:
	_wave = UiKit.label("", 17, UiKit.MUTED, true)
	_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_wave)
	_preview = Control.new()
	_preview.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_show_wave())
	add_child(_preview)
	_fight = UiKit.NeonButton.make("Combat", "sword", 25, Vector2(168, 70))
	_fight.add_theme_stylebox_override("normal", UiKit.box(Color("8a2a00"), UiKit.GOLD, 3, 14, 14))
	_fight.add_theme_stylebox_override("hover", UiKit.box(Color("b03a05"), UiKit.GOLD, 3, 14, 14))
	_fight.pressed.connect(_start_fight)
	add_child(_fight)
	_hero_art = TextureRect.new()
	_hero_art.texture = Heroes.art(Game.hero)
	_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_art.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CardView.SHADER
	_hero_art.material = mat
	add_child(_hero_art)
	_power = UiKit.NeonButton.make("", "bolt", 18, Vector2(96, 60))
	_power.price(Heroes.LIST[Game.hero]["cost"])
	_power.pressed.connect(func() -> void: Game.use_power())
	_power.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			_show_hero())
	add_child(_power)
	var info := UiKit.NeonButton.make("", "help", 16, Vector2(96, 44))
	info.name = "HeroInfo"
	info.pressed.connect(_show_hero)
	add_child(info)
	_bonus = UiKit.label("", 15, UiKit.SPELL, true)
	add_child(_bonus)
	_hint = UiKit.label("", 18, UiKit.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func _show_hero() -> void:
	var h: Dictionary = Heroes.LIST[Game.hero]
	var pv := Overlays._panel(10)
	pv[1].add_child(UiKit.label(h["name"], 32, UiKit.GOLD, true))
	pv[1].add_child(UiKit.label("%s · %d or · une fois par tour" % [h["power"], h["cost"]], 18, UiKit.NEON_BRIGHT))
	pv[1].add_child(UiKit.paragraph(Game.power_text(), 460, 21))
	Main.I.open(pv[0])


func _show_wave() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.title(Waves.wave_name(Game.turn), 44, UiKit.BAD if Waves.is_boss(Game.turn) else UiKit.NEON_BRIGHT))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for c in Game.enemy_team():
		var col := VBoxContainer.new()
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(150, 230)
		holder.add_child(CardView.make(c, 150))
		col.add_child(holder)
		var d := UiKit.paragraph(Cards.describe(c.id), 150, 15, UiKit.MUTED)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(d)
		row.add_child(col)
	Main.I.open(v)


# --- Mise en page ---------------------------------------------------------------------------

func _card_w() -> float:
	# Le deuxième terme évite que la taverne déborde sur les écrans presque carrés (tablettes).
	return minf((size.y - 64.0) * 0.28 / 1.5, (size.x - 36.0 - _margin.x - _margin.y - GAP * 7) / 8.0)


func _board_w() -> float:
	return minf((size.y - 64.0) * 0.295 / 1.5, (_play_right() - _play_left() - GAP * 6) / 7.0)


func _shop_y() -> float:
	return 74.0


func _board_y() -> float:
	return _shop_y() + _card_w() * 1.5 + (size.y - 64.0) * 0.034


func _hand_y() -> float:
	return size.y - _card_w() * 1.5 - 10.0


func _play_left() -> float:
	return 18.0 + _margin.x


func _play_right() -> float:
	return size.x - 196.0 - _margin.y


func _slot_pos(i: int) -> Vector2:
	var w := _board_w()
	var total := w * 7 + GAP * 6
	return Vector2((_play_left() + _play_right() - total) * 0.5 + i * (w + GAP), _board_y())


func _slot_at(p: Vector2) -> int:
	var w := _board_w()
	return clampi(int((p.x - _slot_pos(0).x + GAP * 0.5) / (w + GAP)), 0, 6)


func _refresh_all() -> void:
	if not is_inside_tree() or _leaving:
		return
	for i in _hearts.get_child_count():
		(_hearts.get_child(i) as UiKit.Icon).tint = UiKit.HP if i < Game.hp else Color("3a1a12")
	_turn.text = "Tour %d%s" % [Game.turn, " / %d" % Waves.FINAL_TURN if Game.turn <= Waves.FINAL_TURN else ""]
	_level.text = "Taverne %d" % Game.level
	_gold.text = "%d" % Game.gold
	_up.visible = Game.level < Game.MAX_LEVEL
	_up.price(Game.upgrade_cost)
	_up.enable(Game.can_upgrade())
	_refresh.enable(Game.can_refresh())
	_freeze.caption("Dégeler" if Game.frozen else "Geler")
	_freeze.icon_node.tint = UiKit.ICE if Game.frozen else UiKit.NEON_BRIGHT
	_power.enable(Game.can_power())
	_bonus.text = "Sorts +%d/+%d" % [Game.spell_atk, Game.spell_hp] if Game.spell_atk + Game.spell_hp > 0 else ""
	_layout_side()
	_layout_cards()
	_update_hint()
	_table.queue_redraw()
	_first = false


func _layout_side() -> void:
	var x := size.x - 182.0 - _margin.y
	var by := _board_y()
	_wave.position = Vector2(x, by - 4)
	_wave.size = Vector2(168, 46)
	_wave.text = Waves.wave_name(Game.turn)
	_wave.add_theme_color_override("font_color", UiKit.BAD if Waves.is_boss(Game.turn) else UiKit.MUTED)
	_preview.position = Vector2(x, by + 44)
	_preview.size = Vector2(168, 66)
	for c in _preview.get_children():
		c.queue_free()
	var team := Game.enemy_team()
	var w := 42.0
	var step := minf(w + 4, (168 - w) / maxf(1, team.size() - 1))
	for i in team.size():
		var t := TextureRect.new()
		t.texture = Cards.art(team[i].id)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(w, w * 1.5)
		t.position.x = (168 - w - step * (team.size() - 1)) * 0.5 + i * step
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = CardView.SHADER
		mat.set_shader_parameter("card_size", t.size)
		mat.set_shader_parameter("radius", 6.0)
		mat.set_shader_parameter("fade_bottom", 0.0)
		t.material = mat
		_preview.add_child(t)
	_fight.position = Vector2(x, by + 122)
	_fight.size = Vector2(168, 70)
	var hh := _card_w() * 1.5
	var hy := _hand_y()
	_hero_art.position = Vector2(_play_left(), hy)
	_hero_art.size = Vector2(hh / 1.5, hh)
	(_hero_art.material as ShaderMaterial).set_shader_parameter("card_size", _hero_art.size)
	(_hero_art.material as ShaderMaterial).set_shader_parameter("fade_bottom", 0.4)
	var px := _play_left() + hh / 1.5 + 8
	_power.position = Vector2(px, hy + 6)
	_power.size = Vector2(96, 60)
	var info: Control = get_node("HeroInfo")
	info.position = Vector2(px, hy + 74)
	info.size = Vector2(96, 44)
	_bonus.position = Vector2(px, hy + hh - 40)
	_hint.position = Vector2(_play_left(), _board_y() + _board_w() * 1.5 + 4)
	_hint.size = Vector2(_play_right() - _play_left(), 26)


func _update_hint() -> void:
	if _targeting:
		_hint.text = "%s : touchez un serviteur du plateau, ou ailleurs pour annuler" % _targeting.title()
		_hint.add_theme_color_override("font_color", UiKit.SPELL)
		return
	_hint.add_theme_color_override("font_color", UiKit.MUTED)
	if Game.minions_on_board().is_empty():
		_hint.text = "Posez un serviteur ici pour combattre" if not Game.hand.is_empty() else "Touchez une carte de la taverne pour l'acheter"
	else:
		_hint.text = ""


func _layout_cards() -> void:
	var seen := {}
	var cw := _card_w()
	var stock: Array = Game.shop.duplicate()
	stock.append(Game.shop_spell)
	var total := stock.size() * (cw + GAP) - GAP
	var x0 := (size.x - total) * 0.5
	for i in stock.size():
		var c: CardInst = stock[i]
		if c == null:
			continue
		var v := _view(c, Vector2(x0 + i * (cw + GAP), _shop_y()), cw, seen, Vector2(0, -cw * 1.6))
		v.show_cost = true
		v.affordable = Game.gold >= c.cost
		v.sync()
	for i in Game.BOARD:
		var c: CardInst = Game.board[i]
		if c:
			_view(c, _slot_pos(i), _board_w(), seen)
	var left := _play_left() + cw + 118
	var right := size.x - 18.0 - _margin.y
	var n := Game.hand.size()
	var step := minf(cw + GAP, (right - left - cw) / maxf(1, n - 1))
	var start := left + maxf(0.0, (right - left - cw - step * (n - 1)) * 0.5)
	for i in n:
		_view(Game.hand[i], Vector2(start + i * step, _hand_y()), cw, seen)
	for uid: int in _views.keys():
		if not seen.has(uid):
			_vanish(_views[uid])
			_views.erase(uid)


func _view(c: CardInst, at: Vector2, width: float, seen: Dictionary, from := Vector2.ZERO) -> CardView:
	seen[c.uid] = true
	var v: CardView = _views.get(c.uid)
	if v == null:
		v = CardView.make(c, width)
		_cards.add_child(v)
		_views[c.uid] = v
		v.position = at + from
		v.modulate.a = 0.0
		v.create_tween().tween_property(v, "modulate:a", 1.0, 0.18)
		if from == Vector2.ZERO and not _first:
			v.pop(1.25)
	elif absf(v.size.x - width) > 0.5:
		v.resize_to(width)
	v.show_cost = false
	v.highlight = UiKit.SPELL if _targeting and c in Game.board else Color.TRANSPARENT
	if v.card != c:
		v.bind(c)
	else:
		v.sync()
	_cards.move_child(v, -1)
	if v == _press_view and _dragging:
		v.home = at
	else:
		v.glide(at, 0.0 if _first and from == Vector2.ZERO else 0.26)
	return v


func _vanish(v: CardView) -> void:
	if v == _press_view:
		_press_view = null
		_dragging = false
	if v == _hover:
		_hover = null
	v.stop_glide()
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 0.0, 0.16)
	tw.tween_property(v, "scale", Vector2.ONE * 0.8, 0.16)
	tw.chain().tween_callback(v.queue_free)


func _draw_table() -> void:
	var t := _table
	t.draw_rect(Rect2(0, 0, size.x, 64), Color(0.04, 0.016, 0, 0.88))
	t.draw_rect(Rect2(0, 63, size.x, 2), UiKit.NEON)
	var shop_h := _board_y() - 70
	t.draw_rect(Rect2(0, 65, size.x, shop_h), Color(0.05, 0.02, 0, 0.6))
	if Game.frozen:
		t.draw_rect(Rect2(0, 65, size.x, shop_h), Color(UiKit.ICE, 0.17))
	t.draw_rect(Rect2(0, 65 + shop_h, size.x, 2), Color(UiKit.NEON, 0.4))
	t.draw_rect(Rect2(0, _hand_y() - 12, size.x, size.y), Color(0.04, 0.016, 0, 0.8))
	t.draw_rect(Rect2(0, _hand_y() - 12, size.x, 2), UiKit.NEON)
	var drag_card: CardInst = _press_view.card if _dragging and _press_view else null
	var zone := _zone(_drag_pos) if drag_card else ""
	var hot := _slot_at(_drag_pos) if zone == "board" and not drag_card.is_spell() else -1
	for i in Game.BOARD:
		var r := Rect2(_slot_pos(i), Vector2(_board_w(), _board_w() * 1.5))
		var empty: bool = Game.board[i] == null
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.02, 0, 0.55) if i != hot else Color(UiKit.NEON, 0.25)
		sb.border_color = UiKit.GOLD if i == hot else Color(UiKit.NEON, 0.28)
		sb.set_border_width_all(3 if i == hot else 2)
		sb.set_corner_radius_all(11)
		if empty or i == hot:
			t.draw_style_box(sb, r)
	if drag_card and not _in_shop(drag_card):
		var on := zone == "shop"
		t.draw_rect(Rect2(0, 65, size.x, shop_h), Color(UiKit.GOLD if on else UiKit.NEON, 0.22 if on else 0.1))


func _zone(p: Vector2) -> String:
	if p.y < _board_y() - 12:
		return "shop"
	return "board" if p.y < _hand_y() - 12 else "hand"


func _in_shop(c: CardInst) -> bool:
	return c == Game.shop_spell or c in Game.shop


# --- Gestes ---------------------------------------------------------------------------------

func _pick(p: Vector2) -> CardView:
	for i in range(_cards.get_child_count() - 1, -1, -1):
		var v: CardView = _cards.get_child(i)
		if _views.get(v.card.uid) == v and Rect2(v.home, v.size).has_point(p):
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
				if _press_view == null and _targeting:
					_set_targeting(null)
			else:
				_release(e.position)
	elif e is InputEventMouseMotion:
		if _press_view:
			if not _dragging and e.position.distance_to(_press_pos) > DRAG_DIST:
				_begin_drag()
			if _dragging:
				_drag_pos = e.position
				_press_view.position = e.position - _drag_offset
				_press_view.rotation = lerpf(_press_view.rotation, clampf(e.relative.x * 0.012, -0.2, 0.2), 0.35)
				_mark_spell_target()
				_table.queue_redraw()
		else:
			_set_hover(_pick(e.position))


func _process(delta: float) -> void:
	if _press_view and not _dragging:
		_press_time += delta
		if _press_time >= HOLD_TIME:
			var c := _press_view.card
			_press_view = null
			Sfx.vibrate(15)
			_details(c)


func _set_hover(v: CardView) -> void:
	if v == _hover:
		return
	if _hover and is_instance_valid(_hover):
		_hover.z_index = 0
		_hover.create_tween().tween_property(_hover, "scale", Vector2.ONE, 0.1)
	_hover = v
	if v and not OS.has_feature("mobile"):
		v.z_index = 1
		v.create_tween().tween_property(v, "scale", Vector2.ONE * 1.05, 0.1)


func _begin_drag() -> void:
	_dragging = true
	_set_targeting(null)
	_set_hover(null)
	_press_view.stop_glide()
	_press_view.z_index = 5
	_press_view.scale = Vector2.ONE * 1.08
	_drag_offset = _press_pos - _press_view.position
	if not _in_shop(_press_view.card):
		_hint.text = "Glissez vers la taverne pour vendre (+%d or)" % Game.sell_value()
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
		v.create_tween().tween_property(v, "scale", Vector2.ONE, 0.12)
		_drop(v.card, p)
		_refresh_all()
	else:
		_tap(v.card)


func _drop(c: CardInst, p: Vector2) -> void:
	var zone := _zone(p)
	if _in_shop(c):
		if zone != "shop" and Game.buy(c) and zone == "board" and c in Game.hand:
			# Achat glissé directement sur le plateau.
			if not c.is_spell():
				Game.play_minion(c, _slot_at(p))
			elif Cards.needs_target(c.id) and Game.board[_slot_at(p)] != null:
				Game.cast(c, Game.board[_slot_at(p)])
		return
	if zone == "shop":
		if c.is_spell() and not Cards.needs_target(c.id):
			Game.cast(c)
		else:
			_sell(c)
	elif c in Game.board:
		if zone == "board":
			Game.move(c, _slot_at(p))
	elif zone == "board":
		if c.is_spell():
			Game.cast(c, Game.board[_slot_at(p)])
		else:
			Game.play_minion(c, _slot_at(p))


func _tap(c: CardInst) -> void:
	if _targeting:
		var spell := _targeting
		_set_targeting(null)
		if c in Game.board:
			Game.cast(spell, c)
		return
	if _in_shop(c):
		Game.buy(c)
	elif c in Game.board:
		Sfx.play("click")
		_details(c)
	elif not c.is_spell():
		Game.play_minion(c)
	elif Cards.needs_target(c.id):
		if Game.minions_on_board().is_empty():
			Game.toast.emit("Aucun serviteur à cibler", false)
		else:
			Sfx.play("click")
			_set_targeting(c)
	else:
		Game.cast(c)


func _sell(c: CardInst) -> void:
	var v: CardView = _views.get(c.uid)
	if v and Game.sell(c):
		_fx.burst(v.center(), UiKit.GOLD, 22)
		_fx.number(v.center(), "+%d" % Game.sell_value(), UiKit.GOLD, 44)


func _set_targeting(c: CardInst) -> void:
	_targeting = c
	for v: CardView in _views.values():
		v.highlight = UiKit.SPELL if c and v.card in Game.board else Color.TRANSPARENT
		v.redraw()
	_update_hint()


func _mark_spell_target() -> void:
	var c := _press_view.card
	if not Cards.needs_target(c.id):
		return
	var on: CardInst = Game.board[_slot_at(_drag_pos)] if _zone(_drag_pos) == "board" else null
	for b in Game.minions_on_board():
		var v: CardView = _views.get(b.uid)
		if v:
			v.highlight = UiKit.GOLD if b == on else UiKit.SPELL
			v.redraw()


func _details(c: CardInst) -> void:
	_set_targeting(null)
	var actions := []
	if _in_shop(c):
		actions.append(["Acheter", "", c.cost, func() -> void: Game.buy(c)])
	else:
		if c in Game.hand:
			actions.append(["Utiliser" if c.is_spell() else "Poser", "", -1, func() -> void: _tap(c)])
		actions.append(["Vendre +%d" % Game.sell_value(), "coin", -1, func() -> void: _sell(c)])
	Overlays.card_info(c, actions)


# --- Effets et combat -----------------------------------------------------------------------

func _on_fx(uid: int, kind: String) -> void:
	# La vue n'existe parfois qu'après le signal `changed`.
	await get_tree().process_frame
	var v: CardView = _views.get(uid)
	if v == null or not is_instance_valid(v):
		return
	match kind:
		"buff":
			v.flash(UiKit.GOOD, 0.45)
			_fx.burst(v.center(), UiKit.GOOD, 12, 160)
			Sfx.play("buff", -6.0)
		"fusion":
			v.flash(UiKit.GOLD, 0.95, 0.5)
			v.pop(1.4)
			_fx.ring(v.home + v.size * 0.5, UiKit.GOLD, 200)
			_fx.burst(v.home + v.size * 0.5, UiKit.GOLD, 46, 420, 0.8)
			Sfx.vibrate(40)
		"play":
			v.flash(UiKit.NEON, 0.4)
			_fx.burst(v.home + v.size * Vector2(0.5, 0.95), UiKit.NEON, 12, 170)


func _start_fight() -> void:
	if Game.minions_on_board().is_empty():
		Overlays.confirm("Votre plateau est vide : vous allez perdre un cœur.", "Combattre quand même", _go_fight)
	else:
		_go_fight()


func _go_fight() -> void:
	if _leaving:
		return
	_leaving = true
	Game.save()
	Main.I.go("combat")


func _on_choice() -> void:
	Overlays.choice()
