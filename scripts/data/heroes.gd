class_name Heroes
extends RefCounted
## Les quatre héros. Les pouvoirs sont appliqués dans autoload/game.gd.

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
		"name": "Vlady", "title": "Le Dompteur d'ours", "cost": 4, "power": "Appel de l'Ours",
		"desc": "Ajoute un Ours à votre main.",
	},
}


## Gardées en mémoire : une image seulement dessinée serait libérée aussitôt.
static var _art := {}


static func art(id: String) -> Texture2D:
	if not _art.has(id):
		_art[id] = load("res://assets/heroes/%s.webp" % id)
	return _art[id]
