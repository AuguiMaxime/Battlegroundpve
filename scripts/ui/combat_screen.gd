class_name CombatScreen
extends Control
## Le combat : rejoue les événements calculés par CombatSim dans une arène de lave. Les cartes
## s'élancent, frappent avec leur arme, reculent et volent en éclats.

const SPEEDS := [1, 2, 4, 6, 8]
const FIRE := Color("ff8a2a")
const FROST := Color("7fd0ff")
const VENOM := Color("8dff5a")
const BLOOD := Color("ff3b2a")
const STEEL := Color("e8f1ff")
const DARK := Color("b06bff")

## Façon de frapper : [effet, couleur]. Les autres cartes donnent un coup de poing.
const STRIKES := {
	"chat": ["claws", STEEL], "croco": ["claws", VENOM], "ours": ["claws", FIRE], "lion": ["claws", FIRE],
	"porkipic": ["claws", STEEL], "ours_alpha": ["claws", BLOOD], "mecagodzilla": ["claws", FIRE],
	"rhyno": ["claws", STEEL], "trex": ["claws", BLOOD], "loup_garou": ["claws", BLOOD],
	"vampire": ["claws", BLOOD], "phenix": ["claws", FIRE], "demon": ["claws", FIRE], "dragon": ["claws", FIRE],
	"satan": ["claws", FIRE], "zombie": ["claws", VENOM], "zombie2": ["claws", VENOM], "zombie3": ["claws", VENOM],
	"dogmeca": ["claws", FROST], "cameleon": ["claws", VENOM],
	"assassin": ["slash", STEEL], "forgeron": ["slash", FIRE], "jason": ["slash", BLOOD], "swat": ["slash", STEEL],
	"boucher": ["slash", BLOOD], "squelette": ["slash", STEEL], "mort": ["slash", DARK], "vlad": ["slash", BLOOD],
	"heraut": ["slash", UiKit.GOLD], "mecaange": ["slash", UiKit.GOLD], "moine": ["slash", UiKit.GOLD],
	"clown": ["slash", BLOOD], "thor": ["punch", FROST], "titus": ["punch", FROST], "golem": ["punch", FROST],
	"geant_glace": ["punch", FROST], "necromancien": ["punch", VENOM], "liche": ["punch", VENOM],
	"leviathan": ["claws", FROST], "croque": ["claws", BLOOD], "dino": ["claws", FIRE], "aigle": ["claws", STEEL],
	"main": ["claws", VENOM], "box": ["claws", BLOOD], "sylvain": ["claws", VENOM], "ifrit": ["slash", FIRE],
	"naga": ["slash", VENOM], "paladin": ["slash", UiKit.GOLD], "poseidon": ["slash", FROST], "chene": ["punch", VENOM],
	"mecafeu": ["punch", FIRE], "demolisseur": ["punch", FIRE], "feu_follet": ["punch", FIRE], "vague": ["punch", FROST],
	"nuage": ["punch", FROST], "grimoire": ["punch", FROST], "clone": ["punch", FROST], "sapin": ["punch", VENOM],
	"spectre": ["punch", DARK], "kamikaz": ["punch", FIRE], "bombe": ["punch", FIRE],
}
const SHOTS := {"zeus": FROST, "alien": VENOM, "baron": DARK}

var _sim: CombatSim
var _views := {}
var _arena: Control
var _ground: Control
var _cards: Control
var _fx: Fx
var _hud: Control
var _bars: Array[TeamBar] = []
var _speed_b: UiKit.NeonButton
var _skip_b: UiKit.NeonButton
var _skip := false
var _speed := 1.0
var _slow := 1.0
var _card_w := 140.0
## Ordre des cartes de chaque camp (uid), de gauche à droite, et leur largeur : plus il y a
## d'unités, plus elles rétrécissent, pour que toutes restent visibles.
var _lines := [[], []]
var _w := [140.0, 140.0]
## Dernière place connue d'une carte, pour les effets qui suivent sa mort.
var _last_at := {}
## Les combats très longs se jouent plus vite.
var _boost := 1.0
var _shake := 0.0
var _margin := Vector2.ZERO
var _attacker: CardView
var _hit_from := Vector2.ZERO
var _camera: Tween
var _tip: Control
var _hold_at := Vector2.INF
var _hold_time := 0.0


func _ready() -> void:
	var boss := Game.is_boss()
	Sfx.music("boss" if boss else "combat")
	_margin = UiKit.safe_margins(self)
	_arena = Control.new()
	_fill(_arena, self)
	var bg := TextureRect.new()
	bg.texture = UiKit.tex("arena")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.95, 0.5, 0.48) if boss else Color(0.72, 0.64, 0.7)
	_fill(bg, _arena)
	# Déborde de l'écran pour que les secousses ne montrent jamais le bord.
	bg.offset_left = -50
	bg.offset_top = -50
	bg.offset_right = 50
	bg.offset_bottom = 50
	_ground = Control.new()
	_ground.draw.connect(_draw_ground)
	_fill(_ground, _arena)
	_arena.add_child(Fx.embers(get_viewport_rect().size))
	_cards = Control.new()
	_fill(_cards, _arena)
	_fx = Fx.new()
	_fill(_fx, _arena)
	_fx.z_index = 8
	_hud = Control.new()
	_fill(_hud, self)
	_hud.z_index = 12
	_build_buttons()
	_set_speed(int(Profile.settings["speed"]))
	var player := Game.board.duplicate()
	var enemies := Game.enemy_team()
	_sim = Game.fight(enemies)
	_play.call_deferred(player, enemies, boss)


func _fill(c: Control, parent: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_buttons() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_hud.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -12 - _margin.y
	box.offset_left = box.offset_right
	box.offset_top = 8
	_speed_b = UiKit.NeonButton.make("x1", "fast", 18, Vector2(96, 50)).paint("blue")
	_speed_b.pressed.connect(func() -> void:
		_set_speed((int(Profile.settings["speed"]) + 1) % SPEEDS.size())
		Profile.save_file())
	box.add_child(_speed_b)
	_skip_b = UiKit.NeonButton.make("Passer", "skip", 18, Vector2(96, 50)).paint("gray")
	_skip_b.pressed.connect(func() -> void: _skip = true)
	box.add_child(_skip_b)


func _set_speed(i: int) -> void:
	i = clampi(i, 0, SPEEDS.size() - 1)
	Profile.settings["speed"] = i
	_speed = SPEEDS[i]
	_speed_b.caption("x%d" % SPEEDS[i])


func _draw_ground() -> void:
	for side in 2:
		var cell := Vector2(_w[side], _w[side] * 1.5)
		for i in _lines[side].size():
			_ground.draw_texture_rect(UiKit.tex("slot"), Rect2(_pos(side, i), cell).grow(4), false,
				Color(1.0, 0.55, 0.45, 0.5) if side == 1 else Color(0.65, 0.85, 1.0, 0.5))


func _process(delta: float) -> void:
	_hold(delta)
	if _shake > 0.0 and not Profile.settings["shake"]:
		_shake = 0.0
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 46.0)
		_arena.position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))


## Place de la carte numéro index d'un camp : la ligne est centrée.
## Espace entre deux cartes d'une même ligne.
static func _gap(w: float) -> float:
	return clampf(w * 0.09, 3.0, 12.0)


func _pos(side: int, index: int) -> Vector2:
	var w: float = _w[side]
	var gap := _gap(w)
	var n: int = maxi(1, _lines[side].size())
	var total := w * n + gap * (n - 1)
	var h := _card_w * 1.5
	var mid := size.y * 0.5
	var spread := (size.y * 0.5 - 62.0 - h) * 0.6
	var y := mid - spread - h if side == 1 else mid + spread
	y += (h - w * 1.5) * 0.5
	return Vector2((size.x - total) * 0.5 + index * (w + gap), y)


## Largeur des cartes d'un camp selon leur nombre. Une marge reste toujours libre de chaque
## côté de l'écran, même avec 14 cartes.
const SIDE_MARGIN := 36.0

func _width_for(n: int) -> float:
	var room := size.x - SIDE_MARGIN * 2.0 - _margin.x - _margin.y
	var w := _card_w
	for i in 3:
		w = minf(_card_w, (room - _gap(w) * (n - 1)) / n)
	return w


## Recalcule la ligne d'un camp : taille et place de chaque carte.
func _relayout(side: int, time := 0.25) -> void:
	var w := _width_for(_lines[side].size())
	var resized: bool = absf(w - _w[side]) > 0.5
	_w[side] = w
	for i in _lines[side].size():
		var v: CardView = _views.get(_lines[side][i])
		if v == null:
			continue
		if resized or absf(v.size.x - w) > 0.5:
			v.resize_to(w)
		if v != _attacker:
			v.glide(_pos(side, i), time / _rate())
		else:
			v.home = _pos(side, i)
	_ground.queue_redraw()


func _spawn(card: CardInst, side: int, index: int) -> CardView:
	index = clampi(index, 0, _lines[side].size())
	_lines[side].insert(index, card.uid)
	_w[side] = _width_for(_lines[side].size())
	var v := CardView.make(card, _w[side])
	v.home = _pos(side, index)
	v.position = v.home
	_cards.add_child(v)
	_views[card.uid] = v
	return v


func _rate() -> float:
	return _speed * _slow * _boost


## Temps d'attente dû. Une attente dure au moins une image : à grande vitesse, les plus courtes
## s'additionnent ici au lieu de coûter une image chacune, sinon ×8 n'irait pas plus vite que ×4.
var _debt := 0.0

func _wait(t: float) -> void:
	if not _skip and is_inside_tree():
		_debt += t / _rate()
		if _debt >= 0.016:
			var from := Time.get_ticks_usec()
			await get_tree().create_timer(_debt).timeout
			_debt = maxf(_debt - (Time.get_ticks_usec() - from) / 1000000.0, -0.05)
	# Le combat attend pendant qu'on lit une carte.
	while _tip and not _skip and is_inside_tree():
		await get_tree().process_frame


# --- Lire une carte : appui long ------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_hold_at = e.position if e.pressed else Vector2.INF
		_hold_time = 0.0
		if not e.pressed and _tip:
			_tip.queue_free()
			_tip = null


func _hold(delta: float) -> void:
	if _hold_at == Vector2.INF or _tip:
		return
	_hold_time += minf(delta, 0.05)
	if _hold_time < 0.3:
		return
	for v: CardView in _views.values():
		if Rect2(v.position, v.size).has_point(_hold_at):
			_tip = Overlays.tip(v.card, v.atk, v.hp)
			_hud.add_child(_tip)
			_tip.reset_size()
			var x := v.position.x + v.size.x + 14
			if x + _tip.size.x > size.x - 10:
				x = v.position.x - _tip.size.x - 14
			_tip.position = Vector2(x, clampf(v.center().y - _tip.size.y * 0.5, 10, size.y - _tip.size.y - 10))
			UiKit.enter(_tip, 0.0)
			Sfx.vibrate(12)
			break
	if _tip == null:
		_hold_at = Vector2.INF


# --- Caméra ---------------------------------------------------------------------------------

## Petit coup de zoom vers un point, puis retour.
func _punch(at: Vector2, amount: float, time := 0.3) -> void:
	if _camera:
		_camera.kill()
	_arena.pivot_offset = at
	_arena.scale = Vector2.ONE * (1.0 + amount)
	_camera = create_tween()
	_camera.tween_property(_arena, "scale", Vector2.ONE, time / _rate()).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _screen_flash(color: Color, time := 0.25) -> void:
	var r := ColorRect.new()
	r.color = color
	_fill(r, _hud)
	_hud.move_child(r, 0)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, time)
	tw.tween_callback(r.queue_free)


# --- Lecture --------------------------------------------------------------------------------

func _play(player: Array, enemies: Array, boss: bool) -> void:
	_card_w = minf((size.x - 40.0 - _margin.x - _margin.y) / 7.0 - 14.0, (size.y * 0.5 - 92.0) / 1.5)
	_w = [_card_w, _card_w]
	_boost = clampf(_sim.events.size() / 700.0, 1.0, 3.0)
	_ground.queue_redraw()
	var lead: CardInst = enemies[0]
	for e: CardInst in enemies:
		if e.max_hp > lead.max_hp:
			lead = e
	_build_bars(player, enemies, lead)
	await _versus(lead, boss)
	if not is_inside_tree():
		return
	var order := 0
	var mine := player.filter(func(c: Variant) -> bool: return c != null)
	for i in enemies.size():
		_spawn(enemies[i].battle_copy(1, i), 1, i)
	for i in mine.size():
		_spawn(mine[i].battle_copy(0, i), 0, i)
	for side in 2:
		_relayout(side, 0.0)
		for uid: int in _lines[side]:
			_drop_in(_views[uid], order)
			order += 1
	await _wait(0.45 + order * 0.05)

	var last := -1
	for i in _sim.events.size():
		if _sim.events[i]["t"] == "attack":
			last = i
	for i in _sim.events.size():
		if _skip or not is_inside_tree():
			break
		if i == last and Game.last_outcome != "draw":
			# Le dernier assaut se joue au ralenti.
			_slow = 0.5
		await _event(_sim.events[i])
		if is_inside_tree():
			_update_bars()
	if not is_inside_tree():
		return
	_slow = 1.0
	if _skip:
		_jump_to_end()
	await get_tree().create_timer(0.45).timeout
	_finish()


func _build_bars(player: Array, enemies: Array, lead: CardInst) -> void:
	var own := 0
	for c: Variant in player:
		if c:
			own += c.hp
	var foe := 0
	for c: CardInst in enemies:
		foe += c.hp
	for side in 2:
		var b := TeamBar.new()
		b.setup(Heroes.art(Game.hero) if side == 0 else Cards.art(lead.id),
			Heroes.LIST[Game.hero]["name"] if side == 0 else Game.wave_name(),
			own if side == 0 else foe, side == 1)
		_hud.add_child(b)
		b.size = Vector2(minf(520.0, size.x * 0.42), 50)
		b.position = Vector2(14 + _margin.x, size.y - 58 if side == 0 else 8)
		_bars.append(b)


func _update_bars() -> void:
	var sums := [0, 0]
	for v: CardView in _views.values():
		sums[v.card.side] += maxi(0, v.hp)
	for side in _bars.size():
		_bars[side].show_hp(sums[side])


## Face-à-face d'ouverture : le héros surgit à gauche, l'ennemi à droite.
func _versus(lead: CardInst, boss: bool) -> void:
	var stage := Control.new()
	_fill(stage, _hud)
	var dark := ColorRect.new()
	dark.color = Color(0.04, 0.01, 0, 0.0)
	_fill(dark, stage)
	dark.create_tween().tween_property(dark, "color:a", 0.72, 0.15)
	var h := size.y * 0.74
	var cards: Array[Control] = []
	for side in 2:
		var p := UiKit.portrait(Heroes.art(Game.hero) if side == 0 else Cards.art(lead.id),
			Heroes.LIST[Game.hero]["name"] if side == 0 else lead.title(), h / 1.5, "frame_gold" if side == 0 else "frame_enemy")
		stage.add_child(p)
		var to := Vector2(size.x * (0.26 if side == 0 else 0.74) - p.size.x * 0.5, (size.y - h) * 0.5)
		p.position = Vector2(-p.size.x - 60 if side == 0 else size.x + 60, to.y)
		p.rotation = -0.3 if side == 0 else 0.3
		var tw := p.create_tween().set_parallel().set_speed_scale(_speed)
		tw.tween_property(p, "position", to, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(p, "rotation", -0.06 if side == 0 else 0.06, 0.34)
		cards.append(p)
	Sfx.play("wave", -4.0)
	await _wait(0.3)
	if not is_inside_tree():
		return
	var fx := Fx.new()
	_fill(fx, stage)
	var mid := size * 0.5
	var vs := UiKit.title("VS", 170, UiKit.BAD if boss else UiKit.GOLD)
	vs.add_theme_constant_override("outline_size", 34)
	vs.add_theme_color_override("font_outline_color", UiKit.BG)
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fill(vs, stage)
	vs.pivot_offset = mid
	vs.scale = Vector2.ONE * 3.2
	vs.modulate.a = 0.0
	var slam := vs.create_tween().set_speed_scale(_speed)
	slam.tween_property(vs, "modulate:a", 1.0, 0.05)
	slam.parallel().tween_property(vs, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await _wait(0.16)
	if not is_inside_tree():
		return
	if not _skip:
		Sfx.play("explosion", -3.0)
		Sfx.vibrate(35)
		_shake = 14.0
		fx.rays(mid, UiKit.BAD if boss else UiKit.GOLD, 1.2)
		fx.ring(mid, UiKit.GOLD, 520, 0.5)
		fx.sparks(mid, FIRE, 70, 900)
		for side in 2:
			var p := cards[side]
			p.create_tween().tween_property(p, "position:x", p.position.x + (-16 if side == 0 else 16), 0.1).set_ease(Tween.EASE_OUT)
	await _wait(1.25 if boss else 0.85)
	if not is_inside_tree():
		return
	var out := stage.create_tween().set_parallel().set_speed_scale(_speed)
	out.tween_property(cards[0], "position:x", -cards[0].size.x - 80, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	out.tween_property(cards[1], "position:x", size.x + 80, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	out.tween_property(stage, "modulate:a", 0.0, 0.25)
	out.chain().tween_callback(stage.queue_free)
	await _wait(0.12)


## La carte tombe du ciel et claque sur sa dalle.
func _drop_in(v: CardView, order: int) -> void:
	var d := order * 0.05 / _rate()
	var t := 0.26 / _rate()
	v.scale = Vector2.ONE * 1.9
	v.lift = 3.0
	v.modulate.a = 0.0
	v.z_index = 2
	v.rotation = randf_range(-0.2, 0.2)
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 1.0, 0.1).set_delay(d)
	tw.tween_property(v, "scale", Vector2.ONE, t).set_delay(d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(v, "rotation", 0.0, t).set_delay(d)
	tw.tween_property(v, "lift", 0.0, t).set_delay(d)
	tw.chain().tween_callback(func() -> void:
		v.z_index = 0
		Sfx.play("place", -5.0, randf_range(0.8, 1.0))
		_shake = maxf(_shake, 3.0)
		_fx.puff(v.home + v.size * Vector2(0.5, 0.95), 4, v.size.x))


func _event(e: Dictionary) -> void:
	var v: CardView = _views.get(e.get("u", -1))
	match e["t"]:
		"attack":
			await _lunge(_views.get(e["a"]), _views.get(e["d"]))
		"attack_end":
			var a: CardView = _views.get(e["a"])
			_attacker = null
			if a:
				a.zoom(1.0, 0.22 / _rate())
				a.raise(0.0, 0.22 / _rate())
				a.glide(a.home, 0.26 / _rate())
				_settle(a)
			await _wait(0.4)
		"shot":
			var a: CardView = _views.get(e["a"])
			var d: CardView = _views.get(e["d"])
			if a and d:
				await _shoot(a, d)
		"bolt":
			var a: CardView = _views.get(e["a"])
			Sfx.play("thunder")
			_shake = 12.0
			_screen_flash(Color(0.75, 0.88, 1.0, 0.35))
			for uid: int in e["targets"]:
				if a and _views.has(uid):
					var at: Vector2 = _views[uid].center()
					_hit_from = a.center()
					_fx.lightning(a.center(), at)
					_fx.stamp("fx_impact", at, 230, FROST, randf() * TAU, 0.4)
					_fx.sparks(at, FROST, 18, 480)
			if a:
				a.pop(1.2)
			await _wait(0.2)
		"wave":
			var a: CardView = _views.get(e["a"])
			Sfx.play("wave")
			if a:
				_hit_from = a.center()
				a.pop(1.25)
				_shake = 10.0
				_fx.rune(a.center(), UiKit.NEON_BRIGHT, 420, 0.7)
				_fx.ring(a.center(), UiKit.NEON_BRIGHT, 620, 0.5)
				_fx.ring(a.center(), Color.WHITE, 460, 0.6)
			await _wait(0.22)
		"blast":
			var at: Vector2 = _views[e["u"]].center() if _views.has(e["u"]) else _last_at.get(e["u"], size * 0.5)
			_hit_from = at
			Sfx.play("explosion")
			Sfx.vibrate(30)
			_shake = 17.0
			_punch(at, 0.05)
			_fx.stamp("fx_impact", at, 520, FIRE, randf() * TAU, 0.5)
			_fx.stamp("fx_impact", at, 320, Color.WHITE, randf() * TAU, 0.25)
			_fx.sparks(at, FIRE, 70, 950)
			_fx.ring(at, UiKit.NEON, 420)
			_fx.puff(at, 14, 300, Color(0.3, 0.2, 0.17, 0.75))
			await _wait(0.18)
		"dmg":
			if v:
				_hurt(v, e["n"], e["hp"])
			await _wait(0.06)
		"shield_up":
			if v:
				v.shields = e["left"]
				v.redraw()
				_fx.ring(v.center(), Color("ffd96a"), v.size.x, 0.3)
				Sfx.play("buff", -6.0, 1.2)
			await _wait(0.1)
		"life":
			if v:
				v.lives = e["left"]
				v.redraw()
				_fx.ring(v.center(), UiKit.GOOD, v.size.x, 0.35)
				_fx.sparks(v.center(), UiKit.GOOD, 16, 320)
				Sfx.play("buff", -6.0, 1.1)
			await _wait(0.1)
		"count":
			if v:
				var moved: bool = v.card.count != e["n"]
				v.card.count = e["n"]
				v.card.now = e["now"]
				if moved:
					v.pulse("count")
				v.redraw()
		"level":
			if v:
				v.card.stars = e["stars"]
				v.redraw()
				_fx.rune(v.center(), UiKit.GOLD, v.size.x * 1.8, 0.6)
				_fx.sparks(v.center(), UiKit.GOLD, 30, 460)
				Sfx.play("fusion", -5.0)
			await _wait(0.2)
		"synergy":
			var s: Dictionary = Sets.LIST[e["set"]]
			_fx.banner(s["power"], s["name"], s["color"], 0.45 / _rate())
			await _wait(0.75)
		"shield":
			if v:
				v.shields = e["left"]
				v.redraw()
				v.flash(UiKit.GOLD, 0.8)
				_fx.ring(v.center(), Color("ffd96a"), v.size.x * 1.1, 0.35)
				_fx.sparks(v.center(), Color("ffd96a"), 34, 560)
				Sfx.play("shield")
			await _wait(0.1)
		"heal":
			if v:
				v.hp = e["hp"]
				v.pulse("hp")
				_fx.pillar(v.center(), UiKit.GOOD, v.size.x)
				_fx.number(v.center(), "+%s" % UiKit.short(e["n"]), UiKit.GOOD, 40)
				Sfx.play("heal", -4.0)
			await _wait(0.22)
		"buff":
			if v:
				v.atk = e["atk"]
				v.hp = e["hp"]
				v.max_hp = e["max"]
				v.redraw()
				if e["a"] != 0:
					v.pulse("atk")
				if e["h"] != 0:
					v.pulse("hp")
				var tint: Color = UiKit.GOOD if e["a"] >= 0 else UiKit.SPELL
				v.flash(tint, 0.35)
				_fx.pillar(v.center(), tint, v.size.x * 0.9)
				Sfx.play("buff", -8.0)
			await _wait(0.13)
		"morph":
			if v:
				v.card.id = e["id"]
				v.card.stars = e["stars"]
				v.card.shields = e["shields"]
				v.card.lives = e["lives"]
				v.card.taunt = e["taunt"]
				v.bind(v.card)
				v.flash(UiKit.GOLD, 0.6)
			await _wait(0.2)
		"say":
			if v:
				v.pop(1.12)
				_fx.speech(v.position + Vector2(v.size.x * 0.5, -10 if v.card.side == 0 else v.size.y + 12), e["text"])
			await _wait(0.36)
		"stun":
			if v:
				v.stunned = true
				v.redraw()
				v.flash(UiKit.ICE, 0.7, 0.4)
				_fx.sparks(v.center(), UiKit.ICE, 20, 320)
			await _wait(0.16)
		"wake":
			if v:
				v.stunned = false
				v.redraw()
				v.pop(1.1)
			await _wait(0.35)
		"death":
			await _wait(0.12)
			if v:
				_last_at[e["u"]] = v.center()
				_die(v)
				_views.erase(e["u"])
			for side in 2:
				if e["u"] in _lines[side]:
					_lines[side].erase(e["u"])
					_relayout(side)
			await _wait(0.2)
		"summon", "revive":
			var n := _spawn(e["card"], e["side"], e["index"])
			_relayout(e["side"], 0.2)
			n.position = n.home
			n.hp = e["card"].hp
			n.redraw()
			n.pop(0.2)
			var reborn: bool = e["t"] == "revive"
			var tint := FIRE if reborn else VENOM
			n.flash(Color.WHITE if not reborn else FIRE, 1.0, 0.45)
			_fx.rune(n.center(), tint, _card_w * 2.1, 0.75)
			_fx.pillar(n.center(), tint, _card_w * 1.1)
			_fx.sparks(n.center(), tint, 30, 420)
			Sfx.play("summon")
			await _wait(0.3)


func _settle(v: CardView) -> void:
	await get_tree().create_timer(0.26 / _rate()).timeout
	if is_instance_valid(v) and v != _attacker:
		v.z_index = 0


## Assaut : la carte se cabre, fonce, frappe, et l'image se fige un instant sur le choc.
func _lunge(a: CardView, d: CardView) -> void:
	if a == null or d == null:
		return
	_attacker = a
	a.stop_glide()
	a.z_index = 5
	var dir := (d.home - a.home).normalized()
	var up := signf(dir.y)
	var lean := clampf(dir.x, -0.8, 0.8) * -up * 0.55
	var r := _rate()
	# Élan
	a.zoom(1.2, 0.15 / r)
	a.raise(1.6, 0.15 / r)
	var tw := a.create_tween()
	tw.tween_property(a, "position", a.home - dir * 34.0, 0.17 / r).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(a, "rotation", -lean * 0.5, 0.17 / r)
	tw.tween_interval(0.05 / r)
	# Charge
	var reach := a.size.y * 0.72 if absf(dir.y) > 0.6 else a.size.x * 0.95
	var dash := 0.12 / r
	tw.tween_property(a, "position", d.home - dir * reach, dash).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(a, "rotation", lean, dash)
	var style: Array = STRIKES.get(a.card.id, ["punch", Color("ffd08a")])
	await _wait(0.22)
	for i in 3:
		if is_instance_valid(a) and not _skip:
			_fx.ghost(a, style[1])
		await _wait(0.04)
	if _skip or not is_instance_valid(a) or not is_instance_valid(d):
		return
	var power := clampf(a.atk / 18.0, 0.15, 1.0)
	var at := d.center() - dir * d.size.y * 0.12
	_hit_from = a.center()
	_fx.strike(at, style[0], style[1], power, dir.angle())
	_shake = maxf(_shake, 6.0 + 10.0 * power)
	_punch(at, 0.02 + 0.035 * power)
	if power > 0.75:
		_screen_flash(Color(1, 0.95, 0.85, 0.3), 0.15)
	a.zoom(1.05, 0.08)
	await _wait(0.03)


func _shoot(a: CardView, d: CardView) -> void:
	var color: Color = SHOTS.get(a.card.id, UiKit.GOLD)
	var dir := (d.center() - a.center()).normalized()
	var from := a.center() + dir * a.size.y * 0.35
	_hit_from = a.center()
	a.stop_glide()
	a.position = a.home - dir * 22.0
	a.glide(a.home, 0.25 / _rate())
	a.pop(1.12)
	Sfx.play("shot")
	_fx.stamp("fx_impact", from, 130, color, randf() * TAU, 0.18)
	_fx.orb(from, d.center(), color, 0.16 / _rate())
	await _wait(0.16)
	if is_instance_valid(d) and not _skip:
		_fx.strike(d.center(), "punch", color, clampf(a.atk / 22.0, 0.1, 0.8), 0.0)
		_shake = maxf(_shake, 6.0)


func _hurt(v: CardView, n: int, left: int) -> void:
	v.hp = left
	v.pulse("hp")
	v.flash(Color.WHITE if left > 0 else UiKit.HP, 0.9, 0.24)
	var big := n >= maxi(8, int(v.max_hp * 0.4))
	_fx.number(v.center() + Vector2(0, -v.size.y * 0.1), "-%s" % UiKit.short(n), Color("ff6a52") if not big else UiKit.GOLD, 72 if big else 50)
	Sfx.play("hit_big" if big else "hit", 0.0, randf_range(0.92, 1.08))
	_shake = maxf(_shake, 11.0 if big else 5.0)
	if v != _attacker:
		var push := (v.center() - _hit_from).normalized() * (34.0 if big else 18.0)
		v.recoil(push)
	if big:
		Sfx.vibrate(14)


func _die(v: CardView) -> void:
	Sfx.play("death", -3.0)
	var at := v.center()
	var push := (at - _hit_from).normalized() * 110.0 if _hit_from != Vector2.ZERO else Vector2.ZERO
	_fx.shatter(v, push)
	_fx.stamp("fx_impact", at, 300, Color("ff6a3d"), randf() * TAU, 0.35)
	_fx.sparks(at, Color("ff6a3d"), 34, 560)
	_fx.puff(at, 8, 150, Color(0.35, 0.25, 0.22, 0.65))
	_shake = maxf(_shake, 9.0)
	v.visible = false
	v.queue_free()


## Affiche directement les survivants.
func _jump_to_end() -> void:
	for c in _cards.get_children():
		c.queue_free()
	_views.clear()
	_lines = [[], []]
	for side in 2:
		for u: CardInst in _sim.sides[side]:
			if not u.dead and u.hp > 0:
				_spawn(u, side, _lines[side].size())
		_relayout(side, 0.0)
		for uid: int in _lines[side]:
			_views[uid].position = _views[uid].home
			_views[uid].pop(1.08)
	_update_bars()


# --- Fin ------------------------------------------------------------------------------------

func _finish() -> void:
	_skip_b.disabled = true
	_skip_b.enable(false)
	_skip = false
	_speed = 1.0
	var outcome := Game.last_outcome
	var hp_before := Game.hp
	var spared := outcome == "lose" and Game.mode != "tuto" and Game.defeat_cost() == 0
	var next := Game.end_combat(true)
	var mid := size * 0.5
	var top := Fx.new()
	_fill(top, _hud)
	match outcome:
		"win":
			Sfx.play("victory")
			Sfx.vibrate(40)
			top.rays(mid, UiKit.GOLD, 2.0)
			_screen_flash(Color(1, 0.9, 0.5, 0.4), 0.4)
			for i in 5:
				top.sparks(Vector2(size.x * (0.1 + 0.2 * i), size.y * 0.5), [UiKit.GOLD, UiKit.NEON, UiKit.GOOD, FROST, UiKit.GOLD][i], 34, 900)
			_celebrate()
		"lose":
			Sfx.play("defeat")
			_shake = 22.0
			Sfx.vibrate(60)
			_screen_flash(Color(0.8, 0.05, 0, 0.5), 0.6)
			_arena.create_tween().tween_property(_arena, "modulate", Color(0.5, 0.35, 0.38), 0.6)
	var text: String = {"win": "Victoire !", "lose": "Défaite", "draw": "Égalité"}[outcome]
	var color: Color = {"win": UiKit.GOLD, "lose": UiKit.BAD, "draw": UiKit.ICE}[outcome]
	var hold := 1.25
	if Game.hp < hp_before:
		hold = 1.7
		_break_heart(top, hp_before)
	top.banner(text, "Aucun cœur perdu pendant les 3 premières manches" if spared else "", color, hold)
	await get_tree().create_timer(hold + 0.55).timeout
	if not is_inside_tree():
		return
	if Game.mode == "tuto" and next == "victory":
		Overlays.tuto_done()
		return
	match next:
		"over": Overlays.finish(false)
		"victory": Overlays.finish(true)
		_:
			MapScreen.from_combat = true
			Main.I.go("map" if Game.mode == "campagne" else "game")


## Les survivants sautent de joie, chacun son tour.
func _celebrate() -> void:
	var i := 0
	for v: CardView in _views.values():
		if v.card.side != 0:
			continue
		var tw := v.create_tween().set_loops(3)
		tw.tween_interval(0.06 * i)
		tw.tween_property(v, "position:y", v.home.y - 34, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(v, "position:y", v.home.y, 0.17).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		i += 1


## Montre les cœurs du joueur : celui qui est perdu gonfle puis éclate.
func _break_heart(fx: Fx, before: int) -> void:
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.z_index = 31
	row.position = Vector2(size.x * 0.5, size.y * 0.5 + 125)
	_hud.add_child(row)
	var lost: UiKit.Icon
	for i in Game.max_hearts:
		var h := UiKit.Icon.make("heart", 60, UiKit.HP if i < Game.hp or i == before - 1 else Color("3a1a12"))
		h.size = Vector2(60, 60)
		h.pivot_offset = h.size * 0.5
		h.position = Vector2((i - (Game.max_hearts - 1) * 0.5) * 66 - 30, -30)
		row.add_child(h)
		if i == before - 1:
			lost = h
	if lost == null:
		return
	var at := row.position + lost.position + lost.pivot_offset
	var tw := lost.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(lost, "scale", Vector2.ONE * 1.6, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void:
		Sfx.play("shield", 0.0, 0.7)
		Sfx.vibrate(50)
		lost.tint = Color("3a1a12")
		_shake = 12.0
		fx.sparks(at, UiKit.HP, 46, 620)
		fx.ring(at, UiKit.HP, 170, 0.4))
	tw.tween_property(lost, "scale", Vector2.ONE, 0.2)


## Barre de vie d'une équipe : portrait, nom et total des points de vie. La part perdue reste
## blanche un instant avant de fondre.
class TeamBar extends Control:
	var _art: Texture2D
	var _name := ""
	var _max := 1
	var _hp := 1
	var _fill := 1.0
	var _ghost := 1.0
	var _enemy := false
	var _tw: Tween

	func setup(art: Texture2D, caption: String, total: int, enemy: bool) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art = art
		_name = caption
		_max = maxi(1, total)
		_hp = total
		_fill = 1.0 if total > 0 else 0.0
		_ghost = _fill
		_enemy = enemy

	func show_hp(v: int) -> void:
		if v == _hp:
			return
		_hp = v
		_max = maxi(_max, v)
		if _tw:
			_tw.kill()
		_tw = create_tween()
		var to := float(v) / _max
		_tw.tween_method(_set_fill, _fill, to, 0.12)
		_tw.tween_interval(0.2)
		_tw.tween_method(_set_ghost, maxf(_ghost, to), to, 0.35)

	func _set_fill(v: float) -> void:
		_fill = v
		queue_redraw()

	func _set_ghost(v: float) -> void:
		_ghost = v
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		var bar := Rect2(h * 0.8, h * 0.4, size.x - h * 0.8, h * 0.56)
		var back := StyleBoxFlat.new()
		back.bg_color = Color("1a0b06")
		back.border_color = Color("d9a441") if not _enemy else Color("a8482f")
		back.set_border_width_all(3)
		back.set_corner_radius_all(10)
		back.shadow_color = Color(0, 0, 0, 0.6)
		back.shadow_size = 6
		draw_style_box(back, bar)
		var inner := bar.grow(-4)
		for part: Array in [[_ghost, Color("fff0d8")], [_fill, Color("e0301e") if _enemy else Color("43c04a")]]:
			if part[0] <= 0.01:
				continue
			var s := StyleBoxFlat.new()
			s.bg_color = part[1]
			s.set_corner_radius_all(6)
			draw_style_box(s, Rect2(inner.position, Vector2(inner.size.x * part[0], inner.size.y)))
			draw_rect(Rect2(inner.position + Vector2(4, 2), Vector2(maxf(0, inner.size.x * part[0] - 8), inner.size.y * 0.3)), Color(1, 1, 1, 0.22))
		UiKit.draw_face(self, _art, Vector2(h * 0.5, h * 0.5), h * 0.54, back.border_color)
		_label(_name, Vector2(bar.position.x + 16, bar.position.y - 1), 20, UiKit.GOLD if not _enemy else Color("ffb09a"))
		var t := UiKit.short(_hp)
		var w := UiKit.bold().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_label(t, Vector2(bar.get_center().x - w * 0.5, bar.get_center().y + 7), 20, Color.WHITE)

	func _label(t: String, at: Vector2, fs: int, color: Color) -> void:
		draw_string_outline(UiKit.bold(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.07, 0.02, 0))
		draw_string(UiKit.bold(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
