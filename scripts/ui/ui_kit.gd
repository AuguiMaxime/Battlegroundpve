class_name UiKit
extends RefCounted
## Style du jeu : noir brûlé et orange néon, repris du jeu d'origine. Tout est fait en code :
## changer une couleur ici change tout le jeu.

const BG := Color("0e0800")
const PANEL := Color("1a0d04")
const NEON := Color("ff5500")
const NEON_BRIGHT := Color("ff8a3d")
const TEXT := Color("fff3e6")
const MUTED := Color("c9a68a")
const GOLD := Color("ffcc33")
const SPELL := Color("c86bff")
const ATK := Color("ffb03a")
const HP := Color("e8412f")
const GOOD := Color("6dff8f")
const BAD := Color("ff5a4a")
const ICE := Color("57b8ff")

static var _body: FontVariation
static var _bold: FontVariation
static var _title: Font
static var _icons: Font
static var _theme: Theme
static var _small := {}
static var _tex := {}


static func body() -> Font:
	if _body == null:
		_body = _game_font(0.5)
	return _body


static func bold() -> Font:
	if _bold == null:
		_bold = _game_font(1.0)
	return _bold


## Une seule police partout, façon jeu vidéo : Lilita One (licence OFL).
static func _game_font(spacing: float) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/LilitaOne.ttf")
	f.spacing_glyph = int(spacing)
	return f


static func title_font() -> Font:
	if _title == null:
		_title = _game_font(1.0)
	return _title


static func icon_font() -> Font:
	if _icons == null:
		_icons = load("res://assets/fonts/MaterialIcons-Regular.ttf")
	return _icons


static func box(bg: Color, border: Color, width := 2, radius := 10, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


## Texture d'interface fabriquée par tools/bake_textures.gd. Gardée en mémoire : un dessin fait dans
## `_draw` ne retient pas sa texture.
static func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		_tex[id] = load("res://assets/ui/tex/%s.webp" % id)
	return _tex[id]


## Version réduite d'une texture, pour que les bords restent fins sur les petits éléments.
static func small_tex(id: String, k: float) -> Texture2D:
	var key := "%s/%.2f" % [id, k]
	if not _small.has(key):
		var img := tex(id).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
		_small[key] = ImageTexture.create_from_image(img)
	return _small[key]


## Style étirable à partir d'une texture. `edge` : part qui ne se déforme pas, `k` : échelle du bord.
static func skin(id: String, edge := 32.0, pad := 16.0, tint := Color.WHITE, k := 1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(id) if k == 1.0 else small_tex(id, k)
	s.set_texture_margin_all(edge * k)
	s.set_content_margin_all(pad)
	s.modulate_color = tint
	return s


## Texte de jeu vidéo : gras, cerné de sombre, avec une ombre.
static func game_label(text: String, font_size := 22, color := TEXT) -> Label:
	var l := label(text, font_size, color, true)
	l.add_theme_constant_override("outline_size", maxi(5, int(font_size * 0.32)))
	l.add_theme_color_override("font_outline_color", Color(0.09, 0.035, 0.01))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "Button", skin("btn_orange", 32, 16, Color.WHITE, 0.66))
	t.set_stylebox("hover", "Button", skin("btn_orange", 32, 16, Color(1.14, 1.12, 1.08), 0.66))
	t.set_stylebox("pressed", "Button", skin("btn_orange", 32, 16, Color(0.82, 0.8, 0.8), 0.66))
	t.set_stylebox("disabled", "Button", skin("btn_gray", 32, 16, Color.WHITE, 0.66))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color("7a5a48"))
	t.set_font("font", "Button", bold())
	t.set_stylebox("panel", "PanelContainer", skin("panel", 40, 34))
	t.set_icon("grabber", "HSlider", small_tex("gem_atk", 0.32))
	t.set_icon("grabber_highlight", "HSlider", small_tex("gem_atk", 0.36))
	var track := box(Color("3a1c0c"), Color("3a1c0c"), 0, 6, 0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(NEON, NEON, 0, 6, 0)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	_theme = t
	return t


static func label(text: String, font_size := 18, color := TEXT, strong := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if strong:
		l.add_theme_font_override("font", bold())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, font_size := 48, color := NEON_BRIGHT) -> Label:
	var l := label(text, font_size, color)
	l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_shadow_color", Color(NEON, 0.35))
	l.add_theme_constant_override("shadow_outline_size", int(font_size * 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Nombre court : 999, 1k, 1,2k, 15k, 3,4M, 5Md, puis B et Bd. Toujours arrondi vers le bas.
static func short(n: int) -> String:
	var a := absi(n)
	var sign := "-" if n < 0 else ""
	for unit: Array in [[1000000000000000, "Bd"], [1000000000000, "B"], [1000000000, "Md"], [1000000, "M"], [1000, "k"]]:
		if a >= unit[0]:
			var tenths := floori(a * 10.0 / unit[0])
			if tenths < 100 and tenths % 10 != 0:
				return "%s%d,%d%s" % [sign, floori(tenths / 10.0), tenths % 10, unit[1]]
			return "%s%d%s" % [sign, floori(tenths / 10.0), unit[1]]
	return str(n)


## Réduit la police pour que le texte tienne sur une ligne dans `width`.
static func fit(l: Label, width: float, font_size: int) -> void:
	font_size = maxi(9, font_size)
	var font := l.get_theme_font("font")
	var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var fs := font_size if w <= width else maxi(9, int(font_size * width / w))
	l.add_theme_font_size_override("font_size", fs)


## Petite plaque pour les compteurs du HUD.
static func plate(id := "panel_dark") -> PanelContainer:
	var p := PanelContainer.new()
	var s := skin(id, 40, 0, Color.WHITE, 0.45)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 6
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Portrait présenté comme une carte dorée.
static func portrait(art: Texture2D, caption: String, width: float, frame := "frame_gold") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, width * 1.5)
	c.size = c.custom_minimum_size
	c.pivot_offset = c.size * 0.5
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [
		[tex("card_shadow"), Vector2(-0.09, -0.05), Vector2(1.2, 1.2)],
		[art, Vector2(0.075, 0.05), Vector2(0.85, 0.9)], [tex(frame), Vector2.ZERO, Vector2.ONE],
	]:
		var t := TextureRect.new()
		t.texture = part[0]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = c.size * part[1]
		t.size = c.size * part[2]
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(t)
	var l := game_label(caption)
	fit(l, width * 0.74, int(width * 0.125))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = c.size * Vector2(0.08, 0.68)
	l.size = c.size * Vector2(0.84, 0.1)
	c.add_child(l)
	return c


## Visage découpé en rond, pour les barres de vie, la carte et les bulles.
static func draw_face(ci: CanvasItem, art: Texture2D, c: Vector2, r: float, ring: Color, tint := Color.WHITE) -> void:
	ci.draw_circle(c, r + 5, Color(0, 0, 0, 0.6), true, -1, true)
	ci.draw_circle(c, r + 3, ring, true, -1, true)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 32:
		var d := Vector2.from_angle(TAU * i / 32.0)
		pts.append(c + d * r)
		uvs.append(Vector2(0.5, 0.32) + d * Vector2(0.36, 0.24))
	ci.draw_colored_polygon(pts, tint, uvs, art)


## Titre d'écran avec bouton retour, en haut à gauche.
static func header(screen: Control, text: String, back: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(h)
	h.position = Vector2(16 + safe_margins(screen).x, 6)
	var b := NeonButton.make("", "back", 22, Vector2(64, 56)).paint("gray")
	b.pressed.connect(back)
	h.add_child(b)
	var t := title(text, 38)
	t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_outline_color", BG)
	h.add_child(t)


## Grande tuile illustrée. L'image se fond dans le noir en bas, là où vient le texte.
static func tile(art: Texture2D, tile_size: Vector2, art_size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tile_size
	b.pivot_offset = tile_size * 0.5
	b.add_theme_stylebox_override("normal", skin("panel", 40, 0))
	b.add_theme_stylebox_override("hover", skin("panel", 40, 0, Color(1.3, 1.25, 1.15)))
	b.add_theme_stylebox_override("pressed", skin("panel", 40, 0, Color(0.8, 0.8, 0.8)))
	var t := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = art
	var ts := art.get_size()
	crop.region = Rect2(0, 0, ts.x, minf(ts.y, ts.x * art_size.y / art_size.x))
	t.texture = crop
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2((tile_size.x - art_size.x) * 0.5, 17)
	t.size = art_size
	b.add_child(t)
	var fade := Control.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.position = t.position
	fade.draw.connect(func() -> void:
		var none := Color(0.07, 0.03, 0.01, 0.0)
		var full := Color(0.07, 0.03, 0.01, 1.0)
		var y := art_size.y * 0.5
		var mid := art_size.y * 0.84
		for part: Array in [[y, mid, none, Color(full, 0.85)], [mid, art_size.y, Color(full, 0.85), full]]:
			fade.draw_polygon(PackedVector2Array([Vector2(0, part[0]), Vector2(art_size.x, part[0]), Vector2(art_size.x, part[1]), Vector2(0, part[1])]),
				PackedColorArray([part[2], part[2], part[3], part[3]])))
	b.add_child(fade)
	b.mouse_entered.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.03, 0.12))
	b.mouse_exited.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.button_down.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.96, 0.06))
	b.button_up.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.15))
	return b


## Entrée en scène : l'élément grandit et apparaît.
static func enter(c: Control, delay: float) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 0.85).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Paragraphe à largeur fixe, avec retour à la ligne.
static func paragraph(text: String, width: float, font_size := 18, color := TEXT) -> Label:
	var l := label(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


## Marges de l'encoche et des coins arrondis, dans les unités du jeu : x = gauche, y = droite.
static func safe_margins(node: Control) -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.window_get_size()
	if screen.x <= 0 or safe.size.x <= 0:
		return Vector2.ZERO
	var k := node.get_viewport_rect().size.x / screen.x
	return Vector2(maxf(0, safe.position.x) * k, maxf(0, screen.x - safe.end.x) * k)


# --- Icônes ---------------------------------------------------------------------------------

const GLYPHS := {
	"heart": 0xe87d, "bolt": 0xea0b, "snow": 0xeb3b, "refresh": 0xe5d5, "up": 0xe5d8,
	"gear": 0xe8b8, "close": 0xe5cd, "shield": 0xe9e0, "star": 0xe838, "book": 0xe865,
	"help": 0xe887, "hourglass": 0xe88b, "play": 0xe037, "fast": 0xe01f, "skip": 0xe044,
	"home": 0xe88a, "replay": 0xe042, "cycle": 0xe863, "target": 0xe1b3, "sell": 0xe54e,
	"eye": 0xe8f4, "flag": 0xe153, "lock": 0xe897, "map": 0xe55b, "school": 0xe80c, "trophy": 0xea23,
	"exit": 0xe879, "check": 0xe5ca, "music": 0xe405, "sound": 0xe050, "vibrate": 0xe62d, "delete": 0xe872,
	"back": 0xe5c4, "spark": 0xe65f, "touch": 0xe913, "person": 0xe7fd, "paw": 0xe91d, "leaf": 0xea35, "chip": 0xe322, "grid": 0xe9b0, "flame": 0xe80e, "infinite": 0xeb3d,
}


static func draw_icon(ci: CanvasItem, kind: String, c: Vector2, r: float, color: Color) -> void:
	if GLYPHS.has(kind):
		var fs := int(r * 2.3)
		var f := icon_font()
		var ch := String.chr(GLYPHS[kind])
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := c.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
		ci.draw_string(f, Vector2(c.x - w * 0.5, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
		return
	match kind:
		"sword":
			_sword(ci, c, r, color, 1.0)
		"swords":
			# Deux épées croisées en couleurs : lame d'acier, garde et pommeau dorés, poignée de cuir.
			for side: float in [1.0, -1.0]:
				_fine_sword(ci, c, r * 1.2, side)
		"skull":
			ci.draw_circle(c + Vector2(0, -0.18) * r, r * 0.78, color, true, -1, true)
			ci.draw_rect(Rect2(c + Vector2(-0.42, 0.3) * r, Vector2(0.84, 0.62) * r), color)
			var hole := Color(0.05, 0.02, 0)
			ci.draw_circle(c + Vector2(-0.32, -0.12) * r, r * 0.22, hole, true, -1, true)
			ci.draw_circle(c + Vector2(0.32, -0.12) * r, r * 0.22, hole, true, -1, true)
			for x: float in [-0.14, 0.14]:
				ci.draw_line(c + Vector2(x, 0.55) * r, c + Vector2(x, 0.92) * r, hole, r * 0.1)
		"coin":
			ci.draw_circle(c, r, Color("8a5200"), true, -1, true)
			ci.draw_circle(c, r * 0.88, GOLD, true, -1, true)
			ci.draw_circle(c, r * 0.62, Color("e09a10"), true, -1, true)
			ci.draw_circle(c + Vector2(-0.12, -0.12) * r, r * 0.4, Color("ffe07a"), true, -1, true)


static func _fine_sword(ci: CanvasItem, c: Vector2, r: float, side: float) -> void:
	var d := Vector2(side, -1.0).normalized()
	var n := Vector2(-d.y, d.x)
	var tip := c + d * r * 1.05
	var guard := c - d * r * 0.38
	var pommel := c - d * r * 0.95
	var dark := Color(0.12, 0.04, 0.0)
	var blade := PackedVector2Array([guard + n * r * 0.16, tip - d * r * 0.22 + n * r * 0.16, tip, tip - d * r * 0.22 - n * r * 0.16, guard - n * r * 0.16])
	var rim := PackedVector2Array()
	for p in blade:
		rim.append(c + (p - c) * 1.0)
	rim.append(blade[0])
	ci.draw_polyline(rim, dark, r * 0.16, true)
	ci.draw_colored_polygon(blade, Color("dfe7ef"))
	# Arête claire et côté ombré
	ci.draw_colored_polygon(PackedVector2Array([guard, tip - d * r * 0.22, tip, tip - d * r * 0.22 - n * r * 0.16, guard - n * r * 0.16]), Color("9aa8b8"))
	ci.draw_line(guard + n * r * 0.03, tip - d * r * 0.1, Color(1, 1, 1, 0.9), r * 0.05, true)
	# Poignée, garde et pommeau
	ci.draw_line(guard, pommel, dark, r * 0.26, true)
	ci.draw_line(guard, pommel, Color("7a3e16"), r * 0.15, true)
	ci.draw_line(guard + n * r * 0.42, guard - n * r * 0.42, dark, r * 0.26, true)
	ci.draw_line(guard + n * r * 0.38, guard - n * r * 0.38, Color("f2b632"), r * 0.15, true)
	ci.draw_circle(pommel, r * 0.17, dark, true, -1, true)
	ci.draw_circle(pommel, r * 0.11, Color("f2b632"), true, -1, true)


static func _sword(ci: CanvasItem, c: Vector2, r: float, color: Color, side: float) -> void:
	var m := Vector2(side, 1.0)
	var blade := PackedVector2Array()
	for p: Vector2 in [Vector2(0.95, -0.95), Vector2(0.88, -0.5), Vector2(-0.2, 0.55), Vector2(-0.55, 0.2), Vector2(0.5, -0.88)]:
		blade.append(c + p * m * r)
	ci.draw_colored_polygon(blade, color)
	ci.draw_line(c + Vector2(-0.75, -0.05) * m * r, c + Vector2(0.05, 0.75) * m * r, color, r * 0.22, true)
	ci.draw_line(c + Vector2(-0.4, 0.4) * m * r, c + Vector2(-0.85, 0.85) * m * r, color, r * 0.26, true)


## Petit contrôle qui affiche une icône dans une mise en page.
class Icon extends Control:
	var kind := "star":
		set(v):
			kind = v
			queue_redraw()
	var tint := UiKit.TEXT:
		set(v):
			tint = v
			queue_redraw()

	static func make(k: String, px: float, color := UiKit.TEXT) -> Icon:
		var i := Icon.new()
		i.kind = k
		i.tint = color
		i.custom_minimum_size = Vector2(px, px)
		i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return i

	func _draw() -> void:
		UiKit.draw_icon(self, kind, size * 0.5, minf(size.x, size.y) * 0.44, tint)


## Bouton du jeu : icône, texte et prix facultatifs, enfoncement animé, son et vibration.
class NeonButton extends Button:
	var icon_node: Icon
	var text_node: Label
	var price_node: Label
	var coin: Icon
	var _cost: HBoxContainer
	var _row: BoxContainer

	static func make(caption: String, icon_kind := "", font_size := 20, min_size := Vector2(0, 48), stacked := false) -> NeonButton:
		var b := NeonButton.new()
		b.custom_minimum_size = min_size
		b._row = BoxContainer.new()
		b._row.vertical = stacked
		b._row.alignment = BoxContainer.ALIGNMENT_CENTER
		b._row.add_theme_constant_override("separation", -3 if stacked else 7)
		b._row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(b._row)
		b._row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Le liseré doré du bas est un peu plus épais : le contenu remonte d'un poil.
		b._row.offset_bottom = -2
		if icon_kind != "":
			b.icon_node = Icon.make(icon_kind, font_size * (1.5 if stacked else 1.25), UiKit.TEXT)
			b.icon_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b._row.add_child(b.icon_node)
		b.text_node = UiKit.game_label(caption, font_size)
		b.text_node.add_theme_constant_override("outline_size", maxi(6, int(font_size * 0.4)))
		b.text_node.add_theme_constant_override("shadow_offset_y", 3)
		b.text_node.visible = caption != ""
		b.text_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b._row.add_child(b.text_node)
		var cost := HBoxContainer.new()
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.add_theme_constant_override("separation", 4)
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Caché tant qu'il n'y a pas de prix : sinon il décale l'icône vers la gauche.
		cost.visible = false
		b._cost = cost
		b._row.add_child(cost)
		b.price_node = UiKit.game_label("", font_size, UiKit.GOLD)
		b.price_node.visible = false
		cost.add_child(b.price_node)
		b.coin = Icon.make("coin", font_size, UiKit.GOLD)
		b.coin.visible = false
		cost.add_child(b.coin)
		b._row.minimum_size_changed.connect(b._fit)
		b._fit()
		b.button_down.connect(b._anim.bind(0.94, 0.05))
		b.button_up.connect(b._anim.bind(1.0, 0.16))
		b.pressed.connect(func() -> void:
			Sfx.play("click")
			Sfx.vibrate(8))
		return b

	## Couleur : "orange", "red", "green", "blue", "purple" ou "gray".
	func paint(color: String) -> NeonButton:
		for st: Array in [["normal", Color.WHITE], ["hover", Color(1.14, 1.12, 1.08)], ["pressed", Color(0.82, 0.8, 0.8)]]:
			add_theme_stylebox_override(st[0], UiKit.skin("btn_" + color, 32, 16, st[1], 0.66))
		return self

	func _fit() -> void:
		custom_minimum_size.x = maxf(custom_minimum_size.x, _row.get_combined_minimum_size().x + (18 if _row.vertical else 38))

	## Reflet de verre sur la moitié haute et liseré clair : l'aspect « bouton d'arcade ».
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var gloss := StyleBoxFlat.new()
		gloss.bg_color = Color(1, 1, 1, 0.2 if not disabled else 0.06)
		gloss.corner_radius_top_left = int(minf(size.y * 0.3, 18))
		gloss.corner_radius_top_right = gloss.corner_radius_top_left
		gloss.corner_radius_bottom_left = int(minf(size.y * 0.5, 40))
		gloss.corner_radius_bottom_right = gloss.corner_radius_bottom_left
		draw_style_box(gloss, Rect2(r.position + Vector2(9, 7), Vector2(r.size.x - 18, r.size.y * 0.38)))
		draw_line(Vector2(14, 6), Vector2(size.x - 14, 6), Color(1, 1, 1, 0.45), 2.0, true)

	func caption(t: String) -> void:
		text_node.text = t
		text_node.visible = t != ""

	func price(n: int) -> void:
		price_node.text = UiKit.short(n)
		price_node.visible = n >= 0
		coin.visible = n >= 0
		_cost.visible = n >= 0

	func enable(on: bool) -> void:
		_row.modulate = Color.WHITE if on else Color(0.62, 0.58, 0.55)
		self_modulate = Color.WHITE if on else Color(0.5, 0.47, 0.46)

	func _anim(s: float, t: float) -> void:
		pivot_offset = size * 0.5
		create_tween().tween_property(self, "scale", Vector2.ONE * s, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
