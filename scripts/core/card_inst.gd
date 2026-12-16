class_name CardInst
extends RefCounted
## Un exemplaire d'une carte : dans la taverne, en main, sur le plateau ou au combat.

static var _next_uid := 1

var uid := 0
var id := ""
var atk := 0
var hp := 0
var max_hp := 0
## Niveau de fusion, de 1 à l'infini.
var stars := 1
var cost := 0
var shield := false
var reborn := false
var taunt := false
## Cible préférée : "" (au hasard), "faible" (le moins de PV) ou "fort" (le plus d'ATQ).
var focus := ""
## Tours passés sur le plateau (Tirelire).
var turns := 0
## Râles en plus au prochain combat (Dernier Souffle, Court-Circuit).
var extra_rale := 0
## Carte créée par une autre carte : elle n'en crée pas à son tour.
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
var stunned := false
var counter := 0
var stored := 0
var swings := 0
var killer: CardInst = null
## Carte d'origine sur le plateau du joueur, pour lui rendre ses gains après le combat.
var origin := 0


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
	c.shield = shield
	c.reborn = reborn
	c.taunt = taunt
	c.focus = focus
	c.extra_rale = extra_rale
	c.side = on_side
	c.slot = at_slot
	c.foe = foe
	c.chief = chief
	c.aura = aura
	c.origin = uid if on_side == 0 else 0
	return c


func is_spell() -> bool:
	return Cards.is_spell(id)


func title() -> String:
	return Cards.title_at(id, stars)


func genre() -> String:
	return Cards.genre(id)


func buff(a: int, h: int) -> void:
	atk = maxi(0, atk + a)
	hp += h
	max_hp += h


func to_dict() -> Dictionary:
	var d := {"id": id, "atk": atk, "hp": max_hp, "stars": stars, "cost": cost, "shield": shield, "reborn": reborn}
	if taunt:
		d["taunt"] = true
	if focus != "":
		d["focus"] = focus
	if turns > 0:
		d["turns"] = turns
	if extra_rale > 0:
		d["extra_rale"] = extra_rale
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
	c.stars = int(d.get("stars", 1))
	c.cost = int(d.get("cost", c.cost))
	c.shield = bool(d.get("shield", false))
	c.reborn = bool(d.get("reborn", false))
	c.taunt = bool(d.get("taunt", c.taunt))
	c.focus = str(d.get("focus", ""))
	c.turns = int(d.get("turns", 0))
	c.extra_rale = int(d.get("extra_rale", 0))
	c.made = bool(d.get("made", false))
	return c
