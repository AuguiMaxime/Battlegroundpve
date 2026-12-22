class_name CampaignScreen
extends Control
## Choix de la difficulté de la campagne, avec la progression de chacune.


## Largeur du contenu d'un panneau : cinq tiennent côte à côte.
const W := 204.0


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 64
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	center.add_child(row)
	var i := 0
	for id: String in Campaign.DIFFICULTIES:
		row.add_child(_panel(id, i))
		i += 1
	UiKit.header(self, "%s : choisissez la difficulté" % Missions.get_mission(Main.I.next_mission)["name"], func() -> void: Main.I.go("missions"))


func _saved(id: String) -> bool:
	return Game.has_save("campagne") and Profile.campaign_run.get("difficulty", "") == id and Profile.campaign_run.get("mission", Missions.SATAN) == Main.I.next_mission


func _panel(id: String, index: int) -> Control:
	var d: Dictionary = Campaign.DIFFICULTIES[id]
	var rec: Dictionary = Profile.campaign.get(Missions.record_key(Main.I.next_mission, id), {})
	var best := int(rec.get("best", 0))
	var wins := int(rec.get("wins", 0))
	var tint: Color = {"green": UiKit.GOOD, "orange": UiKit.GOLD, "red": UiKit.BAD, "purple": UiKit.SPELL, "gray": UiKit.ICE}[d["color"]]
	var b := UiKit.tile(Cards.art(d["art"]), Vector2(244, 540), Vector2(212, 290))
	b.pressed.connect(_choose.bind(id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	col.position = Vector2(20, 228)
	col.size = Vector2(W, 290)
	b.add_child(col)
	var t := UiKit.title(d["name"], 34, tint)
	t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_outline_color", UiKit.BG)
	col.add_child(t)
	var desc := UiKit.paragraph(d["desc"], W, 15)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size.y = 66
	col.add_child(desc)
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 5)
	col.add_child(facts)
	for f: Array in [["heart", UiKit.HP, str(d["hearts"])], ["skull", UiKit.TEXT, "%d %%" % roundi(d["power"] * 100)], ["coin", UiKit.GOLD, "+%d" % d["gold"]]]:
		if f[0] == "coin" and d["gold"] == 0:
			continue
		facts.add_child(UiKit.Icon.make(f[0], 24, f[1]))
		facts.add_child(UiKit.game_label(f[2] + " ", 18))
	# Progression
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(W, 30)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_style_box(UiKit.box(Color("140804"), Color("8a5a2a"), 2, 9, 0), Rect2(0, 3, W, 24))
		if best > 0:
			bar.draw_style_box(UiKit.box(tint.darkened(0.2), tint, 0, 6, 0), Rect2(4, 7, (W - 8.0) * best / Campaign.ROUNDS, 16)))
	col.add_child(bar)
	var p := UiKit.game_label("%d / %d manches" % [best, Campaign.ROUNDS] if wins == 0 else "Terminée %d fois" % wins, 16)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if wins > 0:
		var cup := UiKit.Icon.make("trophy", 54, UiKit.GOLD)
		cup.position = Vector2(176, 22)
		cup.size = Vector2(54, 54)
		b.add_child(cup)
	var saved := _saved(id)
	var play := UiKit.NeonButton.make("Manche %d" % int(Profile.campaign_run["turn"]) if saved else "Jouer", "play", 20, Vector2(W, 60)).paint(d["color"])
	play.pressed.connect(_choose.bind(id))
	col.add_child(play)
	UiKit.enter(b, index * 0.09)
	return b


func _choose(id: String) -> void:
	Sfx.play("click")
	if _saved(id):
		Overlays.resume_or_new("Campagne en cours : manche %d avec %s." % [int(Profile.campaign_run["turn"]), Heroes.LIST[Profile.campaign_run["hero"]]["name"]],
			func() -> void:
				if Game.resume("campagne"):
					Main.I.go("map"),
			_new.bind(id))
	elif Game.has_save("campagne"):
		Overlays.confirm("Une autre partie de campagne est en cours. La remplacer ?", "Remplacer", _new.bind(id))
	else:
		_new(id)


func _new(id: String) -> void:
	Main.I.next_mode = "campagne"
	Main.I.next_difficulty = id
	Main.I.go("sets")
