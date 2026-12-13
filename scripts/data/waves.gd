class_name Waves
extends RefCounted
## Les vagues ennemies : 15 tours écrits à la main, puis un mode infini.

const FINAL_TURN := 15

## tour: [nom, [[id, ATQ, PV], ...]]
const LIST := {
	1: ["Les Rampants", [["zombie3", 1, 2], ["zombie3", 1, 1]]],
	2: ["Réveil du cimetière", [["zombie2", 2, 2], ["zombie3", 1, 3]]],
	3: ["La Meute", [["loup_garou", 2, 4], ["loup_garou", 2, 3], ["zombie3", 2, 2]]],
	4: ["Le Cirque maudit", [["clown", 2, 4], ["clown", 2, 4], ["zombie2", 2, 3]]],
	5: ["Le Boucher", [["clown", 2, 4], ["boucher", 4, 12], ["zombie2", 2, 3]]],
	6: ["Pleine lune", [["loup_garou", 5, 7], ["loup_garou", 5, 8], ["loup_garou", 5, 7], ["clown", 4, 5]]],
	7: ["Bal des vampires", [["vampire", 5, 12], ["loup_garou", 5, 8], ["zombie", 4, 7], ["vampire", 5, 10]]],
	8: ["Cendres", [["phenix", 6, 8], ["baron", 8, 11], ["phenix", 6, 8], ["clown", 6, 7]]],
	9: ["Rites funéraires", [["zombie", 6, 9], ["necromancien", 6, 16], ["zombie", 6, 9], ["liche", 7, 11]]],
	10: ["Le Géant de Glace", [["vampire", 9, 16], ["geant_glace", 8, 55], ["vampire", 9, 16], ["phenix", 9, 12]]],
	11: ["Invasion", [["baron", 12, 18], ["alien", 5, 24], ["clown", 12, 15], ["loup_garou", 12, 20], ["zombie", 9, 14]]],
	12: ["Le Tonnerre", [["thor", 15, 30], ["vampire", 14, 26], ["thor", 15, 30], ["necromancien", 12, 28], ["phenix", 13, 20]]],
	13: ["Le Dragon", [["demon", 16, 28], ["dragon", 18, 85], ["demon", 16, 28], ["phenix", 16, 26], ["baron", 20, 30]]],
	14: ["L'Avant-garde", [["demon", 20, 36], ["vlad", 20, 40], ["alien", 9, 42], ["thor", 20, 40], ["liche", 18, 34], ["demon", 20, 36]]],
	15: ["Satan", [["demon", 24, 45], ["vlad", 24, 48], ["satan", 28, 170], ["necromancien", 20, 48], ["demon", 24, 45]]],
}

const BOSS_TURNS := [5, 10, 13, 15]
const ABYSS := ["demon", "vlad", "alien", "thor", "vampire", "phenix", "baron", "necromancien", "loup_garou", "zombie", "liche", "dragon"]


static func is_boss(turn: int) -> bool:
	return turn in BOSS_TURNS or (turn > FINAL_TURN and turn % 5 == 0)


static func wave_name(turn: int) -> String:
	if LIST.has(turn):
		return LIST[turn][0]
	return "La Mort" if is_boss(turn) else "Abîme %d" % (turn - FINAL_TURN)


## Même équipe pour un même tour et une même graine : l'aperçu montre le vrai combat.
static func team(turn: int, seed_value: int) -> Array[CardInst]:
	var out: Array[CardInst] = []
	if LIST.has(turn):
		for e: Array in LIST[turn][1]:
			out.append(_enemy(e[0], e[1], e[2]))
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([turn, seed_value])
	var depth := turn - FINAL_TURN
	var scale := pow(1.17, depth)
	for i in 6:
		var id: String = ABYSS[rng.randi() % ABYSS.size()]
		var atk := int(26 * scale * rng.randf_range(0.85, 1.15))
		if id == "alien":
			atk = int(atk * 0.5)
		out.append(_enemy(id, atk, int(56 * scale * rng.randf_range(0.85, 1.2))))
	if is_boss(turn):
		out[3] = _enemy("mort", int(36 * scale), int(200 * scale))
	return out


static func _enemy(id: String, atk: int, hp: int) -> CardInst:
	var c := CardInst.make(id)
	c.atk = atk
	c.hp = hp
	c.max_hp = hp
	c.foe = true
	return c
