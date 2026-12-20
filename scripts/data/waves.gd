class_name Waves
extends RefCounted
## Les vagues de la Survie : 15 tours écrits à la main. Les boss des tours 5, 10 et 13 sont
## tirés au hasard à chaque partie ; Satan attend toujours au tour 15.

const FINAL_TURN := 15

## tour: [nom, [[id, ATQ, PV], ...]]. "!" : la place du boss.
const LIST := {
	1: ["Les Rampants", [["zombie3", 1, 2], ["zombie3", 1, 1]]],
	2: ["Réveil du cimetière", [["zombie2", 2, 2], ["zombie3", 1, 3]]],
	3: ["La Meute", [["loup_garou", 2, 4], ["b_louve", 2, 3], ["zombie3", 2, 2]]],
	4: ["Le Cirque maudit", [["clown", 2, 4], ["box", 2, 4], ["zombie2", 2, 3]]],
	5: ["Premier boss", [["clown", 2, 4], ["!", 5, 16], ["zombie2", 2, 3]]],
	6: ["Pleine lune", [["loup_garou", 5, 7], ["b_louve", 5, 8], ["loup_garou", 5, 7], ["clown", 4, 5]]],
	7: ["Bal des vampires", [["vampire", 5, 12], ["loup_garou", 5, 8], ["zombie", 4, 7], ["vampire", 5, 10]]],
	8: ["Cendres", [["phenix", 6, 8], ["baron", 8, 11], ["phenix", 6, 8], ["bombe", 6, 7]]],
	9: ["Rites funéraires", [["zombie", 6, 9], ["necromancien", 6, 16], ["tombe", 6, 9], ["liche", 7, 11]]],
	10: ["Deuxième boss", [["vampire", 9, 16], ["!", 11, 60], ["vampire", 9, 16], ["phenix", 9, 12]]],
	11: ["Invasion", [["baron", 12, 18], ["mecagodzilla", 8, 24], ["clown", 12, 15], ["loup_garou", 12, 20], ["zombie", 9, 14]]],
	12: ["Le Tonnerre", [["k_tank", 15, 30], ["vampire", 14, 26], ["dino", 15, 30], ["necromancien", 12, 28], ["phenix", 13, 20]]],
	13: ["Troisième boss", [["demon", 16, 28], ["!", 20, 95], ["demon", 16, 28], ["phenix", 16, 26], ["baron", 20, 30]]],
	14: ["L'Avant-garde", [["demon", 20, 36], ["vlad", 20, 40], ["mecagodzilla", 12, 42], ["leviathan", 20, 40], ["liche", 18, 34], ["demon", 20, 36]]],
	15: ["Satan", [["demon", 24, 45], ["vlad", 24, 48], ["!", 28, 170], ["necromancien", 20, 48], ["demon", 24, 45]]],
}

## Tour: moment de la partie d'où vient son boss.
const BOSS_TURNS := {5: "debut", 10: "milieu", 13: "fin", 15: "dernier"}


static func is_boss(turn: int) -> bool:
	return BOSS_TURNS.has(turn)


static func boss(turn: int, seed_value: int) -> String:
	return Bosses.pick(BOSS_TURNS[turn], 0, seed_value) if is_boss(turn) else ""


static func wave_name(turn: int) -> String:
	return LIST[clampi(turn, 1, FINAL_TURN)][0]


static func team(turn: int, seed_value := 0) -> Array[CardInst]:
	if turn <= Campaign.EVEN:
		return Campaign.easy_team(turn)
	var out: Array[CardInst] = []
	var t := clampi(turn, 1, FINAL_TURN)
	# Les fusions font grandir vos cartes de plus en plus vite : les ennemis suivent en fin de partie.
	var k := (1.0 + maxi(0, t - 6) * 0.06) * Campaign.late(t, FINAL_TURN)
	for e: Array in LIST[t][1]:
		out.append(_enemy(boss(t, seed_value) if e[0] == "!" else e[0], ceili(e[1] * k), ceili(e[2] * k)))
	return out


static func _enemy(id: String, atk: int, hp: int) -> CardInst:
	var c := CardInst.make(id)
	c.atk = atk
	c.hp = hp
	c.max_hp = hp
	c.foe = true
	return c
