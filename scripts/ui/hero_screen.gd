class_name HeroScreen
extends Control
## Choix du héros : la galerie à gauche, le héros choisi et son pouvoir à droite.

const W := 112.0

var _picked := ""
var _rings := {}
var _info: VBoxContainer


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 62
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	center.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	row.add_child(grid)
	var i := 0
	for id: String in Heroes.LIST:
		var b := _portrait(id)
		grid.add_child(b)
		UiKit.enter(b, i * 0.03)
		i += 1
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(440, 590)
	row.add_child(p)
	_info = VBoxContainer.new()
	_info.alignment = BoxContainer.ALIGNMENT_CENTER
	_info.add_theme_constant_override("separation", 8)
	p.add_child(_info)
	UiKit.header(self, "Choisissez votre héros", func() -> void: Main.I.go("sets" if Main.I.next_mode in ["campagne", "marathon"] else "menu"))
	_build_sets()
	var last := Profile.last_hero
	_show(last if Heroes.LIST.has(last) and Profile.unlocked("hero", last) else "raph")


## Rappel des sets de la partie, en haut à droite.
func _build_sets() -> void:
	if Main.I.next_sets.is_empty():
		return
	var p := UiKit.plate()
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -16 - UiKit.safe_margins(self).y
	p.offset_left = p.offset_right
	p.offset_top = 10
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	for s: String in Main.I.next_sets:
		row.add_child(UiKit.Icon.make(Sets.LIST[s]["icon"], 26, Sets.LIST[s]["color"]))
		row.add_child(UiKit.game_label(Sets.LIST[s]["name"], 17))


func _portrait(id: String) -> Control:
	var open := Profile.unlocked("hero", id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(W, W * 1.5)
	b.pivot_offset = b.custom_minimum_size * 0.5
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		if _picked == id:
			ring.draw_style_box(UiKit.box(UiKit.GOLD, Color.WHITE, 2, 14, 0), Rect2(Vector2.ZERO, b.custom_minimum_size).grow(5)))
	b.add_child(ring)
	_rings[id] = ring
	var p := UiKit.portrait(Heroes.art(id), Heroes.LIST[id]["name"], W, "frame_gold" if open else "frame_enemy")
	if not open:
		p.modulate = Color(0.32, 0.3, 0.3)
	b.add_child(p)
	if not open:
		var lock := UiKit.Icon.make("lock", 44, UiKit.TEXT)
		lock.position = Vector2(W * 0.5 - 22, W * 0.5 - 18)
		lock.size = Vector2(44, 44)
		b.add_child(lock)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		_show(id))
	return b


func _show(id: String) -> void:
	_picked = id
	for r: Control in _rings.values():
		r.queue_redraw()
	for c in _info.get_children():
		_info.remove_child(c)
		c.queue_free()
	var h: Dictionary = Heroes.LIST[id]
	var open := Profile.unlocked("hero", id)
	var holder := CenterContainer.new()
	holder.add_child(UiKit.portrait(Heroes.art(id), h["name"], 190))
	_info.add_child(holder)
	var lines := [
		[h["title"], 19, UiKit.MUTED],
		["%s · %s" % [h["power"], "%d or" % h["cost"] if h["cost"] > 0 else "gratuit"], 23, UiKit.NEON_BRIGHT],
		# Valeurs du premier tour
		[(h["desc"] as String).replace("{a}", "1").replace("{b}", "3").replace("{c}", "1"), 19, UiKit.TEXT],
	]
	var rec: Dictionary = Profile.records.get(id, {})
	if int(rec.get("best", 0)) > 0:
		lines.append(["Record en survie : tour %d" % int(rec["best"]), 16, UiKit.GOLD])
	for line: Array in lines:
		var l := UiKit.paragraph(line[0], 380, line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_info.add_child(l)
	var go := UiKit.NeonButton.make("Jouer avec %s" % h["name"] if open else "Se débloque au niveau %d" % Progress.unlock_level("hero", id),
		"play" if open else "lock", 21, Vector2(380, 66)).paint("green" if open else "gray")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.disabled = not open
	go.pressed.connect(_start)
	_info.add_child(go)


func _start() -> void:
	Sfx.play("power")
	Profile.last_hero = _picked
	Game.new_run(_picked, Main.I.next_mode, Main.I.next_difficulty, Main.I.next_sets)
	Main.I.go("map" if Main.I.next_mode == "campagne" else "game")
