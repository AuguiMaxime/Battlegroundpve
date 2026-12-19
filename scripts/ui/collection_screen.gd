class_name CollectionScreen
extends Control
## Toutes les cartes du jeu, par catégorie. Un appui ouvre la fiche.

## Largeur des cartes : la plus grande qui fait tout tenir à l'écran, sans descendre sous MIN_W
## (au-delà, on fait défiler).
const MAX_W := 200.0
const MIN_W := 128.0
const GAP := 12.0

var _scroll: ScrollContainer
var _grid: HFlowContainer
var _tabs := {}


func _ready() -> void:
	Sfx.music("menu")
	var m := UiKit.safe_margins(self)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 30 + m.x
	v.offset_right = -30 - m.y
	v.offset_top = 14
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var back := UiKit.NeonButton.make("", "back", 22, Vector2(64, 56)).paint("gray")
	back.pressed.connect(func() -> void: Main.I.go("menu"))
	top.add_child(back)
	var title := UiKit.title("Collection", 38)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(title)
	# Les onglets sur leur propre ligne, qui se partagent la largeur de l'écran.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)
	var tabs := []
	for s: String in Sets.LIST:
		tabs.append([Sets.LIST[s]["name"], Sets.LIST[s]["icon"], Sets.LIST[s]["color"], Sets.cards(s) + Sets.spells(s)])
	tabs.append(["Neutres", "grid", UiKit.TEXT, Cards.MINIONS.keys().filter(func(id: String) -> bool: return Sets.of(id) == "")])
	tabs.append(["Sorts neutres", "bolt", UiKit.SPELL, Cards.SPELLS.keys().filter(func(id: String) -> bool: return Cards.genre(id) == "")])
	tabs.append(["Spéciales", "star", UiKit.GOLD, Cards.SPECIALS.keys()])
	tabs.append(["Invocations", "cycle", UiKit.MUTED, Cards.TOKENS.keys()])
	tabs.append(["Boss", "flame", UiKit.BAD, Bosses.LIST.keys()])
	for t: Array in tabs:
		var b := UiKit.NeonButton.make("", t[1], 22, Vector2(0, 50)).paint("gray")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = t[0]
		b.pressed.connect(_show.bind(t))
		_tabs[t[0]] = b
		bar.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	v.add_child(_scroll)
	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_scroll.add_child(_grid)
	_title = title
	await get_tree().process_frame
	_show(tabs[0])


func _show(tab: Array) -> void:
	for t: String in _tabs:
		_tabs[t].paint("orange" if t == tab[0] else "gray")
	_title.text = "%s · %d cartes" % [tab[0], tab[3].size()]
	_title.add_theme_color_override("font_color", tab[2])
	for c in _grid.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	var ids: Array = tab[3].duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool: return Cards.tier(a) < Cards.tier(b))
	var w := _card_width(ids.size())
	for id: String in ids:
		_grid.add_child(holder(id, w))


## La plus grande largeur de carte qui fait tenir toutes les cartes dans la zone visible.
func _card_width(n: int) -> float:
	var room := _scroll.size - Vector2(16, 4)
	var w := MAX_W
	while w > MIN_W:
		var cols := maxi(1, floori((room.x + GAP) / (w + GAP)))
		var rows := ceili(n / float(cols))
		if rows * (w * 1.5 + 4 + GAP) - GAP <= room.y:
			break
		w -= 4.0
	return maxf(w, MIN_W)


var _title: Label
static var _press := Vector2.ZERO


## Une carte à toucher pour ouvrir sa fiche.
static func holder(id: String, width: float) -> Control:
	var card := CardInst.make(id)
	var h := Control.new()
	h.custom_minimum_size = Vector2(width, width * 1.5 + 4)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(CardView.make(card, width))
	h.gui_input.connect(_tapped.bind(card))
	return h


static func _tapped(e: InputEvent, card: CardInst) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.global_position
		elif e.global_position.distance_to(_press) < 12:
			Sfx.play("click")
			Overlays.card_info(card)
