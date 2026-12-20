class_name Progress
extends RefCounted
## La progression du joueur : expérience gagnée à chaque combat, niveaux et déblocages.

const MAX_LEVEL := 20

## Au départ, le joueur a peu de choses. Le reste s'achète à la boutique avec des pièces.
const START_SETS := ["humain", "bete"]
const START_HEROES := ["raph", "sultan"]

## Phase de test : tout est débloqué. Mettre false pour la vraie progression.
const TEST_UNLOCK := true

## Prix à la boutique, en pièces. Chaque point d'expérience gagné rapporte aussi une pièce.
const PRICES := {
	"set": {"nature": 400, "mort": 600, "meca": 800, "sorcier": 1000},
	"hero": {"gingerina": 300, "vlady": 300, "leo": 400, "lucky": 400, "kaito": 500, "sylva": 500,
		"mira": 600, "tek": 600, "morgane": 700, "mortis": 700, "djinn": 800, "shen": 900},
}

## niveau : [type, id]. Types : "coins" (pièces), "board", "perk".
const REWARDS := {
	2: ["coins", "200"], 3: ["coins", "200"], 4: ["coins", "300"], 5: ["coins", "300"],
	6: ["board", "mousse"], 7: ["coins", "400"], 8: ["coins", "400"], 9: ["coins", "400"],
	10: ["board", "braise"], 11: ["coins", "500"], 12: ["coins", "500"], 13: ["board", "glace"],
	14: ["coins", "600"], 15: ["coins", "600"], 16: ["coins", "700"], 17: ["coins", "700"],
	18: ["board", "abysse"], 19: ["perk", "bourse"], 20: ["board", "or"],
}


## Prix d'un set ou d'un héros, 0 s'il est donné au départ.
static func price(type: String, id: String) -> int:
	return int(PRICES.get(type, {}).get(id, 0))

## Plateaux : nom et teinte de la pierre.
const BOARDS := {
	"pierre": ["Pierre bleue", Color(1, 1, 1)],
	"mousse": ["Mousse ancienne", Color(1.15, 1.45, 0.75)],
	"braise": ["Braise", Color(2.1, 0.95, 0.7)],
	"glace": ["Glace", Color(1.5, 1.75, 1.9)],
	"abysse": ["Abysse", Color(1.35, 0.75, 1.7)],
	"or": ["Salle du trône", Color(2.5, 1.75, 0.8)],
}

const PERKS := {"bourse": ["Bourse pleine", "Vous commencez chaque partie avec 2 relances gratuites."]}

const WIN_XP := 10
const LOSE_XP := 4
const BOSS_XP := 30
const VICTORY_XP := {"facile": 100, "moyen": 200, "difficile": 350, "titan": 500, "cauchemar": 800}
const SURVIVAL_VICTORY_XP := 150
const TUTO_XP := 60


## Expérience à gagner pour passer du niveau donné au suivant.
static func need(level: int) -> int:
	return 100 + 40 * (level - 1)


## [niveau, expérience dans ce niveau]
static func level_of(xp: int) -> Array:
	var level := 1
	while level < MAX_LEVEL and xp >= need(level):
		xp -= need(level)
		level += 1
	return [level, xp]


## Niveau où un élément se débloque (1 s'il est là dès le départ).
static func unlock_level(type: String, id: String) -> int:
	for l: int in REWARDS:
		if REWARDS[l][0] == type and REWARDS[l][1] == id:
			return l
	return 1


## [nom, genre de récompense, icône, couleur]
static func reward_info(level: int) -> Array:
	var r: Array = REWARDS[level]
	match r[0]:
		"coins":
			return ["%s pièces" % r[1], "Pour la boutique", "coin", Color("ffcf3a")]
		"board":
			return [BOARDS[r[1]][0], "Plateau", "grid", (BOARDS[r[1]][1] as Color).clamp()]
	return [PERKS[r[1]][0], "Avantage", "coin", Color("ffcf3a")]
