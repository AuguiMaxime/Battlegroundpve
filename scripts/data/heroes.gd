class_name Heroes
extends RefCounted
## Les héros. Ceux qui ont une clé « art » empruntent l'illustration d'une carte. Les pouvoirs sont appliqués dans autoload/game.gd.

const LIST := {
	"raph": {
		"name": "Raph", "title": "Le Protecteur", "cost": 1, "power": "Galvaniser",
		"desc": "Un allié au hasard gagne +2/+2. Le bonus augmente tous les 2 tours.",
	},
	"sultan": {
		"name": "Le Sultan", "title": "Maître des trésors", "cost": 3, "power": "Trésor royal",
		"desc": "Ajoute un serviteur d'un niveau supérieur à votre taverne. Passif : +1 or au tour suivant une victoire.",
	},
	"gingerina": {
		"name": "Gingerina", "title": "La Princesse rousse", "cost": 1, "power": "Enchantement",
		"desc": "Ajoute un sort au hasard à votre main.",
	},
	"vlady": {
		"name": "Vlady", "title": "Le Dompteur d'ours", "cost": 3, "power": "Appel de l'Ours",
		"desc": "Ajoute un Ours à votre main.",
	},
	"leo": {
		"name": "Léo", "title": "Le Roi des bêtes", "cost": 1, "power": "Rugissement", "art": "lion",
		"desc": "Vos serviteurs des deux extrémités gagnent +{a}/+{a}. Augmente tous les 4 tours.",
	},
	"lucky": {
		"name": "Lucky", "title": "Le Gobelin verni", "cost": 0, "power": "Pile ou or", "art": "gobelin",
		"desc": "Gagnez 1 or, ou 2 avec de la chance.",
	},
	"kaito": {
		"name": "Kaito", "title": "L'Ombre", "cost": 1, "power": "Lame cachée", "art": "assassin",
		"desc": "Votre serviteur le plus à gauche gagne +{b} ATQ. Augmente tous les 2 tours.",
	},
	"sylva": {
		"name": "Sylva", "title": "La Guérisseuse", "cost": 1, "power": "Sève", "art": "chamane",
		"desc": "Tous vos serviteurs gagnent +{c} PV. Augmente tous les 4 tours.",
	},
	"mira": {
		"name": "Mira", "title": "La Marchande", "cost": 2, "power": "Double commande", "art": "marchande",
		"desc": "Ajoute à votre main une copie d'un serviteur de l'étal, au hasard.",
	},
	"tek": {
		"name": "Tek", "title": "L'Armurier", "cost": 1, "power": "Plaque d'acier", "art": "forgeron",
		"desc": "Donne un Bouclier à un serviteur qui n'en a pas.",
	},
	"morgane": {
		"name": "Morgane", "title": "La Reine des flammes", "cost": 1, "power": "Brasier",
		"desc": "Tous vos serviteurs gagnent +{c} ATQ. Augmente tous les 4 tours.",
	},
	"mortis": {
		"name": "Mortis", "title": "Le Passeur", "cost": 2, "power": "Contrat d'outre-tombe",
		"desc": "Donne Renaissance à un serviteur qui ne l'a pas.",
	},
	"djinn": {
		"name": "Djinn", "title": "Le Maître des sorts", "cost": 2, "power": "Savoir ancien", "art": "genie",
		"desc": "Vos sorts de bonus donnent +1/+1 de plus, pour toute la partie.",
	},
	"shen": {
		"name": "Shen", "title": "Le Moine patient", "cost": 6, "power": "Méditation", "art": "moine",
		"desc": "Récupérez 1 cœur. S'il ne vous en manque aucun, tous vos serviteurs gagnent +1/+1.",
	},
}


## Gardées en mémoire : une image seulement dessinée serait libérée aussitôt.
static var _art := {}


static func art(id: String) -> Texture2D:
	if not _art.has(id):
		if LIST[id].has("art"):
			return Cards.art(LIST[id]["art"])
		_art[id] = load("res://assets/heroes/%s.webp" % id)
	return _art[id]
