class_name CombatSim
extends RefCounted
## Combat calculé d'un bloc, sans affichage. Le résultat est une liste d'événements que
## l'écran de combat rejoue à son rythme. On peut donc accélérer, passer ou tester un combat.

const SLOTS := 7
const MAX_ATTACKS := 300

var sides: Array = [[], []]
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _last := [-1, -1]
## Synergies du joueur : {genre: palier de 1 à 3}. Vide : aucune.
var synergies := {}
## Règle du boss ("crochet", "blizzard", "ecailles", "rage") et le boss lui-même.
var boss_rule := ""
var _boss: CardInst = null
var _undying := 0


## Renvoie "win", "lose" ou "draw".
func run(player: Array, enemies: Array, seed_value := -1) -> String:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_place(player, 0)
	_place(enemies, 1)
	_apply_synergies()
	_boss_opening()
	_start_of_combat()
	_resolve_deaths()
	var turn := 0
	for i in MAX_ATTACKS:
		if _alive(0).is_empty() or _alive(1).is_empty():
			break
		if not _can_fight(0) and not _can_fight(1):
			break
		_side_attack(turn)
		turn = 1 - turn
	var mine := not _alive(0).is_empty()
	var theirs := not _alive(1).is_empty()
	if mine and not theirs:
		return "win"
	if theirs and not mine:
		return "lose"
	return "draw"


func _place(cards: Array, side: int) -> void:
	var arr := []
	arr.resize(SLOTS)
	# Les ennemis arrivent en liste compacte : on les centre.
	var offset := 0 if cards.size() >= SLOTS else floori((SLOTS - cards.size()) / 2.0)
	for i in cards.size():
		if cards[i] != null:
			arr[i + offset] = cards[i].battle_copy(side, i + offset)
	sides[side] = arr


func _alive(side: int) -> Array[CardInst]:
	var out: Array[CardInst] = []
	for u: CardInst in sides[side]:
		if u != null and not u.dead and u.hp > 0:
			out.append(u)
	return out


func _can_fight(side: int) -> bool:
	return _alive(side).any(func(u: CardInst) -> bool: return u.atk > 0)


func _has(side: int, id: String) -> bool:
	return _alive(side).any(func(u: CardInst) -> bool: return u.id == id)


func _pick(arr: Array) -> CardInst:
	return null if arr.is_empty() else arr[rng.randi() % arr.size()]


func _ev(type: String, data := {}) -> void:
	data["t"] = type
	events.append(data)


func _say(u: CardInst, text: String) -> void:
	_ev("say", {"u": u.uid, "text": text})


func _buff(u: CardInst, a: int, h: int) -> void:
	u.buff(a, h)
	_ev("buff", {"u": u.uid, "a": a, "h": h, "atk": u.atk, "hp": u.hp, "max": u.max_hp})


func _heal(u: CardInst, n: int) -> void:
	var before := u.hp
	u.hp = mini(u.max_hp, u.hp + n)
	if u.hp > before:
		_ev("heal", {"u": u.uid, "n": u.hp - before, "hp": u.hp})


## `reflect` : dégâts renvoyés, qui ne déclenchent pas une nouvelle riposte (pas de boucle).
func _damage(u: CardInst, n: int, source: CardInst, reflect := false) -> void:
	if u == null or u.dead or n <= 0:
		return
	if u.shield:
		u.shield = false
		_ev("shield", {"u": u.uid})
		for a in _alive(u.side):
			if a.id == "mecafeu":
				_buff(a, 3 * a.stars, 3 * a.stars)
		return
	var was_alive := u.hp > 0
	u.hp -= n
	_ev("dmg", {"u": u.uid, "n": n, "hp": u.hp})
	if was_alive and u.hp <= 0:
		u.killer = source
	_on_damaged(u, n, reflect)


func _summon(id: String, side: int, near: int, atk := -1, hp := -1) -> void:
	var spot := -1
	for d in SLOTS:
		if near - d >= 0 and sides[side][near - d] == null:
			spot = near - d
			break
		if near + d < SLOTS and sides[side][near + d] == null:
			spot = near + d
			break
	if spot < 0:
		return
	var c := CardInst.make(id)
	if atk >= 0:
		c.atk = atk
		c.hp = hp
		c.max_hp = hp
	c.foe = side == 1
	_enter(c, side, spot, "summon")


func _enter(c: CardInst, side: int, spot: int, kind: String) -> void:
	c.side = side
	c.slot = spot
	sides[side][spot] = c
	# Copie figée : l'affichage ne doit pas voir les changements qui suivent.
	var snap := c.battle_copy(side, spot)
	snap.hp = c.hp
	_ev(kind, {"u": c.uid, "side": side, "slot": spot, "card": snap})


func _give_shield(u: CardInst) -> void:
	if u.shield:
		return
	u.shield = true
	_ev("shield_up", {"u": u.uid})


func _strongest(side: int) -> CardInst:
	var best: CardInst = null
	for u in _alive(side):
		if best == null or u.atk + u.max_hp > best.atk + best.max_hp:
			best = u
	return best


# --- Synergies et boss ----------------------------------------------------------------------

func _kin(set_id: String) -> Array:
	return _alive(0).filter(func(u: CardInst) -> bool: return Sets.of(u.id) == set_id)


func _power(set_id: String) -> int:
	return Sets.value(set_id, int(synergies.get(set_id, 0)))


func _apply_synergies() -> void:
	var v := _power("humain")
	if v > 0:
		_ev("synergy", {"set": "humain"})
		for u: CardInst in _kin("humain"):
			_buff(u, ceili(u.atk * v / 100.0), ceili(u.max_hp * v / 100.0))
	v = _power("meca")
	if v > 0:
		_ev("synergy", {"set": "meca"})
		for u: CardInst in _kin("meca").filter(func(c: CardInst) -> bool: return not c.shield).slice(0, v):
			_give_shield(u)
	_undying = _power("mort")
	v = _power("mythe")
	if v > 0:
		_ev("synergy", {"set": "mythe"})
		var sum := 0
		for u: CardInst in _kin("mythe"):
			sum += u.atk
		var foes := _alive(1)
		var gods := _kin("mythe")
		if not gods.is_empty():
			_ev("bolt", {"a": gods[0].uid, "targets": _uids(foes)})
			for f in foes:
				_damage(f, maxi(1, int(sum * v / 100.0)), gods[0])
			_resolve_deaths()


func _boss_opening() -> void:
	if boss_rule == "":
		return
	for u in _alive(1):
		if _boss == null or u.max_hp > _boss.max_hp:
			_boss = u
	if _boss == null:
		return
	match boss_rule:
		"crochet":
			var weak: CardInst = null
			for u in _alive(0):
				if weak == null or u.hp < weak.hp:
					weak = u
			if weak:
				_say(_boss, "Viens par ici !")
				_strike(_boss, weak, _boss.atk)
				_resolve_deaths()
		"blizzard":
			_say(_boss, "Gelez sur place !")
			var mine := _alive(0)
			mine.sort_custom(func(a: CardInst, b: CardInst) -> bool: return a.atk > b.atk)
			_ev("wave", {"a": _boss.uid, "targets": _uids(mine.slice(0, 2))})
			for u: CardInst in mine.slice(0, 2):
				u.stunned = true
				_ev("stun", {"u": u.uid})
		"ecailles":
			_give_shield(_boss)


# --- Déroulement ----------------------------------------------------------------------------

func _start_of_combat() -> void:
	for side in 2:
		for u in _alive(side):
			if u.hp <= 0 or u.dead:
				continue
			match u.id:
				"demolisseur":
					for a in _alive(side):
						if absi(a.slot - u.slot) == 1:
							_give_shield(a)
				"clone":
					var best := _strongest(side)
					if best and best != u:
						_say(u, "Copie conforme !")
						_buff(u, maxi(0, best.atk - u.atk), maxi(0, best.max_hp - u.max_hp))
				"vague":
					_ev("wave", {"a": u.uid, "targets": _uids(_alive(1 - side))})
					for f in _alive(1 - side):
						_buff(f, -ceili(f.atk * 0.15), 0)
				"ifrit":
					_ev("wave", {"a": u.uid, "targets": _uids(_alive(1 - side))})
					for f in _alive(1 - side):
						_damage(f, ceili(u.atk * 0.5), u)
					_resolve_deaths()
				"dieu_nature":
					_say(u, "Bénédiction de la nature !")
					for a in _alive(side):
						if a != u:
							_buff(a, 3 * u.stars, 3 * u.stars)
				"cameleon":
					var best := 0
					for f in _alive(1 - side):
						best = maxi(best, f.atk)
					if best > u.atk:
						_say(u, "Camouflage !")
						_buff(u, best - u.atk, 0)
				"rhyno":
					var t := _pick(_alive(1 - side))
					if t:
						_ev("attack", {"a": u.uid, "d": t.uid})
						_damage(t, u.atk, u)
						_ev("attack_end", {"a": u.uid})
						_resolve_deaths()


func _side_attack(side: int) -> void:
	var u := _next_attacker(side)
	if u == null:
		return
	_last[side] = u.slot
	if u.stunned:
		u.stunned = false
		_ev("wake", {"u": u.uid})
		return
	var target := _pick(_alive(1 - side))
	_attack(u, target)
	_resolve_deaths()
	if u.id == "leviathan" and target.dead and not u.dead and u.hp > 0 and not _alive(1 - side).is_empty():
		_say(u, "Encore faim !")
		_attack(u, _pick(_alive(1 - side)))
		_resolve_deaths()


func _next_attacker(side: int) -> CardInst:
	for i in range(1, SLOTS + 1):
		var u: CardInst = sides[side][(_last[side] + i + SLOTS) % SLOTS]
		if u != null and not u.dead and u.hp > 0 and u.atk > 0:
			return u
	return null


func _attack(u: CardInst, target: CardInst) -> void:
	var foes := _alive(1 - u.side)
	match u.id:
		"sniper":
			_shoot(u, target, ceili(u.atk * 0.5))
		"baron":
			for i in 2:
				var t := _pick(_alive(1 - u.side))
				if t:
					_shoot(u, t, ceili(u.atk * 0.5))
		"zeus":
			_ev("bolt", {"a": u.uid, "targets": _uids(foes)})
			var each := maxi(4, floori(float(u.atk) / foes.size()))
			for f in foes:
				_damage(f, each, u)
		"alien":
			_ev("wave", {"a": u.uid, "targets": _uids(foes)})
			for f in foes:
				_damage(f, u.atk, u)
		"assassin":
			var crit := rng.randf() < 0.5
			if crit:
				_say(u, "Critique !")
			_strike(u, target, int(u.atk * 1.5) if crit else u.atk)
		"jason":
			var forain := u.counter % 2 == 0
			_say(u, "Patate de Forain !" if forain else "Patate de Boxeur !")
			_strike(u, target, u.atk * 2 if forain else u.atk + 3)
			u.counter += 1
		"megastattam":
			_stattam(u, target, foes)
		_:
			_melee(u, target)
	_after_attack(u, target)


func _melee(u: CardInst, target: CardInst) -> void:
	_ev("attack", {"a": u.uid, "d": target.uid})
	var back := target.atk
	_damage(target, u.atk, u)
	_damage(u, back, target)
	_ev("attack_end", {"a": u.uid})


## Coup au corps à corps sans riposte.
func _strike(u: CardInst, target: CardInst, n: int) -> void:
	_ev("attack", {"a": u.uid, "d": target.uid})
	_damage(target, n, u)
	_ev("attack_end", {"a": u.uid})


func _shoot(u: CardInst, target: CardInst, n: int) -> void:
	_ev("shot", {"a": u.uid, "d": target.uid})
	_damage(target, n, u)


func _stattam(u: CardInst, target: CardInst, foes: Array[CardInst]) -> void:
	match u.counter % 3:
		0:
			_say(u, "GIFLE COSMIQUE !")
			_strike(u, target, u.atk * 2)
		1:
			_say(u, "BOURRE-PIF SIDÉRAL !")
			_ev("attack", {"a": u.uid, "d": target.uid})
			for f in foes:
				_damage(f, ceili(u.atk * 0.5), u)
			_ev("attack_end", {"a": u.uid})
		2:
			_say(u, "MANDALE DIMENSIONNELLE !")
			_buff(target, -floori(target.atk * 0.5), 0)
			_strike(u, target, u.atk)
	u.counter += 1


func _after_attack(u: CardInst, target: CardInst) -> void:
	match u.id:
		"thor":
			if target.hp > 0 and not target.stunned:
				target.stunned = true
				_ev("stun", {"u": target.uid})
		"mecagodzilla", "dragon":
			_splash(u, target, int(u.atk * 0.5))
		"satan":
			_splash(u, target, int(u.atk * 0.3))
		"dino":
			for f in _alive(1 - u.side):
				if f != target and absi(f.slot - target.slot) == 1:
					_damage(f, int(u.atk * 0.5), u)
		"gorille":
			var near: CardInst = null
			for f in _alive(1 - u.side):
				if f != target and (near == null or absi(f.slot - target.slot) < absi(near.slot - target.slot)):
					near = f
			_damage(near, int(u.atk * 0.7), u)
		"mort":
			var victim := _pick(_alive(1 - u.side).filter(func(f: CardInst) -> bool: return f.hp < f.max_hp))
			if victim:
				_say(u, "Ton heure est venue.")
				_ev("bolt", {"a": u.uid, "targets": [victim.uid]})
				_damage(victim, victim.hp, u)
	# Le reste ne concerne que les attaquants encore debout.
	if u.hp <= 0:
		return
	if u.side == 0 and _power("bete") > 0 and Sets.of(u.id) == "bete":
		_buff(u, ceili(u.atk * _power("bete") / 100.0), 0)
	if u == _boss and boss_rule == "ecailles":
		u.counter += 1
		if u.counter % 2 == 0:
			_give_shield(u)
	match u.id:
		"vampire", "vlad":
			_heal(u, u.atk)
		"croco":
			_buff(u, u.stars, 0)
		"golem":
			u.counter += u.stars
			_buff(u, u.counter, u.counter)
		"mecaange":
			var worst: CardInst = null
			for a in _alive(u.side):
				if a.hp < a.max_hp and (worst == null or float(a.hp) / a.max_hp < float(worst.hp) / worst.max_hp):
					worst = a
			if worst:
				_heal(worst, u.atk)


func _splash(u: CardInst, target: CardInst, n: int) -> void:
	var others := _alive(1 - u.side).filter(func(f: CardInst) -> bool: return f != target)
	if others.is_empty() or n <= 0:
		return
	_ev("wave", {"a": u.uid, "targets": _uids(others)})
	for f: CardInst in others:
		_damage(f, n, u)


func _uids(arr: Array) -> Array:
	return arr.map(func(u: CardInst) -> int: return u.uid)


func _on_damaged(u: CardInst, n: int, reflect: bool) -> void:
	if u == _boss and boss_rule == "rage" and u.counter == 0 and u.hp > 0 and u.hp * 2 < u.max_hp:
		u.counter = 1
		_say(u, "ASSEZ !")
		_buff(u, ceili(u.atk * 0.5), 0)
		_summon("demon", u.side, u.slot, maxi(6, floori(u.atk / 2.0)), maxi(6, floori(u.max_hp / 6.0)))
	match u.id:
		"geant_glace":
			if u.hp > 0:
				_buff(u, 2 * u.stars, 0)
		"sylvain":
			if u.hp > 0:
				_buff(u, 2 * u.stars, 2 * u.stars)
		"tombe":
			u.counter += 1
			_summon("squelette", u.side, u.slot, u.counter * u.stars, u.stars)
		"porkipic":
			var t: CardInst = null if reflect else _pick(_alive(1 - u.side))
			if t:
				_ev("shot", {"a": u.uid, "d": t.uid})
				_damage(t, maxi(1, int(u.max_hp * 0.3)), u, true)
		"moine":
			u.stored += n
			u.counter += 1
			if u.counter >= 3 and not reflect:
				var total := u.stored + u.atk
				u.counter = 0
				u.stored = 0
				var foes := _alive(1 - u.side)
				_say(u, "Karma !")
				_ev("wave", {"a": u.uid, "targets": _uids(foes)})
				for f in foes:
					_damage(f, total, u, true)


# --- Morts ----------------------------------------------------------------------------------

func _resolve_deaths() -> void:
	while true:
		var fallen: Array[CardInst] = []
		for side in 2:
			for u: CardInst in sides[side]:
				if u != null and not u.dead and u.hp <= 0:
					fallen.append(u)
		if fallen.is_empty():
			return
		for u in fallen:
			u.dead = true
			sides[u.side][u.slot] = null
			_ev("death", {"u": u.uid})
		for u in fallen:
			var k := u.killer
			if k and not k.dead and k.hp > 0 and k.side != u.side:
				_on_kill(k, u)
			u.killer = null
			for i in (2 if u.id != "titus" and _has(u.side, "titus") else 1):
				_on_death(u)
			if u.reborn:
				_revive(u)
			elif u.side == 0 and _undying > 0 and Sets.of(u.id) == "mort":
				_undying -= 1
				_revive(u, ceili(u.max_hp * 0.3))
			for side in 2:
				for a in _alive(side):
					if a.id == "necromancien" and a.uid != u.uid:
						_buff(a, 2 * a.stars, 2 * a.stars)
					elif a.id == "croque" and a.side == u.side and a.uid != u.uid:
						_buff(a, 2 * a.stars, 2 * a.stars)
					elif a.id == "demon" and a.side != u.side:
						_buff(a, a.stars, a.stars)


func _revive(u: CardInst, hp := 0) -> void:
	var spot := u.slot
	if sides[u.side][spot] != null:
		spot = sides[u.side].find(null)
		if spot < 0:
			return
	var c := u.battle_copy(u.side, spot)
	c.reborn = false
	c.shield = false
	c.hp = hp if hp > 0 else (c.max_hp if u.id == "phenix" else 1)
	_enter(c, u.side, spot, "revive")


func _on_kill(u: CardInst, victim: CardInst) -> void:
	match u.id:
		"loup_garou":
			_say(u, "Dévoré !")
			_buff(u, victim.atk, victim.max_hp)
		"gorille":
			_buff(u, 5 * u.stars, 0)
		"trex":
			_buff(u, 4 * u.stars, 4 * u.stars)
		"boucher":
			_buff(u, 2 * u.stars, 2 * u.stars)


func _on_death(u: CardInst) -> void:
	var m := u.stars
	var foes := _alive(1 - u.side)
	match u.id:
		"champi":
			var t := _pick(_alive(u.side))
			if t:
				_buff(t, m, m)
		"bombe", "clown":
			_ev("blast", {"side": u.side, "slot": u.slot})
			for f in foes:
				_damage(f, (3 if u.id == "bombe" else 2) * m, u)
		"main":
			var t := _pick(foes)
			if t:
				_ev("shot", {"a": u.uid, "d": t.uid})
				_damage(t, 3 * m, u)
		"box":
			_summon("clown", u.side, u.slot, 3 * m, 3 * m)
		"paladin":
			for a in _alive(u.side):
				if Sets.of(a.id) == "humain":
					_give_shield(a)
		"kamikaz":
			var t := _pick(foes)
			if t:
				_ev("blast", {"side": t.side, "slot": t.slot})
				_damage(t, u.atk, u)
		"martyr":
			for a in _alive(u.side):
				_buff(a, 3 * m, 3 * m)
		"dogmeca":
			_summon("robot", u.side, u.slot, 2 * m, m)
		"liche":
			for i in 2:
				_summon("spectre", u.side, u.slot, 3 * m, 3 * m)
		"dieu_nature":
			for i in 4:
				_summon("arbre", u.side, u.slot, 4 * m, 4 * m)
		"zombie":
			for i in 3:
				_summon("zombie2", u.side, u.slot, maxi(1, floori(u.atk / 3.0)), maxi(1, floori(u.max_hp / 4.0)))
		"zombie2":
			_summon("zombie3", u.side, u.slot, 1, 1)
		"satan":
			for i in 2:
				_summon("demon", u.side, u.slot, maxi(6, floori(u.atk / 2.0)), maxi(6, floori(u.max_hp / 5.0)))
