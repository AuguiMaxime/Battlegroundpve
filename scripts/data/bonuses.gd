class_name Bonuses
extends RefCounted
## Récompenses permanentes proposées aux tours 6 et 12, et souhaits du Génie.
## id: [nom, description, icône, rareté]

const ROUNDS := [6, 12]

const LIST := {
	"spell_atk": ["Grimoire Offensif", "La Puissance gagne +2 ATQ : tous vos bonus de stats donnent 2 ATQ de plus.", "sword", 1],
	"spell_hp": ["Grimoire Défensif", "La Puissance gagne +2 PV : tous vos bonus de stats donnent 2 PV de plus.", "heart", 1],
	"all_atk": ["Cri de Guerre Général", "Tous vos serviteurs gagnent +4 ATQ.", "sword", 2],
	"all_hp": ["Fortification Générale", "Tous vos serviteurs gagnent +6 PV.", "shield", 2],
	"tavern_up": ["Taverne Accélérée", "Votre taverne gagne 1 niveau, gratuitement.", "up", 2],
	"sell": ["Receleur Légendaire", "Chaque vente rapporte 1 or de plus, pour toute la partie.", "coin", 2],
	"gift": ["Don des Dieux", "Ajoute à votre main 3 serviteurs au hasard, de votre niveau de taverne ou moins.", "star", 3],
}

## Anciens bonus, gardés pour afficher les parties déjà commencées.
const RETIRED := {
	"gold_cap": ["Coffre au Trésor", "+3 or maximum, pour toute la partie.", "coin", 1],
}

const WISHES := {
	"w_gold": ["Richesse", "Gagnez 6 or tout de suite.", "coin", 1],
	"w_cap": ["Prospérité", "Recevez 2 or de plus à chaque tour, pour toute la partie.", "up", 2],
	"w_buff": ["Puissance", "Tous vos serviteurs gagnent +3/+3.", "sword", 2],
	"w_card": ["Destin", "Ajoute 1 carte spéciale au hasard à votre main.", "star", 3],
}


static func info(id: String) -> Array:
	if Events.OPTIONS.has(id):
		return Events.OPTIONS[id]
	if RETIRED.has(id):
		return RETIRED[id]
	return LIST[id] if LIST.has(id) else WISHES[id]
