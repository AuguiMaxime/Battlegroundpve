class_name MapScreen
extends Control
## La carte de la campagne : un parchemin où serpentent les 20 manches. Le pion du héros avance
## après chaque combat. Toucher une étape montre l'ennemi qui y attend.

## Vrai quand on arrive d'un combat : le pion marche, puis la manche suivante s'ouvre seule.
static var from_combat := false

const INK := Color("3d1c0a")

var _board: Control
var _token := Vector2.ZERO
var _token_hop := 0.0
var _time := 0.0
var _picked := 1
var _touched := false
var _fx: Fx
var _margin := Vector2.ZERO
var _title: Label
var _kind: Label
var _rule: Label
var _team: Control
var _go: UiKit.NeonButton


func _ready() -> void:
	Sfx.music("menu")
	_margin = UiKit.safe_margins(self)
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_map)
	_board.gui_input.connect(_tap)
	var diff: Dictionary = Campaign.DIFFICULTIES[Game.difficulty]
	UiKit.header(self, "%s · %s" % [Campaign.mission()["name"], diff["name"]], func() -> void:
		Game.save()
		Main.I.go("menu"))
	_build_hearts()
	_build_bar()
	_fx = Fx.new()
	add_child(_fx)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show(Game.turn)
	_arrive.call_deferred()


func _build_hearts() -> void:
	var p := UiKit.plate()
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -16 - _margin.y
	p.offset_left = p.offset_right
	p.offset_top = 10
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	p.add_child(row)
	for i in Game.max_hearts:
		row.add_child(UiKit.Icon.make("heart", 28, UiKit.HP if i < Game.hp else Color("3a1a12")))


func _build_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiKit.skin("panel", 40, 24, Color.WHITE, 0.7))
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_left = 16 + _margin.x
	bar.offset_right = -16 - _margin.y
	bar.offset_bottom = -8
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	bar.add_child(row)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size.x = 300
	row.add_child(col)
	_kind = UiKit.label("", 17, UiKit.MUTED, true)
	col.add_child(_kind)
	_title = UiKit.game_label("", 30, UiKit.GOLD)
	col.add_child(_title)
	_rule = UiKit.paragraph("", 390, 14, UiKit.TEXT)
	col.add_child(_rule)
	_team = Control.new()
	_team.custom_minimum_size.y = 112
	_team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_team)
	_go = UiKit.NeonButton.make("Préparer", "sword", 25, Vector2(210, 84)).paint("red")
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_go.pressed.connect(_start)
	row.add_child(_go)
	_team.resized.connect(func() -> void: _show(_picked))


func _start() -> void:
	_touched = true
	Main.I.go("game")


# --- Tracé ----------------------------------------------------------------------------------

func _paper() -> Rect2:
	return Rect2(_margin.x, 58, size.x - _margin.x - _margin.y, size.y - 58 - 152)


## Dix manches de gauche à droite, puis dix de droite à gauche.
func _node(turn: int) -> Vector2:
	var r := _paper()
	var i := turn - 1
	var col := i if i < 10 else 19 - i
	var x := r.position.x + 100.0 + (r.size.x - 200.0) * col / 9.0
	var y := r.position.y + r.size.y * (0.4 if i < 10 else 0.79)
	return Vector2(x, y + sin(i * 1.7) * r.size.y * 0.055)


func _radius(turn: int) -> float:
	return 42.0 if Campaign.is_boss(turn) else 25.0


func _draw_map() -> void:
	var b := _board
	var r := _paper()
	b.draw_texture_rect(UiKit.tex("parchment"), r, false)
	var font := UiKit.title_font()
	for c in Campaign.chapters().size():
		var info: Dictionary = Campaign.chapters()[c]
		var mid := (_node(c * 5 + 2) + _node(c * 5 + 4)) * 0.5
		var w := font.get_string_size(info["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var at := Vector2(mid.x - w * 0.5, r.position.y + r.size.y * (0.15 if c < 2 else 0.61))
		b.draw_string(font, at, info["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, (info["color"] as Color).darkened(0.45))
	# Pointillés entre les étapes
	for t in range(1, Campaign.ROUNDS):
		var from := _node(t)
		var to := _node(t + 1)
		var bow := (to - from).orthogonal().normalized() * (14.0 if t % 2 == 0 else -14.0)
		if t == 10:
			bow = Vector2(52, 0)
		var dots := int(from.distance_to(to) / 13.0)
		for i in range(1, dots):
			var k := float(i) / dots
			var p := from.lerp(to, k) + bow * sin(k * PI)
			if p.distance_to(from) > _radius(t) + 7 and p.distance_to(to) > _radius(t + 1) + 7:
				b.draw_circle(p, 3.6, Color("a3210f") if t < Game.turn else Color(INK, 0.45), true, -1, true)
	for t in range(1, Campaign.ROUNDS + 1):
		_draw_node(t)
	# Rencontres entre deux manches
	for t: int in Events.AFTER:
		var bow := (_node(t + 1) - _node(t)).orthogonal().normalized() * (14.0 if t % 2 == 0 else -14.0)
		var at := (_node(t) + _node(t + 1)) * 0.5 + bow
		var met := t < Game.turn
		b.draw_circle(at, 15, INK, true, -1, true)
		b.draw_circle(at, 12.5, Color("8a6f45") if met else Color("f0cf7a"), true, -1, true)
		UiKit.draw_icon(b, "check" if met else "star", at, 9, INK)
	UiKit.draw_face(b, Heroes.art(Game.hero), _token + Vector2(0, -58 - absf(sin(_token_hop)) * 22 - sin(_time * 3.0) * 4), 27, UiKit.GOLD)
	var tip := _token + Vector2(0, -22 - absf(sin(_token_hop)) * 22 - sin(_time * 3.0) * 4)
	b.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9, -10), tip + Vector2(9, -10)]), UiKit.GOLD)


func _draw_node(t: int) -> void:
	var b := _board
	var at := _node(t)
	var rad := _radius(t)
	var tint: Color = Campaign.chapters()[Campaign.chapter(t)]["color"]
	var done := t <= Game.results.size() and t < Game.turn
	if t == Game.turn:
		var pulse := 0.5 + 0.5 * sin(_time * 4.0)
		b.draw_circle(at, rad + 9 + pulse * 5, Color(UiKit.GOLD, 0.35 + 0.25 * pulse), true, -1, true)
	if t == _picked:
		b.draw_arc(at, rad + 8, 0, TAU, 48, Color("fff3d8"), 4.0, true)
	b.draw_circle(at + Vector2(0, 4), rad + 4, Color(0, 0, 0, 0.35), true, -1, true)
	if Campaign.is_boss(t):
		UiKit.draw_face(b, Cards.art(Campaign.lead(t, Game.run_seed, Game.difficulty)), at, rad, Color("d8391f") if t >= Game.turn else Color("8d6a3a"),
			Color.WHITE if t >= Game.turn else Color(0.55, 0.5, 0.45))
	else:
		b.draw_circle(at, rad + 3, INK, true, -1, true)
		b.draw_circle(at, rad, tint.darkened(0.15) if t >= Game.turn else tint.darkened(0.5), true, -1, true)
		b.draw_circle(at + Vector2(0, -rad * 0.3), rad * 0.62, Color(1, 1, 1, 0.12), true, -1, true)
	if done:
		# Une manche perdue reste marquée d'une croix.
		var won: bool = Game.results[t - 1] == "win"
		var badge := at + (Vector2(rad, -rad) * 0.72 if Campaign.is_boss(t) else Vector2.ZERO)
		if Campaign.is_boss(t):
			b.draw_circle(badge, 15, INK, true, -1, true)
		UiKit.draw_icon(b, "check" if won else "close", badge, 14, UiKit.GOOD if won else UiKit.BAD)
		return
	var font := UiKit.bold()
	var s := str(t)
	var fs := 24
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := at + Vector2(-w * 0.5, 8 if not Campaign.is_boss(t) else rad + 8)
	b.draw_string_outline(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0.08, 0.03, 0.01))
	b.draw_string(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _process(delta: float) -> void:
	_time += delta
	_board.queue_redraw()


# --- Étapes ---------------------------------------------------------------------------------

func _tap(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	_touched = true
	for t in range(1, Campaign.ROUNDS + 1):
		if _node(t).distance_to(e.position) < _radius(t) + 14:
			Sfx.play("click")
			_show(t)
			return


func _show(turn: int) -> void:
	_picked = turn
	var boss := Campaign.is_boss(turn)
	_title.text = Campaign.round_name(turn, Game.run_seed)
	UiKit.fit(_title, 290, 30)
	var chief := Campaign.has_chief(turn, Game.difficulty)
	var th: Dictionary = Campaign.theme_info(Campaign.theme(turn))
	if boss:
		_rule.text = Bosses.LIST[Campaign.boss(turn, Game.run_seed)]["power"] + (" " + Campaign.rage_text(Game.difficulty, Campaign.boss(turn, Game.run_seed)) if Campaign.has_rage(turn) else "")
	elif chief:
		_rule.text = "Chef %s : %s" % [Cards.card_name(th["chief"]), Campaign.aura_text(Campaign.theme(turn), Campaign.DIFFICULTIES[Game.difficulty]["aura"])]
	else:
		_rule.text = th["name"]
	_rule.visible = true
	_kind.text = "Manche %d / %d%s" % [turn, Campaign.ROUNDS, "  ·  BOSS" if boss else ""]
	_kind.add_theme_color_override("font_color", UiKit.BAD if boss else UiKit.MUTED)
	_go.enable(turn == Game.turn)
	_go.disabled = turn != Game.turn
	for c in _team.get_children():
		c.queue_free()
	var team := Campaign.team(turn, Game.difficulty, Game.run_seed)
	var w := minf(75.0, (_team.size.x - 8.0 * (team.size() - 1)) / maxf(1, team.size()))
	var x0 := (_team.size.x - team.size() * (w + 8) + 8) * 0.5
	for i in team.size():
		var v := CardView.make(team[i], w)
		v.position = Vector2(x0 + i * (w + 8), (112 - w * 1.5) * 0.5)
		_team.add_child(v)
		v.pop(0.7)


## Raconte le chapitre à sa première manche. Vrai si une fenêtre s'est ouverte.
func _tell() -> bool:
	var c := Campaign.chapter(Game.turn) + 1
	if Game.told >= c:
		return false
	Game.told = c
	Game.save()
	var info: Dictionary = Campaign.chapters()[c - 1]
	Overlays.story("Chapitre %d : %s" % [c, info["name"]], info["intro"], Cards.art(Campaign.lead(c * 5, Game.run_seed, Game.difficulty)), Campaign.round_name(c * 5, Game.run_seed), (info["color"] as Color).lightened(0.3))
	return true


func _arrive() -> void:
	var walk := from_combat and Game.turn > 1 and Game.results.size() == Game.turn - 1
	from_combat = false
	_token = _node(Game.turn)
	if not walk:
		_tell()
		return
	var from := _node(Game.turn - 1)
	_token = from
	await get_tree().create_timer(0.45).timeout
	if Game.results[-1] == "win":
		Sfx.play("power")
		_fx.sparks(from, UiKit.GOLD, 26, 420)
		_fx.ring(from, UiKit.GOLD, 90, 0.4)
	var to := _node(Game.turn)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_token", to, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_token_hop", PI * 3.0, 0.9)
	for i in 3:
		tw.tween_callback(Sfx.play.bind("place", -8.0, 1.2)).set_delay(0.3 * (i + 1))
	await tw.finished
	_fx.puff(to, 6, 80)
	_fx.ring(to, UiKit.GOLD, 80, 0.4)
	if _tell():
		return
	await get_tree().create_timer(1.3).timeout
	if not _touched and is_inside_tree() and Main.I.screen == self:
		Main.I.go("game")
