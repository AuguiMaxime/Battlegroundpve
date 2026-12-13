class_name Campaign
extends RefCounted
## Le mode campagne : 20 manches en quatre chapitres, chacun fermé par un boss, en trois
## difficultés. Équipes et réglages provisoires : tout se change ici, sans toucher aux écrans.

const ROUNDS := 20

## hearts : cœurs de départ. power : force des ennemis. gold : or bonus à chaque manche.
const DIFFICULTIES := {
	"facile": {"name": "Facile", "art": "clown", "color": "green", "hearts": 7, "power": 0.9, "gold": 1,
		"desc": "Pour découvrir les cartes et les combos, sans pression."},
	"moyen": {"name": "Moyen", "art": "vampire", "color": "orange", "hearts": 5, "power": 1.1, "gold": 0,
		"desc": "L'aventure comme elle a été pensée. Chaque boss se prépare."},
	"difficile": {"name": "Difficile", "art": "satan", "color": "red", "hearts": 3, "power": 1.35, "gold": 0,
		"desc": "Trois cœurs, des ennemis enragés. Aucune erreur permise."},
}

const CHAPTERS := [
	{"name": "Le Cimetière", "color": Color("6f9a4e"),
		"intro": "Les tombes s'ouvrent une à une et la taverne est la dernière lumière du village. Le Boucher rôde derrière les grilles. Il a faim, et il a entendu parler de votre équipe."},
	{"name": "Les Terres Gelées", "color": Color("4f94b8"),
		"intro": "Le Boucher gardait une carte, dessinée sur une peau. Elle mène au nord, là où les loups hurlent même en plein jour. Au bout du chemin, une montagne respire."},
	{"name": "La Forge", "color": Color("c9782f"),
		"intro": "Sous la glace du Géant brûlait une forge. On y fabrique des armes pour une guerre que personne n'a déclarée. Un Dragon en surveille l'entrée."},
	{"name": "Les Enfers", "color": Color("b3342a"),
		"intro": "Le Dragon n'était que le portier. Derrière la dernière porte, Satan vous attend avec un contrat et un très mauvais sourire. Personne n'est jamais remonté pour raconter la suite."},
]

const ENDING := "Satan pose sa hache et vous tend les clés de la taverne. « Prenez-la. Le loyer est infernal. » Au village, on refait déjà la fête."

## Mécanique propre à chaque boss, appliquée dans combat_sim.gd.
const BOSS_RULES := {
	5: ["crochet", "Crochet", "Il commence le combat en attrapant votre serviteur le plus faible, et le frappe sans riposte."],
	10: ["blizzard", "Blizzard", "Il gèle vos deux plus gros attaquants : ils sautent leur première attaque."],
	15: ["ecailles", "Écailles", "Il commence avec un Bouclier et le retrouve toutes les deux attaques."],
	20: ["rage", "Rage infernale", "Sous la moitié de ses PV, il gagne 50 % d'ATQ et appelle un Démon."],
}

## [nom, équipe]. Dans les manches de boss, la créature marquée "!" est le boss.
const LIST := [
	["Les Rampants", ["zombie3", "zombie3"]],
	["Tombes ouvertes", ["zombie2", "squelette"]],
	["Les Fossoyeurs", ["zombie2", "zombie3", "zombie2"]],
	["La Crypte", ["spectre", "squelette", "spectre"]],
	["Le Boucher", ["clown", "!boucher", "zombie2"]],
	["La Meute", ["loup_garou", "loup_garou", "spectre"]],
	["Pleine Lune", ["loup_garou", "loup_garou", "loup_garou", "clown"]],
	["Nuit sans Fin", ["vampire", "spectre", "loup_garou", "vampire"]],
	["Le Blizzard", ["vampire", "liche", "loup_garou", "spectre"]],
	["Le Géant de Glace", ["vampire", "!geant_glace", "loup_garou"]],
	["Cendres", ["phenix", "baron", "phenix", "clown"]],
	["Invasion", ["baron", "alien", "clown", "alien"]],
	["Rites funéraires", ["zombie", "necromancien", "zombie", "liche"]],
	["Le Tonnerre", ["thor", "phenix", "thor", "vampire"]],
	["Le Dragon", ["demon", "!dragon", "demon", "phenix"]],
	["Les Damnés", ["demon", "zombie", "vampire", "demon", "clown"]],
	["La Cour des Ombres", ["vlad", "spectre", "baron", "vampire", "vlad"]],
	["Légion", ["demon", "necromancien", "demon", "alien", "demon"]],
	["L'Avant-garde", ["demon", "vlad", "alien", "thor", "liche", "demon"]],
	["Satan", ["demon", "vlad", "!satan", "necromancien", "demon"]],
]

## Force d'une créature ordinaire à chaque manche.
const ATK := [1.0, 1.4, 1.7, 2.3, 2.6, 3.8, 5.0, 6.0, 7.0, 8.5, 10.0, 11.5, 13.0, 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 28.0]
const HP := [1.0, 2.0, 2.4, 3.6, 4.2, 6.3, 8.0, 10.0, 12.0, 15.0, 18.0, 21.0, 25.0, 29.0, 34.0, 38.0, 43.0, 48.0, 54.0, 60.0]


static func chapter(turn: int) -> int:
	return clampi(floori((turn - 1) / 5.0), 0, CHAPTERS.size() - 1)


static func is_boss(turn: int) -> bool:
	return turn % 5 == 0


static func round_name(turn: int) -> String:
	return LIST[clampi(turn, 1, ROUNDS) - 1][0]


## Créature mise en avant : le boss, sinon la première de l'équipe.
static func lead(turn: int) -> String:
	var ids: Array = LIST[clampi(turn, 1, ROUNDS) - 1][1]
	for id: String in ids:
		if id.begins_with("!"):
			return id.trim_prefix("!")
	return ids[0]


static func team(turn: int, difficulty: String) -> Array[CardInst]:
	var out: Array[CardInst] = []
	var t := clampi(turn, 1, ROUNDS) - 1
	var power: float = DIFFICULTIES[difficulty]["power"]
	for raw: String in LIST[t][1]:
		var boss := raw.begins_with("!")
		var id := raw.trim_prefix("!")
		var atk: float = ATK[t] * power * (1.25 if boss else 1.0) * (0.5 if id == "alien" else 1.0)
		var hp: float = HP[t] * power * (3.4 if boss else 1.0)
		out.append(Waves._enemy(id, maxi(1, roundi(atk)), maxi(1, roundi(hp))))
	return out
