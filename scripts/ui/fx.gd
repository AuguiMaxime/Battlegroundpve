class_name Fx
extends Control
## Couche d'effets visuels : chiffres, particules, projectiles, éclairs et ondes.

static var _dot: Texture2D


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
	var p := CPUParticles2D.new()
	p.texture = dot()
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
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
		l.width = 11.0 if layer == 0 else 4.0
		l.default_color = Color(UiKit.ICE, 0.55) if layer == 0 else Color.WHITE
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
	p.amount = 26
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
