class_name MenuScreen
extends Control
## Accueil : reprise, nouvelle partie, collection et réglages.

const SHOWCASE := ["gorille", "phenix", "ours_alpha", "satan", "zeus"]


func _ready() -> void:
	Sfx.music("menu")
	_fan()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 70 + UiKit.safe_margins(self).x
	box.offset_right = box.offset_left + 470
	var name_l := UiKit.title("Mini\nBattleground", 60)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(name_l)
	var best := Profile.best_turn()
	box.add_child(UiKit.label("Recrutez, fusionnez, survivez." if best == 0 else "Record : tour %d" % best, 20, UiKit.MUTED))
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	box.add_child(gap)
	if Game.has_save():
		var r := Profile.run
		_button(box, "Continuer · tour %d, %s" % [int(r["turn"]), Heroes.LIST[r["hero"]]["name"]], "play", func() -> void:
			if Game.resume():
				Main.I.go("game"), "green")
	_button(box, "Nouvelle partie", "sword", _new_game, "red")
	_button(box, "Collection", "book", func() -> void: Main.I.go("collection"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_button(row, "Réglages", "gear", Overlays.settings, "gray")
	_button(row, "Aide", "help", Overlays.help, "gray")


func _button(parent: Control, text: String, icon: String, action: Callable, color := "orange") -> void:
	var b := UiKit.NeonButton.make(text, icon, 22, Vector2(0, 64)).paint(color)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)


func _new_game() -> void:
	if Game.has_save():
		Overlays.confirm("Une partie est en cours. La remplacer par une nouvelle ?", "Nouvelle partie", func() -> void: Main.I.go("heroes"))
	else:
		Main.I.go("heroes")


func _fan() -> void:
	var view := get_viewport_rect().size
	var r := minf(view.y, 760.0) * 0.94
	var pivot := Vector2(view.x * 0.71, view.y * 0.48 + r)
	for i in SHOWCASE.size():
		var a := (i - 2) * 0.18
		var v := CardView.make(CardInst.make(SHOWCASE[i]), 200)
		add_child(v)
		var at := pivot + Vector2.UP.rotated(a) * r - v.size * 0.5
		v.position = Vector2(view.x * 0.7 - 120, view.y + 40)
		v.modulate.a = 0.0
		var tw := v.create_tween().set_parallel()
		tw.tween_property(v, "position", at, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1 + i * 0.07)
		tw.tween_property(v, "rotation", a, 0.6).set_delay(0.1 + i * 0.07)
		tw.tween_property(v, "modulate:a", 1.0, 0.2).set_delay(0.1 + i * 0.07)
		tw.chain().tween_callback(_float.bind(v, at.y, i))


func _float(v: CardView, y: float, i: int) -> void:
	var tw := v.create_tween().set_loops()
	tw.tween_property(v, "position:y", y - 10, 1.6 + i * 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(v, "position:y", y, 1.6 + i * 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
