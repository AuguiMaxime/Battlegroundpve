extends Node
## Visuels de la fiche Google Play, pris dans le vrai jeu (profil à part, rien n'est enregistré).
##   godot --path . --resolution 1920x1080 res://tools/store_visuals.tscn -- DOSSIER
var out := ""
var main: Node


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	Profile.path = "user://store_profile.json"
	Profile.run = {}
	Profile.records = {}
	Profile.seen_help = true
	Profile.campaign_run = {}
	Profile.marathon_run = {}
	Profile.marathon = []
	Profile.coins = 1250
	Profile.xp = 2400
	Profile.owned = []
	Profile.settings = Profile.DEFAULT_SETTINGS.duplicate()
	Profile.settings["music"] = 0.0
	Profile.settings["sfx"] = 0.0
	Game.autosave = false
	Game.rng.seed = 7
	_icon()
	await _banner()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _pause(1.8)
	await _snap("2_menu")
	# Taverne en milieu de partie.
	Game.new_run("leo", "campagne", "moyen", ["bete", "nature"])
	Game.turn = 9
	Game._set_level(4)
	Game.gold = 9
	Game.power_atk = 4
	Game.power_hp = 6
	var ids := [["b_louve", 2, 18, 22], ["loup_garou", 3, 34, 41], ["chene", 1, 25, 48], ["b_fenrir", 2, 40, 52], ["croco", 2, 22, 61], ["n_dryade", 1, 12, 20], ["ours", 1, 19, 30]]
	for i in ids.size():
		var c: CardInst = Game._new_card(ids[i][0])
		c.stars = ids[i][1]
		c.atk = ids[i][2]
		c.max_hp = ids[i][3]
		c.hp = c.max_hp
		Game.board[i] = c
	for id in ["s_frappe", "b_louve", "phenix"]:
		Game._add(id)
	main.go("game")
	await _pause(1.6)
	Game._roll_shop()
	Game.changed.emit()
	await _pause(1.0)
	await _snap("3_taverne")
	Game._offer("discover", ["brann", "titus", "x_horloger"])
	await _pause(1.2)
	await _snap("5_decouverte")
	Game.choose("brann")
	main.close_all()
	await _pause(0.6)
	# Combat contre la Meute.
	Game.turn = 11
	main.go("combat")
	await _pause(5.5)
	await _snap("4_combat")
	await _pause(6.0)
	main.go("map")
	await _pause(1.6)
	main.close_all()
	main.screen._show(10)
	await _pause(0.8)
	await _snap("6_carte")
	# Satan.
	Game.turn = 20
	for i in 7:
		Game.board[i].buff(900, 2600)
	main.go("combat")
	await _pause(6.5)
	await _snap("7_satan")
	get_tree().quit()


func _icon() -> void:
	var art := Image.new()
	art.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/cards/phenix.webp"))
	art.convert(Image.FORMAT_RGBA8)
	art = art.get_region(Rect2i(0, 40, 400, 400))
	art.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	art.save_png(out.path_join("icone_512.png"))


## Image de présentation 1024 x 500.
func _banner() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 500)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := TextureRect.new()
	bg.texture = UiKit.tex("arena")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1024, 500)
	bg.modulate = Color(0.62, 0.55, 0.52)
	vp.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.01, 0.0, 0.55)
	shade.size = Vector2(1024, 500)
	shade.color = Color(0.04, 0.01, 0.0, 0.35)
	vp.add_child(shade)
	var cards := [["croco", 2, 46, 101], ["loup_garou", 3, 35, 42], ["phenix", 3, 28, 30], ["titus", 1, 5, 7], ["chene", 2, 26, 49]]
	for i in cards.size():
		var c := CardInst.make(cards[i][0])
		c.stars = cards[i][1]
		c.atk = cards[i][2]
		c.max_hp = cards[i][3]
		c.hp = c.max_hp
		var v := CardView.make(c, 158 if i == 2 else 140)
		var t := i - 2.0
		v.pivot_offset = v.size * Vector2(0.5, 1.0)
		v.position = Vector2(760 + t * 104, 262 + absf(t) * 16 + (-14 if i == 2 else 0)) - v.size * Vector2(0.5, 0.5)
		v.rotation = t * 0.09
		v.z_index = 10 - int(absf(t))
		vp.add_child(v)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.position = Vector2(30, 0)
	box.size = Vector2(440, 500)
	box.add_theme_constant_override("separation", -6)
	vp.add_child(box)
	for word in ["Cards", "Battleground"]:
		var l := UiKit.title(word, 96 if word == "Cards" else 72)
		UiKit.fit(l, 420, 96 if word == "Cards" else 72)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 16)
		l.add_theme_color_override("font_outline_color", UiKit.BG)
		box.add_child(l)
	var sub := UiKit.game_label("Recrute, fusionne, triomphe !", 30, UiKit.GOLD)
	UiKit.fit(sub, 420, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	await _pause(1.5)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(out.path_join("presentation_1024x500.png"))
	vp.queue_free()


func _pause(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _snap(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(shot + ".png"))
