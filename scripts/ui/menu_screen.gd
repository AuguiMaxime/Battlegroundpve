class_name MenuScreen
extends Control
## Accueil : les modes de jeu en grandes tuiles, puis tutoriel, options et records.

const TILE := 280.0


func _ready() -> void:
	Sfx.music("menu")
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var name_l := UiKit.title("Mini Battleground", 58)
	name_l.add_theme_constant_override("outline_size", 18)
	name_l.add_theme_color_override("font_outline_color", UiKit.BG)
	box.add_child(name_l)
	var xp := ProgressScreen.bar(Profile.xp, 420)
	xp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(xp)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var camp := "20 manches, 4 boss, 3 difficultés"
	if Game.has_save("campagne"):
		camp = "En cours : manche %d" % int(Profile.campaign_run["turn"])
	var surv := "15 tours, Satan au bout"
	if Game.has_save():
		surv = "En cours : tour %d" % int(Profile.run["turn"])
	elif Profile.best_turn() > 0:
		surv = "Record : tour %d" % Profile.best_turn()
	_tile(row, "satan", "Campagne", camp, "flag", _campaign)
	_tile(row, "phenix", "Survie", surv, "shield", _survival)
	var mara := "Sans fin, toujours plus dur"
	if Game.has_save("marathon"):
		mara = "En cours : étape %d" % int(Profile.marathon_run["turn"])
	elif not Profile.marathon.is_empty():
		mara = "Record : %s points" % UiKit.short(int(Profile.marathon[0]["score"]))
	_tile(row, "mort", "Marathon", mara, "infinite", func() -> void: _offer_tuto(func() -> void: Main.I.go("marathon")))
	_tile(row, "ours_alpha", "Collection", "%d cartes à découvrir" % (Cards.MINIONS.size() + Cards.SPELLS.size()), "book",
		func() -> void: Main.I.go("collection"))

	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 14)
	box.add_child(bar)
	_button(bar, "Progression", "star", func() -> void: Main.I.go("progress"), "green")
	_button(bar, "Tutoriel", "school", Guide.start, "blue")
	_button(bar, "Options", "gear", func() -> void: Main.I.go("options"), "orange")
	_button(bar, "Records", "trophy", Overlays.records, "purple")
	_button(bar, "Quitter", "exit", func() -> void: get_tree().quit(), "gray")


func _tile(row: Control, art: String, title: String, sub: String, icon: String, action: Callable) -> void:
	var b := UiKit.tile(Cards.art(art), Vector2(TILE, 448), Vector2(TILE - 34, 412))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		Sfx.vibrate(10)
		action.call())
	var i := UiKit.Icon.make(icon, 58, UiKit.GOLD)
	i.position = Vector2(TILE * 0.5 - 29, 296)
	i.size = Vector2(58, 58)
	b.add_child(i)
	var t := UiKit.title(title, 38, UiKit.GOLD)
	t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_outline_color", UiKit.BG)
	t.position = Vector2(10, 348)
	t.size = Vector2(TILE - 20, 50)
	b.add_child(t)
	var s := UiKit.game_label(sub)
	UiKit.fit(s, TILE - 50, 18)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.position = Vector2(10, 398)
	s.size = Vector2(TILE - 20, 26)
	b.add_child(s)
	row.add_child(b)
	UiKit.enter(b, row.get_child_count() * 0.09)


func _button(parent: Control, text: String, icon: String, action: Callable, color: String) -> void:
	var b := UiKit.NeonButton.make(text, icon, 19, Vector2(192, 64)).paint(color)
	b.pressed.connect(action)
	parent.add_child(b)


## Première partie : le tutoriel est proposé avant tout.
func _offer_tuto(then: Callable) -> void:
	if Profile.seen_help:
		then.call()
		return
	Overlays.first_time(then)


func _campaign() -> void:
	_offer_tuto(func() -> void: Main.I.go("campaign"))


func _survival() -> void:
	_offer_tuto(func() -> void:
		if not Game.has_save():
			_new_survival()
			return
		var r := Profile.run
		Overlays.resume_or_new("Partie en cours : tour %d avec %s." % [int(r["turn"]), Heroes.LIST[r["hero"]]["name"]],
			func() -> void:
				if Game.resume():
					Main.I.go("game"),
			_new_survival))


func _new_survival() -> void:
	Main.I.next_mode = "survie"
	Main.I.next_sets = Profile.random_sets()
	Main.I.go("heroes")
