class_name CollectionScreen
extends Control
## Toutes les cartes du jeu, par catégorie. Un appui ouvre la fiche.

const CARD_W := 168.0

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
	var tabs := []
	for s: String in Sets.LIST:
		tabs.append([Sets.LIST[s]["name"], Sets.LIST[s]["icon"], Sets.LIST[s]["color"], Sets.cards(s) + Sets.spells(s)])
	tabs.append(["Neutres", "grid", UiKit.TEXT, Cards.MINIONS.keys().filter(func(id: String) -> bool: return Sets.of(id) == "")])
	tabs.append(["Sorts neutres", "bolt", UiKit.SPELL, Cards.SPELLS.keys().filter(func(id: String) -> bool: return Cards.genre(id) == "")])
	tabs.append(["Invocations", "cycle", UiKit.MUTED, Cards.TOKENS.keys()])
	tabs.append(["Boss", "skull", UiKit.BAD, Bosses.LIST.keys()])
	for t: Array in tabs:
		var b := UiKit.NeonButton.make("", t[1], 22, Vector2(72, 56)).paint("gray")
		b.pressed.connect(_show.bind(t))
		_tabs[t[0]] = b
		top.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	v.add_child(_scroll)
	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_scroll.add_child(_grid)
	_title = title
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
	for id: String in ids:
		_grid.add_child(holder(id, CARD_W))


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
