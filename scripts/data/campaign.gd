class_name Campaign
extends RefCounted
## Le mode campagne : 20 manches en quatre chapitres, chacun fermé par un boss, en cinq
## difficultés. Les premières manches laissent le temps de monter son jeu, puis tout se corse.
## Chaque vague a un thème : des créatures qui vont ensemble et un Chef dont l'aura les
## renforce tant qu'il est en vie (appliquée dans core/combat_sim.gd).

const ROUNDS := 20

## hearts : cœurs de départ. early, power : force de l'équipe ennemie par rapport à celle d'un
## joueur au début et à la fin (1.0 = autant de stats que lui).
## size : nombre d'ennemis en début et en fin de campagne. gold : or bonus à chaque manche.
## chief : première manche avec un Chef. guard : manche à partir de laquelle un garde avec
## Cible protège le Chef. aura : force des auras de Chef.
## satan : ATQ et PV de Satan, avant la hausse des 5 dernières vagues (LATE).
## rage : Colère des boss, en % de leurs stats de départ (voir rage_text).
const DIFFICULTIES := {
	"facile": {"name": "Facile", "art": "clown", "color": "green", "hearts": 7, "early": 0.7, "power": 1.2, "rage": 2, "satan": [250, 3500], "gold": 1,
		"size": [2, 6], "chief": 7, "guard": 99, "aura": 0.6,
		"desc": "Pour découvrir les cartes et les combos, sans pression."},
	"moyen": {"name": "Moyen", "art": "vampire", "color": "orange", "hearts": 5, "early": 0.8, "power": 2.8, "rage": 3, "satan": [400, 6500], "gold": 0,
		"size": [2, 10], "chief": 7, "guard": 12, "aura": 1.0,
		"desc": "L'aventure comme elle a été pensée. Chaque boss se prépare."},
	"difficile": {"name": "Difficile", "art": "satan", "color": "red", "hearts": 3, "early": 0.9, "power": 6.5, "rage": 4, "satan": [600, 10000], "gold": 0,
		"size": [3, 12], "chief": 6, "guard": 11, "aura": 1.3,
		"desc": "Trois cœurs, jusqu'à 12 ennemis par vague. Peu d'erreurs permises."},
	"titan": {"name": "Titanesque", "art": "dragon", "color": "purple", "hearts": 3, "early": 1.0, "power": 11.0, "rage": 5, "satan": [900, 15000], "gold": 0,
		"size": [3, 13], "chief": 6, "guard": 9, "aura": 1.6,
		"desc": "Des armées de 13 ennemis, des Chefs enragés et des boss sans pitié. Bonne chance."},
	"cauchemar": {"name": "Cauchemar", "art": "mort", "color": "gray", "hearts": 2, "early": 1.1, "power": 16.0, "rage": 6, "satan": [1300, 22000], "gold": 0,
		"size": [3, 14], "chief": 6, "guard": 8, "aura": 2.0,
		"desc": "Deux cœurs, 14 ennemis par vague. Personne n'en est revenu."},
}

## Petites attaques de zone des troupes, pour que le nombre ne suffise pas : première manche, et
## force par rapport à l'ATQ. Les cinq premières manches n'en ont pas.
const AREA_FROM := 6
const AREA := {"facile": 0.25, "moyen": 0.35, "difficile": 0.45, "titan": 0.55, "cauchemar": 0.7}
## Façon de toucher de chaque thème, la première étant la plus fréquente.
const AREA_KINDS := {"foret": ["fente", "explosion"], "marais": ["explosion", "fente"], "garde": ["fente", "explosion"], "mages": ["explosion", "fente"],
	"usine": ["explosion", "fente"], "glace": ["fente", "explosion"], "chasse": ["fente", "explosion"], "abysses": ["fente", "explosion"],
	"morts": ["explosion", "fente"], "meute": ["fente", "explosion"], "ombres": ["fente", "explosion"],
	"mecas": ["explosion", "fente"], "feu": ["explosion", "fente"], "demons": ["fente", "explosion"]}
## Ces créatures frappent déjà plusieurs cibles.
const AREA_OWN := ["dino", "mecagodzilla", "bombe", "dragon", "baron", "box"]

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

## Thèmes de vague : le Chef, les troupes (des plus faibles aux plus fortes), le garde qui
## protège le Chef, et l'aura du Chef.
const THEMES := {
	"morts": {"name": "Armée des morts", "chief": "necromancien", "guard": "zombie",
		"troops": ["zombie3", "zombie2", "squelette", "spectre", "zombie", "liche"],
		"aura": "Tant que le Chef vit, chaque ennemi qui meurt revient une fois avec la moitié de ses PV."},
	"meute": {"name": "La Meute", "chief": "ours_alpha", "guard": "b_serpent",
		"troops": ["b_louve", "croco", "loup_garou", "b_serpent", "loup_garou"],
		"aura": "Tant que le Chef vit, chaque ennemi qui meurt donne +{p} % d'ATQ et de PV aux autres."},
	"ombres": {"name": "Les Ombres", "chief": "vampire", "guard": "zombie",
		"troops": ["spectre", "croque", "vampire", "assassin", "vlad"],
		"aura": "Tant que le Chef vit, les ennemis visent toujours votre serviteur qui a le moins de PV."},
	"mecas": {"name": "La Forge", "chief": "mecaange", "guard": "dino",
		"troops": ["robot", "dogmeca", "bombe", "dino", "mecagodzilla"],
		"aura": "Les ennemis commencent avec un Bouclier. Tant que le Chef vit, un ennemi sans Bouclier en reçoit un toutes les 2 attaques."},
	"feu": {"name": "Les Brasiers", "chief": "baron", "guard": "mecafeu",
		"troops": ["clown", "phenix", "mecafeu", "demon", "dino"],
		"aura": "Tant que le Chef vit, chaque attaque ennemie brûle aussi un autre de vos serviteurs pour {p} % de son ATQ."},
	"demons": {"name": "La Légion", "chief": "vlad", "guard": "mecagodzilla",
		"troops": ["demon", "vampire", "necromancien", "phenix", "leviathan"],
		"aura": "Début du combat : +{p} % d'ATQ et de PV à tous les ennemis. Tant que le Chef vit, encore +{q} % toutes les 3 attaques ennemies."},
}

## Thèmes des missions (voir Missions). kind : l'aura de Chef qu'ils reprennent.
const MORE_THEMES := {
	"foret": {"name": "La Forêt", "kind": "meute", "chief": "n_treant", "guard": "chene", "troops": ["champi", "golem", "n_dryade", "sylvain", "geant_glace", "n_cerf"]},
	"marais": {"name": "Le Marais", "kind": "morts", "chief": "m_reine", "guard": "zombie", "troops": ["champi", "zombie2", "m_goule", "n_marais", "liche", "m_abomination"]},
	"garde": {"name": "La Garde", "kind": "demons", "chief": "paladin", "guard": "h_sentinelle", "troops": ["chope", "sniper", "h_veteran", "swat", "h_capitaine", "h_general"]},
	"mages": {"name": "Les Mages", "kind": "feu", "chief": "w_archimage", "guard": "w_familier", "troops": ["feu_follet", "w_apprentie", "grimoire", "ifrit", "w_sorciere", "genie"]},
	"usine": {"name": "L'Usine", "kind": "mecas", "chief": "k_titan", "guard": "k_tank", "troops": ["robot", "k_drone", "dogmeca", "k_soudeur", "k_forteresse", "k_colosse"]},
	"glace": {"name": "Les Glaces", "kind": "mecas", "chief": "geant_glace", "guard": "golem", "troops": ["nuage", "b_louve", "ours", "geant_glace", "rhyno"]},
	"chasse": {"name": "La Chasse", "kind": "meute", "chief": "b_matriarche", "guard": "rhyno", "troops": ["b_hyene", "lion", "gorille", "b_sanglier", "trex", "b_mammouth"]},
	"abysses": {"name": "Les Abysses", "kind": "ombres", "chief": "poseidon", "guard": "b_serpent", "troops": ["naga", "croco", "vague", "b_serpent", "leviathan"]},
}


## Un thème, d'origine ou de mission.
static func theme_info(id: String) -> Dictionary:
	return THEMES[id] if THEMES.has(id) else MORE_THEMES[id]


## Aura de Chef d'un thème : celle d'un thème d'origine.
static func aura_kind(id: String) -> String:
	return theme_info(id).get("kind", id)


## Mission en cours (voir Missions).
static func mission() -> Dictionary:
	return Missions.get_mission(Game.mission)


static func chapters() -> Array:
	return mission()["chapters"]


static func ending() -> String:
	return mission()["ending"]


## [nom, thème]. Les manches de boss gardent le thème de leur chapitre pour l'escorte.
const LIST := [
	["Les Rampants", "morts"],
	["Tombes ouvertes", "morts"],
	["Les Fossoyeurs", "morts"],
	["La Crypte", "ombres"],
	["Le Gardien du Cimetière", "morts"],
	["La Meute", "meute"],
	["Pleine Lune", "meute"],
	["Nuit sans Fin", "ombres"],
	["Le Blizzard", "meute"],
	["Le Seigneur du Nord", "ombres"],
	["Cendres", "feu"],
	["Invasion", "mecas"],
	["Les Enclumes", "mecas"],
	["Le Tonnerre", "feu"],
	["Le Portier de la Forge", "mecas"],
	["Les Damnés", "demons"],
	["La Cour des Ombres", "ombres"],
	["Légion", "demons"],
	["L'Avant-garde", "feu"],
	["Satan", "demons"],
]

## Stats totales (ATQ + PV de tout le plateau) d'un joueur qui joue bien, à chaque manche, mesurées
## par le robot (tests/scale_test). Les vagues ennemies sont calées dessus.
const PLAYER := [4, 4, 10, 30, 47, 66, 75, 140, 170, 250, 320, 400, 550, 700, 900, 1100, 1350, 1600, 2000, 2500]

## Force d'une créature ordinaire à chaque manche (utilisée par le Marathon).
const ATK := [1.0, 1.4, 1.7, 2.3, 2.6, 3.8, 5.0, 6.0, 7.0, 8.5, 10.0, 11.5, 13.0, 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 28.0]
const HP := [1.0, 2.0, 2.4, 3.6, 4.2, 6.3, 8.0, 10.0, 12.0, 15.0, 18.0, 21.0, 25.0, 29.0, 34.0, 38.0, 43.0, 48.0, 54.0, 60.0]


static func chapter(turn: int) -> int:
	return clampi(floori((turn - 1) / 5.0), 0, CHAPTERS.size() - 1)


static func is_boss(turn: int) -> bool:
	return BOSS_TURNS.has(turn)


static func boss(turn: int, seed_value: int) -> String:
	if not is_boss(turn):
		return ""
	var final: String = mission()["final"]
	if turn == ROUNDS:
		return final
	# Chaque mission tire ses boss dans sa propre liste.
	var m := mission()
	if m.has("bosses"):
		var pool: Array = m["bosses"][int(turn / 5.0) - 1]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, turn, m["id"], "boss"])
		return pool[rng.randi() % pool.size()]
	# Le boss final de la mission ne se montre pas avant la fin.
	var b := Bosses.pick(BOSS_TURNS[turn], 0, seed_value)
	return Bosses.pick(BOSS_TURNS[turn], 1, seed_value) if b == final else b


static func round_name(turn: int, seed_value := -1) -> String:
	if is_boss(turn) and seed_value >= 0:
		return Bosses.LIST[boss(turn, seed_value)]["name"]
	return Missions.rounds(Game.mission)[clampi(turn, 1, ROUNDS) - 1][0]


static func theme(turn: int) -> String:
	return Missions.rounds(Game.mission)[clampi(turn, 1, ROUNDS) - 1][1]


## Texte de l'aura d'un thème, avec ses vrais pourcentages pour une force d'aura.
static func aura_text(theme_id: String, k: float) -> String:
	var kind := aura_kind(theme_id)
	var p := aura_value(kind, k)
	return (THEMES[kind]["aura"] as String).replace("{p}", str(p)).replace("{q}", str(maxi(1, roundi(p * 0.4))))


## Pourcentage d'une aura, selon sa force.
static func aura_value(theme_id: String, k: float) -> int:
	return roundi(float({"meute": 12.0, "feu": 30.0, "demons": 20.0}.get(theme_id, 0.0)) * k)


## Le Chef n'arrive qu'à partir d'une manche selon la difficulté, et jamais avec un boss.
static func has_chief(turn: int, difficulty: String) -> bool:
	return turn >= int(DIFFICULTIES[difficulty]["chief"]) and not is_boss(turn)


## Créature mise en avant : le boss, sinon le Chef, sinon la première troupe.
static func lead(turn: int, seed_value := 0, difficulty := "moyen") -> String:
	if is_boss(turn):
		return boss(turn, seed_value)
	var th: Dictionary = theme_info(theme(turn))
	return th["chief"] if has_chief(turn, difficulty) else th["troops"][0]


## Nombre d'ennemis : peu au début, une armée à la fin.
static func size(turn: int, difficulty: String) -> int:
	if turn <= EVEN:
		return EASY[maxi(turn, 1) - 1].size()
	var s: Array = DIFFICULTIES[difficulty]["size"]
	return clampi(roundi(lerpf(s[0], s[1], _ramp(turn, 0.3))), 1, CombatSim.MAX_UNITS)


## Les 5 dernières vagues frappent plus fort, en campagne comme en Survie : la force et les PV sont
## multipliés, de la première des cinq à Satan.
const LATE := [1.2, 1.25, 1.3, 1.35, 1.4]


static func late(turn: int, rounds: int) -> float:
	var i := turn - (rounds - LATE.size()) - 1
	return LATE[mini(i, LATE.size() - 1)] if i >= 0 else 1.0


## Force de toute l'équipe ennemie à une manche : les stats d'un joueur, multipliées par la difficulté.
static func budget(turn: int, difficulty: String) -> float:
	var t := clampi(turn, 1, ROUNDS) - 1
	var d: Dictionary = DIFFICULTIES[difficulty]
	if turn <= EVEN:
		return 2.0 * size(turn, difficulty)
	# Un répit en plus juste après les premières manches, qui s'efface jusqu'à la manche 10.
	var ease := lerpf(0.75, 1.0, clampf((turn - EVEN - 1) / float(SETUP - EVEN - 1), 0.0, 1.0))
	return PLAYER[t] * ease * lerpf(d["early"], d["power"], _ramp(turn, 0.08)) * late(turn, ROUNDS)


## Premières manches, dans tous les modes : des ennemis 1/1 sans effet, assez nombreux pour tuer
## deux « À sa mort » (1 PV). Une défaite n'y coûte pas de cœur (voir Game.defeat_cost).
const EVEN := 3
const EASY := [["zombie3", "zombie3"], ["squelette", "squelette"], ["squelette", "spectre", "zombie3"]]


static func easy_team(turn: int) -> Array[CardInst]:
	var out: Array[CardInst] = []
	for id: String in EASY[clampi(turn, 1, EVEN) - 1]:
		out.append(Waves._enemy(id, 1, 1))
	return out


## Le joueur a jusqu'au deuxième boss pour monter son jeu. Ensuite, la pente est raide.
const SETUP := 10


## Avancée de 0 (dernière manche sans danger) à 1 (Satan), qui vaut seulement `calm` à la fin de la
## préparation.
static func _ramp(turn: int, calm: float) -> float:
	if turn <= SETUP:
		return calm * clampf((turn - EVEN - 1) / float(SETUP - EVEN - 1), 0.0, 1.0)
	return lerpf(calm, 1.0, pow((mini(turn, ROUNDS) - SETUP) / float(ROUNDS - SETUP), 0.85))


## PV en plus des ennemis : rien pendant la préparation, puis de plus en plus. Les boss en ont encore davantage.
const TOUGH := 1.5
const BOSS_TOUGH := 1.6


static func toughness(turn: int) -> float:
	return lerpf(1.0, TOUGH, clampf((turn - SETUP) / 4.0, 0.0, 1.0))


## Le premier boss n'a pas de Colère.
static func has_rage(turn: int) -> bool:
	return is_boss(turn) and turn > BOSS_TURNS.keys()[0]


## Ce que fait la Colère d'un boss de campagne, pour l'affichage.
static func rage_text(difficulty: String, boss_id := "") -> String:
	var s := "Colère : +%d %% d'ATQ et de PV après chacune de ses attaques, et chaque fois qu'un de vos serviteurs meurt." % int(DIFFICULTIES[difficulty]["rage"])
	return s + (" Vos Morts-vivants ne comptent qu'à leur première mort, et jamais ceux que vous invoquez." if boss_id == "boss_satan" else "")


## Une créature : sa part du total, puis l'ATQ et les PV selon son rôle.
static func _unit(id: String, share: float, atk_part: float, tough := 1.0) -> CardInst:
	return Waves._enemy(id, maxi(1, roundi(share * atk_part)), maxi(1, roundi(share * (1.0 - atk_part) * tough)))


static func team(turn: int, difficulty: String, seed_value := 0) -> Array[CardInst]:
	if turn <= EVEN:
		return easy_team(turn)
	var out: Array[CardInst] = []
	var t := clampi(turn, 1, ROUNDS) - 1
	var d: Dictionary = DIFFICULTIES[difficulty]
	var th_id := theme(turn)
	var th: Dictionary = theme_info(th_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, turn, difficulty, "vague"])
	var n := size(turn, difficulty)
	var at := floori(n / 2.0)
	var boss_here := is_boss(turn)
	var chief := has_chief(turn, difficulty)
	var guard := chief and turn >= int(d["guard"]) and n >= 3
	# Parts : un boss vaut quatre créatures (deux et demie pendant la préparation), un Chef et son garde un peu plus d'une.
	var weights: Array[float] = []
	for i in n:
		weights.append(rng.randf_range(0.85, 1.15))
	if boss_here:
		weights[at] = 4.0 if turn > SETUP else 2.5
	elif chief:
		weights[at] = 1.4
		if guard:
			weights[at - 1] = 1.4
	var total := 0.0
	for w in weights:
		total += w
	var each := budget(turn, difficulty) / total
	# Les troupes du début de la liste sont les plus faibles : on les quitte peu à peu.
	var troops: Array = th["troops"]
	var tough := toughness(turn)
	var lo := mini(floori(t / 6.0), troops.size() - 2)
	for i in n:
		out.append(_unit(troops[rng.randi_range(lo, troops.size() - 1)], each * weights[i], 0.4, tough))
	if boss_here:
		out[at] = _unit(boss(turn, seed_value), each * weights[at], 0.35, tough * (BOSS_TOUGH if turn > SETUP else 1.0))
		if has_rage(turn):
			out[at].rage = float(d["rage"]) / 100.0
		if turn == ROUNDS:
			var k: Array = mission()["stats"]
			out[at].atk = roundi(d["satan"][0] * late(turn, ROUNDS) * float(k[0]))
			out[at].hp = roundi(d["satan"][1] * late(turn, ROUNDS) * float(k[1]))
			out[at].max_hp = out[at].hp
	elif chief:
		var c := _unit(th["chief"], each * weights[at], 0.45, tough)
		c.chief = aura_kind(th_id)
		c.aura = d["aura"]
		out[at] = c
		# Un garde avec Cible devant le Chef : il faut le percer pour atteindre le Chef.
		if guard:
			var g := _unit(th["guard"], each * weights[at - 1], 0.25, tough)
			g.taunt = true
			out[at - 1] = g
	_add_area(out, turn, difficulty, th_id, seed_value)
	return out


## Nombre de troupes avec une attaque de zone : 1 au début, 3 dans les grandes armées.
static func area_count(turn: int, n: int) -> int:
	return 0 if turn < AREA_FROM else 1 + int(turn >= 9 and n >= 4) + int(turn >= 15 and n >= 7)


static func _add_area(out: Array[CardInst], turn: int, difficulty: String, th_id: String, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, turn, "zone"])
	var plain := out.filter(func(c: CardInst) -> bool: return c.chief == "" and not c.taunt and not c.id.begins_with("boss_") and not c.id in AREA_OWN)
	for i in mini(area_count(turn, out.size()), plain.size()):
		var c: CardInst = plain[rng.randi() % plain.size()]
		plain.erase(c)
		c.area = AREA_KINDS[th_id][i % 2]
		c.area_k = AREA[difficulty]
