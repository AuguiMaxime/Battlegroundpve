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


static func body() -> Font:
	if _body == null:
		_body = _fredoka(500)
	return _body


static func bold() -> Font:
	if _bold == null:
		_bold = _fredoka(680)
	return _bold


static func _fredoka(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Fredoka.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/RubikWetPaint.ttf")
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


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "Button", box(Color("2c1204"), NEON, 2, 10, 14))
	t.set_stylebox("hover", "Button", box(Color("43200a"), NEON_BRIGHT, 2, 10, 14))
	t.set_stylebox("pressed", "Button", box(Color("5c2a0a"), GOLD, 2, 10, 14))
	t.set_stylebox("disabled", "Button", box(Color("140a04"), Color("4a2c1a"), 2, 10, 14))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color("7a5a48"))
	t.set_font("font", "Button", bold())
	t.set_stylebox("panel", "PanelContainer", box(Color(PANEL, 0.97), NEON, 2, 16, 22))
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
	"eye": 0xe8f4,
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
			var blade := PackedVector2Array()
			for p: Vector2 in [Vector2(0.95, -0.95), Vector2(0.88, -0.5), Vector2(-0.2, 0.55), Vector2(-0.55, 0.2), Vector2(0.5, -0.88)]:
				blade.append(c + p * r)
			ci.draw_colored_polygon(blade, color)
			ci.draw_line(c + Vector2(-0.75, -0.05) * r, c + Vector2(0.05, 0.75) * r, color, r * 0.22, true)
			ci.draw_line(c + Vector2(-0.4, 0.4) * r, c + Vector2(-0.85, 0.85) * r, color, r * 0.26, true)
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
	var _row: HBoxContainer

	static func make(caption: String, icon_kind := "", font_size := 20, min_size := Vector2(0, 48)) -> NeonButton:
		var b := NeonButton.new()
		b.custom_minimum_size = min_size
		b._row = HBoxContainer.new()
		b._row.alignment = BoxContainer.ALIGNMENT_CENTER
		b._row.add_theme_constant_override("separation", 7)
		b._row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(b._row)
		b._row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if icon_kind != "":
			b.icon_node = Icon.make(icon_kind, font_size * 1.25, UiKit.NEON_BRIGHT)
			b._row.add_child(b.icon_node)
		b.text_node = UiKit.label(caption, font_size, UiKit.TEXT, true)
		b.text_node.visible = caption != ""
		b._row.add_child(b.text_node)
		b.price_node = UiKit.label("", font_size, UiKit.GOLD, true)
		b.price_node.visible = false
		b._row.add_child(b.price_node)
		b.coin = Icon.make("coin", font_size, UiKit.GOLD)
		b.coin.visible = false
		b._row.add_child(b.coin)
		b._row.minimum_size_changed.connect(b._fit)
		b._fit()
		b.button_down.connect(b._anim.bind(0.94, 0.05))
		b.button_up.connect(b._anim.bind(1.0, 0.16))
		b.pressed.connect(func() -> void:
			Sfx.play("click")
			Sfx.vibrate(8))
		return b

	func _fit() -> void:
		custom_minimum_size.x = maxf(custom_minimum_size.x, _row.get_combined_minimum_size().x + 28)

	func caption(t: String) -> void:
		text_node.text = t
		text_node.visible = t != ""

	func price(n: int) -> void:
		price_node.text = str(n)
		price_node.visible = n >= 0
		coin.visible = n >= 0

	func enable(on: bool) -> void:
		_row.modulate.a = 1.0 if on else 0.42
		self_modulate.a = 1.0 if on else 0.6

	func _anim(s: float, t: float) -> void:
		pivot_offset = size * 0.5
		create_tween().tween_property(self, "scale", Vector2.ONE * s, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
