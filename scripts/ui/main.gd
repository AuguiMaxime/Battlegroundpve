class_name Main
extends Control
## Racine du jeu : change d'écran en fondu, empile les fenêtres et affiche les messages.

static var I: Main

var screen: Control
var _bg: TextureRect
var _screens: Control
var _overlays: Control
var _toasts: VBoxContainer
var _fade: ColorRect
var _switching := false
## Mode choisi dans les menus, lu par l'écran des héros.
var next_mode := "survie"
var next_difficulty := "moyen"
var next_mission := Missions.SATAN
var next_sets: Array = []
var _warm: Array[Texture2D] = []


func _ready() -> void:
	I = self
	theme = UiKit.theme()
	if OS.has_feature("mobile"):
		# Inutile de vider la batterie pour un écran à 120 Hz.
		Engine.max_fps = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.texture = UiKit.tex("arena")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.modulate = Color(0.5, 0.42, 0.4)
	_layer(_bg)
	add_child(Fx.embers(get_viewport_rect().size))
	_screens = Control.new()
	_layer(_screens)
	_overlays = Control.new()
	_layer(_overlays)
	_overlays.z_index = 50
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_toasts.z_index = 40
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.offset_top = 250
	_fade = ColorRect.new()
	_fade.color = UiKit.BG
	_layer(_fade)
	_fade.z_index = 70
	Game.toast.connect(toast)
	go("menu")
	_preload.call_deferred()


## Charge les effets et les cartes en tâche de fond, pour que rien ne saccade à leur première
## apparition en plein combat.
func _preload() -> void:
	for id in ["fx_slash", "fx_claws", "fx_impact", "fx_smoke", "fx_rune", "arena", "slot", "tavern_wall", "board_stone", "hand_table",
		"awning", "shelf", "frame_minion", "frame_gold", "frame_spell", "frame_enemy", "card_back", "card_shadow", "parchment"]:
		UiKit.tex(id)
		await get_tree().process_frame
	var paths := []
	for source: Dictionary in [Cards.MINIONS, Cards.SPECIALS, Cards.TOKENS, Cards.SPELLS]:
		for id: String in source:
			paths.append("res://assets/cards/%s.webp" % id)
	for p: String in paths:
		if not ResourceLoader.exists(p):
			continue
		ResourceLoader.load_threaded_request(p)
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_warm.append(ResourceLoader.load_threaded_get(p))


func _layer(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func go(screen_name: String) -> void:
	if _switching:
		return
	_switching = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if screen:
		var out := create_tween()
		out.tween_property(_fade, "color:a", 1.0, 0.16)
		await out.finished
		screen.queue_free()
	close_all()
	match screen_name:
		"menu": screen = MenuScreen.new()
		"heroes": screen = HeroScreen.new()
		"game": screen = GameScreen.new()
		"combat": screen = CombatScreen.new()
		"collection": screen = CollectionScreen.new()
		"campaign": screen = CampaignScreen.new()
		"missions": screen = MissionScreen.new()
		"marathon": screen = MarathonScreen.new()
		"map": screen = MapScreen.new()
		"sets": screen = SetsScreen.new()
		"progress": screen = ProgressScreen.new()
		"options": screen = OptionsScreen.new()
		"shop": screen = ShopScreen.new()
		"deck": screen = DeckScreen.new()
	_screens.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(_fade, "color:a", 0.0, 0.22)
	_switching = false


# --- Fenêtres -------------------------------------------------------------------------------

## Ouvre `content` au centre, sur un fond assombri. Si `closable`, un appui à côté la ferme.
func open(content: Control, closable := true) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.012, 0, 0.84)
	dim.set_meta("closable", closable)
	_overlays.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(content)
	if closable:
		dim.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				close(dim))
	dim.modulate.a = 0.0
	dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.16)
	center.pivot_offset = get_viewport_rect().size * 0.5
	center.scale = Vector2.ONE * 0.8
	center.create_tween().tween_property(center, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return dim


func close(dim: Control = null) -> void:
	if dim == null:
		dim = _top()
	if dim == null or not is_instance_valid(dim) or dim.has_meta("closing"):
		return
	dim.set_meta("closing", true)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := dim.create_tween()
	tw.tween_property(dim, "modulate:a", 0.0, 0.12)
	tw.tween_callback(dim.queue_free)


func close_all() -> void:
	for c in _overlays.get_children():
		c.queue_free()


func _top() -> Control:
	for i in range(_overlays.get_child_count() - 1, -1, -1):
		var c: Control = _overlays.get_child(i)
		if not c.has_meta("closing") and not c.is_queued_for_deletion():
			return c
	return null


func toast(text: String, good := true) -> void:
	if Game.holding:
		Game.held_toasts.append([text, good])
		return
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UiKit.skin("panel" if good else "panel_dark", 40, 26, Color.WHITE, 0.6))
	p.add_child(UiKit.game_label(text, 22, UiKit.GOLD if good else UiKit.BAD))
	_toasts.add_child(p)
	if _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.12)
	tw.tween_interval(1.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


func clear_toasts() -> void:
	for p in _toasts.get_children():
		p.queue_free()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			if screen is GameScreen:
				Game.save()


func _back() -> void:
	var top := _top()
	if top:
		if top.get_meta("closable"):
			close(top)
	elif screen is MenuScreen:
		get_tree().quit()
	elif screen is GameScreen:
		if not Game.closing:
			Overlays.pause()
	elif screen is HeroScreen:
		go("sets")
	elif screen is SetsScreen:
		SetsScreen.back()
	elif not screen is CombatScreen:
		go("menu")
