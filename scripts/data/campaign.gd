class_name Campaign
extends RefCounted
## Le mode campagne : 20 manches en quatre chapitres, chacun fermé par un boss, en trois
## difficultés. Équipes et réglages provisoires : tout se change ici, sans toucher aux écrans.

const ROUNDS := 20

## hearts : cœurs de départ. early, power : force des ennemis au début et à la fin.
## chase : part de la force de votre plateau que les ennemis rattrapent en fin de campagne. gold : or bonus à chaque manche.
const DIFFICULTIES := {
	"facile": {"name": "Facile", "art": "clown", "color": "green", "hearts": 7, "early": 0.9, "power": 1.6, "chase": 0.55, "gold": 1,
		"desc": "Pour découvrir les cartes et les combos, sans pression."},
	"moyen": {"name": "Moyen", "art": "vampire", "color": "orange", "hearts": 5, "early": 1.0, "power": 2.6, "chase": 0.85, "gold": 0,
		"desc": "L'aventure comme elle a été pensée. Chaque boss se prépare."},
	"difficile": {"name": "Difficile", "art": "satan", "color": "red", "hearts": 3, "early": 1.2, "power": 4.5, "chase": 1.2, "gold": 0,
		"desc": "Trois cœurs, des ennemis enragés. Aucune erreur permise."},
}

const CHAPTERS := [
	{"name": "Le Cimetière", "color": Color("6f9a4e"),
		"intro": "Les tombes s'ouvrent une à une et la taverne est la dernière lumière du village. Quelque chose rôde derrière les grilles du cimetière. Il a faim, et il a entendu parler de votre équipe."},
	{"name": "Les Terres Gelées", "color": Color("4f94b8"),
		"intro": "Le premier gardien tenait une carte, dessinée sur une peau. Elle mène au nord, là où les loups hurlent même en plein jour. Au bout du chemin, une montagne respire."},
	{"name": "La Forge", "color": Color("c9782f"),
		"intro": "Sous la glace brûlait une forge. On y fabrique des armes pour une guerre que personne n'a déclarée. Un monstre ancien en surveille l'entrée."},
	{"name": "Les Enfers", "color": Color("b3342a"),
		"intro": "Ce monstre n'était que le portier. Derrière la dernière porte, Satan vous attend avec un contrat et un très mauvais sourire. Personne n'est jamais remonté pour raconter la suite."},
]

const ENDING := "Satan pose sa hache et vous tend les clés de la taverne. « Prenez-la. Le loyer est infernal. » Au village, on refait déjà la fête."

## Manche: moment de la partie d'où vient son boss. Satan ferme toujours la campagne.
const BOSS_TURNS := {5: "debut", 10: "milieu", 15: "fin", 20: "dernier"}

## [nom, équipe]. Dans les manches de boss, la créature marquée "!" est le boss.
const LIST := [
	["Les Rampants", ["zombie3", "zombie3"]],
	["Tombes ouvertes", ["zombie2", "squelette"]],
	["Les Fossoyeurs", ["zombie2", "zombie3", "zombie2"]],
	["La Crypte", ["spectre", "squelette", "spectre"]],
	["Le Gardien du Cimetière", ["clown", "!", "zombie2"]],
	["La Meute", ["loup_garou", "loup_garou", "spectre"]],
	["Pleine Lune", ["loup_garou", "loup_garou", "loup_garou", "clown"]],
	["Nuit sans Fin", ["vampire", "spectre", "loup_garou", "vampire"]],
	["Le Blizzard", ["vampire", "liche", "loup_garou", "spectre"]],
	["Le Seigneur du Nord", ["vampire", "!", "loup_garou"]],
	["Cendres", ["phenix", "baron", "phenix", "clown"]],
	["Invasion", ["baron", "mecagodzilla", "clown", "dino"]],
	["Rites funéraires", ["zombie", "necromancien", "zombie", "liche"]],
	["Le Tonnerre", ["k_tank", "phenix", "leviathan", "vampire"]],
	["Le Portier de la Forge", ["demon", "!", "demon", "phenix"]],
	["Les Damnés", ["demon", "zombie", "vampire", "demon", "clown"]],
	["La Cour des Ombres", ["vlad", "spectre", "baron", "vampire", "vlad"]],
	["Légion", ["demon", "necromancien", "demon", "mecagodzilla", "demon"]],
	["L'Avant-garde", ["demon", "vlad", "dino", "leviathan", "liche", "demon"]],
	["Satan", ["demon", "vlad", "!", "necromancien", "demon"]],
]

## Force d'une créature ordinaire à chaque manche.
const ATK := [1.0, 1.4, 1.7, 2.3, 2.6, 3.8, 5.0, 6.0, 7.0, 8.5, 10.0, 11.5, 13.0, 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 28.0]
const HP := [1.0, 2.0, 2.4, 3.6, 4.2, 6.3, 8.0, 10.0, 12.0, 15.0, 18.0, 21.0, 25.0, 29.0, 34.0, 38.0, 43.0, 48.0, 54.0, 60.0]


static func chapter(turn: int) -> int:
	return clampi(floori((turn - 1) / 5.0), 0, CHAPTERS.size() - 1)


static func is_boss(turn: int) -> bool:
	return BOSS_TURNS.has(turn)


static func boss(turn: int, seed_value: int) -> String:
	return Bosses.pick(BOSS_TURNS[turn], 0, seed_value) if is_boss(turn) else ""


static func round_name(turn: int, seed_value := -1) -> String:
	if is_boss(turn) and seed_value >= 0:
		return Bosses.LIST[boss(turn, seed_value)]["name"]
	return LIST[clampi(turn, 1, ROUNDS) - 1][0]


## Créature mise en avant : le boss, sinon la première de l'équipe.
static func lead(turn: int, seed_value := 0) -> String:
	if is_boss(turn):
		return boss(turn, seed_value)
	return LIST[clampi(turn, 1, ROUNDS) - 1][1][0]


## mine : votre plateau. Les ennemis se mesurent à lui, pour qu'une équipe énorme reste menacée.
static func team(turn: int, difficulty: String, seed_value := 0, mine: Array = []) -> Array[CardInst]:
	var out: Array[CardInst] = []
	var t := clampi(turn, 1, ROUNDS) - 1
	var d: Dictionary = DIFFICULTIES[difficulty]
	var ramp := pow(t / float(ROUNDS - 1), 1.5)
	# La difficulté monte avec les manches, et les fusions font grimper vos stats très vite en
	# fin de partie : les ennemis suivent.
	var power: float = lerpf(d["early"], d["power"], ramp)
	var late := 1.0 + 1.5 * pow(t / float(ROUNDS - 1), 2.0)
	for raw: String in LIST[t][1]:
		var big := raw.begins_with("!")
		var id := boss(turn, seed_value) if big else raw
		var atk: float = ATK[t] * power * late * (1.8 if big else 1.0)
		var hp: float = HP[t] * power * late * (4.5 if big else 1.0)
		out.append(Waves._enemy(id, maxi(1, roundi(atk)), maxi(1, roundi(hp))))
	_chase(out, mine, t, d)
	return out


## Si votre plateau dépasse ce que prévoit la manche, les ennemis grandissent pour suivre :
## leur total d'ATQ et de PV vaut une part (chase) du vôtre, qui monte au fil de la campagne.
## Le boss frappe aussi assez fort pour entamer votre plus gros serviteur.
static func _chase(team: Array[CardInst], mine: Array, t: int, d: Dictionary) -> void:
	if mine.is_empty() or t < 2:
		return
	var k: float = float(d["chase"]) * clampf((t - 1) / float(ROUNDS - 2), 0.0, 1.0)
	var my_atk := 0.0
	var my_hp := 0.0
	var top_hp := 0.0
	for c: CardInst in mine:
		my_atk += c.atk
		my_hp += c.hp
		top_hp = maxf(top_hp, c.hp)
	var their_atk := 0.0
	var their_hp := 0.0
	for e: CardInst in team:
		their_atk += e.atk
		their_hp += e.hp
	var fa := maxf(1.0, my_atk * k / maxf(1.0, their_atk))
	var fh := maxf(1.0, my_hp * k / maxf(1.0, their_hp))
	for e: CardInst in team:
		e.atk = roundi(e.atk * fa)
		e.hp = roundi(e.hp * fh)
		e.max_hp = e.hp
		if Bosses.LIST.has(e.id):
			e.atk = maxi(e.atk, roundi(top_hp * 0.5 * k))
