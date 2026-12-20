class_name Bonuses
extends RefCounted
## Récompenses permanentes proposées aux tours 6 et 12, et souhaits du Génie.
## id: [nom, description, icône, rareté]

const ROUNDS := [6, 12]

const LIST := {
	"spell_atk": ["Grimoire Offensif", "La Puissance gagne +1 ATQ maintenant, puis à chaque tour.", "sword", 1],
	"spell_hp": ["Grimoire Défensif", "La Puissance gagne +1 PV maintenant, puis à chaque tour.", "heart", 1],
	"all_atk": ["Cri de Guerre Général", "À chaque tour, le premier effet « Une fois posé » se déclenche une fois de plus.", "sword", 2],
	"all_hp": ["Fortification Générale", "À chaque tour, l'effet « Fin du tour » d'un de vos serviteurs au hasard se déclenche une fois de plus.", "shield", 2],
	"tavern_up": ["Taverne Accélérée", "Améliorer la taverne coûte 3 or de moins à chaque tour qui passe, au lieu de 1.", "up", 2],
	"sell": ["Receleur Légendaire", "Chaque vente rapporte 1 or de plus, pour toute la partie.", "coin", 2],
	"gift": ["Don des Dieux", "Ajoute à votre main 3 copies neuves de serviteurs que vous possédez déjà, au hasard.", "star", 3],
}

## Anciens bonus, gardés pour afficher les parties déjà commencées.
const RETIRED := {
	"gold_cap": ["Coffre au Trésor", "+3 or maximum, pour toute la partie.", "coin", 1],
}

const WISHES := {
	"w_gold": ["Richesse", "Gagnez 10 or tout de suite (20 or bonus par tour au maximum).", "coin", 1],
	"w_cap": ["Prospérité", "Recevez 1 or de plus à chaque tour, pour toute la partie.", "up", 2],
	"w_buff": ["Puissance", "À la fin de chaque tour, tous vos serviteurs gagnent +1/+1.", "sword", 2],
	"w_card": ["Destin", "Ajoute 1 carte spéciale au hasard à votre main.", "star", 3],
}


## Choix qui donnent tout, tout de suite : rien ne reste actif ensuite.
const INSTANT := ["gift", "w_gold", "w_card", "ev_card", "ev_spells", "ev_barrel", "ev_heal", "ev_bet", "ev_twin"]


static func info(id: String) -> Array:
	if Events.OPTIONS.has(id):
		return Events.OPTIONS[id]
	if RETIRED.has(id):
		return RETIRED[id]
	return LIST[id] if LIST.has(id) else WISHES[id]
