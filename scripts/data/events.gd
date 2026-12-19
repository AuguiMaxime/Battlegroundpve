class_name Events
extends RefCounted
## Les rencontres de la campagne, entre deux manches. Les effets sont dans Game.choose().

## Une rencontre a lieu après ces manches.
const AFTER := [3, 7, 9, 12, 14, 18]

const LIST := {
	"marchand": {
		"name": "Le marchand ambulant", "art": "marchande",
		"text": "Une carriole barre la route. « Tout est à vendre, sauf moi ! »",
		"options": ["ev_card", "ev_spells", "ev_barrel"],
	},
	"autel": {
		"name": "L'autel oublié", "art": "ev_autel",
		"text": "Une gemme bat comme un cœur. Elle attend quelque chose de vous.",
		"options": ["ev_blood", "ev_pray", "ev_barrel"],
	},
	"tresor": {
		"name": "Le coffre abandonné", "art": "ev_tresor",
		"text": "Personne autour. Pas de piège visible. C'est justement ce qui inquiète.",
		"options": ["ev_chest", "ev_bag", "ev_relic"],
	},
	"camp": {
		"name": "Le campement", "art": "chope",
		"text": "Un feu, une chope, et une nuit de calme avant la suite.",
		"options": ["ev_heal", "ev_train", "ev_forge"],
	},
	"carrefour": {
		"name": "Le carrefour étrange", "art": "s_grimoire",
		"text": "Trois chemins, aucune pancarte, et quelqu'un qui rit dans le brouillard.",
		"options": ["ev_bet", "ev_twin", "ev_safe"],
	},
}

## id: [nom, description, icône, rareté], comme les bonus.
const OPTIONS := {
	"ev_card": ["Acheter une créature", "Payez 3 or : recevez un serviteur au hasard du niveau au-dessus de votre taverne.", "person", 2],
	"ev_spells": ["Acheter des parchemins", "Payez 2 or : recevez 2 sorts au hasard.", "bolt", 1],
	"ev_barrel": ["Passer son chemin", "Gagnez 2 or.", "coin", 1],
	"ev_blood": ["Donner son sang", "Perdez 1 cœur : tous vos serviteurs gagnent beaucoup d'ATQ et de PV.", "heart", 3],
	"ev_pray": ["Prier", "La Puissance gagne +1/+1 : tous vos bonus de stats donnent +1/+1 de plus.", "star", 2],
	"ev_chest": ["Tout ouvrir", "50 % de chances de gagner 8 or. Sinon, rien.", "coin", 3],
	"ev_bag": ["Prendre la bourse", "Gagnez 4 or.", "coin", 2],
	"ev_relic": ["Fouiller dessous", "Recevez un serviteur au hasard du niveau de votre taverne.", "star", 1],
	"ev_heal": ["Se reposer", "Récupérez 1 cœur.", "heart", 3],
	"ev_train": ["S'entraîner", "Tous vos serviteurs gagnent +2/+3.", "sword", 2],
	"ev_forge": ["Réparer l'armure", "Votre serviteur le plus fort reçoit un Bouclier.", "shield", 1],
	"ev_bet": ["Parier", "50 % de chances que votre serviteur le plus fort double ses PV. Sinon, il en perd un tiers.", "replay", 3],
	"ev_twin": ["Suivre le reflet", "Recevez une copie neuve d'un de vos serviteurs au hasard.", "person", 2],
	"ev_safe": ["Suivre la route", "Gagnez 3 or.", "coin", 1],
}
