class_name Fx
extends Control
## Couche d'effets visuels : chiffres, particules, projectiles, éclairs et ondes.

static var _dot: Texture2D
static var _add: CanvasItemMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func dot() -> Texture2D:
	if _dot == null:
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		g.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 32
		g.height = 32
		_dot = g
	return _dot


func number(at: Vector2, text: String, color: Color, font_size := 40) -> void:
	var l := UiKit.label(text, font_size, color, true)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0))
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size * 0.5
	l.position = at - l.size * 0.5 + Vector2(randf_range(-10, 10), 0)
	l.scale = Vector2.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.25)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)
	l.create_tween().tween_property(l, "position:y", l.position.y - 46, 0.75).set_ease(Tween.EASE_OUT)


## Réplique au-dessus d'une carte.
func speech(at: Vector2, text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(0.08, 0.03, 0, 0.94), UiKit.GOLD, 2, 9, 10))
	p.add_child(UiKit.label(text, 18, UiKit.GOLD, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.reset_size()
	p.position = Vector2(clampf(at.x - p.size.x * 0.5, 6, size.x - p.size.x - 6), at.y - p.size.y * 0.5)
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * 0.5
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)


func burst(at: Vector2, color: Color, amount := 18, speed := 220.0, life := 0.5) -> void:
	if _crowded():
		return
	var p := CPUParticles2D.new()
	p.texture = dot()
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = _count(amount)
	p.lifetime = life
	p.direction = Vector2.UP
	p.spread = 180
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.7
	p.color = color
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func projectile(from: Vector2, to: Vector2, color: Color, time: float) -> void:
	var l := Line2D.new()
	l.width = 9
	l.default_color = color
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	var dir := (to - from).normalized()
	l.points = PackedVector2Array([Vector2.ZERO, -dir * 38])
	l.position = from
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position", to, time)
	tw.tween_callback(l.queue_free)


func lightning(from: Vector2, to: Vector2) -> void:
	for layer in 2:
		var l := Line2D.new()
		l.width = 22.0 if layer == 0 else 7.0
		l.default_color = Color(UiKit.ICE, 0.6) if layer == 0 else Color.WHITE
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		var normal := (to - from).orthogonal().normalized()
		for i in 9:
			var t := i / 8.0
			l.add_point(from.lerp(to, t) + normal * (randf_range(-20, 20) if i > 0 and i < 8 else 0.0))
		add_child(l)
		var tw := l.create_tween()
		tw.tween_property(l, "modulate:a", 0.0, 0.35)
		tw.tween_callback(l.queue_free)


func ring(at: Vector2, color: Color, radius := 260.0, time := 0.45) -> void:
	var r := Ring.new()
	r.position = at
	r.color = color
	add_child(r)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "radius", radius, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(r, "modulate:a", 0.0, time)
	tw.chain().tween_callback(r.queue_free)


class Ring extends Node2D:
	var color := Color.WHITE
	var radius := 10.0:
		set(v):
			radius = v
			queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 64, color, 14.0, true)
		draw_arc(Vector2.ZERO, radius * 0.8, 0, TAU, 64, Color(color, 0.4), 7.0, true)


## Braises qui montent en fond d'écran.
static func embers(area: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = dot()
	p.amount = _count(26)
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector2(area.x * 0.5, area.y + 10)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(area.x * 0.55, 4)
	p.direction = Vector2(0.2, -1)
	p.spread = 14
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 50
	p.initial_velocity_max = 130
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.28
	p.color = Color(1.0, 0.45, 0.1, 0.75)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	p.color_ramp = fade
	return p


# --- Effets de combat et de taverne ---------------------------------------------------------

## Particules : moitié moins si les effets sont allégés dans les options.
## Trop d'effets à la fois (combat accéléré) : les décors attendent que l'écran se vide.
func _crowded() -> bool:
	return get_child_count() > 110


static func _count(n: int) -> int:
	return n if Profile.settings["effects"] else maxi(3, floori(n * 0.4))


static func glow_material() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add


## Image d'effet qui apparaît d'un coup, grossit un peu et s'efface.
func stamp(id: String, at: Vector2, width: float, color: Color, angle := 0.0, time := 0.3, additive := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = UiKit.tex(id)
	s.position = at
	s.rotation = angle
	s.modulate = color
	if additive:
		s.material = glow_material()
	var k := width / s.texture.get_width()
	s.scale = Vector2.ONE * k * 0.55
	add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * k, time * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_property(s, "modulate:a", 0.0, time * 0.65)
	tw.tween_callback(s.queue_free)
	return s


## Coup porté : marque de l'arme, étoile d'impact, étincelles et poussière.
func strike(at: Vector2, kind: String, color: Color, power: float, angle: float) -> void:
	var w := 170.0 + 90.0 * power
	match kind:
		"claws":
			stamp("fx_claws", at, w, color, angle + randf_range(-0.3, 0.3), 0.42)
		"slash":
			stamp("fx_slash", at, w * 1.25, color, angle + randf_range(0.5, 0.9), 0.34)
			stamp("fx_slash", at, w * 1.0, Color.WHITE, angle - randf_range(0.7, 1.1), 0.28)
		_:
			stamp("fx_impact", at, w * 1.3, color, randf() * TAU, 0.36)
	stamp("fx_impact", at, w * 0.8, Color(1, 0.95, 0.8), randf() * TAU, 0.2)
	sparks(at, color, int(16 + 22 * power), 380 + 320 * power)
	puff(at, int(5 + 5 * power), w * 0.55)
	if power > 0.6:
		ring(at, color, 190 + 120 * power, 0.4)


## Étincelles allongées et lumineuses.
func sparks(at: Vector2, color: Color, amount := 20, speed := 480.0) -> void:
	if _crowded():
		return
	var p := CPUParticles2D.new()
	p.texture = dot()
	p.material = glow_material()
	p.position = at
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = _count(amount)
	p.lifetime = 0.5
	p.spread = 180
	p.initial_velocity_min = speed * 0.25
	p.initial_velocity_max = speed
	p.damping_min = 300
	p.damping_max = 700
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 0.2
	p.scale_amount_max = 0.65
	p.color = color
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func puff(at: Vector2, amount := 6, width := 100.0, color := Color(0.62, 0.52, 0.45, 0.55)) -> void:
	if _crowded():
		return
	for i in _count(amount):
		var s := Sprite2D.new()
		s.texture = UiKit.tex("fx_smoke")
		s.position = at
		s.rotation = randf() * TAU
		s.modulate = color
		s.scale = Vector2.ONE * width / 128.0 * randf_range(0.3, 0.6)
		add_child(s)
		var t := randf_range(0.4, 0.75)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", at + Vector2.from_angle(randf() * TAU) * width * randf_range(0.3, 0.9), t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "scale", s.scale * 1.9, t)
		tw.tween_property(s, "modulate:a", 0.0, t)
		tw.chain().tween_callback(s.queue_free)


## La carte éclate en morceaux.
func shatter(v: CardView, push := Vector2.ZERO) -> void:
	if _crowded():
		return
	var tex := Cards.art(v.card.id)
	var ts := tex.get_size()
	var cols := 4
	var rows := 5
	var pts := []
	for y in rows + 1:
		for x in cols + 1:
			var p := Vector2(float(x) / cols, float(y) / rows)
			if x > 0 and x < cols:
				p.x += randf_range(-0.08, 0.08)
			if y > 0 and y < rows:
				p.y += randf_range(-0.06, 0.06)
			pts.append(p)
	for y in rows:
		for x in cols:
			var i := y * (cols + 1) + x
			var quad := [pts[i], pts[i + 1], pts[i + cols + 2], pts[i + cols + 1]]
			var mid: Vector2 = (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
			var poly := PackedVector2Array()
			var uv := PackedVector2Array()
			for q: Vector2 in quad:
				poly.append((q - mid) * v.size)
				uv.append(q * ts)
			var g := Polygon2D.new()
			g.polygon = poly
			g.uv = uv
			g.texture = tex
			var rim := Line2D.new()
			rim.points = poly
			rim.closed = true
			rim.width = 2.5
			rim.default_color = Color("e8d3a8")
			g.add_child(rim)
			g.position = v.position + mid * v.size
			add_child(g)
			var dir := (mid - Vector2(0.5, 0.5)) * 2.0
			var to := g.position + dir * randf_range(60, 170) + push * randf_range(0.5, 1.4)
			var t := randf_range(0.55, 0.9)
			var tw := g.create_tween().set_parallel()
			tw.tween_property(g, "position:x", to.x, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(g, "position:y", to.y + 130, t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			tw.tween_property(g, "rotation", randf_range(-4, 4), t)
			tw.tween_property(g, "scale", Vector2.ONE * 0.35, t).set_ease(Tween.EASE_IN)
			tw.tween_property(g, "modulate:a", 0.0, 0.25).set_delay(t - 0.25)
			tw.chain().tween_callback(g.queue_free)


## Image rémanente laissée par une carte lancée à pleine vitesse.
func ghost(v: CardView, color: Color) -> void:
	if _crowded():
		return
	var s := TextureRect.new()
	s.texture = Cards.art(v.card.id)
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.size = v.size
	s.position = v.position
	s.pivot_offset = v.size * 0.5
	s.rotation = v.rotation
	s.scale = v.scale
	s.material = glow_material()
	s.modulate = Color(color, 0.45)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.24)
	tw.tween_callback(s.queue_free)


## Projectile lumineux avec traînée.
func orb(from: Vector2, to: Vector2, color: Color, time: float, width := 46.0) -> void:
	var s := Sprite2D.new()
	s.texture = dot()
	s.material = glow_material()
	s.modulate = color
	s.scale = Vector2.ONE * width / 32.0
	s.position = from
	var core := Sprite2D.new()
	core.texture = dot()
	core.scale = Vector2.ONE * 0.55
	s.add_child(core)
	var trail := CPUParticles2D.new()
	trail.texture = dot()
	trail.material = glow_material()
	trail.local_coords = false
	trail.amount = 30
	trail.lifetime = 0.3
	trail.gravity = Vector2.ZERO
	trail.spread = 180
	trail.initial_velocity_max = 50
	trail.scale_amount_min = 0.3
	trail.scale_amount_max = 0.9
	trail.color = color
	s.add_child(trail)
	add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "position", to, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(s.queue_free)


## Colonne de lumière : bonus, renaissance, soin.
func pillar(at: Vector2, color: Color, width := 130.0) -> void:
	if _crowded():
		return
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8)])
	g.fill_to = Vector2(0, 1)
	g.width = 8
	g.height = 64
	var s := Sprite2D.new()
	s.texture = g
	s.material = glow_material()
	s.modulate = color
	s.position = at
	s.scale = Vector2(width / 8.0, 4.2)
	add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale:x", 0.5, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(s.queue_free)


## Cercle de runes qui tourne : invocation, fusion, pouvoir.
func rune(at: Vector2, color: Color, width := 260.0, time := 0.8) -> void:
	if _crowded():
		return
	var s := stamp("fx_rune", at, width, color, 0.0, time)
	s.create_tween().tween_property(s, "rotation", 2.2, time)


## Pièces qui volent d'un point à un autre.
func coins(from: Vector2, to: Vector2, amount: int) -> void:
	for i in mini(amount, 10):
		var c := UiKit.Icon.make("coin", 30, UiKit.GOLD)
		c.size = Vector2(30, 30)
		c.position = from - c.size * 0.5
		c.modulate.a = 0.0
		add_child(c)
		var mid := from.lerp(to, 0.45) + Vector2(randf_range(-70, 70), randf_range(-110, -40))
		var start := from
		var tw := c.create_tween()
		tw.tween_interval(i * 0.045)
		tw.tween_property(c, "modulate:a", 1.0, 0.03)
		tw.tween_method(func(t: float) -> void:
			c.position = start.lerp(mid, t).lerp(mid.lerp(to, t), t) - c.size * 0.5, 0.0, 1.0, 0.42).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			Sfx.play("sell", -14.0, 1.3)
			c.queue_free())


## Rayons qui tournent derrière un titre de victoire.
func rays(at: Vector2, color: Color, time: float) -> void:
	var r := Rays.new()
	r.position = at
	r.modulate = Color(color, 0.0)
	r.material = glow_material()
	add_child(r)
	r.create_tween().tween_property(r, "rotation", 1.2, time)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 0.24, 0.25)
	tw.tween_interval(maxf(0.0, time - 0.6))
	tw.tween_property(r, "modulate:a", 0.0, 0.35)
	tw.tween_callback(r.queue_free)


## Bandeau qui traverse l'écran avec un titre, puis s'efface seul après `hold` secondes.
func banner(text: String, sub: String, color: Color, hold: float) -> Control:
	var view := get_viewport_rect().size
	var b := Control.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size = Vector2(view.x, 170)
	b.position = Vector2(0, view.y * 0.5 - 85)
	b.pivot_offset = b.size * 0.5
	b.z_index = 30
	add_child(b)
	b.draw.connect(func() -> void:
		var dark := Color(0.04, 0.015, 0.0, 0.88)
		var no := Color(dark, 0.0)
		for half: Array in [[0.0, 0.5, no, dark], [0.5, 1.0, dark, no]]:
			var x0: float = view.x * half[0]
			var x1: float = view.x * half[1]
			b.draw_polygon(PackedVector2Array([Vector2(x0, 12), Vector2(x1, 12), Vector2(x1, 158), Vector2(x0, 158)]),
				PackedColorArray([half[2], half[3], half[3], half[2]]))
			var c0 := Color(color, half[2].a)
			var c1 := Color(color, half[3].a)
			for y: float in [12.0, 155.0]:
				b.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + 4), Vector2(x0, y + 4)]),
					PackedColorArray([c0, c1, c1, c0])))
	var l := UiKit.title(text, 78, color)
	l.add_theme_constant_override("outline_size", 20)
	l.add_theme_color_override("font_outline_color", UiKit.BG)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.pivot_offset = b.size * 0.5
	if sub != "":
		l.offset_bottom = -34
		var s := UiKit.game_label(sub, 24)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(s)
		s.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		s.offset_top = -56
	b.scale = Vector2(1, 0.02)
	l.scale = Vector2.ONE * 2.2
	l.modulate.a = 0.0
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
	tw.tween_property(l, "modulate:a", 1.0, 0.1).set_delay(0.08)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(b, "modulate:a", 0.0, 0.18)
	tw.tween_property(b, "scale", Vector2(1.1, 0.1), 0.18).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(b.queue_free)
	return b


class Rays extends Node2D:
	func _draw() -> void:
		for i in 14:
			var a := TAU * i / 14.0
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * 700, Vector2.from_angle(a + 0.21) * 700]),
				PackedColorArray([Color.WHITE, Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))
