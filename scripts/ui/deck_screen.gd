class_name DeckScreen
extends Control
## Deck d'un mélange de sets : on retire les cartes qu'on ne veut pas voir à la taverne.
## Il faut en garder au moins MIN. Toucher une carte la retire ou la remet ; appui long : sa fiche.

const MIN := 31
const W := 104.0

var _sets: Array = []
var _removed: Array = []
var _views := {}
var _count: Label
var _ok: UiKit.NeonButton
var _down_at := 0
var _down_pos := Vector2.ZERO


## Les cartes des sets choisis, serviteurs et sorts. Les neutres restent toujours.
static func pool(sets: Array) -> Array:
	var out: Array = []
	for id: String in Cards.minions(1, 8, sets, false):
		out.append(id)
	for id: String in Cards.spells(8, sets):
		if Cards.genre(id) != "":
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var ga := Sets.of(a)
		var gb := Sets.of(b)
		if ga != gb:
			return (sets.find(ga) if ga != "" else 99) < (sets.find(gb) if gb != "" else 99)
		if Cards.is_spell(a) != Cards.is_spell(b):
			return Cards.is_spell(b)
		return Cards.tier(a) < Cards.tier(b))
	return out


func _ready() -> void:
	Sfx.music("menu")
	_sets = Main.I.next_sets.duplicate()
	_removed = Profile.removed_for(_sets).duplicate()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 70
	v.offset_left = 20 + UiKit.safe_margins(self).x
	v.offset_right = -20 - UiKit.safe_margins(self).y
	v.offset_bottom = -10
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	v.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 12)
	scroll.add_child(flow)
	for id: String in pool(_sets):
		var h := Control.new()
		h.custom_minimum_size = Vector2(W, W * 1.5 + 4)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(CardView.make(CardInst.make(id), W))
		h.gui_input.connect(_tap.bind(id))
		flow.add_child(h)
		_views[id] = h
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 20)
	v.add_child(bar)
	_count = UiKit.game_label("", 22)
	bar.add_child(_count)
	var all := UiKit.NeonButton.make("Tout remettre", "replay", 19, Vector2(200, 60)).paint("gray")
	all.pressed.connect(func() -> void:
		_removed.clear()
		_update())
	bar.add_child(all)
	_ok = UiKit.NeonButton.make("Valider", "check", 21, Vector2(220, 60)).paint("green")
	_ok.pressed.connect(_save)
	bar.add_child(_ok)
	UiKit.header(self, "Votre deck : touchez une carte pour la retirer", func() -> void: Main.I.go("sets"))
	_update()


## Toucher bref : retire ou remet la carte. Appui long ou clic droit : sa fiche.
func _tap(e: InputEvent, id: String) -> void:
	if not e is InputEventMouseButton:
		return
	if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		Overlays.card_info(CardInst.make(id))
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_down_at = Time.get_ticks_msec()
		_down_pos = e.global_position
		return
	if e.global_position.distance_to(_down_pos) > 12:
		return
	if Time.get_ticks_msec() - _down_at > 450:
		Overlays.card_info(CardInst.make(id))
		return
	if id in _removed:
		_removed.erase(id)
	else:
		_removed.append(id)
	Sfx.play("click")
	_update()


func _update() -> void:
	for id: String in _views:
		var out: bool = id in _removed
		(_views[id] as Control).modulate = Color(0.35, 0.33, 0.33, 0.8) if out else Color.WHITE
	var n := _views.size() - _removed.size()
	_count.text = "%d cartes gardées sur %d (%d minimum), plus les neutres" % [n, _views.size(), MIN]
	_count.add_theme_color_override("font_color", UiKit.TEXT if n >= MIN else UiKit.BAD)
	_ok.enable(n >= MIN)
	_ok.disabled = n < MIN


func _save() -> void:
	Profile.decks[Profile.deck_key(_sets)] = _removed.duplicate()
	Profile.save_file()
	Sfx.play("upgrade")
	Main.I.go("sets")
