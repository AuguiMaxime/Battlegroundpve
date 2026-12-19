class_name Sets
extends RefCounted
## Les sets de cartes (genres) et leurs synergies. Une partie utilise 1, 2 ou 3 sets, plus les
## neutres. La synergie compte les serviteurs du genre posés sur le plateau.

const STEPS := [2, 4, 6]

## synergy : description, où {v} est remplacé par la valeur du palier atteint.
const LIST := {
	"humain": {
		"name": "Humains", "icon": "person", "color": Color("f0c27a"), "art": "paladin",
		"desc": "De bonnes unités, des sorts Technologie et des évolutions aux niveaux 5 et 10.", "power": "Discipline",
		"synergy": "De la chance aux fusions comme au combat.", "values": [1, 2, 3], "steps": [1, 3, 5],
		"texts": ["Chaque fusion a 25 % de chances de donner 1 niveau de plus.",
			"En plus : vos Humains ont 25 % de chances d'esquiver chaque coup.",
			"En plus : quand un de vos Humains attaque, il a 25 % de chances d'infliger aussi 50 % de son ATQ à un ennemi voisin de sa cible."],
	},
	"bete": {
		"name": "Bêtes", "icon": "paw", "color": Color("ff9a5c"), "art": "lion",
		"desc": "Faibles seules, redoutables ensemble : chaque mort renforce la meute.", "power": "Loi de la meute",
		"synergy": "Chaque mort en combat, des deux côtés, nourrit la meute.", "values": [1, 2, 3], "steps": [1, 3, 5],
		"texts": ["En combat, toutes les 3 morts (alliées ou ennemies) : vos serviteurs gagnent +1/+1 pour toute la partie.",
			"En plus : toutes les 5 morts, un Loup arrive et attaque aussitôt.",
			"En plus : toutes les 7 morts, vous recevez une Bête au hasard de votre niveau de taverne ou moins."],
	},
	"nature": {
		"name": "Nature", "icon": "leaf", "color": Color("7ddb5a"), "art": "dieu_nature",
		"desc": "Lente au début : la Forêt fait grandir tous vos Arbres.", "power": "Germination",
		"synergy": "Des cartes Nature gratuites, puis des Arbres qui attaquent.", "values": [50, 50, 50], "steps": [1, 3, 5],
		"texts": ["Début du tour : 50 % de chances de recevoir une carte Nature de votre niveau de taverne ou moins.",
			"En plus, en combat : toutes les 10 morts (alliées ou ennemies), vous recevez une carte Nature de votre niveau de taverne ou moins.",
			"En plus : vos Arbres invoqués en combat gagnent +50 % d'ATQ et attaquent aussitôt."],
	},
	"mort": {
		"name": "Morts-vivants", "icon": "undead", "color": Color("b7a2e8"), "art": "liche",
		"desc": "Des effets « À sa mort », des retours à la vie, et des stats qui montent pour toujours.", "power": "Armée éternelle",
		"synergy": "Chaque mort en combat nourrit le Fléau.", "values": [1, 2, 3], "steps": [1, 3, 5],
		"texts": ["En combat, toutes les 3 morts (alliées ou ennemies) : le Fléau gagne +2/+2.",
			"En plus : toutes les 7 morts, vous recevez un Mort-vivant au hasard de votre niveau de taverne ou moins.",
			"En plus : toutes les 5 morts d'alliés, le Fléau gagne encore +1 ATQ."],
	},
	"meca": {
		"name": "Mécas", "icon": "chip", "color": Color("7fc8ff"), "art": "mecafeu",
		"desc": "Des Boucliers qui se cumulent sans limite, et des effets « À sa mort ».", "power": "Assemblage",
		"synergy": "Début du combat : vos Mécas gagnent +{v} % d'ATQ et de PV.", "values": [10, 20, 40], "steps": [1, 3, 5],
	},
	"sorcier": {
		"name": "Sorciers", "icon": "spark", "color": Color("ffd75a"), "art": "zeus",
		"desc": "Rien en combat : des sorts, de l'or et de très grosses stats.", "power": "Arcanes",
		"synergy": "Les bonus d'ATQ et de PV donnés par vos cartes et sorts Sorciers sont augmentés de {v} %.", "values": [20, 50, 100], "steps": [1, 3, 5],
	},
}

## Anciens noms, pour les sauvegardes.
const RENAMED := {"mythe": "sorcier"}

static var _cards := {}


## Genre d'une carte, ou "" pour une neutre.
static func of(id: String) -> String:
	return Cards.genre(id) if Cards.exists(id) else ""


## Serviteurs du set vendus à la taverne, du niveau 1 au niveau 8.
static func cards(id: String) -> Array:
	if not _cards.has(id):
		var out: Array = Cards.minions(1, 8, [id], false)
		out.sort_custom(func(a: String, b: String) -> bool: return Cards.tier(a) < Cards.tier(b))
		_cards[id] = out
	return _cards[id]


static func spells(id: String) -> Array:
	return Cards.SPELLS.keys().filter(func(s: String) -> bool: return Cards.genre(s) == id)


## Garde les sets connus, en traduisant les anciens noms.
static func clean(list: Array) -> Array:
	var out := []
	for s: Variant in list:
		var k: String = RENAMED.get(str(s), str(s))
		if LIST.has(k) and not k in out:
			out.append(k)
	return out


## Palier atteint avec n serviteurs : 0 (aucun) à 3.
## Nombre de cartes à poser pour chaque palier d'un set.
static func steps(id := "") -> Array:
	return LIST[id].get("steps", STEPS) if LIST.has(id) else STEPS


static func step(n: int, id := "") -> int:
	var s := 0
	for need: int in steps(id):
		s += int(n >= need)
	return s


static func value(id: String, at_step: int) -> int:
	return 0 if at_step <= 0 else LIST[id]["values"][at_step - 1]


## Texte de la synergie pour un palier donné.
static func text(id: String, at_step: int) -> String:
	if LIST[id].has("texts"):
		return "" if at_step <= 0 else LIST[id]["texts"][at_step - 1]
	return (LIST[id]["synergy"] as String).replace("{v}", str(value(id, at_step)))
