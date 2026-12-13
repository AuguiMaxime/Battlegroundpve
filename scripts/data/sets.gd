class_name Sets
extends RefCounted
## Les sets de cartes (genres) et leurs synergies. Une partie n'utilise que 2 ou 3 sets, plus
## les neutres. La synergie compte les serviteurs du genre posés sur le plateau.

const STEPS := [2, 4, 6]

## synergy : description, où {v} est remplacé par la valeur du palier atteint.
const LIST := {
	"humain": {
		"name": "Humains", "icon": "person", "color": Color("f0c27a"), "art": "paladin",
		"desc": "Armes, discipline et coups fourrés.", "power": "Discipline",
		"synergy": "Début du combat : vos Humains gagnent +{v} % ATQ et PV.", "values": [15, 30, 50],
		"cards": ["sniper", "chope", "forgeron", "assassin", "swat", "martyr", "kamikaz", "jason", "clone", "moine", "megastattam", "paladin", "baron"],
	},
	"bete": {
		"name": "Bêtes", "icon": "paw", "color": Color("ff9a5c"), "art": "lion",
		"desc": "Des crocs, des griffes, aucun calme.", "power": "Frénésie",
		"synergy": "Une Bête gagne +{v} % ATQ après chacune de ses attaques.", "values": [15, 30, 50],
		"cards": ["chat", "croco", "ours", "lion", "cameleon", "porkipic", "ours_alpha", "rhyno", "trex", "leviathan", "gorille", "loup_garou"],
	},
	"nature": {
		"name": "Nature", "icon": "leaf", "color": Color("7ddb5a"), "art": "dieu_nature",
		"desc": "Lente au départ, immense à la fin.", "power": "Croissance",
		"synergy": "Début du tour : votre Nature gagne +{v}/+{v}, pour toute la partie.", "values": [1, 2, 4],
		"cards": ["champi", "nuage", "bonzai", "sapin", "arbre", "golem", "chamane", "vague", "sylvain", "chene", "dieu_nature", "geant_glace"],
	},
	"mort": {
		"name": "Morts-vivants", "icon": "skull", "color": Color("b7a2e8"), "art": "liche",
		"desc": "Mourir n'est qu'un début.", "power": "Sans repos",
		"synergy": "En combat, vos {v} premiers Morts-vivants tombés se relèvent avec 30 % de leurs PV.", "values": [1, 2, 4],
		"cards": ["tombe", "main", "box", "clown", "boucher", "croque", "liche", "vampire", "necromancien", "zombie", "vlad"],
	},
	"meca": {
		"name": "Mécas", "icon": "chip", "color": Color("7fc8ff"), "art": "mecafeu",
		"desc": "De l'acier, des boucliers et du feu.", "power": "Blindage",
		"synergy": "Début du combat : {v} de vos Mécas reçoivent un Bouclier.", "values": [1, 3, 7],
		"cards": ["robot", "aigle", "bombe", "dogmeca", "demolisseur", "dino", "photocopieuse", "mecagodzilla", "mecafeu", "mecaange", "alien"],
	},
	"mythe": {
		"name": "Mythes", "icon": "spark", "color": Color("ffd75a"), "art": "zeus",
		"desc": "Dieux, démons et sortilèges.", "power": "Foudre divine",
		"synergy": "Début du combat : la foudre inflige {v} % de l'ATQ de vos Mythes à chaque ennemi.", "values": [10, 20, 35],
		"cards": ["feu_follet", "grimoire", "naga", "demon", "ifrit", "genie", "zeus", "poseidon", "dragon", "thor", "phenix"],
	},
}

## Invocations et ennemis qui appartiennent aussi à un genre.
const EXTRA := {"squelette": "mort", "spectre": "mort", "zombie2": "mort", "zombie3": "mort", "satan": "mythe", "mort": "mort"}

static var _of := {}


## Genre d'une carte, ou "" pour une neutre.
static func of(id: String) -> String:
	if _of.is_empty():
		_of = EXTRA.duplicate()
		for s: String in LIST:
			for c: String in LIST[s]["cards"]:
				_of[c] = s
	return _of.get(id, "")


## Palier atteint avec n serviteurs : 0 (aucun) à 3.
static func step(n: int) -> int:
	var s := 0
	for need: int in STEPS:
		s += int(n >= need)
	return s


static func value(id: String, at_step: int) -> int:
	return 0 if at_step <= 0 else LIST[id]["values"][at_step - 1]


## Texte de la synergie pour un palier donné.
static func text(id: String, at_step: int) -> String:
	return (LIST[id]["synergy"] as String).replace("{v}", str(value(id, at_step)))
