class_name CollectionScreen
extends Control
## Toutes les cartes du jeu, par catégorie. Un appui ouvre la fiche.

const CARD_W := 138.0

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
	for t: Array in [["Serviteurs", Cards.MINIONS], ["Sorts", Cards.SPELLS], ["Ennemis", Cards.TOKENS]]:
		var b := UiKit.NeonButton.make("%s (%d)" % [t[0], t[1].size()], "", 18)
		b.pressed.connect(_show.bind(t[0], t[1]))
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
	_show("Serviteurs", Cards.MINIONS)


func _show(tab: String, source: Dictionary) -> void:
	for t: String in _tabs:
		_tabs[t].self_modulate = Color(1.6, 1.4, 1.1) if t == tab else Color.WHITE
	for c in _grid.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	var ids := source.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return Cards.tier(a) < Cards.tier(b))
	for id: String in ids:
		var card := CardInst.make(id)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(CARD_W, CARD_W * 1.5 + 4)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		holder.add_child(CardView.make(card, CARD_W))
		holder.gui_input.connect(_tapped.bind(card))
		_grid.add_child(holder)


var _press := Vector2.ZERO


func _tapped(e: InputEvent, card: CardInst) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.global_position
		elif e.global_position.distance_to(_press) < 12:
			Sfx.play("click")
			Overlays.card_info(card)
