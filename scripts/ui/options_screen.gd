class_name OptionsScreen
extends Control
## Options : son, confort de jeu et données.


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 60
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 24)
	center.add_child(grid)

	var sound := _section(grid, "Son et vibrations")
	Overlays._slider(sound, "Musique", "music")
	Overlays._slider(sound, "Effets", "sfx")
	_switch(sound, "vibrate", "Vibrations", "vibration")
	var play := _section(grid, "Jeu et affichage")
	_speed(play)
	_switch(play, "spark", "Effets complets", "effects")
	_switch(play, "touch", "Secousses d'écran", "shake")
	_note(play, "Coupez les effets complets si le jeu ralentit sur votre téléphone.")

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	sound.add_child(actions)
	var tuto := UiKit.NeonButton.make("Refaire le tutoriel", "school", 20, Vector2(0, 58)).paint("blue")
	tuto.pressed.connect(Guide.start)
	actions.add_child(tuto)
	var wipe := UiKit.NeonButton.make("Effacer la progression", "delete", 20, Vector2(0, 58)).paint("red")
	wipe.pressed.connect(func() -> void:
		Overlays.confirm("Effacer tous les records et les parties en cours ? Cette action est définitive.", "Tout effacer", func() -> void:
			Profile.reset_progress()
			Game.toast.emit("Progression effacée", true)))
	play.add_child(wipe)
	if OS.is_debug_build():
		_switch(sound, "lock", "Version test : tout débloquer", "")
	UiKit.header(self, "Options", func() -> void: Main.I.go("menu"))
	UiKit.enter(grid.get_child(0).get_parent(), 0.0)


func _section(parent: Control, title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(540, 430)
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(UiKit.title(title, 32))
	return v


func _line(parent: Control, icon: String, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	parent.add_child(h)
	h.add_child(UiKit.Icon.make(icon, 34, UiKit.NEON_BRIGHT))
	var l := UiKit.label(text, 21, UiKit.TEXT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _switch(parent: Control, icon: String, text: String, key: String) -> void:
	var h := _line(parent, icon, text)
	var b := UiKit.NeonButton.make("Non", "", 19, Vector2(110, 54))
	var read := func() -> bool: return Profile.unlock_all if key == "" else bool(Profile.settings[key])
	var show := func() -> void:
		b.caption("Oui" if read.call() else "Non")
		b.paint("green" if read.call() else "gray")
	show.call()
	b.pressed.connect(func() -> void:
		if key == "":
			Profile.unlock_all = not Profile.unlock_all
		else:
			Profile.settings[key] = not Profile.settings[key]
		Profile.save_file()
		show.call()
		Sfx.vibrate(20))
	h.add_child(b)


func _speed(parent: Control) -> void:
	var h := _line(parent, "fast", "Vitesse des combats")
	var all: Array[UiKit.NeonButton] = []
	for i in CombatScreen.SPEEDS.size():
		var b := UiKit.NeonButton.make("x%d" % CombatScreen.SPEEDS[i], "", 19, Vector2(64, 54))
		all.append(b)
		b.pressed.connect(func() -> void:
			Profile.settings["speed"] = i
			Profile.save_file()
			_mark(all))
		h.add_child(b)
	_mark(all)


func _mark(all: Array[UiKit.NeonButton]) -> void:
	for i in all.size():
		all[i].paint("orange" if i == int(Profile.settings["speed"]) else "gray")


func _note(parent: Control, text: String) -> void:
	parent.add_child(UiKit.paragraph(text, 460, 16, UiKit.MUTED))
