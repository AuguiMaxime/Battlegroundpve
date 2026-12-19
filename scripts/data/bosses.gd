class_name Bosses
extends RefCounted
## Les boss, tirés au hasard à chaque partie selon le moment, sauf Satan qui ferme la Campagne
## et la Survie. Leurs pouvoirs sont appliqués dans core/combat_sim.gd.

## id: nom, illustration empruntée, moment ("debut", "milieu", "fin", "dernier") et pouvoir.
const LIST := {
	"boss_boucher": {"name": "Le Grand Boucher", "art": "boucher", "when": "debut",
		"power": "Au début du combat, attrape votre serviteur qui a le moins de PV et le frappe sans riposte."},
	"boss_croco": {"name": "Vieux Croc", "art": "croco", "when": "debut",
		"power": "Chaque serviteur qu'il tue lui rend tous ses PV."},
	"boss_clown": {"name": "Monsieur Rire", "art": "clown", "when": "debut",
		"power": "Chaque fois qu'il perd un quart de ses PV, invoque un Clown qui explose en mourant."},
	"boss_golem": {"name": "Colosse de Pierre", "art": "golem", "when": "debut",
		"power": "Gagne de l'ATQ après chacune de ses attaques, et toujours plus. Tuez-le vite."},
	"boss_champi": {"name": "La Moisissure", "art": "champi", "when": "debut",
		"power": "Au début du combat, empoisonne votre équipe : chaque serviteur qui attaque perd 10 % de ses PV."},
	"boss_assassin": {"name": "L'Ombre Rouge", "art": "assassin", "when": "debut",
		"power": "Attaque toujours votre serviteur qui a le plus d'ATQ, sans riposte, même s'il y a une Cible."},
	"boss_geant": {"name": "Le Géant des Glaces", "art": "geant_glace", "when": "milieu",
		"power": "Au début du combat, gèle vos 2 serviteurs qui ont le plus d'ATQ : ils sautent leur première attaque."},
	"boss_phenix": {"name": "Phénix Éternel", "art": "phenix", "when": "milieu",
		"power": "Quand il meurt, revient avec tous ses PV. Il peut le faire 2 fois."},
	"boss_alien": {"name": "Alien Suprême", "art": "alien", "when": "milieu",
		"power": "Chacune de ses attaques frappe toute votre équipe, sans riposte."},
	"boss_devoreur": {"name": "Le Dévoreur", "art": "loup_garou", "when": "milieu",
		"power": "Quand il tue un serviteur, il gagne toute son ATQ et tous ses PV."},
	"boss_necro": {"name": "Le Roi Nécromancien", "art": "necromancien", "when": "milieu",
		"power": "Invoque un mort-vivant toutes les 2 attaques. Chacun est plus fort que le précédent."},
	"boss_dragon": {"name": "Dragon Ancestral", "art": "dragon", "when": "milieu",
		"power": "Commence avec un Bouclier et le retrouve toutes les 2 attaques."},
	"boss_vampire": {"name": "Comte Sanglant", "art": "vampire", "when": "milieu",
		"power": "Se soigne de la moitié des dégâts infligés par son équipe."},
	"boss_reflet": {"name": "Le Reflet", "art": "photocopieuse", "when": "milieu",
		"power": "Au début du combat, copie l'ATQ et les PV de votre serviteur le plus fort, s'ils sont plus grands."},
	"boss_pilleur": {"name": "Le Pilleur de Tombes", "art": "croque", "when": "milieu",
		"power": "Vole vos effets « À sa mort » : quand un de vos serviteurs qui en a un meurt, l'effet joue pour le Pilleur."},
	"boss_charognard": {"name": "Le Charognard", "art": "b_corbeau", "when": "fin",
		"power": "Chaque fois qu'un serviteur meurt, d'un camp ou de l'autre, il gagne +10 % de ses stats de départ."},
	"boss_briseur": {"name": "Le Briseur", "art": "rhyno", "when": "fin",
		"power": "Traverse les Boucliers, retire la Renaissance de sa cible et inflige aussi 50 % de son ATQ aux voisins."},
	"boss_titan": {"name": "Méca-Titan", "art": "mecagodzilla", "when": "fin",
		"power": "Donne un Bouclier à toute son équipe. Chaque fois qu'un allié meurt, un autre reçoit un Bouclier."},
	"boss_thor": {"name": "Le Dieu du Tonnerre", "art": "thor", "when": "fin",
		"power": "À chaque attaque, assomme sa cible et les voisins : ils sautent leur prochaine attaque."},
	"boss_abysses": {"name": "La Bête des Abysses", "art": "leviathan", "when": "fin",
		"power": "Quand elle tue un serviteur, elle attaque encore, jusqu'à 3 fois de suite."},
	"boss_arbre": {"name": "L'Arbre Maudit", "art": "sylvain", "when": "fin",
		"power": "Après chaque attaque, récupère 10 % de ses PV et invoque une Racine avec Cible."},
	"boss_liche": {"name": "La Reine Liche", "art": "liche", "when": "fin",
		"power": "Vos serviteurs qui meurent rejoignent son camp avec la moitié de leurs stats."},
	"boss_mort": {"name": "La Mort", "art": "mort", "when": "fin",
		"power": "À chaque attaque, tue aussi un de vos serviteurs déjà blessés."},
	"boss_satan": {"name": "Satan", "art": "satan", "when": "dernier",
		"power": "Chaque attaque inflige aussi 30 % de son ATQ à tous vos autres serviteurs. Chaque fois qu'il perd 10 % de ses PV de départ, gagne 15 % d'ATQ. Sous la moitié de ses PV, invoque 2 Démons."},
}

const MOMENTS := {"debut": "Début de partie", "milieu": "Milieu de partie", "fin": "Fin de partie", "dernier": "Dernier boss"}


## Même format que les serviteurs, pour l'affichage.
static func row(id: String) -> Array:
	return [LIST[id]["name"], 1, 1, 8, 0, [], LIST[id]["power"], ""]


static func of(when: String) -> Array:
	return LIST.keys().filter(func(id: String) -> bool: return LIST[id]["when"] == when)


## Le boss numéro `index` d'un moment, pour une partie. Aucun ne revient avant que tous soient passés.
static func pick(when: String, index: int, seed_value: int) -> String:
	var ids := of(when)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, when, floori(index / float(ids.size()))])
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: String = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	return ids[index % ids.size()]


## Pour le Marathon : tous les boss, Satan compris, sans répétition avant d'avoir vu les autres.
static func endless(index: int, seed_value: int) -> String:
	var ids := LIST.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "marathon", floori(index / float(ids.size()))])
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: String = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	return ids[index % ids.size()]
