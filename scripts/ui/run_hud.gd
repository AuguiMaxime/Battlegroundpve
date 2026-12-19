class_name RunHud
extends PanelContainer
## Les compteurs de la partie, façon jeu vidéo : Puissance, Forêt, Fléau, relances, cartes en
## attente, puis les médaillons des bonus choisis. Toucher le panneau ouvre le détail.

const W := 178.0

var _rows: VBoxContainer
var _perks: HFlowContainer
var _shown := ""


static func make() -> RunHud:
	var h := RunHud.new()
	h.add_theme_stylebox_override("panel", h._frame())
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	h._rows = VBoxContainer.new()
	h._rows.add_theme_constant_override("separation", 3)
	h._rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h._rows)
	h._perks = HFlowContainer.new()
	h._perks.add_theme_constant_override("h_separation", 4)
	h._perks.add_theme_constant_override("v_separation", 4)
	h._perks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h._perks)
	h.custom_minimum_size.x = W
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
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s


## Lignes du panneau : [icône, couleur, valeur, légende].
static func lines() -> Array:
	var out := [["sword", UiKit.SPELL, "+%s/+%s" % [UiKit.short(Game.power_atk), UiKit.short(Game.power_hp)], "Puissance"]]
	if "nature" in Game.sets or Game.forest_atk + Game.forest_hp > 0:
		out.append(["leaf", Sets.LIST["nature"]["color"], "+%s/+%s" % [UiKit.short(Game.forest_atk), UiKit.short(Game.forest_hp)], "Forêt"])
	if "mort" in Game.sets or Game.plague > 0:
		out.append(["undead", Sets.LIST["mort"]["color"], "+%s" % UiKit.short(Game.plague), "Fléau"])
	if Game.free_rerolls > 0:
		out.append(["refresh", UiKit.ICE, str(Game.free_rerolls), "Relances"])
	if not Game.waiting.is_empty():
		out.append(["hourglass", UiKit.GOLD, str(Game.waiting.size()), "En attente"])
	return out


func refresh() -> void:
	var data := lines()
	var key := str(data) + str(Game.perks) + str(Game.boons)
	if key == _shown:
		return
	var grew := _shown != ""
	_shown = key
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.free()
	for l: Array in data:
		_rows.add_child(_row(l))
	for c in _perks.get_children():
		_perks.remove_child(c)
		c.free()
	for id: String in Game.perks + Game.boons.keys():
		_perks.add_child(_medal(id))
	_perks.visible = not (Game.perks.is_empty() and Game.boons.is_empty())
	if grew:
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 1.06
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Une ligne : un joyau avec l'icône, la valeur en gros, la légende à droite.
func _row(l: Array) -> Control:
	var r := Control.new()
	r.custom_minimum_size = Vector2(W - 12, 30)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.draw.connect(func() -> void:
		var c: Color = l[1]
		var band := StyleBoxFlat.new()
		band.bg_color = Color(c, 0.16)
		band.set_corner_radius_all(15)
		r.draw_style_box(band, Rect2(Vector2(8, 3), Vector2(r.size.x - 8, 24)))
		r.draw_circle(Vector2(15, 15), 15, Color("2a1406"), true, -1, true)
		r.draw_circle(Vector2(15, 15), 13, c.darkened(0.35), true, -1, true)
		r.draw_circle(Vector2(15, 15), 13, c.lightened(0.3), false, 2, true)
		UiKit.draw_icon(r, l[0], Vector2(15, 15), 8.5, Color.WHITE)
		var f := UiKit.bold()
		r.draw_string_outline(f, Vector2(36, 22), l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color("1a0a02"))
		r.draw_string(f, Vector2(36, 22), l[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, c.lightened(0.45))
		r.draw_string(UiKit.body(), Vector2(0, 21), l[3], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6, 13, UiKit.MUTED))
	return r


## Médaillon d'un bonus choisi.
func _medal(id: String) -> Control:
	var info := Bonuses.info(id)
	var tint: Color = [UiKit.NEON, UiKit.ICE, UiKit.GOLD][clampi(int(info[3]) - 1, 0, 2)]
	var m := Control.new()
	m.custom_minimum_size = Vector2(30, 30)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.draw.connect(func() -> void:
		m.draw_circle(Vector2(15, 15), 15, Color("2a1406"), true, -1, true)
		m.draw_circle(Vector2(15, 15), 13, UiKit.GOLD, false, 2.5, true)
		m.draw_circle(Vector2(15, 15), 11, Color(tint, 0.3), true, -1, true)
		UiKit.draw_icon(m, info[2], Vector2(15, 15), 8, tint.lightened(0.3)))
	return m


## Détail de tous les compteurs et des bonus de la partie.
static func details() -> void:
	var pv := Overlays._panel(10)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.label("Vos bonus de partie", 30, UiKit.GOLD, true))
	var explain := {
		"Puissance": "Ajoutée à chaque bonus de stats donné par vos cartes et vos sorts.",
		"Forêt": "Tous vos Arbres la reçoivent, même ceux à venir.",
		"Fléau": "ATQ en plus pour tous vos Morts-vivants.",
		"Relances": "Relances de la taverne qui ne coûtent rien.",
		"En attente": "Cartes qui arriveront dans votre main.",
	}
	for l: Array in lines():
		v.add_child(UiKit.paragraph("%s %s : %s" % [l[3], l[2], explain.get(l[3], "")], 560, 19, (l[1] as Color).lightened(0.3)))
	if Game.perks.is_empty() and Game.boons.is_empty():
		v.add_child(UiKit.paragraph("Aucun bonus choisi pour l'instant. Ils arrivent aux manches %s." % " et ".join(Bonuses.ROUNDS.map(func(r: int) -> String: return str(r))), 560, 17, UiKit.MUTED))
	for id: String in Game.perks:
		var info := Bonuses.info(id)
		v.add_child(UiKit.paragraph("%s : %s" % [info[0], info[1]], 560, 18, UiKit.TEXT))
	for id: String in Game.boons:
		v.add_child(UiKit.paragraph("%s : %s Encore %d." % [Bonuses.info(id)[0], Bonuses.info(id)[1], Game.boons[id]], 560, 18, UiKit.TEXT))
	for s: Array in Game.seeds:
		if s.size() > 2 and s[2] in ["gold", "special"]:
			v.add_child(UiKit.paragraph("Au tour %d : %s." % [int(s[0]), "%d or" % int(s[1]) if s[2] == "gold" else "%d cartes spéciales" % int(s[1])], 560, 18, UiKit.TEXT))
	Overlays._close_button(v)
	Main.I.open(pv[0])
