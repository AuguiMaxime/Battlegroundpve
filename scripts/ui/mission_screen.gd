class_name MissionScreen
extends Control
## Choix de la mission de la Campagne, puis de sa difficulté (CampaignScreen).

const TILE := Vector2(232, 300)
const ART := Vector2(200, 170)


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 66
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	center.add_child(grid)
	var i := 0
	for id: String in Missions.ids():
		grid.add_child(_tile(id, i))
		i += 1
	UiKit.header(self, "Campagne : choisissez une mission", func() -> void: Main.I.go("menu"))


func _tile(id: String, index: int) -> Control:
	var m := Missions.get_mission(id)
	var b := UiKit.tile(Cards.art(m["final"]), TILE, ART)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		Main.I.next_mission = id
		Main.I.go("campaign"))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	col.position = Vector2(14, 150)
	col.size = Vector2(TILE.x - 28, 136)
	b.add_child(col)
	var t := UiKit.title(m["name"], 24, UiKit.GOLD)
	UiKit.fit(t, TILE.x - 28, 24)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", UiKit.BG)
	col.add_child(t)
	var desc := UiKit.paragraph(m["desc"], TILE.x - 28, 13)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size.y = 54
	col.add_child(desc)
	var won := 0
	var best := 0
	for d: String in Campaign.DIFFICULTIES:
		var r: Dictionary = Profile.campaign.get(Missions.record_key(id, d), {})
		won += int(int(r.get("wins", 0)) > 0)
		best = maxi(best, int(r.get("best", 0)))
	var status := "Boss : %s" % Bosses.LIST[m["final"]]["name"]
	if Game.has_save("campagne") and Profile.campaign_run.get("mission", Missions.SATAN) == id:
		status = "En cours : manche %d" % int(Profile.campaign_run["turn"])
	elif won > 0:
		status = "Terminée en %d difficulté%s" % [won, "s" if won > 1 else ""]
	elif best > 0:
		status = "Record : manche %d / %d" % [best, Campaign.ROUNDS]
	var s := UiKit.game_label(status, 15, UiKit.GOOD if won > 0 else UiKit.TEXT)
	UiKit.fit(s, TILE.x - 28, 15)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(s)
	if won > 0:
		var cup := UiKit.Icon.make("trophy", 40, UiKit.GOLD)
		cup.position = Vector2(TILE.x - 52, 14)
		cup.size = Vector2(40, 40)
		b.add_child(cup)
	UiKit.enter(b, index * 0.04)
	return b
