class_name Guide
extends Control
## Le tutoriel : deux tours guidés. L'écran s'assombrit sauf la zone à toucher, une bulle explique
## et une main montre le geste. Seule la zone éclairée réagit.

var _game: GameScreen
var _steps: Array = []
var _at := -1
var _hole := Rect2()
var _time := 0.0
var _seen_overlay := false
var _bubble: PanelContainer
var _text: Label
var _next: UiKit.NeonButton


static func start() -> void:
	Profile.seen_help = true
	Profile.save_file()
	Game.new_run("raph", "tuto")
	Main.I.go("game")


func _init(screen: GameScreen) -> void:
	_game = screen
	z_index = 45


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0
	_bubble = PanelContainer.new()
	_bubble.add_theme_stylebox_override("panel", UiKit.skin("panel", 40, 26, Color.WHITE, 0.8))
	add_child(_bubble)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_bubble.add_child(row)
	var face := Control.new()
	face.custom_minimum_size = Vector2(92, 92)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.draw.connect(func() -> void: UiKit.draw_face(face, Heroes.art(Game.hero), Vector2(46, 46), 42, UiKit.GOLD))
	row.add_child(face)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	row.add_child(col)
	_text = UiKit.paragraph("", 430, 21)
	col.add_child(_text)
	_next = UiKit.NeonButton.make("Suivant", "play", 19, Vector2(170, 52)).paint("green")
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.pressed.connect(_advance)
	col.add_child(_next)
	var quit := UiKit.NeonButton.make("Quitter le tuto", "close", 16, Vector2(170, 46)).paint("gray")
	add_child(quit)
	quit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	quit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	quit.offset_right = -14
	quit.offset_bottom = -10
	quit.pressed.connect(func() -> void: Main.I.go("menu"))
	# Le pouvoir n'apparaît qu'au moment où on l'explique.
	_game._power.visible = false
	_steps = _first_turn() if Game.turn == 1 else _second_turn()
	await get_tree().create_timer(1.1).timeout
	_advance()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


# --- Étapes : [texte, zone éclairée, condition (vide : bouton Suivant), départ et arrivée de la main]

func _first_turn() -> Array:
	var none := Callable()
	return [
		["Bienvenue ! À chaque tour, vous recrutez des créatures, puis elles se battent toutes seules.", func() -> Rect2: return Rect2(), none],
		["Voici l'étal. Touchez Champi pour l'acheter. Son prix est sur l'étiquette : 3 or.", _card_rect.bind(func() -> CardInst: return Game.shop[0]),
			func() -> bool: return not Game.hand.is_empty()],
		["Votre carte est dans votre main. Glissez-la sur une case du plateau.", _drag_rect, func() -> bool: return not Game.minions_on_board().is_empty(), true],
		["Maintenez le doigt sur une carte pour lire sa description. Touchez à côté pour refermer.", _card_rect.bind(func() -> CardInst: return _mine()),
			func() -> bool: return _seen_overlay],
		["Ici, vous voyez l'ennemi qui vous attend. Le rouge en bas d'une carte, ce sont ses points de vie. L'orange, son attaque.",
			func() -> Rect2: return _of(_game._wave_panel), none],
		["Vous êtes prêt. Lancez le combat !", func() -> Rect2: return _of(_game._fight), func() -> bool: return _game._leaving],
	]


func _second_turn() -> Array:
	var none := Callable()
	return [
		["Vous gagnez de l'or à chaque tour. Cette fois, je vous en donne 10.", func() -> Rect2: return _of(_game._gold.get_parent().get_parent()), none],
		["Trois cartes identiques fusionnent en une carte dorée bien plus forte. Achetez les deux Champis !",
			func() -> Rect2: return _shop_rect("champi"), func() -> bool: return _golden() != null],
		["Magnifique ! Une fusion rapporte aussi 3 or. Posez votre carte dorée sur le plateau.", _drag_rect,
			func() -> bool: return _golden() != null and _golden() in Game.board, true],
		["Améliorez la taverne pour y trouver des créatures plus puissantes.", func() -> Rect2: return _of(_game._up), func() -> bool: return Game.level > 1],
		["Relancer change les cartes de l'étal pour 1 or. Geler les garde pour le tour suivant.",
			func() -> Rect2: return _of(_game._refresh).merge(_of(_game._freeze)), none],
		["Chaque héros a un pouvoir. Celui de Raph agit tout seul : à chaque tour, il renforce un de vos serviteurs. Et pour vendre une carte, glissez-la vers l'étal.",
			func() -> Rect2: return _of(_game._power).merge(_of(_game._hero_card)), none],
		["À vous de jouer. Écrasez-les !", func() -> Rect2: return _of(_game._fight), func() -> bool: return _game._leaving],
	]


func _mine() -> CardInst:
	var m := Game.minions_on_board()
	return m[0] if not m.is_empty() else null


func _golden() -> CardInst:
	for c: CardInst in Game.minions_on_board() + Game.hand:
		if c.stars > 1:
			return c
	return null


func _of(c: Control) -> Rect2:
	return Rect2(c.global_position - global_position, c.size).grow(8)


func _card_rect(get_card: Callable) -> Rect2:
	var c: CardInst = get_card.call()
	var v: CardView = _game._views.get(c.uid) if c else null
	return Rect2(v.home, v.size).grow(10) if v else Rect2()


func _shop_rect(id: String) -> Rect2:
	var r := Rect2()
	for c: CardInst in Game.shop:
		var v: CardView = _game._views.get(c.uid) if c and c.id == id else null
		if v:
			r = Rect2(v.home, v.size).grow(10) if r.size == Vector2.ZERO else r.merge(Rect2(v.home, v.size).grow(10))
	return r


## Le plateau et la main, sans les boutons des côtés.
func _drag_rect() -> Rect2:
	var y := _game._board_y() - 10
	var x := _game._play_left() - 4
	return Rect2(x, y, _game._play_right() + 8 - x, size.y - y)


# --- Déroulement ----------------------------------------------------------------------------

func _advance() -> void:
	_at += 1
	_seen_overlay = false
	if _at >= _steps.size():
		queue_free()
		return
	_text.text = _steps[_at][0]
	_game._power.visible = Game.turn > 1 and _at >= 5
	_next.visible = not (_steps[_at][2] as Callable).is_valid()
	_bubble.reset_size()
	_bubble.pivot_offset = _bubble.size * 0.5
	_bubble.scale = Vector2.ONE * 0.85
	_bubble.create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _at > 0:
		Sfx.play("power", -10.0, 1.3)


func _process(delta: float) -> void:
	_time += delta
	if _at < 0 or _at >= _steps.size():
		return
	var covered := Main.I._top() != null
	visible = not covered
	if covered:
		_seen_overlay = true
		return
	var step: Array = _steps[_at]
	var done: Callable = step[2]
	if done.is_valid() and done.call():
		_advance()
		return
	_hole = step[1].call()
	_place_bubble()
	queue_redraw()


func _place_bubble() -> void:
	var s := _bubble.size
	var at := (size - s) * 0.5
	if _hole.size != Vector2.ZERO:
		at.x = clampf(_hole.get_center().x - s.x * 0.5, 14, size.x - s.x - 14)
		if _hole.end.y + s.y + 20 < size.y:
			at.y = _hole.end.y + 16
		elif _hole.position.y - s.y - 16 > 0:
			at.y = _hole.position.y - s.y - 16
		else:
			at.y = 8
	_bubble.position = at


func _has_point(p: Vector2) -> bool:
	if _at < 0 or _at >= _steps.size():
		return true
	var interactive: bool = (_steps[_at][2] as Callable).is_valid()
	return not (interactive and _hole.has_point(p))


func _draw() -> void:
	if _at < 0:
		return
	var dark := Color(0.02, 0.008, 0, 0.74)
	if _hole.size == Vector2.ZERO:
		draw_rect(Rect2(Vector2.ZERO, size), dark)
		return
	var h := _hole.intersection(Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(0, 0, size.x, h.position.y), dark)
	draw_rect(Rect2(0, h.end.y, size.x, size.y - h.end.y), dark)
	draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), dark)
	draw_rect(Rect2(h.end.x, h.position.y, size.x - h.end.x, h.size.y), dark)
	var glow := StyleBoxFlat.new()
	glow.draw_center = false
	glow.border_color = Color(UiKit.GOLD, 0.7 + 0.3 * sin(_time * 5.0))
	glow.set_border_width_all(4)
	glow.set_corner_radius_all(12)
	draw_style_box(glow, h)
	if not (_steps[_at][2] as Callable).is_valid():
		return
	# La main : elle tape sur la zone, ou montre le glisser de la main vers le plateau.
	var at := h.get_center()
	var press := 0.5 + 0.5 * sin(_time * 5.0)
	if _steps[_at].size() > 3 and not Game.hand.is_empty():
		var v: CardView = _game._views.get(Game.hand[-1].uid)
		if v:
			var k := fmod(_time * 0.6, 1.0)
			at = (v.home + v.size * 0.5).lerp(_game._slot_pos(3) + Vector2(_game._board_w(), _game._board_w() * 1.5) * 0.5, smoothstep(0.15, 0.8, k))
			press = 1.0 if k > 0.1 and k < 0.85 else 0.0
	draw_arc(at, 20 + 20 * press, 0, TAU, 32, Color(1, 1, 1, 0.75 * (1.0 - press * 0.6)), 4.0, true)
	UiKit.draw_icon(self, "touch", at + Vector2(10, 26 - 8 * press) + Vector2(2, 3), 30, Color(0, 0, 0, 0.6))
	UiKit.draw_icon(self, "touch", at + Vector2(10, 26 - 8 * press), 30, Color.WHITE)
