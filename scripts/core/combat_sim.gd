class_name CombatSim
extends RefCounted
## Combat calculé d'un bloc, sans affichage. Le résultat est une liste d'événements que
## l'écran de combat rejoue à son rythme. On peut donc accélérer, passer ou tester un combat.
##
## Chaque camp est une ligne ordonnée de gauche à droite, sans cases vides. Les invocations
## s'insèrent à côté de celui qui les crée, jusqu'à MAX_UNITS par camp.
## Les gains de stats du camp 0 (le joueur) sont permanents : ils sont rendus dans `gains`.

const MAX_UNITS := 14
const MAX_ATTACKS := 700
const MAX_CHAIN := 5

var sides: Array = [[], []]
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

# --- Réglages donnés par la partie ---
## Synergies du joueur : {genre: palier de 1 à 3}.
var synergies := {}
## Puissance : ajoutée à chaque bonus de stats {a/h} donné par une carte du joueur.
var power := Vector2i.ZERO
## Kaito : l'ATQ du serviteur le plus à gauche est doublée au début du combat.
var blade := false
## Fléau et Forêt de la partie, au début du combat.
var plague := 0
var plague_hp := 0
## Entraînement des Humains du joueur. Game refait le calcul sur ses cartes après le combat.
var drill := 0
var forest := Vector2i.ZERO
## Cri du Chef : la première Bête morte compte double. Appel de la Jungle : la Loi de la meute donne autant de plus.
var chief := false
var jungle := 0
## Fléau gagné toutes les 3 morts : d'alliés (Rituel Noir), ou des deux côtés (Profanation).
var rite := 0
var profane := 0
## Copies du serviteur le plus à droite au début du combat (Réveil des Morts), du premier mort (Transmutation).
var awakening := 0
var mirror := 0
## Sets de la partie, pour les serviteurs tirés au hasard.
var sets: Array = []
## Compteurs de toute la partie : alliés et ennemis morts, Mains Maudites, Boucliers perdus, invocations.
var tally := {"allies": 0, "foes": 0, "shields": 0, "summons": 0}
## Pousse Sauvage : une carte Nature par mort, une fois sur deux.
var sprout := false

# --- Résultats pour la partie ---
## uid de la carte du plateau : [ATQ, PV] gagnés pendant le combat.
var gains := {}
var plague_gain := 0
var plague_hp_gain := 0
var forest_gain := Vector2i.ZERO
## Cartes à ajouter à la main : des descriptions comprises par Game.random_card().
var loot: Array[String] = []
var gold_next := 0
var beast_deaths := 0
var ally_deaths := 0
## Compteur propre à chaque carte du plateau, et niveaux de fusion gagnés : {uid: nombre}.
var memos := {}
var levels := {}
## Codes des Morts-vivants du joueur morts, dans l'ordre (Festin des Vers).
var fallen_undead: Array[String] = []
## Martyr évolué : or maximum et Puissance gagnés.
var gold_max_gain := 0
## Roi Midas : +1 or maximum par combat au plus, même à plusieurs et fusionnés.
var _midas_paid := false
var power_gain := Vector2i.ZERO

var _plague_now := [0, 0]
var _grave: Array = [[], []]
## Tous les morts dans l'ordre, même ceux qui sont revenus (Démon).
var _fallen: Array = [[], []]
var _boss: CardInst = null
## Stats du boss au début du combat (Charognard).
var _boss_base := Vector2i.ZERO
## Ennemis déjà relevés par un Chef des morts.
var _risen := {}
## Attaques ennemies depuis le début du combat, pour les auras de Chef.
var _foe_swings := 0
var _poison := false
var _beast_seen := false
## Mêmes compteurs pour le camp ennemi, le temps du combat.
var _foe_tally := {"allies": 0, "foes": 0, "shields": 0, "summons": 0}
## Gorille : bonus des prochaines Bêtes invoquées, 1 = +100 %.
var _beast_boost := [0, 0]
## Alliés qui ont déjà reçu la Renaissance d'un Clown : deux Clowns se relèveraient sans fin.
var _blessed := {}
## Ennemis tués par chaque Ravisseur d'Âmes.
var _victims := {}
var _all_deaths := 0
## Dernier compteur annoncé pour chaque carte : {uid: [où elle en est, X]}.
var _shown := {}
## Morts-vivants déjà comptés par la Colère de Satan (voir _feeds_rage).
var _fed := {}
var _necro_left := {}
## Titus n'annonce sa répétition qu'une fois par combat.
var _titus_spoke := [false, false]
## Niveau de taverne du joueur (Loups de la meute).
var tier := 1
## Loi de la meute : morts du combat, des deux côtés, et Loups qui attaquent dès leur arrivée.
var _deaths := 0
var _rush: Array[CardInst] = []
## Vrai pendant un vrai combat, faux quand un effet « À sa mort » est déclenché en taverne.
var _fighting := false


## Renvoie "win", "lose" ou "draw".
func run(player: Array, enemies: Array, seed_value := -1) -> String:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_fighting = true
	_plague_now = [plague, 0]
	_place(player, 0)
	_place(enemies, 1)
	_show_counts()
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
		_wolves()
		if _alive(0).is_empty() or _alive(1).is_empty():
			break
		if _can_fight(turn):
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
	var line := []
	for c: Variant in cards:
		if c != null and line.size() < MAX_UNITS:
			var u: CardInst = (c as CardInst).battle_copy(side, line.size())
			u.born = Vector2i(u.lives, u.shields)
			line.append(u)
	sides[side] = line
	_renumber(side)


## Bonus de partie des cartes créées en combat : Fléau et Forêt. Celles du plateau les ont déjà.
func _dress(u: CardInst) -> void:
	if u.genre() == "mort":
		u.atk += _plague_now[u.side]
		if u.side == 0:
			u.buff(0, plague_hp + plague_hp_gain)
	if Cards.is_tree(u.id) and u.side == 0:
		u.buff(forest.x * Cards.tree_mult(u.stars, u.id), forest.y * Cards.tree_mult(u.stars, u.id))
		u.hp = u.max_hp


func _renumber(side: int) -> void:
	for i in sides[side].size():
		sides[side][i].slot = i


func _alive(side: int) -> Array[CardInst]:
	var out: Array[CardInst] = []
	for u: CardInst in sides[side]:
		if not u.dead and u.hp > 0:
			out.append(u)
	return out


func _can_fight(side: int) -> bool:
	return _alive(side).any(func(u: CardInst) -> bool: return u.atk > 0)


func _count(side: int, id: String) -> int:
	return _alive(side).filter(func(u: CardInst) -> bool: return u.id == id).size()


func _pick_id(arr: Array) -> String:
	return arr[rng.randi() % arr.size()]


func _pick(arr: Array) -> CardInst:
	return null if arr.is_empty() else arr[rng.randi() % arr.size()]


func _ev(type: String, data := {}) -> void:
	data["t"] = type
	events.append(data)


func _say(u: CardInst, text: String) -> void:
	_ev("say", {"u": u.uid, "text": text})


## `keep` : le gain reste après le combat (faux pour les synergies en %).
func _buff(u: CardInst, a: int, h: int, keep := true) -> void:
	if u == null or (a == 0 and h == 0):
		return
	u.buff(a, h)
	if keep and u.side == 0:
		var g: Array = gains.get(u.uid, [0, 0])
		gains[u.uid] = [g[0] + a, g[1] + h]
	_ev("buff", {"u": u.uid, "a": a, "h": h, "atk": u.atk, "hp": u.hp, "max": u.max_hp})


## Bonus {a/h} donné par la carte `src` : multiplié par sa fusion, plus la Puissance du joueur.
func _give(target: CardInst, src: CardInst, a: int, h: int) -> void:
	if target == null:
		return
	var v := amount(src, a, h)
	_buff(target, v.x, v.y)


func amount(src: CardInst, a: int, h: int) -> Vector2i:
	var p := power if src.side == 0 else Vector2i.ZERO
	return Vector2i(a * Cards.mult(src.stars, src.id) + p.x, h * Cards.mult(src.stars, src.id) + p.y)


func _heal(u: CardInst, n: int) -> void:
	var before := u.hp
	u.hp = mini(u.max_hp, u.hp + n)
	if u.hp > before:
		_ev("heal", {"u": u.uid, "n": u.hp - before, "hp": u.hp})


## `reflect` : dégâts renvoyés, qui ne déclenchent rien de plus (pas de boucle).
func _damage(u: CardInst, n: int, source: CardInst, reflect := false) -> void:
	if u == null or u.dead or u.hp <= 0 or n <= 0:
		return
	if source and source.side == 1 and _drilled(u, 2):
		_say(u, "Esquivé !")
		return
	if u.shield:
		u.shields -= 1
		_ev("shield", {"u": u.uid, "left": u.shields})
		_on_shield_lost(u)
		if not (source and source.id == "boss_briseur"):
			return
	var dealt := mini(n, u.hp)
	u.hp -= n
	_ev("dmg", {"u": u.uid, "n": n, "hp": u.hp})
	if u.hp <= 0:
		u.killer = source
	if _boss and _boss.id == "boss_vampire" and source and source.side == _boss.side and _boss.hp > 0 and not reflect:
		_heal(_boss, ceili(dealt / 2.0))
	_on_damaged(u, n, reflect)


## Discipline : 1 chance sur 4 pour un Humain du joueur, à partir de ce palier.
func _drilled(u: CardInst, step: int) -> bool:
	return u.side == 0 and int(synergies.get("humain", 0)) >= step and u.genre() == "humain" and rng.randf() < 0.25


## Donne un Bouclier. `stack` : ajoute une charge même s'il en a déjà un. Les Mécas du joueur
## cumulent toujours, jusqu'à CardInst.MAX_STACK.
func _give_shield(u: CardInst, stack := false) -> void:
	if u == null or (u.shield and not stack and not (u.side == 0 and u.stacks_shields())) or not u.add_shields():
		return
	_ev("shield_up", {"u": u.uid, "left": u.shields})


## Démolisseur : un bonus tous les 3 Boucliers perdus dans son camp.
func _shield_gone(side: int) -> void:
	for a in _alive(side):
		if a.id == "demolisseur":
			_set_memo(a, a.memo + 1)
			if a.memo % 3 == 0:
				_give(a, a, 2, 2)


func _give_life(u: CardInst) -> void:
	if u and u.add_lives():
		_ev("life", {"u": u.uid, "left": u.lives})


## Puissance gagnée en combat : elle sert tout de suite, et reste après.
func _add_power(side: int, a: int, h: int) -> void:
	if side == 0:
		power_gain += Vector2i(a, h)
		power += Vector2i(a, h)


func _counts(side: int) -> Dictionary:
	return tally if side == 0 else _foe_tally


## Annonce les compteurs qui ont changé sur les cartes du joueur.
func _show_counts() -> void:
	for u in _alive(0):
		var n := Cards.progress(u, tally)
		var now := Cards.current(u)
		if [n, now] != _shown.get(u.uid, [Vector2i.ZERO, 0]):
			_shown[u.uid] = [n, now]
			_ev("count", {"u": u.uid, "n": n, "now": now})


func _set_memo(u: CardInst, n: int) -> void:
	u.memo = n
	if u.origin > 0:
		memos[u.origin] = n


## Niveaux de fusion gagnés en combat. Game les rend à la carte du plateau.
func _raise(u: CardInst, n: int) -> void:
	if u == null:
		return
	n = mini(n, Cards.max_stars(u.id) - u.stars)
	if n <= 0:
		return
	u.stars += n
	if u.origin > 0:
		levels[u.origin] = int(levels.get(u.origin, 0)) + n
	if u.eternal:
		u.add_lives(n)
	_ev("level", {"u": u.uid, "stars": u.stars})
	if u.genre() == "humain":
		var gain := 0
		var count := drill if u.side == 0 else 0
		for i in n:
			count += Cards.DRILL_STEP
			gain += count
		if u.side == 0 and u.origin > 0:
			drill = count
		_buff(u, gain, gain, false)


## Copie exacte d'un serviteur, avec ses charges du début du combat.
func _clone(u: CardInst, side: int, index: int) -> CardInst:
	if u.id.begins_with("boss_"):
		return null
	var c := u.battle_copy(side, index)
	c.uid = CardInst.fresh_uid()
	c.origin = 0
	c.chief = ""
	c.lives = u.born.x
	c.shields = u.born.y
	return c if _enter(c, side, index, "summon") else null


func _stun(u: CardInst) -> void:
	if u and u.hp > 0 and not u.stunned:
		u.stunned = true
		_ev("stun", {"u": u.uid})


func _strongest(side: int) -> CardInst:
	var best: CardInst = null
	for u in _alive(side):
		if best == null or u.atk + u.max_hp > best.atk + best.max_hp:
			best = u
	return best


func _kin(side: int, genre: String) -> Array[CardInst]:
	return _alive(side).filter(func(u: CardInst) -> bool: return u.genre() == genre)


func _neighbours(u: CardInst) -> Array[CardInst]:
	return _alive(u.side).filter(func(a: CardInst) -> bool: return absi(a.slot - u.slot) == 1)


func _uids(arr: Array) -> Array:
	return arr.map(func(u: CardInst) -> int: return u.uid)


## Fait entrer une carte dans une ligne, à l'index donné.
func _enter(c: CardInst, side: int, index: int, kind: String) -> bool:
	if _alive(side).size() >= MAX_UNITS:
		return false
	index = clampi(index, 0, sides[side].size())
	c.side = side
	c.foe = side == 1
	if kind == "summon":
		_arrival(c)
	sides[side].insert(index, c)
	_renumber(side)
	var snap := c.battle_copy(side, index)
	snap.hp = c.hp
	snap.atk = c.atk
	_ev(kind, {"u": c.uid, "side": side, "index": index, "card": snap})
	_shown.erase(c.uid)
	_show_counts()
	if kind == "summon":
		for a in _alive(side):
			if a.id == "vampire" and a != c:
				_give(a, a, 1, 1)
	return true


## Bonus d'un serviteur invoqué, avant qu'il entre : Gorille et Vlad.
func _arrival(c: CardInst) -> void:
	var count := _counts(c.side)
	count["summons"] += 1
	if c.born == Vector2i.ZERO:
		c.born = Vector2i(c.lives, c.shields)
	if c.genre() == "bete" and _beast_boost[c.side] > 0:
		c.buff(c.atk * _beast_boost[c.side], c.max_hp * _beast_boost[c.side])
	for a in _alive(c.side):
		if a.id == "vlad":
			var v := amount(a, 2, 2)
			var more := floori(count["summons"] / 5.0)
			c.buff(v.x + more, v.y + more)


## Invoque une carte. Les invocations ennemies grandissent avec celui qui les crée.
func _summon(id: String, side: int, index: int, a: int, h: int, src: CardInst = null) -> CardInst:
	var c := CardInst.make(id)
	c.stars = 1
	if side == 1 and src != null:
		a = maxi(a, ceili(src.atk * 0.35))
		h = maxi(h, ceili(src.max_hp * 0.25))
	c.atk = a
	c.hp = h
	c.max_hp = h
	if side == 0:
		c.side = 0
		_dress(c)
	elif c.genre() == "mort":
		c.atk += _plague_now[1]
	if not _enter(c, side, index, "summon"):
		return null
	if id == "arbre" and side == 0:
		forest_gain += Vector2i.ONE
		for t in _alive(0):
			if Cards.is_tree(t.id):
				_buff(t, Cards.tree_mult(t.stars, t.id), Cards.tree_mult(t.stars, t.id), false)
		# Germination, palier 3 : en combat seulement, pas pour un Arbre invoqué en taverne.
		if _fighting and int(synergies.get("nature", 0)) >= 3:
			_buff(c, ceili(c.atk * 0.5), 0, false)
			_rush.append(c)
	return c


## Ajoute au Fléau d'un camp : tous ses Morts-vivants gagnent tout de suite cette ATQ et ces PV.
func _add_plague(side: int, n: int, h := 0) -> void:
	if n <= 0:
		return
	_plague_now[side] += n
	if side == 0:
		plague_gain += n
		plague_hp_gain += h
	for u in _kin(side, "mort"):
		_buff(u, n, h, false)


func _add_forest(src: CardInst, a: int, h: int) -> void:
	if src.side != 0:
		return
	# La Puissance des sorts ne s'y ajoute pas, comme en taverne (Game._forest_add).
	var m := Cards.forest_mult(src.stars, src.id)
	var v := Vector2i(a * m, h * m)
	forest_gain += v
	for u in _alive(0):
		if Cards.is_tree(u.id):
			_buff(u, v.x * Cards.tree_mult(u.stars, u.id), v.y * Cards.tree_mult(u.stars, u.id), false)


func _loot(src: CardInst, what: String, n: int) -> void:
	if src.side == 0:
		for i in mini(n, 20):
			loot.append(what)


# --- Synergies et boss ----------------------------------------------------------------------

func _apply_synergies() -> void:
	var v := Sets.value("meca", int(synergies.get("meca", 0)))
	if v > 0 and not _kin(0, "meca").is_empty():
		_ev("synergy", {"set": "meca"})
		for u in _kin(0, "meca"):
			_buff(u, ceili(u.atk * v / 100.0), ceili(u.max_hp * v / 100.0), false)
	if int(synergies.get("bete", 0)) >= 1 and not _kin(0, "bete").is_empty():
		_ev("synergy", {"set": "bete"})
	if int(synergies.get("mort", 0)) >= 1 and not _kin(0, "mort").is_empty():
		_ev("synergy", {"set": "mort"})


func _boss_opening() -> void:
	for u in _alive(1):
		if u.id.begins_with("boss_"):
			_boss = u
	_chief_opening()
	if _boss == null:
		return
	_boss_base = Vector2i(_boss.atk, _boss.max_hp)
	var mine := _alive(0)
	match _boss.id:
		"boss_boucher":
			var weak: CardInst = null
			for u in mine:
				if weak == null or u.hp < weak.hp:
					weak = u
			if weak:
				_say(_boss, "Viens par ici !")
				_strike(_boss, weak, _boss.atk)
				_resolve_deaths()
		"boss_geant":
			_say(_boss, "Gelez sur place !")
			mine.sort_custom(func(a: CardInst, b: CardInst) -> bool: return a.atk > b.atk)
			_ev("wave", {"a": _boss.uid, "targets": _uids(mine.slice(0, 2))})
			for u: CardInst in mine.slice(0, 2):
				_stun(u)
		"boss_champi":
			_say(_boss, "Respirez bien fort...")
			_poison = true
			_ev("wave", {"a": _boss.uid, "targets": _uids(mine)})
		"boss_reflet":
			var best := _strongest(0)
			if best:
				_say(_boss, "Je suis toi.")
				_buff(_boss, maxi(0, best.atk - _boss.atk), maxi(0, best.max_hp - _boss.max_hp))
		"boss_dragon":
			_give_shield(_boss)
		"boss_titan":
			for u in _alive(1):
				_give_shield(u)


## Chef de vague en vie avec ce thème, ou null.
func _chief(theme: String) -> CardInst:
	for u in _alive(1):
		if u.chief == theme:
			return u
	return null


## Auras de début de combat : Boucliers de la Forge, renfort de la Légion.
func _chief_opening() -> void:
	for c in _alive(1):
		match c.chief:
			"mecas":
				_say(c, "Boucliers levés !")
				for u in _alive(1):
					_give_shield(u)
			"demons":
				var p := Campaign.aura_value("demons", c.aura) / 100.0
				_say(c, "Pour la Légion !")
				_ev("wave", {"a": c.uid, "targets": _uids(_alive(1))})
				for u in _alive(1):
					_buff(u, ceili(u.atk * p), ceili(u.max_hp * p), false)


## Auras de Chef après chaque attaque ennemie.
func _chief_after_attack(u: CardInst, target: CardInst) -> void:
	if u.side != 1:
		return
	_foe_swings += 1
	var c := _chief("feu")
	if c and u.hp > 0:
		var other := _pick(_alive(0).filter(func(f: CardInst) -> bool: return f != target))
		if other:
			_ev("bolt", {"a": c.uid, "targets": [other.uid]})
			_damage(other, ceili(u.atk * Campaign.aura_value("feu", c.aura) / 100.0), c)
	c = _chief("mecas")
	if c and _foe_swings % 2 == 0:
		_give_shield(_pick(_alive(1).filter(func(f: CardInst) -> bool: return not f.shield)))
	c = _chief("demons")
	if c and _foe_swings % 3 == 0:
		var p := maxi(1, roundi(Campaign.aura_value("demons", c.aura) * 0.4)) / 100.0
		for a in _alive(1):
			_buff(a, ceili(a.atk * p), ceili(a.max_hp * p), false)


# --- Déroulement ----------------------------------------------------------------------------

func _start_of_combat() -> void:
	for side in 2:
		_remember(side)
	var mine := _alive(0)
	if blade and not mine.is_empty():
		_say(mine[0], "Lame cachée !")
		_buff(mine[0], mine[0].atk, 0, false)
	for u in mine:
		if u.id == "sp_peste" and power.x > 0:
			var more := power.x * Cards.mult(u.stars, u.id)
			_say(u, "La peste se répand !")
			_plague_now[0] += more
			for a in _kin(0, "mort"):
				_buff(a, more, 0, false)
	for i in awakening:
		if not mine.is_empty():
			var up := _clone(mine[-1], 0, sides[0].size())
			if up:
				_say(up, "Debout !")
	for side in 2:
		for u in _alive(side):
			if u.hp <= 0 or u.dead:
				continue
			match u.id:
				"cameleon":
					var left: CardInst = null
					for a in _alive(side):
						if a != u and a.id != "cameleon" and (left == null or a.slot < left.slot):
							left = a
					if left:
						_say(u, "Camouflage !")
						u.id = left.id
						u.stars = left.stars
						u.focus = left.focus if u.focus == "" else u.focus
						u.taunt = u.taunt or left.taunt
						u.shields = maxi(u.shields, left.shields)
						u.lives = maxi(u.lives, left.lives)
						u.born = Vector2i(u.lives, u.shields)
						u.wolves = maxi(u.wolves, left.wolves)
						u.trees = maxi(u.trees, left.trees)
						u.recruits = maxi(u.recruits, left.recruits)
						u.memo = left.memo
						_ev("morph", {"u": u.uid, "id": left.id, "stars": u.stars, "shields": u.shields, "lives": u.lives, "taunt": u.taunt})
				"rhyno":
					var foes := _alive(1 - side)
					if not foes.is_empty():
						var t: CardInst = foes[mini(u.slot, foes.size() - 1)]
						_say(u, "Charge !")
						_strike(u, t, u.atk * Cards.mult(u.stars, u.id))
						_resolve_deaths()
				"zeus":
					var k := 2 if u.stars >= 2 else 1
					_say(u, "Par la foudre !")
					_buff(u, u.atk * k, u.max_hp * k, false)
				"n_yggdrasil":
					var k := 4 * Cards.mult(u.stars, u.id)
					var tree := Vector2i(Cards.row("arbre")[1], Cards.row("arbre")[2]) + (forest if side == 0 else Vector2i.ZERO)
					_say(u, "Les racines du monde !")
					_buff(u, tree.x * k, tree.y * k, false)
				"k_colosse":
					# Copie conforme du voisin de droite, stats comprises, pour ce combat.
					var right: CardInst = null
					for a in _alive(side):
						if a.slot > u.slot and (right == null or a.slot < right.slot):
							right = a
					if right and not right.id.begins_with("boss_"):
						_say(u, "Copie conforme !")
						for k: String in ["id", "stars", "atk", "hp", "max_hp", "shields", "lives", "taunt", "focus", "wolves", "trees", "recruits", "memo"]:
							u.set(k, right.get(k))
						u.born = Vector2i(u.lives, u.shields)
						_ev("morph", {"u": u.uid, "id": u.id, "stars": u.stars, "shields": u.shields, "lives": u.lives, "taunt": u.taunt})
						_ev("buff", {"u": u.uid, "a": 0, "h": 0, "atk": u.atk, "hp": u.hp, "max": u.max_hp})
				"n_gaia":
					var k := Cards.amount(u.id, 50, u.stars) / 100.0
					var gift := forest if side == 0 else Vector2i.ZERO
					if gift != Vector2i.ZERO:
						_say(u, "La Forêt vous porte !")
						for a in _alive(side):
							_buff(a, ceili(gift.x * k), ceili(gift.y * k), false)
				"k_titan":
					var pct := Cards.amount(u.id, 10, u.stars) / 100.0
					var sa := 0
					var sh := 0
					for a in _alive(side):
						if a != u:
							sa += a.atk
							sh += a.max_hp
					if sa + sh > 0:
						_buff(u, ceili(sa * pct), ceili(sh * pct), false)


## Écho d'Outre-Tombe : retient les effets « À sa mort » des 2 serviteurs les plus à gauche.
func _remember(side: int) -> void:
	for u in _alive(side):
		if u.id == "sp_echo":
			u.echoes = []
			for a in _alive(side):
				if a.id != "sp_echo" and "rale" in Cards.tags(a.id) and u.echoes.size() < 2:
					u.echoes.append([a.id, a.stars])


func _side_attack(side: int) -> void:
	var u := _next_attacker(side)
	if u == null:
		return
	u.swings += 1
	if u.stunned:
		u.stunned = false
		_ev("wake", {"u": u.uid})
		return
	var times := 2 if (u.id == "sniper" and u.stars >= 10) or u.id == "b_hydre" else 1
	var chain := 0
	while times > 0 and u.hp > 0 and not u.dead and not _alive(1 - side).is_empty():
		times -= 1
		u.stored = 0
		var aim := _target(u)
		_attack(u, aim)
		_chief_after_attack(u, aim)
		_resolve_deaths()
		# Léviathan et Bête des Abysses : chaque victime leur offre une nouvelle attaque.
		if u.stored > 0 and u.hp > 0 and not u.dead and (u.id == "leviathan" or u.id == "boss_abysses"):
			chain += 1
			if chain < (MAX_CHAIN if u.id == "leviathan" else 3):
				_say(u, "Encore faim !")
				times += 1


func _next_attacker(side: int) -> CardInst:
	var best: CardInst = null
	for u in _alive(side):
		if u.atk > 0 and (best == null or u.swings < best.swings):
			best = u
	return best


## Les Provocations d'abord, puis la cible préférée, sinon au hasard.
func _target(u: CardInst) -> CardInst:
	var foes := _alive(1 - u.side)
	if u.id == "boss_assassin":
		return _max_by(foes, "atk")
	var taunts := foes.filter(func(f: CardInst) -> bool: return f.taunt)
	if not taunts.is_empty():
		return _pick(taunts)
	var focus := u.focus
	if u.side == 1 and _chief("ombres"):
		focus = "faible"
	if focus == "":
		if u.id == "trex" or u.id == "assassin":
			focus = "faible"
		elif u.id == "sniper" and u.stars >= 5:
			focus = "fort"
	if focus == "faible":
		var weak: CardInst = null
		for f in foes:
			if weak == null or f.hp < weak.hp:
				weak = f
		return weak
	if focus == "fort":
		return _max_by(foes, "atk")
	return _pick(foes)


func _max_by(arr: Array[CardInst], field: String) -> CardInst:
	var best: CardInst = null
	for f in arr:
		if best == null or f.get(field) > best.get(field):
			best = f
	return best


func _attack(u: CardInst, target: CardInst) -> void:
	if target == null:
		return
	var foes := _alive(1 - u.side)
	match u.id:
		"sniper":
			_shoot(u, target, u.atk)
		"baron":
			for i in 2 + int(u.stars >= 5) + int(u.stars >= 10):
				var t := _pick(_alive(1 - u.side))
				if t:
					_shoot(u, t, ceili(u.atk * Cards.amount(u.id, 50, u.stars) / 100.0))
		"assassin":
			var double := u.stars >= 5 and rng.randf() < 0.25
			if double:
				_say(u, "Coup double !")
			_strike(u, target, u.atk * (2 if double else 1))
		"megastattam":
			if u.stars >= 10 or (u.stars >= 5 and u.counter % 2 == 0):
				_say(u, "MANDALE DIMENSIONNELLE !")
				_ev("wave", {"a": u.uid, "targets": _uids(foes)})
				for f in foes:
					_damage(f, u.atk, u)
			else:
				_melee(u, target)
			u.counter += 1
		"jason":
			_say(u, "Patate de Boxeur !")
			_melee(u, target)
			if u.stars >= 5:
				for f in _neighbours(target).slice(0, 1):
					_damage(f, u.atk, u)
			if u.stars >= 10 and not target.id.begins_with("boss_"):
				_stun(target)
		"boss_alien":
			_ev("wave", {"a": u.uid, "targets": _uids(foes)})
			for f in foes:
				_damage(f, u.atk, u)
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


func _after_attack(u: CardInst, target: CardInst) -> void:
	if _drilled(u, 3):
		var near := _neighbours(target)
		if not near.is_empty():
			var other: CardInst = near[rng.randi() % near.size()]
			_say(u, "Et un pour ton voisin !")
			_ev("wave", {"a": u.uid, "targets": [other.uid]})
			_damage(other, ceili(u.atk * 0.5), u)
	if u.area == "fente":
		var sides_of := _neighbours(target)
		if not sides_of.is_empty():
			_ev("wave", {"a": u.uid, "targets": _uids(sides_of)})
			for f in sides_of:
				_damage(f, ceili(u.atk * u.area_k), u)
	match u.id:
		"mecagodzilla":
			_splash(u, target, ceili(u.atk * Cards.amount(u.id, 25, u.stars) / 100.0))
		"dragon", "n_treant":
			var n := ceili(u.atk * Cards.amount(u.id, 50, u.stars) / 100.0)
			var near := _neighbours(target)
			if not near.is_empty():
				_ev("wave", {"a": u.uid, "targets": _uids(near)})
			for f in near:
				_damage(f, n, u)
		"geant_glace":
			if not target.id.begins_with("boss_"):
				_stun(target)
		"dino":
			var n := ceili(u.atk * Cards.amount(u.id, 50, u.stars) / 100.0)
			for f in _neighbours(target):
				_damage(f, n, u)
		"boss_satan":
			_splash(u, target, ceili(u.atk * 0.3))
		"boss_briseur":
			target.reborn = false
			for f in _neighbours(target):
				_damage(f, ceili(u.atk * 0.5), u)
		"boss_thor":
			_stun(target)
			for f in _neighbours(target):
				_stun(f)
		"boss_mort":
			var victim := _pick(_alive(1 - u.side).filter(func(f: CardInst) -> bool: return f.hp < f.max_hp))
			if victim:
				_say(u, "Ton heure est venue.")
				_ev("bolt", {"a": u.uid, "targets": [victim.uid]})
				_damage(victim, victim.hp + 999999, u)
	if target.id == "geant_glace" and not u.id.begins_with("boss_"):
		_stun(u)
	# Le reste ne concerne que les attaquants encore debout.
	if u.side == 0 and _poison:
		_damage(u, ceili(u.max_hp * 0.1), null, true)
	if u.hp <= 0:
		return
	if u == _boss:
		_rage()
	match u.id:
		"b_hydre":
			# Sans la Puissance, comme le T-Rex.
			var n := 6 * Cards.mult(u.stars, u.id)
			_buff(u, n, n)
		"mecaange":
			for a in _alive(u.side):
				if a != u:
					_give_shield(a)
					_give(a, u, 2, 2)
		"boss_golem":
			u.counter += 1
			_buff(u, ceili(u.atk * 0.15) + u.counter, 0)
		"boss_dragon":
			u.counter += 1
			if u.counter % 2 == 0:
				_give_shield(u)
		"boss_arbre":
			_heal(u, ceili(u.max_hp * 0.1))
			_summon("n_racine", u.side, u.slot, 1, 1, u)
		"boss_necro":
			u.counter += 1
			if u.counter % 2 == 0:
				var grow := u.counter / 2
				var s := _summon("spectre", u.side, u.slot + 1, ceili(u.atk * 0.2 * grow), ceili(u.max_hp * 0.1 * grow), u)
				if s:
					_say(u, "Relève-toi !")


## Satan : les Morts-vivants meurent 30 fois par combat, ce qui triplait ses PV. Chacun des vôtres ne
## nourrit sa Colère qu'à sa première mort, et ceux que vous invoquez jamais.
func _feeds_rage(u: CardInst) -> bool:
	if _boss == null or _boss.id != "boss_satan" or u.genre() != "mort":
		return true
	var first := u.origin > 0 and not _fed.has(u.uid)
	_fed[u.uid] = true
	return first


## Colère des boss de campagne : ils grandissent tant que le combat dure, et plus encore face aux
## équipes qui invoquent sans arrêt.
func _rage() -> void:
	if _boss and _boss.rage > 0.0 and _boss.hp > 0 and not _boss.dead:
		_buff(_boss, ceili(_boss_base.x * _boss.rage), ceili(_boss_base.y * _boss.rage))


func _splash(u: CardInst, target: CardInst, n: int) -> void:
	var others := _alive(1 - u.side).filter(func(f: CardInst) -> bool: return f != target)
	if others.is_empty() or n <= 0:
		return
	_ev("wave", {"a": u.uid, "targets": _uids(others)})
	for f: CardInst in others:
		_damage(f, n, u)


func _on_shield_lost(u: CardInst) -> void:
	match u.id:
		"robot":
			_give(u, u, 1, 1)
		"k_forteresse":
			for a in _kin(u.side, "meca"):
				if a != u:
					_give(a, u, 3, 3)
	_counts(u.side)["shields"] += 1
	_shield_gone(u.side)
	# Le Brasier garde ce bonus pour la partie : Game le rend à tous les Brasiers d'après le compteur.
	for a in _alive(u.side):
		if a.id == "mecafeu":
			var n := Cards.mult(a.stars, a.id)
			_buff(a, n, n, false)


func _on_damaged(u: CardInst, n: int, reflect: bool) -> void:
	if reflect:
		return
	if u.id == "porkipic":
		# Sans la Puissance : toute l'équipe la recevait à chaque coup.
		var quill := Cards.mult(u.stars, u.id)
		for a in _alive(u.side):
			_buff(a, quill, quill)
	if u != _boss:
		return
	match u.id:
		"boss_satan":
			# Plus il encaisse, plus il frappe fort.
			var before := floori(u.stored * 10.0 / _boss_base.y)
			u.stored += n
			var steps := mini(floori(u.stored * 10.0 / _boss_base.y) - before, 10)
			if steps > 0 and u.hp > 0:
				_buff(u, ceili(_boss_base.x * 0.15) * steps, 0)
			if u.counter == 0 and u.hp > 0 and u.hp * 2 < u.max_hp:
				u.counter = 1
				_say(u, "ASSEZ !")
				for i in 2:
					_summon("demon", u.side, u.slot + 1, maxi(6, floori(u.atk / 3.0)), maxi(6, floori(u.max_hp / 8.0)), u)
		"boss_clown":
			# Un Clown pour chaque quart de PV perdu.
			var lost := floori((u.max_hp - maxi(u.hp, 0)) * 4.0 / u.max_hp)
			while u.stored < mini(lost, 3):
				u.stored += 1
				_say(u, "Surprise !")
				var c := _summon("clown", u.side, u.slot + 1, 3, 2, u)
				if c:
					c.stars = maxi(1, floori(u.atk / 6.0))


# --- Morts ----------------------------------------------------------------------------------

func _resolve_deaths() -> void:
	var guard := 0
	while guard < 200:
		guard += 1
		var fallen: Array[CardInst] = []
		for side in 2:
			for u: CardInst in sides[side]:
				if not u.dead and u.hp <= 0:
					fallen.append(u)
		if fallen.is_empty():
			return
		for u in fallen:
			u.dead = true
			sides[u.side].erase(u)
			_ev("death", {"u": u.uid})
			_grave[u.side].append(u)
			_fallen[u.side].append(u)
		for side in 2:
			_renumber(side)
		for u in fallen:
			if u.killer and u.killer.side != u.side:
				_victim(u.killer, u)
		for u in fallen:
			var k := u.killer
			if k and not k.dead and k.hp > 0 and k.side != u.side:
				k.stored += 1
				_on_kill(k, u)
			u.killer = null
			var more := _amplifier(u.side, "titus")
			var times := 1 + u.extra_rale + more
			if more > 0 and u.has_rale() and not _titus_spoke[u.side]:
				_titus_spoke[u.side] = true
				for a in _alive(u.side):
					if a.id == "titus":
						_say(a, "Mort ×%d !" % (1 + more))
						break
			if u.side == 0 and u.has_rale() and _boss and _boss.id == "boss_pilleur" and _boss.hp > 0 and not _boss.dead:
				# Le Pilleur de Tombes déclenche l'effet pour son camp.
				var ghost := u.battle_copy(1, _boss.slot + 1)
				ghost.foe = true
				_say(_boss, "C'est à moi, maintenant.")
				for i in times:
					_on_death(ghost)
			else:
				for i in (times if u.has_rale() else 0):
					_on_death(u)
			if u.area == "explosion":
				_ev("blast", {"side": u.side, "u": u.uid})
				_burst(u, 2, ceili(u.atk * u.area_k))
			_watchers(u)
			_bring_back(u)
			_show_counts()


## Cartes qui comptent leurs victimes, même en mourant du même coup.
func _victim(k: CardInst, u: CardInst) -> void:
	var m := Cards.mult(k.stars, k.id)
	match k.id:
		"alien":
			# Le compteur se garde d'un combat à l'autre.
			_set_memo(k, k.memo + 1)
			if k.memo % 3 == 0:
				_add_power(k.side, m, m)
		"swat":
			var chance := 1.0 if k.stars >= 10 else 0.5 if k.stars >= 5 else 0.25
			if k.side == 0 and rng.randf() < chance:
				var prize := 2 if k.stars >= 5 else 1
				gold_next += prize
				if not k.dead:
					_say(k, "+%d or !" % prize)
		"sp_midas":
			# Déjà payé : le compteur attend le prochain combat à 2 sur 3.
			if not (_midas_paid and k.memo % 3 == 2):
				_set_memo(k, k.memo + 1)
				if k.memo % 3 == 0 and k.side == 0:
					_midas_paid = true
					gold_max_gain += 1
					if not k.dead:
						_say(k, "De l'or !")
		"sp_bourreau":
			_set_memo(k, k.memo + 1)
			if k.memo % 3 == 0 and k.side == 0:
				_add_power(0, m, m)
		"sp_ravisseur":
			if not _victims.has(k.uid):
				_victims[k.uid] = []
			_victims[k.uid].append(u)


## Déclenche en taverne l'effet « À sa mort » d'un serviteur posé (Rat Pestiféré).
func rattle(board: Array, uid: int) -> void:
	_plague_now = [plague, 0]
	_place(board, 0)
	_remember(0)
	for u in _alive(0):
		if u.uid == uid:
			var times := 1 + u.extra_rale + _amplifier(0, "titus")
			# Comme à sa vraie mort, l'effet ne le compte pas parmi ses alliés.
			u.dead = true
			for i in times:
				_on_death(u)
			u.dead = false
			return


## Loi de la meute : chaque mort du combat compte. Toutes les 3 : +1/+1 à vos serviteurs ;
## toutes les 5 : un Loup qui attaque aussitôt ; toutes les 7 : une Bête en main.
func _pack_law(count: int) -> void:
	var pack := int(synergies.get("bete", 0))
	if pack <= 0:
		return
	for i in count:
		_deaths += 1
		if _deaths % 3 == 0:
			var n := 1 + jungle
			for a in _alive(0):
				_buff(a, n, n)
		if pack >= 2 and _deaths % 5 == 0:
			var w := _summon("b_loup", 0, _alive(0).size(), 2 * tier, 2 * tier)
			if w:
				_say(w, "La meute attaque !")
				_rush.append(w)
		if pack >= 3 and _deaths % 7 == 0:
			loot.append("bete|")


## Les Loups de la meute et les Arbres de la Germination attaquent dès leur arrivée, avant le prochain tour normal.
func _wolves() -> void:
	while not _rush.is_empty():
		var w: CardInst = _rush.pop_front()
		if w.dead or w.hp <= 0 or _alive(1).is_empty():
			continue
		_attack(w, _target(w))
		_resolve_deaths()


## Brann, Titus : un effet de plus, deux à partir du niveau de fusion 5.
func _amplifier(side: int, id: String) -> int:
	var best := 0
	for u in _alive(side):
		if u.id == id:
			best = maxi(best, Cards.repeats(id, u.stars) - 1)
	return best


func _watchers(u: CardInst) -> void:
	var side := u.side
	var count := _counts(side)
	count["allies"] += 1
	_counts(1 - side)["foes"] += 1
	_all_deaths += 1
	var fallen: int = count["allies"]
	if side == 0:
		if _feeds_rage(u):
			_rage()
		ally_deaths += 1
		if ally_deaths == 1:
			for i in mirror:
				var twin := _clone(u, 0, u.slot)
				if twin:
					_say(twin, "Encore moi.")
		if ally_deaths % 3 == 0:
			_add_plague(0, rite)
	if _all_deaths % 3 == 0:
		_add_plague(0, profane)
	if int(synergies.get("nature", 0)) >= 2 and _all_deaths % 10 == 0:
		loot.append("nature|")
	# Armée éternelle : toutes les 3 morts, Fléau +2/+2 ; toutes les 7, un Mort-vivant en main ;
	# toutes les 5 morts d'alliés, encore Fléau +1.
	var army := int(synergies.get("mort", 0))
	if army >= 1 and _all_deaths % 3 == 0:
		_add_plague(0, 2, 2)
	if army >= 2 and _all_deaths % 7 == 0:
		loot.append("mort|")
	if army >= 3 and side == 0 and ally_deaths % 5 == 0:
		_add_plague(0, 1)
	# Fenrir compte les morts des deux camps. Sans la Puissance : elle s'ajoutait 30 fois par combat.
	for a in _alive(0) + _alive(1):
		if a.id == "b_fenrir":
			a.counter += 1
			var n := Cards.mult(a.stars, a.id) * (1 + a.counter / 7)
			_buff(a, n, n)
	for a in _alive(side):
		var m := Cards.mult(a.stars, a.id)
		match a.id:
			"n_gardienne":
				if u.id == "arbre":
					_add_forest(a, 2, 2)
			"loup_garou":
				# Sans la Puissance. Le bonus grandit tous les 5 alliés morts, pour toute la partie.
				_set_memo(a, a.memo + 1)
				var n := m * (1 + a.memo / 5)
				for b in _alive(side):
					_buff(b, n, n)
			"croque":
				_set_memo(a, a.memo + 1)
				if a.memo % 7 == 0:
					_add_plague(side, 1, 1)
			"m_crypte":
				if fallen % 5 == 0:
					for i in Cards.amount(a.id, 1, a.stars):
						var id: String = _pick_id(Cards.minions(1, 1, ["mort"], false))
						_summon(id, side, a.slot, Cards.row(id)[1], Cards.row(id)[2], a)
			"x_ange":
				if fallen % 3 == 0:
					for i in m:
						var id: String = _pick_id(Cards.minions(1, 1, sets))
						_summon(id, side, a.slot, Cards.row(id)[1], Cards.row(id)[2], a)
			"m_faucheuse":
				if fallen % 5 == 0:
					_loot(a, "mort|", m)
	for a in _alive(0):
		var m := Cards.mult(a.stars, a.id)
		if a.id == "gobelin" and side == 1:
			_set_memo(a, a.memo + 1)
			if a.memo % 20 == 0:
				gold_max_gain += m
		elif a.id == "sp_scribe" and (int(tally["allies"]) + int(tally["foes"])) % 3 == 0:
			_loot(a, "spell|", m)
	if u.genre() == "bete":
		var times := 1
		if side == 0:
			beast_deaths += 1
			if chief and not _beast_seen:
				times = 2
			_beast_seen = true
		for i in times:
			for a in _alive(side):
				match a.id:
					# Sans la Puissance, comme Fenrir.
					"croco":
						_buff(a, 0, 2 * Cards.mult(a.stars, a.id))
					"dragon":
						var n := 4 * Cards.mult(a.stars, a.id)
						_buff(a, n, n)
		_pack_law(times)
	else:
		_pack_law(1)
	if side == 0 and sprout and not u.id.begins_with("boss_") and rng.randf() < 0.5:
		_loot(u, "nature|", 1)
	if u.genre() == "mort" and side == 0:
		fallen_undead.append(u.id)
	if side == 1 and u.chief == "":
		var c := _chief("meute")
		if c:
			var p := Campaign.aura_value("meute", c.aura) / 100.0
			for a in _alive(1):
				_buff(a, ceili(a.atk * p), ceili(a.max_hp * p))
	if _boss and _boss.hp > 0 and not _boss.dead and _boss.id == "boss_charognard" and u != _boss:
		_buff(_boss, ceili(_boss_base.x * 0.1), ceili(_boss_base.y * 0.1))
	if _boss and _boss.hp > 0 and not _boss.dead:
		if _boss.id == "boss_titan" and side == _boss.side:
			_give_shield(_pick(_alive(side).filter(func(a: CardInst) -> bool: return not a.shield)))
		elif _boss.id == "boss_liche" and side == 0 and not u.id.begins_with("boss_"):
			var c := CardInst.make(u.id)
			c.atk = maxi(1, ceili(u.atk / 2.0))
			c.hp = maxi(1, ceili(u.max_hp / 2.0))
			c.max_hp = c.hp
			c.reborn = false
			c.shield = false
			if _enter(c, 1, _boss.slot + 1, "summon"):
				_say(_boss, "Rejoins-moi.")


## Renaissance, Nécromancien, Phénix géant : qui revient à la vie.
func _bring_back(u: CardInst) -> void:
	if u.side == 1 and u.chief == "" and not _risen.has(u.uid) and not u.reborn and _chief("morts"):
		_risen[u.uid] = true
		var up := _revive(u, ceili(u.max_hp / 2.0))
		if up:
			_say(up, "Pas encore !")
		return
	if u.id == "boss_phenix" and u.counter < 2:
		u.counter += 1
		var again := _revive(u, u.max_hp, true)
		if again:
			_say(again, "Je renais !")
		return
	if u.reborn:
		var back := _revive(u, 1)
		if back and u.id == "phenix":
			_say(back, "Renaissance !")
			var dead_beasts: Array = _grave[u.side].filter(func(d: CardInst) -> bool: return d.genre() == "bete" and d != u)
			for d: CardInst in dead_beasts.slice(maxi(0, dead_beasts.size() - mini(4, Cards.mult(u.stars, u.id)))):
				_grave[u.side].erase(d)
				_revive(d, maxi(1, ceili(d.max_hp / 2.0)))
		return
	if u.genre() == "mort":
		for a in _alive(u.side):
			if a.id == "necromancien":
				var left: int = _necro_left.get(a.uid, mini(4, Cards.mult(a.stars, a.id)))
				if left > 0:
					_necro_left[a.uid] = left - 1
					_say(a, "Relève-toi !")
					_grave[u.side].erase(u)
					_revive(u, 1, false, 1)
					return


## `keep` : sans dépenser de charge de Renaissance. `bonus` : charges données en revenant.
func _revive(u: CardInst, hp: int, keep := false, bonus := 0) -> CardInst:
	# Une même carte ne revient qu'une fois à la fois : elle quitte le cimetière.
	_grave[u.side].erase(u)
	if _alive(u.side).any(func(o: CardInst) -> bool: return o.uid == u.uid):
		return null
	var c := u.battle_copy(u.side, u.slot)
	c.atk = u.atk
	c.lives = u.lives if keep else maxi(0, u.lives - 1) + bonus
	c.shield = false
	c.counter = u.counter
	# Un ennemi qui revient n'explose pas une deuxième fois.
	if c.area == "explosion":
		c.area = ""
	c.hp = mini(hp, c.max_hp)
	if not _enter(c, u.side, u.slot, "revive"):
		return null
	return c


func _on_kill(u: CardInst, victim: CardInst) -> void:
	match u.id:
		"assassin":
			# Sans la Puissance : il la recevait à chaque victime, plusieurs fois par combat.
			var n := 2 * Cards.mult(u.stars, u.id) * (2 if u.stars >= 10 else 1)
			_buff(u, n, n)
		"trex", "rhyno":
			# T-Rex : +6, puis +3 de plus à chaque victime. Rhyno : +4, puis +2. Sans la Puissance.
			u.counter += 1
			var n := (3 if u.id == "trex" else 2) * (1 + u.counter) * Cards.mult(u.stars, u.id)
			_buff(u, n, n)
		"vague":
			# Le compteur se garde d'un combat à l'autre.
			_set_memo(u, u.memo + 1)
			if u.memo % 3 == 0:
				_add_forest(u, 1, 1)
		"leviathan":
			var n := 9 * Cards.mult(u.stars, u.id)
			_buff(u, n, n)
		"boss_croco":
			_heal(u, u.max_hp)
		"boss_devoreur":
			_say(u, "Dévoré !")
			_buff(u, victim.atk, victim.max_hp)


## Inflige n dégâts à plusieurs ennemis différents, au hasard.
func _burst(u: CardInst, count: int, n: int) -> void:
	var list := _alive(1 - u.side)
	for i in mini(count, list.size()):
		var t := _pick(list)
		list.erase(t)
		_ev("shot", {"a": u.uid, "d": t.uid})
		_damage(t, n, u)


func _on_death(u: CardInst) -> void:
	var m := Cards.mult(u.stars, u.id)
	var side := u.side
	for a in _alive(side):
		if a.id == "m_abomination" and a != u:
			_give(a, a, 3, 3)
	var at := u.slot
	var foes := _alive(1 - side)
	match u.id:
		# Humains
		"martyr":
			for i in 1 + int(u.stars >= 5) + int(u.stars >= 10):
				_shield_random(side)
		"h_veteran":
			_loot(u, "spell|humain", 1 + int(u.stars >= 5) + int(u.stars >= 10))
		"h_capitaine":
			for a in _alive(side):
				if a.stars >= 2:
					_give(a, u, 2, 2)
					if u.stars >= 10:
						_buff(a, a.stars, a.stars)
		"h_ingenieure":
			_raise(_lucky(side), 1 + int(u.stars >= 5) + int(u.stars >= 10))
		"kamikaz":
			var list := foes.duplicate()
			list.shuffle()
			for t: CardInst in list.slice(0, 1 + int(u.stars >= 5) + int(u.stars >= 10)):
				_ev("blast", {"side": t.side, "u": t.uid})
				_damage(t, u.atk * m, u)
		# Bêtes
		"chat":
			for a in _alive(side):
				_give(a, u, 1, 0)
		"b_louve":
			for i in Cards.count(2, u.stars):
				_summon("b_louveteau", side, at, m, m, u)
		"b_hyene":
			_loot(u, "bete|rale", m)
		"gorille":
			_beast_boost[side] += m
		"b_serpent":
			for i in Cards.count(2, u.stars):
				_summon("b_serpenteau", side, at, 3 * m, 3 * m, u)
		"ours":
			var v := amount(u, 1, 1)
			for i in Cards.count(2, u.stars):
				_summon("chat", side, at, 1 + v.x, 1 + v.y, u)
		"ours_alpha":
			_loot(u, "bete|", m)
		"b_matriarche":
			for a in _alive(side):
				_give(a, u, 2, 2)
			for i in Cards.count(1, u.stars):
				_summon("b_loup", side, at, 4 * m, 4 * m, u)
		"k_vaisseau":
			for a in _kin(side, "meca"):
				_give_shield(a, true)
				_give(a, u, 3, 3)
		"m_roi_os":
			_add_plague(side, 2 * m, 2 * m)
		"h_stratege":
			_loot(u, "special", 1 + int(u.stars >= 5) + int(u.stars >= 10))
		"x_roi_voleurs":
			# Comme le Mammouth : sans la Puissance, seul son propre bonus grandit.
			for a in _alive(side):
				_buff(a, m + u.memo, m + u.memo)
			_set_memo(u, u.memo + m)
		"b_mammouth":
			# Sans la Puissance : seul son propre bonus grandit.
			for a in _alive(side):
				_buff(a, 3 * m + u.memo, 3 * m + u.memo)
			_set_memo(u, u.memo + m)
		# Nature
		"n_graine":
			_add_forest(u, 1, 1)
		"sapin":
			for i in Cards.amount(u.id, 1, u.stars):
				_summon("arbre", side, at, Cards.row("arbre")[1], Cards.row("arbre")[2], u)
		"n_ecureuil":
			for i in Cards.amount(u.id, 1, u.stars):
				_summon("arbre", side, at, Cards.row("arbre")[1], Cards.row("arbre")[2], u)
		"sylvain":
			for i in Cards.amount(u.id, 2, u.stars):
				_summon("arbre", side, at, Cards.row("arbre")[1], Cards.row("arbre")[2], u)
		"n_marais":
			_loot(u, "nature|", Cards.amount(u.id, 1, u.stars))
		"n_cerf":
			_add_forest(u, 3, 3)
		"dieu_nature":
			for i in 3:
				_summon("arbre", side, at, Cards.row("arbre")[1], Cards.row("arbre")[2], u)
		# Morts-vivants
		"tombe":
			_summon("squelette", side, at, 2 * m, m, u)
		"main":
			# Sans la Puissance : elle meurt souvent plusieurs fois par combat.
			for b in _kin(side, "mort"):
				_buff(b, m, 0)
		"box":
			_summon("clown", side, at, 2 * m, 2 * m, u)
		"zombie":
			_give_life(_summon("zombie2", side, at, m, m, u))
		"zombie2":
			_summon("zombie3", side, at, 1, 1, u)
		"clown":
			for i in m:
				var lucky := _pick(_alive(side).filter(func(a: CardInst) -> bool: return a != u and not _blessed.has(a.uid) and a.can_gain_life()))
				if lucky:
					_blessed[lucky.uid] = true
					_give_life(lucky)
		"liche":
			for i in Cards.count(2, u.stars):
				_give_life(_summon("spectre", side, at, 2 * m, 2 * m, u))
		"boucher":
			_burst(u, 1, u.atk * m)
		"demon":
			var first: Array = _fallen[side].filter(func(d: CardInst) -> bool: return d.genre() == "mort" and d.id != "demon")
			for d: CardInst in first.slice(0, Cards.amount(u.id, 1, u.stars)):
				_clone(d, side, at)
		"m_banshee":
			_loot(u, "mort|", Cards.amount(u.id, 1, u.stars))
		"m_cavalier":
			for i in Cards.units(u.id, 1, u.stars):
				_summon("m_destrier", side, at, 4 * m, 4 * m, u)
		# Mécas
		"bombe":
			_ev("blast", {"side": side, "u": u.uid})
			for f in foes:
				_damage(f, ceili(u.atk * Cards.amount(u.id, 10, u.stars) / 100.0), u)
		"aigle":
			_loot(u, "meca|", Cards.amount(u.id, 1, u.stars))
		"dogmeca":
			var c := _summon("robot", side, at, 2 * m, 2 * m, u)
			_give_shield(c)
		"k_drone":
			for t in _alive(side):
				if t != u:
					_give(t, u, 2, 2)
		"k_mine":
			var lucky := _pick(_alive(side).filter(func(a: CardInst) -> bool: return a != u))
			# Peut dépasser la limite de charges.
			for i in Cards.amount(u.id, 1, u.stars):
				if lucky:
					lucky.shields += 1
					_ev("shield_up", {"u": lucky.uid, "left": lucky.shields})
		"k_tank":
			for i in Cards.count(2, u.stars):
				var bot := _summon("robot", side, at, 3 * m, 3 * m, u)
				_give_shield(bot)
				_give_life(bot)
		# Sorciers et neutres
		"x_mineur":
			_loot(u, "spell|", m)
		"w_familier":
			_loot(u, "spell|", m * (2 if int(tally.get("spells", 0)) >= 2 else 1))
		"x_colporteur":
			_loot(u, "dernier_sort", m)
		"w_erudit":
			_loot(u, "spell|", 2 * m)
		"x_oracle":
			# Jamais plus de +2/+2, même fusionné.
			_add_power(side, 2, 2)
		"x_urne":
			_loot(u, "|rale", m)
		# Cartes spéciales
		"sp_ravisseur":
			for v: CardInst in _victims.get(u.uid, []):
				_clone(v, side, at)
		"sp_martyr":
			_raise(_lucky(side), 2 * m)
		"sp_echo":
			for e: Array in u.echoes:
				var ghost := u.battle_copy(side, at)
				ghost.id = e[0]
				ghost.stars = e[1]
				ghost.wolves = 0
				ghost.trees = 0
				ghost.recruits = 0
				_on_death(ghost)
	for i in u.wolves:
		_summon("b_loup", side, at, 2 * tier, 2 * tier, u)
	for i in u.trees:
		_summon("arbre", side, at, Cards.row("arbre")[1], Cards.row("arbre")[2], u)
	for i in u.recruits:
		var id: String = _pick_id(Cards.minions(1, 1, sets))
		_summon(id, side, at, Cards.row(id)[1], Cards.row(id)[2], u)


## Un allié au hasard, de préférence une vraie carte du plateau : une invocation ne survit pas au combat.
func _lucky(side: int) -> CardInst:
	# Seulement ceux qui peuvent encore gagner un niveau de fusion.
	var mine := _alive(side).filter(func(a: CardInst) -> bool: return a.can_level())
	var real := mine.filter(func(a: CardInst) -> bool: return a.origin > 0)
	return _pick(mine if real.is_empty() else real)


## Bouclier à un allié au hasard, d'abord à ceux qui n'en ont pas.
func _shield_random(side: int) -> void:
	var mine := _alive(side)
	var bare := mine.filter(func(a: CardInst) -> bool: return not a.shield)
	_give_shield(_pick(mine if bare.is_empty() else bare), true)
