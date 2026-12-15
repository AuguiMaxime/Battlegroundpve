class_name ShopScreen
extends Control
## Boutique : des sets et des héros à débloquer avec les pièces gagnées en jouant.

const W := 150.0

var _coins: Label
var _grid: GridContainer
var _tab := "set"
var _tabs := {}


func _ready() -> void:
	Sfx.music("menu")
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 70
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	for t: Array in [["set", "Sets", "grid"], ["hero", "Héros", "person"]]:
		var b := UiKit.NeonButton.make(t[1], t[2], 21, Vector2(180, 58))
		b.pressed.connect(func() -> void:
			_tab = t[0]
			_fill())
		top.add_child(b)
		_tabs[t[0]] = b
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1150, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var pad := CenterContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 22)
	_grid.add_theme_constant_override("v_separation", 18)
	pad.add_child(_grid)
	UiKit.header(self, "Boutique", func() -> void: Main.I.go("menu"))
	var purse := UiKit.plate()
	purse.position = Vector2(size.x - 230, 10)
	purse.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	purse.offset_left = -230 - UiKit.safe_margins(self).x
	purse.offset_right = -20 - UiKit.safe_margins(self).x
	purse.offset_top = 10
	add_child(purse)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	purse.add_child(h)
	h.add_child(UiKit.Icon.make("coin", 30, UiKit.GOLD))
	_coins = UiKit.game_label("", 26, UiKit.GOLD)
	h.add_child(_coins)
	if Progress.TEST_UNLOCK:
		var note := UiKit.game_label("Version de test : tout est déjà débloqué", 17, UiKit.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(note)
	_fill()


func _fill() -> void:
	_coins.text = UiKit.short(Profile.coins)
	for id: String in _tabs:
		(_tabs[id] as UiKit.NeonButton).paint("orange" if id == _tab else "gray")
	for c in _grid.get_children():
		c.queue_free()
	var ids: Array = Sets.LIST.keys() if _tab == "set" else Heroes.LIST.keys()
	var i := 0
	for id: String in ids:
		var item := _item(id)
		_grid.add_child(item)
		UiKit.enter(item, i * 0.025)
		i += 1


func _item(id: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var is_set := _tab == "set"
	var art := Cards.art(Sets.LIST[id]["art"]) if is_set else Heroes.art(id)
	var name: String = Sets.LIST[id]["name"] if is_set else Heroes.LIST[id]["name"]
	var p := UiKit.portrait(art, name, W)
	v.add_child(p)
	var owned := Profile.unlocked(_tab, id) and (Progress.TEST_UNLOCK or Profile.unlock_all
		or id in (Progress.START_SETS if is_set else Progress.START_HEROES) or "%s:%s" % [_tab, id] in Profile.owned)
	var price := Progress.price(_tab, id)
	var b: UiKit.NeonButton
	if owned or price == 0:
		b = UiKit.NeonButton.make("Débloqué", "check", 17, Vector2(W, 48)).paint("gray")
		b.disabled = true
	else:
		p.modulate = Color(0.55, 0.55, 0.55)
		b = UiKit.NeonButton.make("", "", 19, Vector2(W, 48)).paint("green" if Profile.coins >= price else "gray")
		b.price(price)
		b.pressed.connect(func() -> void:
			if Profile.buy(_tab, id):
				Sfx.play("upgrade")
				Game.toast.emit("%s débloqué !" % name, true)
				_fill()
			else:
				Sfx.play("error")
				Game.toast.emit("Pas assez de pièces", false))
	v.add_child(b)
	return v
