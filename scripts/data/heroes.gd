class_name Heroes
extends RefCounted
## Les héros. Ceux qui ont une clé « art » empruntent l'illustration d'une carte. Les pouvoirs sont appliqués dans autoload/game.gd.

const LIST := {
	"raph": {
		"name": "Raph", "title": "Le Protecteur", "cost": 0, "power": "Galvaniser", "auto": "automatique",
		"desc": "Début du tour : un de vos serviteurs au hasard gagne +{r}/+{r}. Ce bonus augmente de +1/+1 à chaque tour. Au tour 1, le premier serviteur posé le reçoit.",
	},
	"sultan": {
		"name": "Le Sultan", "title": "Maître des trésors", "cost": 3, "power": "Trésor royal",
		"desc": "Ajoute à votre main un serviteur au hasard du niveau au-dessus de votre taverne.",
	},
	"gingerina": {
		"name": "Gingerina", "title": "La Princesse rousse", "cost": 0, "power": "Enchantement", "auto": "automatique",
		"desc": "Début du tour : ajoute un sort au hasard à votre main.",
	},
	"vlady": {
		"name": "Vlady", "title": "Le Dompteur d'ours", "cost": 3, "power": "Appel de l'Ours",
		"desc": "Ajoute un Ours à votre main.",
	},
	"leo": {
		"name": "Léo", "title": "Le Roi des bêtes", "cost": 0, "power": "Rugissement", "auto": "passif",
		"desc": "Tous les 5 serviteurs vendus : ajoute à votre main un serviteur au hasard, de votre niveau de taverne ou moins.",
	},
	"lucky": {
		"name": "Lucky", "title": "Le Gobelin verni", "cost": 0, "power": "Pile ou or",
		"desc": "Gagnez 1 or, ou 2 avec de la chance.",
	},
	"kaito": {
		"name": "Kaito", "title": "L'Ombre", "cost": 0, "power": "Lame cachée", "auto": "automatique",
		"desc": "Début du combat : double l'ATQ de votre serviteur le plus à gauche, pour ce combat.",
	},
	"sylva": {
		"name": "Sylva", "title": "La Guérisseuse", "cost": 0, "power": "Sève", "art": "chamane",
		"desc": "Tous vos serviteurs gagnent +{n} PV. Ce bonus augmente de 1 à chaque tour.",
	},
	"mira": {
		"name": "Mira", "title": "La Marchande", "cost": 2, "power": "Double commande",
		"desc": "Ajoute à votre main un serviteur au hasard du niveau de votre taverne, de n'importe quel set.",
	},
	"tek": {
		"name": "Tek", "title": "L'Armurier", "cost": 1, "power": "Plaque d'acier",
		"desc": "Donne un Bouclier à un serviteur qui n'en a pas, ou une charge de plus à un Méca.",
	},
	"morgane": {
		"name": "Morgane", "title": "La Reine des flammes", "cost": 1, "power": "Brasier",
		"desc": "Tous vos serviteurs gagnent +{n} ATQ. Ce bonus augmente de 1 à chaque tour.",
	},
	"mortis": {
		"name": "Mortis", "title": "Le Passeur", "cost": 2, "power": "Contrat d'outre-tombe",
		"desc": "Donne Renaissance à un serviteur qui ne l'a pas, ou une charge de plus à un Mort-vivant s'ils l'ont tous.",
	},
	"djinn": {
		"name": "Djinn", "title": "Le Maître des sorts", "cost": 0, "power": "Savoir ancien", "auto": "automatique",
		"desc": "Début du tour : la Puissance gagne +1/+1, pour toute la partie. Tous vos bonus de stats sont donc plus forts à chaque tour.",
	},
	"shen": {
		"name": "Shen", "title": "Le Moine patient", "cost": 0, "power": "Méditation", "auto": "automatique",
		"desc": "Tous les 2 tours, choisissez un de vos serviteurs posés et recevez-en une copie neuve.",
	},
}


## Un pouvoir « automatique » ou « passif » agit tout seul.
static func is_auto(id: String) -> bool:
	return LIST[id].has("auto")


static func price_text(id: String) -> String:
	if is_auto(id):
		return LIST[id]["auto"]
	return "%d or" % LIST[id]["cost"] if LIST[id]["cost"] > 0 else "gratuit"


## Texte du pouvoir, avec les nombres de ce tour.
static func text(id: String, turn := 1) -> String:
	return (LIST[id]["desc"] as String).replace("{r}", str(turn + 1)).replace("{n}", str(turn))


## Gardées en mémoire : une image seulement dessinée serait libérée aussitôt.
static var _art := {}


static func art(id: String) -> Texture2D:
	if not _art.has(id):
		if LIST[id].has("art"):
			return Cards.art(LIST[id]["art"])
		_art[id] = load("res://assets/heroes/%s.webp" % id)
	return _art[id]
