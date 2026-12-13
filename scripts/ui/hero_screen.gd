class_name HeroScreen
extends Control
## Choix du héros.


func _ready() -> void:
	Sfx.music("menu")
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(UiKit.title("Choisissez votre héros", 50))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	v.add_child(row)
	var i := 0
	for id: String in Heroes.LIST:
		row.add_child(_card(id, i))
		i += 1
	var back := UiKit.NeonButton.make("Retour", "home")
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: Main.I.go("menu"))
	v.add_child(back)


func _card(id: String, index: int) -> Control:
	var h: Dictionary = Heroes.LIST[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(270, 490)
	b.add_theme_stylebox_override("normal", UiKit.box(Color(UiKit.PANEL, 0.96), UiKit.NEON, 3, 18, 0))
	b.add_theme_stylebox_override("hover", UiKit.box(Color("2c1204"), UiKit.GOLD, 3, 18, 0))
	b.add_theme_stylebox_override("pressed", UiKit.box(Color("43200a"), UiKit.GOLD, 3, 18, 0))
	var art := TextureRect.new()
	art.texture = Heroes.art(id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(8, 8)
	art.size = Vector2(254, 381)
	var mat := ShaderMaterial.new()
	mat.shader = CardView.SHADER
	mat.set_shader_parameter("card_size", art.size)
	mat.set_shader_parameter("radius", 12.0)
	art.material = mat
	b.add_child(art)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.position = Vector2(14, 300)
	info.size = Vector2(242, 180)
	b.add_child(info)
	var lines := [
		[h["name"], 27, UiKit.GOLD], [h["title"], 16, UiKit.MUTED],
		["%s · %d or" % [h["power"], h["cost"]], 18, UiKit.NEON_BRIGHT], [h["desc"], 16, UiKit.TEXT],
	]
	for line: Array in lines:
		var l := UiKit.paragraph(line[0], 242, line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_child(l)
	var r: Dictionary = Profile.records.get(id, {})
	if int(r.get("best", 0)) > 0:
		var rec := UiKit.label("Record : tour %d%s" % [int(r["best"]), " · %d victoire(s)" % int(r["wins"]) if int(r["wins"]) > 0 else ""], 15, UiKit.GOLD, true)
		rec.add_theme_constant_override("outline_size", 6)
		rec.add_theme_color_override("font_outline_color", UiKit.BG)
		rec.position = Vector2(20, 16)
		b.add_child(rec)
	b.pressed.connect(func() -> void:
		Sfx.play("power")
		Game.new_run(id)
		Main.I.go("game"))
	b.modulate.a = 0.0
	b.create_tween().tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.08 * index)
	return b
