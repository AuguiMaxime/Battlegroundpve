class_name CardView
extends Control
## Une carte à jouer en relief : ombre, tranche de papier, illustration, cadre de métal et gemmes.
## Les valeurs affichées sont séparées de la carte elle-même : pendant un combat, elles suivent
## les événements rejoués.

const SHADER := preload("res://assets/ui/card.gdshader")
const GLASS := preload("res://assets/ui/glass.gdshader")
const BASE_W := 130.0

var card: CardInst
var atk := 0
var hp := 0
var max_hp := 0
var shields := 0
var shield: bool:
	get: return shields > 0
	set(v): shields = maxi(shields, 1) if v else 0
var lives := 0
var reborn: bool:
	get: return lives > 0
	set(v): lives = maxi(lives, 1) if v else 0
var stunned := false
var show_cost := false
var affordable := true
var highlight := Color.TRANSPARENT
## Carte de l'étal gelée : couche de givre par-dessus l'illustration.
var frozen := false
## Place et inclinaison de repos, utilisées par les écrans pour animer les déplacements.
var home := Vector2.ZERO
var home_rot := 0.0
## Hauteur au-dessus de la table (0 = posée) : éloigne et agrandit l'ombre.
var lift := 0.0:
	set(v):
		lift = v
		_place_shadow()

var _shadow: TextureRect
var _under: Control
var _art: TextureRect
var _frame: TextureRect
var _back: TextureRect
var _over: Control
## Plaque de verre doré du Bouclier, créée au premier Bouclier. Un seul matériau pour toutes.
var _glass: ColorRect
static var _glass_mat: ShaderMaterial
## Un seul shader par carte, posé seulement quand un effet l'exige : sans lui, les cartes se
## dessinent groupées, ce qui compte sur téléphone.
var _mat: ShaderMaterial
var _flash := 0.0
var _pulse := {"atk": 1.0, "hp": 1.0, "count": 1.0}
var _count := Vector2i.ZERO
var _move: Tween
var _pop: Tween
## Retournement à part : un zoom ou un rebond ne doit jamais l'interrompre (carte restée de dos).
var _flip: Tween


static func make(c: CardInst, width: float) -> CardView:
	var v := CardView.new()
	v._build()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.resize_to(width)
	v.bind(c)
	return v


func _picture(texture: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _layer(draw_func: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(draw_func)
	add_child(c)
	return c


func _build() -> void:
	_shadow = _picture(UiKit.tex("card_shadow"))
	_under = _layer(_draw_under)
	_art = _picture(null)
	_frame = _picture(null)
	_over = _layer(_draw_over)
	_back = _picture(UiKit.tex("card_back"))
	_back.visible = false


func resize_to(width: float) -> void:
	size = Vector2(width, width * 1.5)
	pivot_offset = size * 0.5
	for c: Control in [_under, _frame, _over, _back]:
		c.size = size
	_art.position = size * Vector2(0.075, 0.05)
	_art.size = size * Vector2(0.85, 0.9)
	if _mat:
		_mat.set_shader_parameter("card_size", size)
	_place_glass()
	_place_shadow()
	_redraw_layers()


func _place_shadow() -> void:
	var grow := 1.22 + lift * 0.12
	_shadow.size = size * grow
	_shadow.position = (size - _shadow.size) * 0.5 + Vector2(size.x * (0.02 + lift * 0.1), size.x * (0.07 + lift * 0.3))
	_shadow.modulate.a = 1.0 - lift * 0.35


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
	if _count != card.count and _count.y > 0:
		pulse("count")
	_count = card.count
	atk = card.atk
	hp = card.hp
	max_hp = card.max_hp
	shields = card.shields
	lives = card.lives + card.temp_lives
	var style := "minion"
	if card.is_spell():
		style = "spell"
	elif card.foe or Cards.is_token(card.id):
		style = "enemy"
	_frame.texture = UiKit.tex("frame_" + style)
	redraw()


func redraw() -> void:
	_update_material()
	_update_glass()
	_redraw_layers()


func _update_material() -> void:
	var gray := 0.6 if show_cost and not affordable else 0.0
	if _flash <= 0.0 and gray == 0.0:
		_art.material = null
		_frame.material = null
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("fade_bottom", 0.0)
		_mat.set_shader_parameter("radius", 0.5)
		_mat.set_shader_parameter("card_size", size)
	_mat.set_shader_parameter("gray", gray)
	_mat.set_shader_parameter("flash", _flash)
	_art.material = _mat
	_frame.material = _mat


func _update_glass() -> void:
	if shield and _glass == null:
		if _glass_mat == null:
			_glass_mat = ShaderMaterial.new()
			_glass_mat.shader = GLASS
		_glass = ColorRect.new()
		_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glass.material = _glass_mat
		_glass.color = Color(fmod(card.uid * 0.37, 1.0), 1, 1)
		add_child(_glass)
		# Sur l'illustration et le cadre, sous les textes et les nombres.
		move_child(_glass, _over.get_index())
		_place_glass()
	if _glass:
		_glass.visible = shield


func _place_glass() -> void:
	if _glass:
		var grow := size.x * 0.025
		_glass.position = -Vector2(grow, grow)
		_glass.size = size + Vector2(grow, grow) * 2.0


func _redraw_layers() -> void:
	_under.queue_redraw()
	_over.queue_redraw()


# --- Animations -----------------------------------------------------------------------------

func pulse(stat: String) -> void:
	if not is_inside_tree():
		return
	create_tween().tween_method(func(v: float) -> void:
		_pulse[stat] = v
		_over.queue_redraw(), 1.7, 1.0, 0.4).set_ease(Tween.EASE_OUT)


func flash(color: Color, strength := 0.75, time := 0.28) -> void:
	_flash = strength
	_update_material()
	_mat.set_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float) -> void:
		_flash = v
		_update_material(), strength, 0.0, time)


func pop(amount := 1.18) -> void:
	_end_flip()
	if _pop:
		_pop.kill()
	scale = Vector2.ONE * amount
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func zoom(to: float, time := 0.12) -> void:
	_end_flip()
	if _pop:
		_pop.kill()
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE * to, time).set_ease(Tween.EASE_OUT)


## Un retournement en cours se termine tout de suite : la carte montre sa face.
func _end_flip() -> void:
	if _flip and _flip.is_valid():
		_flip.kill()
	_flip = null
	show_front()


func raise(to: float, time := 0.14) -> void:
	create_tween().tween_property(self, "lift", to, time)


## La carte arrive de dos puis se retourne.
func flip_in(delay := 0.0) -> void:
	_back.visible = true
	_over.visible = false
	if _pop:
		_pop.kill()
	if _flip:
		_flip.kill()
	_flip = create_tween()
	_flip.tween_interval(delay + 0.12)
	_flip.tween_property(self, "scale", Vector2(0.02, 1.08), 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_flip.tween_callback(show_front)
	_flip.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_front() -> void:
	if not _back.visible:
		return
	_back.visible = false
	_over.visible = true
	Sfx.play("place", -12.0, 1.5)


func glide(to: Vector2, time := 0.24, rot := 0.0, delay := 0.0) -> void:
	home = to
	home_rot = rot
	stop_glide()
	if time <= 0.0 or (position.distance_to(to) < 0.5 and absf(rotation - rot) < 0.005):
		position = to
		rotation = rot
		return
	_move = create_tween().set_parallel()
	_move.tween_property(self, "position", to, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(delay)
	_move.tween_property(self, "rotation", rot, time).set_delay(delay)


func stop_glide() -> void:
	if _move:
		_move.kill()


func gliding() -> bool:
	return _move != null and _move.is_running()


## Déplacement provisoire : la place de repos ne change pas.
func float_to(to: Vector2, time := 0.14) -> void:
	stop_glide()
	_move = create_tween().set_parallel()
	_move.tween_property(self, "position", to, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_move.tween_property(self, "rotation", 0.0, time)


## « Non » de la tête : action impossible.
func shake() -> void:
	stop_glide()
	_move = create_tween()
	for dx: float in [-9.0, 9.0, -6.0, 6.0, 0.0]:
		_move.tween_property(self, "position", home + Vector2(dx, 0), 0.045)


## Recul élastique quand la carte prend un coup.
func recoil(push: Vector2) -> void:
	stop_glide()
	position = home + push
	rotation = signf(push.x + 0.01) * randf_range(0.06, 0.15)
	_move = create_tween().set_parallel()
	_move.tween_property(self, "position", home, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_move.tween_property(self, "rotation", home_rot, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func center() -> Vector2:
	return position + size * 0.5


func contains(p: Vector2) -> bool:
	var local := (p - home - size * 0.5).rotated(-home_rot)
	return absf(local.x) <= size.x * 0.5 and absf(local.y) <= size.y * 0.5


# --- Dessin ---------------------------------------------------------------------------------

func _text(s: String, center_at: Vector2, fs: int, color: Color, width := 0.0) -> void:
	var font := UiKit.bold()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if width > 0.0 and w > width:
		fs = int(fs * width / w)
		w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# Centré sur la hauteur des capitales et des chiffres, pas sur toute la ligne.
	var at := Vector2(center_at.x - w * 0.5, center_at.y + fs * 0.34)
	_over.draw_string_outline(font, at + Vector2(0, fs * 0.07), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, int(fs * 0.36)), Color(0.06, 0.02, 0, 0.95))
	_over.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


## Texte qui suit la courbe du bandeau du nom : plus bas au milieu, relevé aux deux bouts.
## sag : de combien le milieu descend par rapport aux bords.
func _arc_text(s: String, center_at: Vector2, fs: int, color: Color, width: float, sag: float) -> void:
	var font := UiKit.bold()
	var total := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if total > width:
		fs = int(fs * width / total)
		total = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var half := size.x * 0.43
	var x := center_at.x - total * 0.5
	var outline := maxi(3, int(fs * 0.36))
	var shade := Color(0.06, 0.02, 0, 0.95)
	# Deux passes : tous les contours d'abord, pour qu'ils ne mordent pas sur la lettre voisine.
	for step in 2:
		var cx := x
		for i in s.length():
			var ch := s[i]
			var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var dx := (cx + cw * 0.5 - center_at.x) / half
			var y := center_at.y - sag * dx * dx
			var angle := atan(-2.0 * sag * dx / half)
			_over.draw_set_transform(Vector2(cx + cw * 0.5, y), angle)
			var at := Vector2(-cw * 0.5, fs * 0.33)
			if step == 0:
				_over.draw_string_outline(font, at + Vector2(0, fs * 0.07), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, shade)
			else:
				_over.draw_string(font, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
			cx += cw
	_over.draw_set_transform(Vector2.ZERO)


func _gem(id: String, at: Vector2, r: float) -> void:
	_over.draw_texture_rect(UiKit.tex("gem_" + id), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false)


func _glow(color: Color, width: float, grow: float) -> void:
	var g := StyleBoxFlat.new()
	g.bg_color = Color(color, 0.9)
	g.set_corner_radius_all(int(size.x * 0.1))
	g.shadow_color = Color(color, 0.5)
	g.shadow_size = int(width)
	_under.draw_style_box(g, Rect2(Vector2.ZERO, size).grow(grow))


func _draw_under() -> void:
	if card == null:
		return
	var k := size.x / BASE_W
	if card.chief != "":
		_glow(Color("ff4a2a"), 16 * k, 4.5 * k)
	if shield:
		_glow(Color("ffa40f"), 20 * k, 4.5 * k)
	if highlight.a > 0.0:
		_glow(highlight, 15 * k, 4 * k)
	# Épaisseur du carton, visible sous la carte
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color("8d7a5c")
	edge.set_corner_radius_all(int(size.x * 0.085))
	_under.draw_style_box(edge, Rect2(Vector2(0, 3.5 * k), size))
	edge.bg_color = Color("c9b591")
	_under.draw_style_box(edge, Rect2(Vector2(0, 1.8 * k), size))


func _draw_over() -> void:
	# Carte presque invisible (en train de grandir) : rien à écrire.
	if card == null or size.x < 16.0:
		return
	var k := size.x / BASE_W
	var w := size.x
	var h := size.y
	var spell := card.is_spell()
	if card.chief != "":
		_crown(Vector2(w * 0.5, 4 * k), k)
	if frozen:
		_frost(k)
	_arc_text(card.title(), Vector2(w * 0.5, h * 0.7275), int(15.5 * k), UiKit.TEXT, w * 0.78, h * 0.015)
	var genre := Sets.of(card.id)
	if not card.foe and not Cards.is_token(card.id):
		_gem("tier", Vector2(15, 15) * k, 17 * k)
		_text(str(Cards.tier(card.id)), Vector2(15, 15) * k, int(17 * k), Color.WHITE)
		if genre != "":
			var at := Vector2(w - 15 * k, 15 * k)
			_over.draw_circle(at, 14 * k, Color("d9a441"), true, -1, true)
			_over.draw_circle(at, 12 * k, Color(0.09, 0.04, 0.02), true, -1, true)
			UiKit.draw_icon(_over, Sets.LIST[genre]["icon"], at, 10.5 * k, Sets.LIST[genre]["color"])
	if card.stars > 5:
		UiKit.draw_icon(_over, "star", Vector2(w * 0.5 - 14 * k, h * 0.63), 13 * k, UiKit.GOLD)
		_text(str(card.stars), Vector2(w * 0.5 + 9 * k, h * 0.635), int(17 * k), UiKit.GOLD)
	elif card.stars > 1:
		for i in card.stars:
			# Elles suivent la courbe du bandeau du nom, sans le toucher.
			var off := i - (card.stars - 1) * 0.5
			UiKit.draw_icon(_over, "star", Vector2(w * 0.5 + off * 21 * k, h * 0.62 - off * off * 0.8 * k), 11.5 * k, UiKit.GOLD)
	if show_cost:
		_price_tag(k)
	var foot := h - 25 * k
	if spell:
		_gem("tier", Vector2(w * 0.5, foot), 19 * k)
		UiKit.draw_icon(_over, "target" if Cards.needs_target(card.id) else "bolt", Vector2(w * 0.5, foot), 11 * k, Color.WHITE)
		if card.count.y > 0:
			_counter(k, 15 * k)
		return
	_stat(Vector2(19 * k, foot), atk, "atk", k)
	_stat(Vector2(w - 19 * k, foot), hp, "hp", k)
	var icons := []
	for t: String in Cards.tags(card.id):
		match t:
			"cri": icons.append(["bolt", UiKit.GOLD])
			"rale": icons.append(["skull", Color("efe6da")])
			"tour": icons.append(["hourglass", UiKit.NEON_BRIGHT])
			"fin": icons.append(["flag", Color("ffb35c")])
	if reborn:
		icons.append(["cycle", UiKit.GOOD, lives])
	if shields > 1:
		icons.append(["shield", Color("ffd25a"), shields])
	if card.taunt:
		icons.append(["target", Color("ffcf6a")])
	if card.area != "":
		icons.append(["swords" if card.area == "fente" else "flame", Color("ff8a4a")])
	if card.focus != "":
		icons.append(["target", UiKit.BAD])
	# En haut, entre le niveau et le type : plus il y a d'effets, plus les icônes rapetissent.
	var big := k * minf(1.0, 68.0 / (20.0 * maxi(1, icons.size())))
	# La couronne d'un Chef occupe déjà le haut de sa carte.
	var row_y := (28.0 if card.chief != "" else 15.0) * k
	for i in icons.size():
		var at := Vector2(w * 0.5 + (i - (icons.size() - 1) * 0.5) * 20 * big, row_y)
		_over.draw_circle(at, 10 * big, Color(0.06, 0.02, 0, 0.82), true, -1, true)
		UiKit.draw_icon(_over, icons[i][0], at, 8.8 * big, icons[i][1])
		# Nombre de charges, quand il y en a plusieurs.
		if icons[i].size() > 2 and icons[i][2] > 1:
			_over.draw_circle(at + Vector2(6, 9) * big, 6.5 * big, Color(0.06, 0.02, 0, 0.95), true, -1, true)
			_text(str(icons[i][2]), at + Vector2(6, 9) * big, int(11 * big), Color.WHITE)
	if card.count.y > 0:
		_counter(k)
	if card.now > 0:
		_bonus_now(k, row_y + 27 * k)
	if stunned:
		_text("Z z z", Vector2(w * 0.5, h * 0.32), int(28 * k), UiKit.ICE)


## Couronne du Chef de vague, posée sur le haut de la carte.
func _crown(at: Vector2, k: float) -> void:
	var w := 34.0 * k
	var hh := 20.0 * k
	var pts := PackedVector2Array([
		at + Vector2(-w * 0.5, hh * 0.5), at + Vector2(-w * 0.5, -hh * 0.3), at + Vector2(-w * 0.25, hh * 0.05),
		at + Vector2(0, -hh * 0.5), at + Vector2(w * 0.25, hh * 0.05), at + Vector2(w * 0.5, -hh * 0.3), at + Vector2(w * 0.5, hh * 0.5)])
	var rim := PackedVector2Array()
	for q in pts:
		rim.append(at + (q - at) * 1.18)
	_over.draw_colored_polygon(rim, Color("3a1200"))
	_over.draw_colored_polygon(pts, UiKit.GOLD)
	for x in [-0.5, 0.0, 0.5]:
		_over.draw_circle(at + Vector2(w * x, -hh * (0.3 if x != 0.0 else 0.5)), 2.6 * k, Color("ff4a2a"), true, -1, true)


## Givre : voile blanc bleuté, bord glacé, stalactites en haut et petits cristaux.
func _frost(k: float) -> void:
	var w := size.x
	var h := size.y
	var ice := StyleBoxFlat.new()
	ice.bg_color = Color(0.86, 0.95, 1.0, 0.26)
	ice.border_color = Color(0.92, 0.98, 1.0, 0.95)
	ice.set_border_width_all(maxi(2, int(3.5 * k)))
	ice.set_corner_radius_all(int(w * 0.085))
	ice.shadow_color = Color(0.6, 0.88, 1.0, 0.6)
	ice.shadow_size = int(8 * k)
	_over.draw_style_box(ice, Rect2(Vector2.ZERO, size))
	# Stalactites le long du bord haut
	var x := w * 0.1
	var i := 0
	while x < w * 0.9:
		var tw := (7.0 + fmod(i * 5.3, 6.0)) * k
		var th := (9.0 + fmod(i * 7.7, 14.0)) * k
		_over.draw_colored_polygon(PackedVector2Array([Vector2(x, 2 * k), Vector2(x + tw, 2 * k), Vector2(x + tw * 0.5, 2 * k + th)]), Color(0.95, 0.99, 1.0, 0.92))
		x += tw * 1.15
		i += 1
	# Cristaux de givre dans les coins
	for at: Vector2 in [Vector2(w * 0.16, h * 0.2), Vector2(w * 0.84, h * 0.42), Vector2(w * 0.2, h * 0.55)]:
		for a in 3:
			var d := Vector2.from_angle(a * PI / 3.0) * 7.0 * k
			_over.draw_line(at - d, at + d, Color(1, 1, 1, 0.85), maxf(1.0, 1.6 * k), true)


## Compteur des cartes qui se déclenchent toutes les X fois, en haut : « 2/3 ».
## Il s'allume quand il ne manque plus qu'une fois.
func _counter(k: float, y := 0.0) -> void:
	var near := card.count.x == card.count.y - 1
	var p: float = _pulse["count"]
	var s := "%d/%d" % [card.count.x, card.count.y]
	var fs := int(16 * k * p)
	var w := UiKit.bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10 * k
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("a8480c") if near else Color(0.09, 0.04, 0.02, 0.95)
	pill.border_color = UiKit.GOLD if near else Color("d9a441")
	pill.set_border_width_all(maxi(1, int(2 * k)))
	pill.set_corner_radius_all(int(12 * k))
	# En bas, entre l'ATQ et les PV.
	var at := Vector2(size.x * 0.5, y if y > 0.0 else size.y - 25 * k)
	_over.draw_style_box(pill, Rect2(at - Vector2(w * 0.5, 13 * k * p), Vector2(w, 26 * k * p)))
	_text(s, at, fs, Color.WHITE if near else UiKit.GOLD)


## Montant actuel d'un bonus qui grandit, sous les icônes du haut : « +4/+4 ».
func _bonus_now(k: float, y: float) -> void:
	var p: float = _pulse["count"]
	var s := "+%s/+%s" % [UiKit.short(card.now), UiKit.short(card.now)]
	var fs := int(17 * k * p)
	var w := UiKit.bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12 * k
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.07, 0.2, 0.06, 0.95)
	pill.border_color = UiKit.GOOD
	pill.set_border_width_all(maxi(1, int(2 * k)))
	pill.set_corner_radius_all(int(12 * k))
	var at := Vector2(size.x * 0.5, y)
	_over.draw_style_box(pill, Rect2(at - Vector2(w * 0.5, 13 * k * p), Vector2(w, 26 * k * p)))
	_text(s, at, fs, Color.WHITE)


## Étiquette de prix accrochée sous la carte, posée sur l'étagère.
func _price_tag(k: float) -> void:
	var at := Vector2(size.x * 0.5, size.y + 12 * k)
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color("f3dfb3") if affordable else Color("a08c74")
	tag.border_color = Color("6b3d16")
	tag.set_border_width_all(maxi(1, int(2 * k)))
	tag.set_corner_radius_all(int(6 * k))
	tag.shadow_color = Color(0, 0, 0, 0.5)
	tag.shadow_size = int(4 * k)
	tag.shadow_offset = Vector2(0, 2 * k)
	_over.draw_style_box(tag, Rect2(at - Vector2(29, 14) * k, Vector2(58, 28) * k))
	UiKit.draw_icon(_over, "coin", at + Vector2(13, 0) * k, 10.5 * k, UiKit.GOLD)
	_text(UiKit.short(card.cost), at + Vector2(-11, 0) * k, int(22 * k), Color.WHITE if affordable else Color("ff8a78"))


func _stat(at: Vector2, value: int, stat: String, k: float) -> void:
	var p: float = _pulse[stat]
	var r := 23.0 * k * (1.0 + (p - 1.0) * 0.5)
	_gem(stat, at, r)
	var color := Color.WHITE
	if stat == "hp" and value < max_hp:
		color = Color("ffb0a0")
	elif card.stars == 1 and not card.foe and not Cards.is_token(card.id) and value > int(Cards.row(card.id)[1 if stat == "atk" else 2]):
		color = Color("8dff9f")
	_text(UiKit.short(maxi(0, value)), at + Vector2(0, k), int(25 * k * p), color, r * 1.45)
