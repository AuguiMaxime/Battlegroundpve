class_name CardView
extends Control
## Affichage d'une carte, à n'importe quelle taille. Les valeurs affichées sont séparées de la
## carte elle-même : pendant un combat, elles suivent les événements rejoués.

const SHADER := preload("res://assets/ui/card.gdshader")
const BASE_W := 130.0

var card: CardInst
var atk := 0
var hp := 0
var max_hp := 0
var shield := false
var reborn := false
var stunned := false
var show_cost := false
var affordable := true
var highlight := Color.TRANSPARENT
## Cible de mise en page, utilisée par les écrans pour animer les déplacements.
var home := Vector2.ZERO

var _art: TextureRect
var _over: Control
var _mat: ShaderMaterial
var _pulse := {"atk": 1.0, "hp": 1.0}
var _move: Tween


static func make(c: CardInst, width: float) -> CardView:
	var v := CardView.new()
	v._build()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.resize_to(width)
	v.bind(c)
	return v


func _build() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.material = _mat
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)


func resize_to(width: float) -> void:
	size = Vector2(width, width * 1.5)
	pivot_offset = size * 0.5
	_art.size = size
	_over.size = size
	_mat.set_shader_parameter("card_size", size)
	_mat.set_shader_parameter("radius", width * 0.08)
	_over.queue_redraw()


func bind(c: CardInst) -> void:
	card = c
	_art.texture = Cards.art(c.id)
	sync()


## Recopie les valeurs de la carte, avec une pulsation sur celles qui ont changé.
func sync() -> void:
	if atk != card.atk and atk > 0:
		pulse("atk")
	if hp != card.hp and hp > 0:
		pulse("hp")
	atk = card.atk
	hp = card.hp
	max_hp = card.max_hp
	shield = card.shield
	reborn = card.reborn
	_mat.set_shader_parameter("shine", 1.0 if card.stars > 1 else 0.0)
	redraw()


func redraw() -> void:
	_mat.set_shader_parameter("gray", 0.75 if show_cost and not affordable else 0.0)
	_over.queue_redraw()


func pulse(stat: String) -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_pulse[stat] = v
		_over.queue_redraw(), 1.55, 1.0, 0.35).set_ease(Tween.EASE_OUT)


func flash(color: Color, strength := 0.75, time := 0.28) -> void:
	_mat.set_shader_parameter("flash_color", color)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("flash", v), strength, 0.0, time)


func pop(amount := 1.18) -> void:
	scale = Vector2.ONE * amount
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func glide(to: Vector2, time := 0.24) -> void:
	home = to
	if _move:
		_move.kill()
	if time <= 0.0 or position.distance_to(to) < 0.5:
		position = to
		rotation = 0.0
		return
	_move = create_tween().set_parallel()
	_move.tween_property(self, "position", to, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move.tween_property(self, "rotation", 0.0, time)


func stop_glide() -> void:
	if _move:
		_move.kill()


func center() -> Vector2:
	return position + size * 0.5


func _text(s: String, center_at: Vector2, fs: int, color: Color, font: Font, width := 0.0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if width > 0.0 and w > width:
		fs = int(fs * width / w)
		w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := center_at.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	var at := Vector2(center_at.x - w * 0.5, y)
	_over.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(fs * 0.3)), Color(0.05, 0.02, 0, 0.95))
	_over.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _draw_over() -> void:
	if card == null:
		return
	var k := size.x / BASE_W
	var w := size.x
	var h := size.y
	var spell := card.is_spell()
	var border := UiKit.NEON
	if spell:
		border = UiKit.SPELL
	elif card.stars > 1:
		border = UiKit.GOLD
	elif Cards.TOKENS.has(card.id):
		border = Color("a33a2a")
	if highlight.a > 0.0:
		border = highlight
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = border
	frame.set_border_width_all(maxi(2, int((4.5 if highlight.a > 0.0 else 3.0) * k)))
	frame.set_corner_radius_all(int(w * 0.08))
	frame.shadow_color = Color(border, 0.3 if card.stars < 2 else 0.5)
	frame.shadow_size = int(5 * k)
	_over.draw_style_box(frame, Rect2(Vector2.ZERO, size))
	if shield:
		var s := StyleBoxFlat.new()
		s.draw_center = false
		s.border_color = Color("9fdcff")
		s.set_border_width_all(maxi(2, int(3.5 * k)))
		s.set_corner_radius_all(int(w * 0.14))
		s.shadow_color = Color(UiKit.ICE, 0.55)
		s.shadow_size = int(8 * k)
		_over.draw_style_box(s, Rect2(-4 * k, -4 * k, w + 8 * k, h + 8 * k))

	_text(card.title(), Vector2(w * 0.5, h - 53 * k), int(15 * k), UiKit.TEXT, UiKit.bold(), w - 12 * k)

	# Niveau de taverne, en haut à gauche
	if not Cards.TOKENS.has(card.id):
		_over.draw_circle(Vector2(17, 17) * k, 13 * k, Color(0.06, 0.03, 0, 0.88), true, -1, true)
		_over.draw_arc(Vector2(17, 17) * k, 13 * k, 0, TAU, 28, border, 1.8 * k, true)
		_text(str(Cards.tier(card.id)), Vector2(17, 17) * k, int(16 * k), UiKit.GOLD, UiKit.bold())
	# Étoiles de fusion
	if card.stars > 1:
		for i in card.stars:
			var x := w * 0.5 + (i - (card.stars - 1) * 0.5) * 17 * k
			UiKit.draw_icon(_over, "star", Vector2(x, h - 71 * k), 9 * k, Color("4a2c00"))
			UiKit.draw_icon(_over, "star", Vector2(x, h - 71 * k), 7.5 * k, UiKit.GOLD)
	if show_cost:
		UiKit.draw_icon(_over, "coin", Vector2(w - 18 * k, 18 * k), 16 * k, UiKit.GOLD)
		_text(str(card.cost), Vector2(w - 18 * k, 18 * k), int(20 * k), Color.WHITE if affordable else UiKit.BAD, UiKit.bold())

	var foot := h - 22 * k
	if spell:
		UiKit.draw_icon(_over, "target" if Cards.needs_target(card.id) else "bolt", Vector2(w * 0.5, foot), 11 * k, UiKit.SPELL)
		return
	_stat(Vector2(22 * k, foot), atk, "atk", k)
	_stat(Vector2(w - 22 * k, foot), hp, "hp", k)
	# Mots-clés entre les deux valeurs
	var icons := []
	for t: String in Cards.tags(card.id):
		match t:
			"cri": icons.append(["bolt", UiKit.GOLD])
			"rale": icons.append(["skull", Color("d8cfc4")])
			"tour": icons.append(["hourglass", UiKit.NEON_BRIGHT])
	if reborn:
		icons.append(["cycle", UiKit.GOOD])
	for i in icons.size():
		var x := w * 0.5 + (i - (icons.size() - 1) * 0.5) * 18 * k
		UiKit.draw_icon(_over, icons[i][0], Vector2(x, foot + 4 * k), 8 * k, icons[i][1])
	if stunned:
		_text("Z z z", Vector2(w * 0.5, h * 0.32), int(26 * k), UiKit.ICE, UiKit.bold())


func _stat(at: Vector2, value: int, stat: String, k: float) -> void:
	var p: float = _pulse[stat]
	var r := 19.0 * k * (1.0 + (p - 1.0) * 0.5)
	var tint := UiKit.ATK if stat == "atk" else UiKit.HP
	_over.draw_circle(at, r, Color(0.05, 0.02, 0, 0.9), true, -1, true)
	_over.draw_circle(at, r * 0.9, Color(tint.darkened(0.55), 0.95), true, -1, true)
	_over.draw_arc(at, r * 0.94, 0, TAU, 32, tint, 2.2 * k, true)
	UiKit.draw_icon(_over, "sword" if stat == "atk" else "heart", at + Vector2(0, -r * 0.95), 7.5 * k, tint)
	var color := Color.WHITE
	if stat == "hp" and value < max_hp:
		color = Color("ff9a8a")
	elif card.stars == 1 and value > int(Cards.row(card.id)[1 if stat == "atk" else 2]) and not Cards.TOKENS.has(card.id):
		color = UiKit.GOOD
	_text(str(maxi(0, value)), at + Vector2(0, 2 * k), int(21 * k * p), color, UiKit.bold(), r * 1.75)
