class_name RunHud
extends PanelContainer
## Les compteurs de la partie, façon jeu vidéo : Puissance, Entraînement, Forêt, Fléau, relances, cartes en
## attente. Rangés sur deux lignes dans la barre du haut, à droite de la manche. Toucher le panneau ouvre le détail. Les bonus choisis ont leur propre bouton (picks).

const H := 24.0

## Largeur d'une pastille : la taverne la réduit quand la barre du haut est pleine.
var wide := 126.0:
	set(v):
		wide = v
		for c: Control in _rows.get_children():
			c.custom_minimum_size.x = v
var _rows: GridContainer
var _shown := ""


static func make() -> RunHud:
	var h := RunHud.new()
	h.add_theme_stylebox_override("panel", h._frame())
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	h._rows = GridContainer.new()
	h._rows.add_theme_constant_override("h_separation", 6)
	h._rows.add_theme_constant_override("v_separation", 2)
	h._rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h._rows)
	h.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("click")
			RunHud.details())
	return h


func _frame() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.03, 0.01, 0.9)
	s.border_color = Color("c99a3c")
	s.set_border_width_all(2)
	s.border_width_top = 3
	s.set_corner_radius_all(12)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 8
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


## Lignes du panneau : [icône, couleur, valeur, légende].
static func lines() -> Array:
	var out := [["sword", UiKit.SPELL, "+%s/+%s" % [UiKit.short(Game.power_atk), UiKit.short(Game.power_hp)], "Puissance"]]
	if "humain" in Game.sets or Game.drill > 0:
		out.append(["person", Sets.LIST["humain"]["color"], "+%s/+%s" % [UiKit.short(Game.drill), UiKit.short(Game.drill)], "Entraînement"])
	if "nature" in Game.sets or Game.forest_atk + Game.forest_hp > 0:
		out.append(["leaf", Sets.LIST["nature"]["color"], "+%s/+%s" % [UiKit.short(Game.forest_atk), UiKit.short(Game.forest_hp)], "Forêt"])
	if "mort" in Game.sets or Game.plague + Game.plague_hp > 0:
		out.append(["undead", Sets.LIST["mort"]["color"], "+%s/+%s" % [UiKit.short(Game.plague), UiKit.short(Game.plague_hp)], "Fléau"])
	if Game.free_rerolls > 0:
		out.append(["refresh", UiKit.ICE, str(Game.free_rerolls), "Relances"])
	if not Game.waiting.is_empty():
		out.append(["hourglass", UiKit.GOLD, str(Game.waiting.size()), "En attente"])
	return out


func refresh() -> void:
	var data := lines()
	var key := str(data)
	if key == _shown:
		return
	var grew := _shown != ""
	_shown = key
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.free()
	_rows.columns = ceili(data.size() / 2.0)
	for l: Array in data:
		_rows.add_child(_row(l))
	if grew:
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 1.06
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Une pastille : un joyau avec l'icône, et la valeur. Le nom se lit dans le détail.
func _row(l: Array) -> Control:
	var r := Control.new()
	r.custom_minimum_size = Vector2(wide, H)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.draw.connect(func() -> void:
		var c: Color = l[1]
		var band := StyleBoxFlat.new()
		band.bg_color = Color(c, 0.18)
		band.set_corner_radius_all(12)
		r.draw_style_box(band, Rect2(Vector2(6, 1), Vector2(r.size.x - 6, H - 2)))
		var o := Vector2(H, H) * 0.5
		r.draw_circle(o, 12, Color("2a1406"), true, -1, true)
		r.draw_circle(o, 10.5, c.darkened(0.35), true, -1, true)
		r.draw_circle(o, 10.5, c.lightened(0.3), false, 1.5, true)
		UiKit.draw_icon(r, l[0], o, 7, Color.WHITE)
		var f := UiKit.bold()
		var long := f.get_string_size(l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var fs := int(18 * minf(1.0, (r.size.x - 34) / long))
		var at := Vector2(28, H * 0.5 + fs * 0.36)
		r.draw_string_outline(f, at, l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color("1a0a02"))
		r.draw_string(f, at, l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c.lightened(0.45)))
	return r


## Détail de tous les compteurs et des bonus de la partie.
static func details() -> void:
	var pv := Overlays._panel(10)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.label("Vos bonus de partie", 30, UiKit.GOLD, true))
	var explain := {
		"Puissance": "Ajoutée à chaque bonus de stats donné par vos cartes et vos sorts.",
		"Entraînement": "Monte de %d à chaque fusion d'un Humain. Cet Humain gagne alors autant d'ATQ et de PV." % Cards.DRILL_STEP,
		"Forêt": "Tous vos Arbres la reçoivent, même ceux à venir.",
		"Fléau": "ATQ et PV en plus pour tous vos Morts-vivants.",
		"Relances": "Relances de la taverne qui ne coûtent rien.",
		"En attente": "Cartes qui arriveront dans votre main.",
	}
	for l: Array in lines():
		v.add_child(UiKit.paragraph("%s %s : %s" % [l[3], l[2], explain.get(l[3], "")], 560, 19, (l[1] as Color).lightened(0.3)))
	if not Game.picks.is_empty():
		_list_picks(v, 280.0)
	else:
		v.add_child(UiKit.paragraph("Aucun bonus choisi pour l'instant.", 560, 17, UiKit.MUTED))
	Overlays._close_button(v)
	Main.I.open(pv[0])


## Fenêtre du bouton « Bonus » de la taverne : tout ce qui a été choisi entre les combats.
static func picks() -> void:
	var pv := Overlays._panel(10)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.title("Vos bonus", 36, UiKit.GOLD))
	_list_picks(v)
	Overlays._close_button(v)
	Main.I.open(pv[0])


## Les choix actifs avec ce qu'il en reste, puis ceux qui ont déjà tout donné.
static func _list_picks(v: VBoxContainer, tall := 400.0) -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	var active := Game.active_picks()
	var used := {}
	for id: String in Game.picks:
		if not active.any(func(a: Array) -> bool: return a[0] == id):
			used[id] = int(used.get(id, 0)) + 1
	if active.is_empty():
		list.add_child(UiKit.paragraph("Aucun effet actif en ce moment.", 600, 17, UiKit.MUTED))
	for a: Array in active:
		list.add_child(_pick_row(a[0], a[1], true))
	if not used.is_empty():
		list.add_child(UiKit.label("Déjà utilisés", 19, UiKit.MUTED, true))
		for id: String in used:
			list.add_child(_pick_row(id, "Choisi %d fois" % used[id] if used[id] > 1 else "", false))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	v.add_child(scroll)
	# La fenêtre suit la liste, et défile quand elle devient trop longue.
	var fit := func() -> void: scroll.custom_minimum_size = Vector2(624, minf(list.get_combined_minimum_size().y, tall))
	list.minimum_size_changed.connect(fit)
	fit.call()


static func _pick_row(id: String, left: String, on: bool) -> Control:
	var info := Bonuses.info(id)
	var tint: Color = [UiKit.NEON, UiKit.ICE, UiKit.GOLD][clampi(int(info[3]) - 1, 0, 2)]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := UiKit.Icon.make(info[2], 40, tint)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(words)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	words.add_child(head)
	head.add_child(UiKit.label(info[0], 20, tint.lightened(0.35), true))
	if left != "":
		head.add_child(UiKit.label(left, 16, UiKit.GOOD if on else UiKit.MUTED))
	words.add_child(UiKit.paragraph(info[1], 550, 16, UiKit.TEXT))
	if not on:
		row.modulate.a = 0.6
	return row
