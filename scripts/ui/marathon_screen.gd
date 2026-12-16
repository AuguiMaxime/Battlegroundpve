class_name MarathonScreen
extends Control
## Présentation du Marathon : les règles, les meilleures courses, jouer ou reprendre.


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 62
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	center.add_child(row)
	var art := UiKit.portrait(Cards.art("mort"), "La Mort", 330, "frame_enemy")
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(760, 590)
	row.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 11)
	p.add_child(v)
	for line: Array in [
		["infinite", UiKit.NEON_BRIGHT, "Des étapes sans fin, et des ennemis toujours plus puissants."],
		["skull", UiKit.BAD, "Un boss toutes les 5 étapes. Le vaincre rend un cœur et offre un bonus."],
		["up", UiKit.ICE, "Toutes les 10 étapes, les ennemis gagnent une mutation, et vous +1 or par tour."],
		["heart", UiKit.HP, "Une défaite coûte un cœur, puis un de plus toutes les 25 étapes."],
		["trophy", UiKit.GOLD, "Chaque victoire rapporte des points : 10 par étape, triplés pour un boss."],
	]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.add_child(UiKit.Icon.make(line[0], 34, line[1]))
		var t := UiKit.paragraph(line[2], 650, 19)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
		v.add_child(h)
	v.add_child(UiKit.label("Vos meilleures courses", 24, UiKit.GOLD, true))
	if Profile.marathon.is_empty():
		v.add_child(UiKit.label("Aucune course pour l'instant. La première fera un record !", 18, UiKit.MUTED))
	for i in Profile.marathon.size():
		v.add_child(_line(i, Profile.marathon[i]))
	# Une course en cours : la reprendre, ou en commencer une nouvelle.
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	v.add_child(buttons)
	if Game.has_save("marathon"):
		var r := Profile.marathon_run
		var name: String = Heroes.LIST[r["hero"]]["name"] if Heroes.LIST.has(r.get("hero", "")) else "?"
		var go_on := UiKit.NeonButton.make("Reprendre · étape %d (%s)" % [int(r["turn"]), name], "play", 22, Vector2(390, 66)).paint("green")
		go_on.pressed.connect(func() -> void:
			Sfx.play("click")
			if Game.resume("marathon"):
				Main.I.go("game"))
		buttons.add_child(go_on)
		var fresh := UiKit.NeonButton.make("Nouvelle course", "replay", 22, Vector2(300, 66)).paint("orange")
		fresh.pressed.connect(func() -> void:
			Sfx.play("click")
			Overlays.confirm("Commencer une nouvelle course ? La course en cours (étape %d) sera abandonnée." % int(r["turn"]), "Recommencer", _new))
		buttons.add_child(fresh)
	else:
		var play := UiKit.NeonButton.make("Jouer", "play", 24, Vector2(420, 68)).paint("green")
		play.pressed.connect(func() -> void:
			Sfx.play("click")
			_new())
		buttons.add_child(play)
	UiKit.header(self, "Marathon", func() -> void: Main.I.go("menu"))


func _line(rank: int, r: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var tint: Color = UiKit.GOLD if rank == 0 else UiKit.TEXT
	for cell: Array in [[str(rank + 1), 30], [Heroes.LIST[r["hero"]]["name"] if Heroes.LIST.has(r["hero"]) else "?", 170],
			["Étape %d" % int(r["step"]), 140], ["%s points" % UiKit.short(int(r["score"])), 170]]:
		var l := UiKit.label(cell[0], 20, tint, true)
		l.custom_minimum_size.x = cell[1]
		h.add_child(l)
	for s: Variant in r.get("sets", []):
		if Sets.LIST.has(s):
			h.add_child(UiKit.Icon.make(Sets.LIST[s]["icon"], 26, Sets.LIST[s]["color"]))
	return h


## Jouer : reprend la course en cours s'il y en a une, sinon en commence une.
func _play() -> void:
	if Game.has_save("marathon") and Game.resume("marathon"):
		Main.I.go("game")
	else:
		_new()


func _new() -> void:
	Main.I.next_mode = "marathon"
	Main.I.go("sets")
