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
		"options": ["ev_blood", "ev_pray", "ev_wait"],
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
const TIMED := ["ev_chest", "ev_bag", "ev_relic"]
const OPTIONS := {
	"ev_card": ["Acheter une créature", "Payez 1 or : recevez un serviteur au hasard du niveau au-dessus de votre taverne.", "person", 2],
	"ev_spells": ["Acheter des parchemins", "Payez 1 or : recevez 2 sorts au hasard.", "bolt", 1],
	"ev_barrel": ["Passer son chemin", "Gagnez 5 or.", "coin", 1],
	"ev_wait": ["Passer son chemin", "Gagnez 20 or dans 4 tours.", "hourglass", 1],
	"ev_blood": ["Donner son sang", "Vous ne pouvez rien jouer ce tour-ci. Au prochain tour, tous vos serviteurs se changent en serviteurs de niveau 5 au hasard, en gardant leurs bonus.", "heart", 3],
	"ev_pray": ["Prier", "La Puissance gagne +5/+5 : tous vos bonus de stats donnent +5/+5 de plus.", "star", 2],
	"ev_chest": ["Tout ouvrir", "Pendant 5 combats, chaque ennemi tué a 50 % de chances de vous rapporter 1 or.", "coin", 3],
	"ev_bag": ["Prendre la bourse", "Pendant 3 tours, recevez au début du tour une copie neuve d'un de vos serviteurs au hasard.", "coin", 2],
	"ev_relic": ["Fouiller dessous", "Pendant 4 tours, recevez au début du tour un serviteur au hasard du niveau de votre taverne.", "star", 1],
	"ev_heal": ["Se reposer", "Récupérez 1 cœur.", "heart", 3],
	"ev_train": ["S'entraîner", "À chaque combat, l'effet « À sa mort » d'un de vos serviteurs au hasard se déclenche une fois de plus.", "sword", 2],
	"ev_forge": ["Réparer l'armure", "Maintenant, puis tous les 2 tours : un de vos serviteurs au hasard gagne « À sa mort : invoque un serviteur de niveau 1 ». Cet effet se cumule.", "shield", 1],
	"ev_bet": ["Parier", "Recevez 1 carte spéciale au hasard.", "replay", 3],
	"ev_twin": ["Suivre le reflet", "50 % de chances de recevoir 2 cartes spéciales au hasard. Sinon, rien.", "person", 2],
	"ev_safe": ["Suivre la route", "Recevez 2 cartes spéciales au hasard dans 2 tours.", "coin", 1],
}
