class_name ProgressScreen
extends Control
## Niveau du joueur, récompenses à venir et choix du plateau.


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 62
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	v.add_child(bar(Profile.xp, 1150))
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	grid.add_child(_cell(1, ["3 sets, 4 héros", "Départ", "flag", UiKit.GOLD]))
	for l in range(2, Progress.MAX_LEVEL + 1):
		grid.add_child(_cell(l, Progress.reward_info(l)))
	v.add_child(UiKit.label("Votre plateau", 22, UiKit.NEON_BRIGHT, true))
	_boards = HBoxContainer.new()
	_boards.add_theme_constant_override("separation", 10)
	v.add_child(_boards)
	_fill_boards()
	UiKit.header(self, "Progression", func() -> void: Main.I.go("menu"))


var _boards: HBoxContainer


## Barre d'expérience avec le niveau dans un médaillon.
static func bar(xp: int, width: float) -> Control:
	var at := Progress.level_of(xp)
	var level: int = at[0]
	var full := level >= Progress.MAX_LEVEL
	var need := Progress.need(level)
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 52)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_style_box(UiKit.box(Color("140804"), Color("d9a441"), 3, 12, 0), Rect2(26, 11, width - 26, 30))
		var k := 1.0 if full else float(at[1]) / need
		if k > 0.02:
			c.draw_style_box(UiKit.box(Color("8a3fd0"), Color("c98bff"), 0, 8, 0), Rect2(30, 15, (width - 34) * k, 22))
		c.draw_texture_rect(UiKit.tex("gem_tier"), Rect2(0, 0, 52, 52), false)
		_text(c, str(level), Vector2(26, 26), 25)
		_text(c, "Niveau maximum" if full else "%d / %d XP" % [at[1], need], Vector2(width * 0.5 + 13, 26), 18))
	return c


static func _text(c: Control, s: String, at: Vector2, fs: int) -> void:
	var font := UiKit.bold()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - w * 0.5, at.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	c.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.06, 0.02, 0))
	c.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _cell(level: int, info: Array) -> Control:
	var open := Profile.unlock_all or Profile.level() >= level
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(108, 172)
	p.add_theme_stylebox_override("panel", UiKit.skin("panel" if open else "panel_dark", 40, 8, Color.WHITE, 0.6))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var n := UiKit.game_label(str(level), 19, UiKit.GOLD if open else UiKit.MUTED)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var i := UiKit.Icon.make(info[2] if open else "lock", 44, info[3] if open else Color("7a6a5c"))
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	for line: Array in [[info[0], 15, UiKit.TEXT], [info[1], 13, UiKit.MUTED]]:
		var l := UiKit.paragraph(line[0], 94, line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return p


func _fill_boards() -> void:
	for c in _boards.get_children():
		c.queue_free()
	for id: String in Progress.BOARDS:
		var info: Array = Progress.BOARDS[id]
		var open := Profile.unlocked("board", id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(183, 84)
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UiKit.box(Color("140804"), UiKit.GOLD if Profile.board == id else Color("6b4a2a"), 4, 10, 0))
		var t := TextureRect.new()
		t.texture = UiKit.tex("board_stone")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.modulate = info[1] if open else Color(0.3, 0.3, 0.3)
		b.add_child(t)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		var l := UiKit.game_label(info[0] if open else "Niveau %d" % Progress.unlock_level("board", id), 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.pressed.connect(func() -> void:
			if not open:
				Sfx.play("error")
				return
			Sfx.play("click")
			Profile.board = id
			Profile.save_file()
			_fill_boards())
		_boards.add_child(b)
