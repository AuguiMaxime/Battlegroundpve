class_name CardInst
extends RefCounted
## Un exemplaire d'une carte : dans la taverne, en main, sur le plateau ou au combat.

static var _next_uid := 1

var uid := 0
var id := ""
var atk := 0
var hp := 0
var max_hp := 0
var stars := 1
var cost := 0
var shield := false
var reborn := false

# État de combat (remis à zéro à chaque copie)
var side := 0
var slot := 0
var dead := false
## Carte du camp ennemi : cadre rouge et pas de niveau affiché.
var foe := false
var stunned := false
var counter := 0
var stored := 0
var killer: CardInst = null


static func make(card_id: String) -> CardInst:
	var c := CardInst.new()
	c.uid = _next_uid
	_next_uid += 1
	c.id = card_id
	c.cost = Cards.cost(card_id)
	if not Cards.is_spell(card_id):
		c.atk = Cards.row(card_id)[1]
		c.hp = Cards.row(card_id)[2]
		c.max_hp = c.hp
		c.shield = "bouclier" in Cards.tags(card_id)
		c.reborn = "renaissance" in Cards.tags(card_id)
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
	c.shield = shield
	c.reborn = reborn
	c.side = on_side
	c.slot = at_slot
	c.foe = foe
	return c


func is_spell() -> bool:
	return Cards.is_spell(id)


func title() -> String:
	return Cards.card_name(id)


func buff(a: int, h: int) -> void:
	atk = maxi(0, atk + a)
	hp += h
	max_hp += h


func to_dict() -> Dictionary:
	return {
		"id": id, "atk": atk, "hp": max_hp, "stars": stars,
		"cost": cost, "shield": shield, "reborn": reborn,
	}


static func from_dict(d: Variant) -> CardInst:
	if not d is Dictionary or not Cards.exists(str(d.get("id", ""))):
		return null
	var c := make(d["id"])
	c.atk = int(d.get("atk", c.atk))
	c.hp = int(d.get("hp", c.hp))
	c.max_hp = c.hp
	c.stars = int(d.get("stars", 1))
	c.cost = int(d.get("cost", c.cost))
	c.shield = bool(d.get("shield", false))
	c.reborn = bool(d.get("reborn", false))
	return c
