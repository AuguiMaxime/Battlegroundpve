class_name Marathon
extends RefCounted
## Le mode Marathon : des étapes sans fin, un boss toutes les cinq, une mutation toutes les dix.

## Force ajoutée à chaque étape après la vingtième. L'accélération garantit que personne ne tient pour toujours.
const GROWTH := 1.13
const ACCEL := 0.001
const CAP := 1.0e15
const START_POWER := 0.85

const BOSSES := ["boucher", "geant_glace", "dragon", "satan", "mort"]
## Règles de boss, reprises de la campagne (par manche).
const RULES := [5, 10, 15, 20]

## [étape de départ, créatures]
const POOLS := [
	[15, ["demon", "vlad", "alien", "thor", "vampire", "phenix", "baron", "necromancien", "zombie", "liche", "dragon"]],
	[10, ["phenix", "baron", "alien", "zombie", "necromancien", "liche", "vampire", "clown"]],
	[5, ["loup_garou", "vampire", "spectre", "clown", "zombie2"]],
	[1, ["zombie3", "zombie2", "squelette", "spectre"]],
]

## Mutations des ennemis, gardées jusqu'à la fin de la partie. {n} = rang.
const MUTATIONS := {
	"feroce": ["Férocité", "sword", "Ennemis : +{v} % ATQ.", 15],
	"colosse": ["Colosses", "heart", "Ennemis : +{v} % PV.", 20],
	"blinde": ["Carapace", "shield", "Ennemis qui commencent avec un Bouclier : {v}.", 2],
	"immortel": ["Immortels", "cycle", "Ennemis qui ont Renaissance : {v}.", 1],
}


static func is_boss(step: int) -> bool:
	return step % 5 == 0


static func boss_id(step: int) -> String:
	return BOSSES[(floori(step / 5.0) - 1) % BOSSES.size()]


## Règle du boss, au format de Campaign.BOSS_RULES. Boss et règles tournent à des rythmes différents.
static func boss_rule(step: int) -> Array:
	if not is_boss(step):
		return []
	return Campaign.BOSS_RULES[RULES[(floori(step / 5.0) - 1) % RULES.size()]]


static func step_name(step: int) -> String:
	if is_boss(step):
		return Cards.card_name(boss_id(step))
	return ["Les Éclaireurs", "La Horde", "Les Traqueurs", "La Légion", "Les Sans-repos", "Le Déluge"][mini(5, floori(step / 10.0))]


## Force multipliée de l'étape, par rapport à la vingtième manche de campagne.
static func scale(step: int) -> float:
	var d := maxi(0, step - Campaign.ROUNDS)
	return minf(CAP, pow(GROWTH, d) * exp(ACCEL * d * d))


## {mutation: rang} à cette étape. L'ordre change à chaque partie.
static func mutations(step: int, seed_value: int) -> Dictionary:
	var out := {}
	var ids := MUTATIONS.keys()
	for i in floori(step / 10.0):
		var id: String = ids[(i + seed_value) % ids.size()]
		out[id] = int(out.get(id, 0)) + 1
	return out


static func mutation_text(id: String, rank: int) -> String:
	return (MUTATIONS[id][2] as String).replace("{v}", str(mini(7, MUTATIONS[id][3] * rank) if id in ["blinde", "immortel"] else MUTATIONS[id][3] * rank))


## Même équipe pour une même étape et une même graine : l'aperçu montre le vrai combat.
static func team(step: int, seed_value: int) -> Array[CardInst]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([step, seed_value, "marathon"])
	var pool: Array = []
	for p: Array in POOLS:
		if step >= p[0]:
			pool = p[1]
			break
	var i := mini(step, Campaign.ROUNDS) - 1
	var mut := mutations(step, seed_value)
	var k := scale(step) * START_POWER
	var atk: float = Campaign.ATK[i] * k * (1.0 + 0.15 * int(mut.get("feroce", 0)))
	var hp: float = Campaign.HP[i] * k * (1.0 + 0.20 * int(mut.get("colosse", 0)))
	var n := clampi(2 + floori(step / 4.0), 2, 6 if step < 30 else 7)
	var out: Array[CardInst] = []
	for j in n:
		var id: String = pool[rng.randi() % pool.size()]
		var a := atk * rng.randf_range(0.85, 1.15) * (0.5 if id == "alien" else 1.0)
		out.append(Waves._enemy(id, maxi(1, roundi(a)), maxi(1, roundi(hp * rng.randf_range(0.85, 1.15)))))
	if is_boss(step):
		out[floori(n / 2.0)] = Waves._enemy(boss_id(step), maxi(1, roundi(atk * 1.25)), maxi(1, roundi(hp * 3.4)))
	for j in mini(n, 2 * int(mut.get("blinde", 0))):
		out[j].shield = true
	for j in mini(n, int(mut.get("immortel", 0))):
		out[n - 1 - j].reborn = true
	return out


static func defeat_cost(step: int) -> int:
	return 1 + floori(step / 25.0)


## Points d'une victoire : plus on va loin, plus elle rapporte. Un boss compte triple.
static func points(step: int) -> int:
	return step * 10 * (3 if is_boss(step) else 1)
