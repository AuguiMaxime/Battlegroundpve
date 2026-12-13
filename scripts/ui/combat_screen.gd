class_name CombatScreen
extends Control
## Rejoue les événements calculés par CombatSim, avec animations, vitesse réglable et passage rapide.

const SPEEDS := [1, 2, 4]

var _sim: CombatSim
var _views := {}
var _arena: Control
var _cards: Control
var _fx: Fx
var _speed_b: UiKit.NeonButton
var _skip_b: UiKit.NeonButton
var _skip := false
var _speed := 1.0
var _card_w := 140.0
var _shake := 0.0
var _margin := Vector2.ZERO


func _ready() -> void:
	var boss := Waves.is_boss(Game.turn)
	Sfx.music("boss" if boss else "combat")
	_margin = UiKit.safe_margins(self)
	_arena = Control.new()
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arena)
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena.draw.connect(_draw_arena)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.add_child(_cards)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx = Fx.new()
	_arena.add_child(_fx)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_buttons()
	_set_speed(int(Profile.settings["speed"]))
	var player := Game.board.duplicate()
	var enemies := Game.enemy_team()
	_sim = Game.fight(enemies)
	_play.call_deferred(player, enemies, boss)


func _build_buttons() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.offset_right = -18 - _margin.y
	box.offset_left = box.offset_right
	_speed_b = UiKit.NeonButton.make("x1", "fast", 18, Vector2(92, 46))
	_speed_b.pressed.connect(func() -> void:
		_set_speed((int(Profile.settings["speed"]) + 1) % SPEEDS.size())
		Profile.save_file())
	box.add_child(_speed_b)
	_skip_b = UiKit.NeonButton.make("Passer", "skip", 18, Vector2(92, 46))
	_skip_b.pressed.connect(func() -> void: _skip = true)
	box.add_child(_skip_b)


func _set_speed(i: int) -> void:
	i = clampi(i, 0, SPEEDS.size() - 1)
	Profile.settings["speed"] = i
	_speed = SPEEDS[i]
	_speed_b.caption("x%d" % SPEEDS[i])


func _draw_arena() -> void:
	var mid := size.y * 0.5
	_arena.draw_rect(Rect2(-40, -40, size.x + 80, mid + 40), Color(0.2, 0.02, 0, 0.42))
	_arena.draw_rect(Rect2(-40, mid, size.x + 80, mid + 40), Color(0.02, 0.02, 0.04, 0.5))
	_arena.draw_rect(Rect2(-40, mid - 1, size.x + 80, 2), Color(UiKit.NEON, 0.6))


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 42.0)
		_arena.position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))


func _pos(side: int, slot: int) -> Vector2:
	var gap := 14.0
	var total := _card_w * 7 + gap * 6
	var y := size.y * 0.25 - _card_w * 0.75 if side == 1 else size.y * 0.75 - _card_w * 0.75
	return Vector2((size.x - total) * 0.5 + slot * (_card_w + gap), y)


func _spawn(card: CardInst, side: int, slot: int) -> CardView:
	var v := CardView.make(card, _card_w)
	v.home = _pos(side, slot)
	v.position = v.home
	_cards.add_child(v)
	_views[card.uid] = v
	return v


func _wait(t: float) -> void:
	if not _skip and is_inside_tree():
		await get_tree().create_timer(t / _speed).timeout


# --- Lecture --------------------------------------------------------------------------------

func _play(player: Array, enemies: Array, boss: bool) -> void:
	_card_w = minf((size.x - 130.0 - _margin.x - _margin.y) / 7.0 - 14.0, (size.y * 0.5 - 50.0) / 1.5)
	_arena.queue_redraw()
	for i in player.size():
		if player[i]:
			_enter_view(_spawn(player[i].battle_copy(0, i), 0, i), 60)
	var off := floori((7 - enemies.size()) / 2.0)
	for i in enemies.size():
		_enter_view(_spawn(enemies[i].battle_copy(1, i + off), 1, i + off), -60)
	await _banner(Waves.wave_name(Game.turn), UiKit.BAD if boss else UiKit.NEON_BRIGHT, 0.9 if not boss else 1.3)
	for i in _sim.events.size():
		if _skip or not is_inside_tree():
			break
		await _event(_sim.events[i])
	if not is_inside_tree():
		return
	if _skip:
		_jump_to_end()
	await get_tree().create_timer(0.35).timeout
	_finish()


func _enter_view(v: CardView, dy: float) -> void:
	v.position.y += dy
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 1.0, 0.25)
	v.glide(v.home, 0.35)




func _banner(text: String, color: Color, hold: float) -> void:
	var l := UiKit.title(text, 76, color)
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 18)
	l.add_theme_color_override("font_outline_color", UiKit.BG)
	l.pivot_offset = size * 0.5
	l.scale = Vector2.ONE * 1.6
	l.modulate.a = 0.0
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	await _wait(hold)
	var out := l.create_tween()
	out.tween_property(l, "modulate:a", 0.0, 0.2)
	out.tween_callback(l.queue_free)


func _event(e: Dictionary) -> void:
	var v: CardView = _views.get(e.get("u", -1))
	match e["t"]:
		"attack":
			await _lunge(_views.get(e["a"]), _views.get(e["d"]))
		"attack_end":
			var a: CardView = _views.get(e["a"])
			if a:
				a.z_index = 0
				a.glide(a.home, 0.22 / _speed)
			await _wait(0.36)
		"shot":
			var a: CardView = _views.get(e["a"])
			var d: CardView = _views.get(e["d"])
			if a and d:
				a.pop(1.1)
				Sfx.play("shot")
				_fx.projectile(a.center(), d.center(), UiKit.GOLD, 0.14 / _speed)
				await _wait(0.14)
		"bolt":
			var a: CardView = _views.get(e["a"])
			Sfx.play("thunder")
			_shake = 9.0
			for uid: int in e["targets"]:
				if a and _views.has(uid):
					_fx.lightning(a.center(), _views[uid].center())
			if a:
				a.pop()
			await _wait(0.18)
		"wave":
			var a: CardView = _views.get(e["a"])
			Sfx.play("wave")
			if a:
				_fx.ring(a.center(), UiKit.NEON_BRIGHT, 520, 0.5)
			await _wait(0.2)
		"blast":
			var at := _pos(e["side"], e["slot"]) + Vector2(_card_w, _card_w * 1.5) * 0.5
			Sfx.play("explosion")
			_shake = 13.0
			_fx.burst(at, Color("ffb347"), 50, 520, 0.7)
			_fx.ring(at, UiKit.NEON, 380)
			await _wait(0.16)
		"dmg":
			if v:
				_hurt(v, e["n"], e["hp"])
			await _wait(0.05)
		"shield":
			if v:
				v.shield = false
				v.redraw()
				v.flash(UiKit.ICE, 0.8)
				_fx.burst(v.center(), Color("bfe6ff"), 24, 300)
				Sfx.play("shield")
			await _wait(0.08)
		"heal":
			if v:
				v.hp = e["hp"]
				v.pulse("hp")
				_fx.number(v.center(), "+%d" % e["n"], UiKit.GOOD, 34)
				Sfx.play("heal", -4.0)
			await _wait(0.2)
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
				var good: bool = e["a"] >= 0
				v.flash(UiKit.GOOD if good else UiKit.SPELL, 0.35)
				Sfx.play("buff", -8.0)
			await _wait(0.13)
		"say":
			if v:
				_fx.speech(v.position + Vector2(v.size.x * 0.5, -6 if v.position.y > size.y * 0.4 else v.size.y + 6), e["text"])
			await _wait(0.32)
		"stun":
			if v:
				v.stunned = true
				v.redraw()
				_fx.burst(v.center(), UiKit.ICE, 16)
			await _wait(0.15)
		"wake":
			if v:
				v.stunned = false
				v.redraw()
				v.pop(1.06)
			await _wait(0.35)
		"death":
			await _wait(0.12)
			if v:
				_die(v)
				_views.erase(e["u"])
			await _wait(0.16)
		"summon", "revive":
			var n := _spawn(e["card"], e["side"], e["slot"])
			n.hp = e["card"].hp
			n.redraw()
			n.pop(0.3)
			_fx.burst(n.center(), UiKit.GOLD if e["t"] == "revive" else Color("a6ff7a"), 26, 260)
			Sfx.play("summon")
			await _wait(0.26)


func _lunge(a: CardView, d: CardView) -> void:
	if a == null or d == null:
		return
	a.stop_glide()
	a.z_index = 3
	var to := a.home.lerp(d.home, 0.62)
	var back := a.home - (d.home - a.home).normalized() * 18.0
	var tw := a.create_tween()
	tw.tween_property(a, "position", back, 0.13 / _speed).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(a, "position", to, 0.11 / _speed).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await _wait(0.24)
	_fx.burst((a.center() + d.center()) * 0.5, Color("ffd9a0"), 14, 320, 0.35)


func _hurt(v: CardView, n: int, left: int) -> void:
	v.hp = left
	v.pulse("hp")
	v.flash(Color.WHITE if left > 0 else UiKit.HP, 0.85, 0.22)
	var big := n >= maxi(8, int(v.max_hp * 0.4))
	_fx.number(v.center(), "-%d" % n, UiKit.BAD, 54 if big else 40)
	Sfx.play("hit_big" if big else "hit")
	_shake = maxf(_shake, 9.0 if big else 4.0)
	if big:
		Sfx.vibrate(14)


func _die(v: CardView) -> void:
	Sfx.play("death", -3.0)
	_fx.burst(v.center(), Color("ff6a3d"), 28, 260, 0.6)
	v.stop_glide()
	v.z_index = -1
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate", Color(0.5, 0.1, 0.05, 0.0), 0.32)
	tw.tween_property(v, "scale", Vector2.ONE * 0.6, 0.32)
	tw.tween_property(v, "rotation", randf_range(-0.4, 0.4), 0.32)
	tw.chain().tween_callback(v.queue_free)


## Affiche directement les survivants.
func _jump_to_end() -> void:
	for c in _cards.get_children():
		c.queue_free()
	_views.clear()
	for side in 2:
		for u: CardInst in _sim.sides[side]:
			if u and not u.dead and u.hp > 0:
				var v := _spawn(u, side, u.slot)
				v.pop(1.08)


func _finish() -> void:
	_skip_b.disabled = true
	_skip = false
	var outcome := Game.last_outcome
	var hp_before := Game.hp
	var next := Game.end_combat()
	match outcome:
		"win":
			Sfx.play("victory")
			for i in 4:
				_fx.burst(Vector2(size.x * (0.2 + 0.2 * i), size.y * 0.55), [UiKit.GOLD, UiKit.NEON, UiKit.GOOD, UiKit.GOLD][i], 40, 520, 1.0)
		"lose":
			Sfx.play("defeat")
			_shake = 16.0
			Sfx.vibrate(60)
	var text: String = {"win": "Victoire !", "lose": "Défaite", "draw": "Égalité"}[outcome]
	if Game.hp < hp_before:
		_fx.number(Vector2(size.x * 0.5, size.y * 0.66), "-1 cœur", UiKit.HP, 40)
	var color: Color = {"win": UiKit.GOLD, "lose": UiKit.BAD, "draw": UiKit.ICE}[outcome]
	_speed = 1.0
	await _banner(text, color, 1.35)
	if not is_inside_tree():
		return
	match next:
		"over": Overlays.finish(false)
		"victory": Overlays.finish(true)
		_: Main.I.go("game")
