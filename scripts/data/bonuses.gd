class_name Bonuses
extends RefCounted
## Récompenses permanentes proposées aux tours 6 et 12, et souhaits du Génie.
## id: [nom, description, icône, rareté]

const ROUNDS := [6, 12]

const LIST := {
	"spell_atk": ["Grimoire Offensif", "Vos sorts de bonus donnent +2 ATQ de plus.", "sword", 1],
	"spell_hp": ["Grimoire Défensif", "Vos sorts de bonus donnent +2 PV de plus.", "heart", 1],
	"all_atk": ["Cri de Guerre Général", "Tous vos serviteurs gagnent +4 ATQ.", "sword", 2],
	"all_hp": ["Fortification Générale", "Tous vos serviteurs gagnent +6 PV.", "shield", 2],
	"tavern_up": ["Taverne Accélérée", "+1 niveau de taverne, gratuitement.", "up", 2],
	"sell": ["Receleur Légendaire", "+1 or à chaque vente.", "coin", 2],
	"gift": ["Don des Dieux", "3 serviteurs au hasard dans votre main.", "star", 3],
}

## Anciens bonus, gardés pour afficher les parties déjà commencées.
const RETIRED := {
	"gold_cap": ["Coffre au Trésor", "+3 or maximum, pour toute la partie.", "coin", 1],
}

const WISHES := {
	"w_gold": ["Richesse", "+6 or tout de suite.", "coin", 1],
	"w_cap": ["Prospérité", "+2 or maximum, pour toute la partie.", "up", 2],
	"w_buff": ["Puissance", "Tous vos serviteurs gagnent +3/+3.", "sword", 2],
	"w_card": ["Destin", "Une carte spéciale dans votre main.", "star", 3],
}


static func info(id: String) -> Array:
	if Events.OPTIONS.has(id):
		return Events.OPTIONS[id]
	if RETIRED.has(id):
		return RETIRED[id]
	return LIST[id] if LIST.has(id) else WISHES[id]
