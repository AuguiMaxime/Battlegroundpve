class_name Cards
extends RefCounted
## Toutes les cartes du jeu. Les nombres entre [crochets] dans les descriptions sont
## multipliés par le nombre d'étoiles de la carte (une fusion = une étoile de plus).
## Les effets de combat sont dans core/combat_sim.gd, ceux de la taverne dans autoload/game.gd.

## id: [nom, ATQ, PV, niveau, coût, mots-clés, description]
const MINIONS := {
	# Niveau 1
	"sniper": ["Sniper", 4, 2, 1, 3, ["distance"], "Tire sur un ennemi au hasard : 50 % de son ATQ, sans riposte."],
	"marchande": ["Marchande", 1, 2, 1, 3, ["cri"], "Cri de guerre : +[2] or."],
	"tombe": ["Tombe", 0, 6, 1, 3, [], "Invoque un Squelette à chaque coup reçu, de plus en plus fort."],
	"chat": ["Chat", 2, 1, 1, 3, ["renaissance"], "Renaissance : revient une fois à la vie avec 1 PV."],
	"champi": ["Champi", 1, 3, 1, 3, ["rale"], "Râle : donne +[1]/+[1] à un allié au hasard."],
	"robot": ["Robot", 2, 1, 1, 3, ["bouclier"], "Bouclier : ignore le premier coup."],
	"chope": ["La Chope", 1, 4, 1, 3, ["tour"], "Début du tour : +[1] PV à vos autres Humains."],
	"nuage": ["Nuage", 1, 3, 1, 3, ["vente"], "Vente : +[1]/+[1] à toute votre Nature."],
	"main": ["Main Maudite", 2, 2, 1, 3, ["rale"], "Râle : [3] dégâts à un ennemi au hasard."],
	"aigle": ["Aigle Méca", 2, 2, 1, 3, ["distance"], "Attaque en piqué : jamais de riposte."],
	"feu_follet": ["Feu Follet", 3, 1, 1, 3, ["cri"], "Cri de guerre : +[1]/+[1] à vos autres Mythes."],
	# Niveau 2
	"box": ["Boîte à Clown", 1, 3, 2, 3, ["rale"], "Râle : libère un Clown [3]/[3]."],
	"grimoire": ["Grimoire Vivant", 2, 3, 2, 3, ["cri"], "Cri de guerre : ajoute [1] sort à votre main."],
	"heraut": ["Héraut", 2, 3, 2, 3, ["cri"], "Cri de guerre : +[1]/+[1] à tous vos alliés."],
	"bombe": ["Bombe", 1, 1, 2, 3, ["rale"], "Râle : [3] dégâts à tous les ennemis."],
	"croco": ["Croco", 3, 3, 2, 3, [], "Gagne +[1] ATQ après chaque attaque."],
	"bonzai": ["Bonzaï", 1, 3, 2, 3, ["tour"], "Début du tour : gagne +[1]/+[1]."],
	"dogmeca": ["Dogméca", 3, 2, 2, 3, ["rale"], "Râle : invoque un Robot avec Bouclier."],
	"reroll1": ["Reroll I", 2, 2, 2, 3, ["vente"], "Vente : ajoute un serviteur de niveau 1 à votre main."],
	# Niveau 3
	"ours": ["Ours", 3, 2, 3, 3, ["tour"], "Début du tour : gagne +[2]/+[2]."],
	"gobelin": ["Gobelin", 2, 4, 3, 3, ["tour"], "Début du tour : +[1] or."],
	"assassin": ["Assassin", 4, 2, 3, 3, [], "Frappe sans riposte. Une chance sur deux d'infliger 150 % de dégâts."],
	"forgeron": ["Forgeron", 2, 3, 2, 3, ["cri"], "Cri de guerre : +[3] ATQ à un allié au hasard."],
	"martyr": ["Martyr", 4, 1, 3, 3, ["rale"], "Râle : +[3]/+[3] à tous vos alliés."],
	"lion": ["Lion", 4, 4, 3, 3, ["cri"], "Cri de guerre : +[2]/+[2] aux voisins."],
	"swat": ["Swat", 3, 4, 3, 3, ["bouclier"], "Bouclier : ignore le premier coup."],
	"reroll3": ["Reroll III", 3, 3, 3, 3, ["vente"], "Vente : ajoute un serviteur de niveau 3 à votre main."],
	"sapin": ["Sapin", 2, 5, 3, 3, ["tour"], "Début du tour : +[2]/+[2] à une autre créature de la Nature au hasard."],
	"clown": ["Clown", 4, 4, 3, 3, ["rale"], "Râle : [2] dégâts à tous les ennemis."],
	"demolisseur": ["Démolisseur", 3, 5, 3, 3, ["combat"], "Début du combat : donne un Bouclier à ses voisins."],
	"naga": ["Naga", 3, 4, 3, 3, [], "Gagne +[1]/+[1] chaque fois que vous lancez un sort."],
	# Niveau 4
	"boucher": ["Le Boucher", 4, 8, 4, 4, [], "Gagne +[2]/+[2] chaque fois qu'il tue."],
	"croque": ["Croque-mitaine", 5, 4, 4, 3, [], "Gagne +[2]/+[2] chaque fois qu'un de vos serviteurs meurt."],
	"dino": ["Dino Méca", 4, 7, 4, 4, [], "Son souffle inflige 50 % de son ATQ aux voisins de sa cible."],
	"demon": ["Démon", 5, 5, 4, 3, [], "Gagne +[1]/+[1] chaque fois qu'un ennemi meurt."],
	"golem": ["Golem", 2, 7, 4, 3, [], "Gagne +N/+N à chaque attaque. N augmente de [1] à chaque fois."],
	"arbre": ["Arbre", 1, 1, 4, 3, [], "Chaque Arbre joué donne +4/+4 à tous les suivants. Fusion : +10/+10."],
	"porkipic": ["Porkipic", 3, 9, 4, 3, [], "Quand il est frappé, renvoie 30 % de ses PV max à un ennemi au hasard."],
	"kamikaz": ["Kamikaz", 6, 1, 4, 3, ["rale"], "Râle : inflige son ATQ à un ennemi au hasard."],
	"jason": ["Jason", 5, 4, 4, 3, [], "Sans riposte. Alterne Patate de Forain (dégâts x2) et Patate de Boxeur (+3 dégâts)."],
	"chamane": ["Chamane", 2, 4, 4, 3, ["cri"], "Cri de guerre : +[3] PV à tous vos alliés."],
	"cameleon": ["Caméléon", 1, 6, 3, 3, ["combat"], "Début du combat : copie l'ATQ de l'ennemi le plus fort."],
	"photocopieuse": ["Photocopieuse", 1, 4, 4, 5, ["tour"], "Début du tour : ajoute [1] sort à votre main."],
	# Niveau 5
	"ours_alpha": ["Ours Alpha", 4, 4, 5, 4, ["tour"], "Début du tour : +[1]/+[1] à tous vos alliés, et +[3]/+[3] pour lui."],
	"mecagodzilla": ["Mécagodzilla", 5, 8, 5, 4, [], "Inflige 50 % de son ATQ à tous les autres ennemis à chaque attaque."],
	"genie": ["Génie", 1, 4, 5, 5, ["cri"], "Cri de guerre : choisissez un souhait."],
	"liche": ["Liche", 4, 6, 5, 4, ["rale"], "Râle : invoque 2 Spectres [3]/[3]."],
	"brann": ["Brann", 2, 4, 5, 4, ["aura"], "Vos cris de guerre se déclenchent deux fois."],
	"rhyno": ["Rhyno", 6, 7, 5, 4, ["combat"], "Début du combat : charge un ennemi et lui inflige son ATQ."],
	"reroll5": ["Reroll V", 5, 5, 5, 3, ["vente"], "Vente : ajoute un serviteur de niveau 5 à votre main."],
	"clone": ["Clone", 3, 3, 5, 4, ["combat"], "Début du combat : copie l'ATQ et les PV de votre serviteur le plus fort."],
	"vague": ["Raz-de-marée", 4, 8, 5, 4, ["combat"], "Début du combat : tous les ennemis perdent 15 % de leur ATQ."],
	"sylvain": ["Sylvain", 5, 7, 5, 4, [], "Gagne +[2]/+[2] chaque fois qu'il est blessé."],
	"ifrit": ["Ifrit", 6, 5, 5, 4, ["combat"], "Début du combat : inflige la moitié de son ATQ à tous les ennemis."],
	# Niveau 6
	"leviathan": ["Léviathan", 8, 10, 6, 5, [], "Attaque une seconde fois quand il tue sa cible."],
	"chene": ["Vieux Chêne", 4, 14, 6, 5, ["tour"], "Début du tour : gagne +[1]/+[1] pour chaque créature de la Nature."],
	"mecafeu": ["Méca Brasier", 7, 9, 6, 5, [], "Gagne +[3]/+[3] chaque fois qu'un allié perd son Bouclier."],
	"poseidon": ["Poséidon", 6, 10, 6, 5, [], "Chaque sort lancé donne +[1]/+[1] à tous vos Mythes."],
	"moine": ["Moine", 4, 12, 6, 4, [], "Stocke les dégâts reçus. Au 3e coup, renvoie tout à tous les ennemis."],
	"zeus": ["Zeus", 10, 8, 6, 4, ["distance"], "Répartit ses dégâts entre tous les ennemis, sans riposte (au moins 4 chacun)."],
	"megastattam": ["MégaStattam", 12, 7, 6, 5, [], "Sans riposte. Alterne Gifle Cosmique (x2), Bourre-Pif Sidéral (zone) et Mandale Dimensionnelle (divise l'ATQ)."],
	"titus": ["Titus", 5, 7, 6, 5, ["aura"], "Vos râles d'agonie se déclenchent deux fois."],
	"trex": ["T-Rex", 9, 7, 6, 5, [], "Gagne +[4]/+[4] chaque fois qu'il tue un ennemi."],
	# Niveau 7
	"necromancien": ["Nécromancien", 5, 10, 7, 5, [], "Gagne +[2]/+[2] à chaque mort pendant le combat."],
	"mecaange": ["MécaAnge", 6, 10, 7, 5, ["bouclier"], "Après son attaque, soigne de son ATQ l'allié le plus blessé."],
	"dieu_nature": ["Dieu Nature", 7, 10, 7, 6, ["combat", "rale"], "Début du combat : +[3]/+[3] à vos alliés. Râle : invoque 4 Arbres."],
	"gorille": ["Gorille", 8, 10, 7, 6, [], "Frappe aussi un voisin de sa cible à 70 %. +[5] ATQ par ennemi tué."],
	"paladin": ["Paladin", 7, 11, 7, 5, ["bouclier", "rale"], "Râle : donne un Bouclier à tous vos Humains."],
	"dragon": ["Dragon", 9, 14, 7, 6, [], "Son souffle inflige 50 % de son ATQ à tous les autres ennemis."],
	# Niveau 8 (débloqué par le Temple) : ce sont aussi les ennemis des vagues
	"zombie": ["Zombie", 8, 8, 8, 5, ["rale"], "Râle : invoque 3 petits Zombies, qui laissent chacun un Rampant."],
	"loup_garou": ["Loup-Garou", 9, 9, 8, 5, [], "Vole l'ATQ et les PV max des serviteurs qu'il tue."],
	"geant_glace": ["Géant de Glace", 4, 40, 8, 6, [], "Gagne +[2] ATQ chaque fois qu'il subit des dégâts."],
	"vampire": ["Vampire", 7, 10, 6, 5, [], "Se soigne de son ATQ à chaque attaque."],
	"phenix": ["Phénix", 10, 10, 8, 5, ["renaissance"], "Renaît une fois avec tous ses PV."],
	"alien": ["Alien", 7, 12, 8, 6, ["distance"], "Frappe tous les ennemis à chaque attaque, sans riposte."],
	"baron": ["Baron", 12, 9, 8, 5, ["distance"], "Tire 2 balles sur des ennemis au hasard (50 % de son ATQ chacune)."],
	"thor": ["Thor", 11, 12, 8, 6, [], "Assomme sa cible : elle saute sa prochaine attaque."],
	"vlad": ["Vlad", 11, 11, 8, 6, ["renaissance"], "Se soigne de son ATQ à chaque attaque. Résiste une fois à la mort."],
	"l": ["L", 3, 8, 8, 3, ["tour"], "Début du tour : +[2] or, et un commentaire désobligeant."],
}

## Invocations et ennemis : jamais proposés à la taverne.
const TOKENS := {
	"squelette": ["Squelette", 1, 1, 1, 0, [], "Sorti de sa Tombe."],
	"spectre": ["Spectre", 3, 3, 1, 0, [], "Serviteur de la Liche."],
	"zombie2": ["Petit Zombie", 1, 1, 1, 0, ["rale"], "Râle : laisse un Rampant 1/1."],
	"zombie3": ["Rampant", 1, 1, 1, 0, [], "Il rampe. C'est tout."],
	"satan": ["Satan", 20, 120, 8, 0, ["rale"], "Ses coups brûlent toute l'équipe à 30 %. Râle : invoque 2 Démons."],
	"mort": ["La Mort", 30, 150, 8, 0, [], "Exécute un serviteur blessé à chaque attaque."],
}

## id: [nom, niveau, coût, a besoin d'une cible, description]. {n} = valeur + bonus de sorts.
const SPELLS := {
	"s_canard": ["Canard", 1, 1, false, "+2 or."],
	"s_benediction": ["Bénédiction", 1, 1, true, "+{1}/+{1} à un serviteur."],
	"s_fortification": ["Fortification", 2, 2, true, "+{3}/+{3} à un serviteur."],
	"s_nain": ["Nain", 2, 3, false, "+1 or maximum, pour toute la partie."],
	"s_buff_vie": ["Sérum de Vie", 2, 2, false, "Vos sorts de bonus donnent +1 PV de plus, pour toute la partie."],
	"s_buff_degats": ["Sérum de Rage", 2, 2, false, "Vos sorts de bonus donnent +1 ATQ de plus, pour toute la partie."],
	"s_frappe": ["Frappe Divine", 3, 3, true, "+{5}/+{5} à un serviteur."],
	"s_pluie_or": ["Pluie d'Or", 3, 1, false, "+3 or."],
	"s_bouclier": ["Gemme de Mana", 3, 2, true, "Donne Bouclier à un serviteur."],
	"s_botanique": ["Botanique", 4, 2, false, "Ajoute un Arbre à votre main."],
	"s_grimoire": ["Grimoire", 4, 3, false, "Ajoute 3 sorts de niveau 1 à 3 à votre main."],
	"s_buff_double": ["Sérum Double", 4, 3, false, "Vos sorts de bonus donnent +1/+1 de plus, pour toute la partie."],
	"s_metamorphose": ["Métamorphose", 4, 2, true, "Change un serviteur en un autre d'un niveau supérieur. Il garde ses bonus."],
	"s_resurrection": ["Résurrection", 5, 4, true, "Donne Renaissance à un serviteur : il revient une fois par combat avec 1 PV."],
	"s_imprimante": ["Imprimante", 5, 4, true, "Ajoute à votre main une copie neuve d'un serviteur."],
	"s_fusion": ["Fusion", 6, 7, true, "Donne une étoile à un serviteur et double son ATQ et ses PV. Au Marathon, le gain baisse à chaque étoile."],
	"s_sabbat": ["Sabbat", 7, 4, false, "La taverne se remplit de sorts à 1 or."],
	"s_temple": ["Temple", 7, 8, false, "Débloque la taverne de niveau 8 et ses créatures légendaires."],
}

const KEYWORDS := {
	"cri": ["Cri de guerre", "Se déclenche quand vous posez la carte."],
	"rale": ["Râle d'agonie", "Se déclenche quand le serviteur meurt au combat."],
	"tour": ["Début du tour", "Se déclenche à chaque retour à la taverne."],
	"combat": ["Début du combat", "Se déclenche avant la première attaque."],
	"bouclier": ["Bouclier", "Annule les dégâts du premier coup reçu."],
	"renaissance": ["Renaissance", "Revient à la vie une fois par combat."],
	"distance": ["Distance", "Attaque sans subir de riposte."],
	"vente": ["Vente", "Se déclenche quand vous vendez la carte."],
	"aura": ["Aura", "Actif tant que la carte est sur le plateau."],
}


static func is_spell(id: String) -> bool:
	return SPELLS.has(id)


static func exists(id: String) -> bool:
	return MINIONS.has(id) or TOKENS.has(id) or SPELLS.has(id)


static func row(id: String) -> Array:
	if MINIONS.has(id):
		return MINIONS[id]
	if TOKENS.has(id):
		return TOKENS[id]
	return SPELLS[id]


static func card_name(id: String) -> String:
	return row(id)[0]


static func tier(id: String) -> int:
	return row(id)[1] if is_spell(id) else row(id)[3]


static func cost(id: String) -> int:
	return row(id)[2] if is_spell(id) else row(id)[4]


static func needs_target(id: String) -> bool:
	return is_spell(id) and row(id)[3]


static func tags(id: String) -> Array:
	return [] if is_spell(id) else row(id)[5]


static var _art := {}


static func art(id: String) -> Texture2D:
	if not _art.has(id):
		_art[id] = load("res://assets/cards/%s.webp" % id)
	return _art[id]


## `sets` : genres autorisés, les neutres l'étant toujours. Vide : toutes les cartes.
static func minions(min_tier: int, max_tier: int, sets: Array = []) -> Array[String]:
	var out: Array[String] = []
	for id: String in MINIONS:
		var g := Sets.of(id)
		if MINIONS[id][3] >= min_tier and MINIONS[id][3] <= max_tier and (sets.is_empty() or g == "" or g in sets):
			out.append(id)
	return out


static func spells(max_tier: int, sets: Array = []) -> Array[String]:
	var out: Array[String] = []
	for id: String in SPELLS:
		if SPELLS[id][1] <= max_tier and not (id == "s_botanique" and not sets.is_empty() and not "nature" in sets):
			out.append(id)
	return out


## Description avec les vrais nombres : étoiles pour les serviteurs, bonus pour les sorts.
static func describe(id: String, stars := 1, spell_atk := 0, spell_hp := 0) -> String:
	if is_spell(id):
		var d: String = SPELLS[id][4]
		for n: int in [1, 3, 5]:
			d = d.replace("+{%d}/+{%d}" % [n, n], "+%d/+%d" % [n + spell_atk, n + spell_hp])
		return d
	var s: String = row(id)[6]
	for n in range(1, 10):
		s = s.replace("[%d]" % n, str(n * stars))
	return s
