class_name CardInst
extends RefCounted
## Un exemplaire d'une carte : dans la taverne, en main, sur le plateau ou au combat.

static var _next_uid := 1
## Au-delà, les nombres déborderaient (parties sans fin).
const MAX_STAT := 1_000_000_000_000_000
## Charges de Renaissance et de Bouclier au maximum.
const MAX_LIVES := 2
const MAX_SHIELDS := 3
## Renaissances d'un Mort-vivant et Boucliers d'un Méca : ils en cumulent plus que les autres.
const MAX_STACK := 5

var uid := 0
var id := ""
var atk := 0
var hp := 0
var max_hp := 0
## Niveau de fusion, de 1 à l'infini.
var stars := 1
var cost := 0
## Charges de Bouclier et de Renaissance. `shield` et `reborn` disent s'il en reste.
var shields := 0
var lives := 0
var shield: bool:
	get: return shields > 0
	set(v): shields = maxi(shields, 1) if v else 0
var reborn: bool:
	get: return lives > 0
	set(v): lives = maxi(lives, 1) if v else 0
## Nuit Éternelle : une charge de Renaissance de plus à chaque niveau de fusion.
var eternal := false
## Charge de Renaissance du prochain combat seulement (Traque).
var temp_lives := 0
## Loups invoqués à sa mort (Dragon d'Or).
var wolves := 0
## Arbres invoqués à sa mort (Germination).
var trees := 0
## Serviteurs de niveau 1 invoqués à sa mort (Réparer l'armure).
var recruits := 0
## Compteur propre à la carte : victimes de Midas, bonus du Mammouth, tours du Veilleur...
var memo := 0
## Compteur affiché sur la carte : [où elle en est, combien il en faut] (voir Cards.progress).
var count := Vector2i.ZERO
## Bonus que son prochain déclenchement donnera, affiché sur la carte (0 : rien à montrer).
var now := 0
var taunt := false
## Cible préférée : "" (au hasard), "faible" (le moins de PV) ou "fort" (le plus d'ATQ).
var focus := ""
## Tours passés sur le plateau (Tirelire).
var turns := 0
## Râles en plus au prochain combat (Dernier Souffle, Court-Circuit).
var extra_rale := 0
## Carte reçue sans l'acheter (créée par une autre carte, un sort, un bonus...) : elle se vend moitié prix.
var made := false

# État de combat (remis à zéro à chaque copie)
var side := 0
var slot := 0
var dead := false
## Carte du camp ennemi : cadre rouge et pas de niveau affiché.
var foe := false
## Chef de vague ennemi : le thème de son aura (voir Campaign.THEMES), et sa force.
var chief := ""
var aura := 1.0
## Petite attaque de zone des ennemis de campagne : "fente" (touche aussi les voisins de la cible)
## ou "explosion" (à sa mort, touche 2 serviteurs au hasard), et sa force par rapport à l'ATQ.
var area := ""
var area_k := 0.0
## Colère d'un boss de campagne : part de ses stats de départ gagnée à chaque fois.
var rage := 0.0
var stunned := false
var counter := 0
var stored := 0
var swings := 0
var killer: CardInst = null
## Charges au début du combat, pour les copies exactes : [Renaissance, Bouclier].
var born := Vector2i.ZERO
## Effets « À sa mort » copiés par l'Écho d'Outre-Tombe : [[id, fusion]].
var echoes: Array = []
## Carte d'origine sur le plateau du joueur, pour lui rendre ses gains après le combat.
var origin := 0


static func fresh_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


static func make(card_id: String) -> CardInst:
	var c := CardInst.new()
	c.uid = fresh_uid()
	c.id = card_id
	c.cost = Cards.cost(card_id)
	if not Cards.is_spell(card_id):
		c.atk = Cards.row(card_id)[1]
		c.hp = Cards.row(card_id)[2]
		c.max_hp = c.hp
		var t := Cards.tags(card_id)
		c.shield = "bouclier" in t
		c.reborn = "renaissance" in t
		c.taunt = "provocation" in t
	return c


## Copie pour le combat. Elle garde le même uid, pour que l'affichage suive la carte.
func battle_copy(on_side: int, at_slot: int) -> CardInst:
	var c := CardInst.new()
	c.uid = uid
	c.id = id
	c.atk = atk
	c.hp = max_hp
	c.max_hp = max_hp
	c.stars = stars
	c.cost = cost
	c.shields = shields
	c.lives = mini(lives + temp_lives, MAX_STACK)
	c.eternal = eternal
	c.wolves = wolves
	c.trees = trees
	c.recruits = recruits
	c.memo = memo
	c.count = count
	c.now = now
	c.born = born
	c.echoes = echoes
	c.taunt = taunt
	c.focus = focus
	c.extra_rale = extra_rale
	c.side = on_side
	c.slot = at_slot
	c.foe = foe
	c.chief = chief
	c.aura = aura
	c.area = area
	c.area_k = area_k
	c.rage = rage
	c.origin = uid if on_side == 0 else 0
	return c


func is_spell() -> bool:
	return Cards.is_spell(id)


func title() -> String:
	return Cards.title_at(id, stars)


func can_level() -> bool:
	return not is_spell() and stars < Cards.max_stars(id)


func genre() -> String:
	return Cards.genre(id)


func buff(a: int, h: int) -> void:
	atk = clampi(atk + a, 0, MAX_STAT)
	hp = mini(hp + h, MAX_STAT)
	max_hp = mini(max_hp + h, MAX_STAT)


## Les Morts-vivants cumulent plus de charges de Renaissance que les autres.
func max_lives() -> int:
	return MAX_STACK if eternal or genre() == "mort" else MAX_LIVES


func can_gain_life() -> bool:
	return lives < max_lives()


## Ajoute des charges de Renaissance, jusqu'au maximum. Faux si rien n'a changé.
func add_lives(n := 1) -> bool:
	var before := lives
	lives = maxi(lives, mini(lives + n, max_lives()))
	return lives > before


## Les Mécas cumulent plus de charges de Bouclier que les autres.
func stacks_shields() -> bool:
	return not is_spell() and genre() == "meca"


func max_shields() -> int:
	return MAX_STACK if stacks_shields() else MAX_SHIELDS


func can_gain_shield() -> bool:
	return shields < max_shields()


func add_shields(n := 1) -> bool:
	var before := shields
	shields = maxi(shields, mini(shields + n, max_shields()))
	return shields > before


func has_rale() -> bool:
	return "rale" in Cards.tags(id) or wolves > 0 or trees > 0 or recruits > 0


func to_dict() -> Dictionary:
	var d := {"id": id, "atk": atk, "hp": max_hp, "stars": stars, "cost": cost, "shield": shields, "reborn": lives}
	if taunt:
		d["taunt"] = true
	if focus != "":
		d["focus"] = focus
	if turns > 0:
		d["turns"] = turns
	if extra_rale > 0:
		d["extra_rale"] = extra_rale
	if eternal:
		d["eternal"] = true
	if temp_lives > 0:
		d["temp_lives"] = temp_lives
	if wolves > 0:
		d["wolves"] = wolves
	if trees > 0:
		d["trees"] = trees
	if recruits > 0:
		d["recruits"] = recruits
	if memo > 0:
		d["memo"] = memo
	if made:
		d["made"] = true
	return d


static func from_dict(d: Variant) -> CardInst:
	if not d is Dictionary or not Cards.exists(str(d.get("id", ""))):
		return null
	var c := make(d["id"])
	c.atk = int(d.get("atk", c.atk))
	c.hp = int(d.get("hp", c.hp))
	c.max_hp = c.hp
	c.stars = mini(int(d.get("stars", 1)), Cards.max_stars(c.id))
	c.cost = int(d.get("cost", c.cost))
	# Les anciennes sauvegardes ont un oui ou non à la place du nombre de charges.
	c.shields = mini(int(d.get("shield", 0)), MAX_STACK)
	c.lives = mini(int(d.get("reborn", 0)), MAX_STACK)
	c.eternal = bool(d.get("eternal", false))
	c.temp_lives = int(d.get("temp_lives", 0))
	c.wolves = int(d.get("wolves", 0))
	c.trees = int(d.get("trees", 0))
	c.recruits = int(d.get("recruits", 0))
	c.memo = int(d.get("memo", 0))
	c.taunt = bool(d.get("taunt", c.taunt))
	c.focus = str(d.get("focus", ""))
	c.turns = int(d.get("turns", 0))
	c.extra_rale = int(d.get("extra_rale", 0))
	c.made = bool(d.get("made", false))
	return c
