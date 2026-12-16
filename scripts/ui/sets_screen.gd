class_name SetsScreen
extends Control
## Choix des sets de la partie, de 1 à 3, dans tous les modes. Les sets verrouillés montrent
## leur niveau de déblocage. Un seul set : ses cartes se trouvent plus facilement.

const MIN := 1
const MAX := 3

var _picked: Array = []
var _tiles := {}
var _go: UiKit.NeonButton
var _count: Label
var _deck: UiKit.NeonButton


func _ready() -> void:
	Sfx.music("menu")
	var m := UiKit.safe_margins(self)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 66
	center.offset_bottom = -92
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	center.add_child(row)
	var i := 0
	for id: String in Sets.LIST:
		var t := _tile(id)
		row.add_child(t)
		UiKit.enter(t, i * 0.06)
		i += 1

	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 26)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 20 + m.x
	bar.offset_right = -20 - m.y
	bar.offset_top = -84
	bar.offset_bottom = -14
	_count = UiKit.game_label("", 21)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_count)
	_deck = UiKit.NeonButton.make("Deck", "book", 20, Vector2(170, 66)).paint("purple")
	_deck.pressed.connect(func() -> void:
		Main.I.next_sets = _picked.duplicate()
		Profile.last_sets = _picked.duplicate()
		Profile.save_file()
		Main.I.go("deck"))
	bar.add_child(_deck)
	var dice := UiKit.NeonButton.make("Au hasard", "cycle", 20, Vector2(200, 66)).paint("blue")
	dice.pressed.connect(_random)
	bar.add_child(dice)
	_go = UiKit.NeonButton.make("Valider", "play", 22, Vector2(280, 66)).paint("green")
	_go.pressed.connect(_confirm)
	bar.add_child(_go)
	UiKit.header(self, "Touchez 1, 2 ou 3 sets pour les jouer", back)
	for s: Variant in Sets.clean(Profile.last_sets):
		if Profile.unlocked("set", s) and _picked.size() < MAX:
			_picked.append(s)
	_update()


static func back() -> void:
	Main.I.go({"marathon": "marathon", "campagne": "campaign"}.get(Main.I.next_mode, "menu"))


func _random() -> void:
	var all := Profile.sets()
	all.shuffle()
	_picked = all.slice(0, MAX)
	Sfx.play("click")
	_update()


func _tile(id: String) -> Control:
	var s: Dictionary = Sets.LIST[id]
	var open := Profile.unlocked("set", id)
	var b := UiKit.tile(Cards.art(s["art"]), Vector2(200, 530), Vector2(168, 210))
	b.pressed.connect(_toggle.bind(id))
	if not open:
		(b.get_child(0) as Control).modulate = Color(0.28, 0.25, 0.25)
	var icon := UiKit.Icon.make(s["icon"] if open else "lock", 50, s["color"] if open else UiKit.MUTED)
	icon.position = Vector2(75, 158)
	icon.size = Vector2(50, 50)
	b.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 7)
	col.position = Vector2(19, 212)
	col.size = Vector2(162, 300)
	b.add_child(col)
	var n := UiKit.game_label(s["name"], 24, s["color"])
	UiKit.fit(n, 162, 24)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(n)
	if not open:
		_para(col, "À débloquer à la boutique", 17, UiKit.TEXT)
		_para(col, s["desc"], 15, UiKit.MUTED)
		return b
	_para(col, s["desc"], 15, UiKit.MUTED)
	_para(col, s["power"], 17, UiKit.NEON_BRIGHT)
	var values: Array = s["values"]
	if s.has("texts"):
		_para(col, s["synergy"], 15, UiKit.TEXT)
	else:
		_para(col, (s["synergy"] as String).replace("{v}", "%d/%d/%d" % values).replace("+%d/%d/%d/+%d/%d/%d" % (values + values), "+%d/%d/%d" % values), 15, UiKit.TEXT)
	var see := UiKit.NeonButton.make("%d cartes" % (Sets.cards(id).size() + Sets.spells(id).size()), "eye", 15, Vector2(162, 46)).paint("gray")
	see.pressed.connect(show_cards.bind(id))
	see.position = Vector2(19, 466)
	see.size = Vector2(162, 46)
	b.add_child(see)
	# Set choisi : tout le cadre s'allume en vert, avec une coche.
	var tick := Control.new()
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.visible = false
	b.add_child(tick)
	tick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tick.draw.connect(func() -> void:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(0.35, 1.0, 0.45, 0.12)
		g.border_color = Color("6dff7a")
		g.set_border_width_all(6)
		g.set_corner_radius_all(16)
		g.shadow_color = Color(0.35, 1.0, 0.45, 0.55)
		g.shadow_size = 18
		tick.draw_style_box(g, Rect2(Vector2.ZERO, tick.size).grow(4))
		tick.draw_circle(Vector2(tick.size.x - 26, 26), 22, Color("1f8a2e"), true, -1, true)
		tick.draw_circle(Vector2(tick.size.x - 26, 26), 22, Color("6dff7a"), false, 3, true)
		UiKit.draw_icon(tick, "check", Vector2(tick.size.x - 26, 26), 15, Color.WHITE))
	_tiles[id] = [b, tick]
	return b


func _para(parent: Control, text: String, fs: int, color: Color) -> void:
	var l := UiKit.paragraph(text, 162, fs, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)


func _toggle(id: String) -> void:
	if not Profile.unlocked("set", id):
		Sfx.play("error")
		Game.toast.emit("À débloquer à la boutique", false)
		return
	if id in _picked:
		_picked.erase(id)
	elif _picked.size() >= MAX:
		Sfx.play("error")
		Game.toast.emit("Trois sets au maximum", false)
		return
	else:
		_picked.append(id)
	Sfx.play("click")
	Sfx.vibrate(10)
	_update()


func _update() -> void:
	for id: String in _tiles:
		var on: bool = id in _picked
		_tiles[id][1].visible = on
		_tiles[id][0].modulate = Color.WHITE if on or _picked.is_empty() else Color(0.72, 0.72, 0.72)
	var ok := _picked.size() >= MIN
	_go.enable(ok)
	_go.disabled = not ok
	# Le deck se règle seulement quand on mélange des sets.
	_deck.visible = _picked.size() > 1
	if _picked.size() > 1:
		var n := DeckScreen.pool(_picked).size() - Profile.removed_for(_picked).size()
		_deck.caption("Deck : %d" % n)
	_count.text = "Aucun set choisi" if not ok else " + ".join(_picked.map(func(id: String) -> String: return Sets.LIST[id]["name"]))


## Validation : on rappelle les sets choisis avant de passer au héros.
func _confirm() -> void:
	var names := _picked.map(func(id: String) -> String: return Sets.LIST[id]["name"])
	var text := "Vous allez jouer avec %s, plus les cartes neutres." % (" et ".join(names) if names.size() <= 2 else "%s, %s et %s" % names)
	if _picked.size() > 1:
		text += "\nDeck : %d cartes de set." % (DeckScreen.pool(_picked).size() - Profile.removed_for(_picked).size())
	Overlays.confirm(text, "C'est parti", _start, "green")


func _start() -> void:
	Main.I.next_sets = _picked.duplicate()
	Profile.last_sets = _picked.duplicate()
	Profile.save_file()
	Main.I.go("heroes")


## Toutes les cartes d'un set, dans une fenêtre.
static func show_cards(id: String) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.title(Sets.LIST[id]["name"], 40, Sets.LIST[id]["color"]))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1150, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	v.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.custom_minimum_size.x = 1130
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 14)
	scroll.add_child(flow)
	for c: String in Sets.cards(id) + Sets.spells(id):
		flow.add_child(CollectionScreen.holder(c, 146.0))
	Main.I.open(v)
