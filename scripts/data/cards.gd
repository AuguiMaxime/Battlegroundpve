class_name Cards
extends RefCounted
## Toutes les cartes du jeu. Dans les descriptions :
##   [n]   est multiplié par le niveau de fusion de la carte ;
##   {a/h} est un bonus de stats : multiplié par le niveau de fusion, puis augmenté de la Puissance.
## Les effets de combat sont dans core/combat_sim.gd, ceux de la taverne dans autoload/game.gd.
## Après un changement ici, régénérer cartes.txt (tools/export_cartes.gd).

## Genres : humain, bete, nature, mort, meca, sorcier. "" = neutre.
## id: [nom, ATQ, PV, niveau, coût, mots-clés, description, genre]
const MINIONS := {
	# --- Humains : de bonnes unités, les sorts Technologie et le niveau de fusion ---
	"sniper": ["Sniper", 4, 3, 1, 3, ["distance"], "Attaque sans riposte.", "humain"],
	"chope": ["La Chope", 2, 4, 1, 3, ["fin"], "Fin du tour : {0/1} à vos autres serviteurs.", "humain"],
	"h_medecin": ["Médecin", 2, 3, 1, 3, ["cri"], "Une fois posé : {1/1} à un autre serviteur de votre choix. Fusionné : 2 cibles.", "humain"],
	"forgeron": ["Forgeron", 3, 4, 2, 3, ["cri"], "Une fois posé : {3/0} à un autre serviteur de votre choix. Fusionné : 2 cibles.", "humain"],
	"swat": ["Swat", 3, 5, 2, 3, ["bouclier"], "Bouclier, qu'il regagne après chaque combat. Quand il le perd, gagne {2/2}.", "humain"],
	"h_recruteur": ["Recruteur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Humain avec « Une fois posé » au hasard à votre main.", "humain"],
	"assassin": ["Assassin", 6, 3, 3, 3, [], "Attaque sans riposte l'ennemi qui a le moins de PV. S'il le tue, gagne {2/2}.", "humain"],
	"martyr": ["Martyr", 4, 3, 3, 3, ["rale"], "À sa mort : donne un Bouclier à un allié au hasard.", "humain"],
	"h_veteran": ["Vétéran", 4, 4, 3, 3, ["rale"], "À sa mort : ajoute un sort Technologie à votre main.", "humain"],
	"h_sentinelle": ["Sentinelle", 3, 5, 3, 3, ["fin"], "Fin du tour : {1/1} à vos 2 serviteurs les plus à gauche.", "humain"],
	"h_garde_nuit": ["Garde de Nuit", 2, 3, 2, 3, ["fin"], "Fin du tour : {1/1} à votre serviteur qui a le plus haut niveau de fusion.", "humain"],
	"h_capitaine": ["Capitaine", 5, 6, 5, 4, ["rale"], "À sa mort : {2/2} à vos serviteurs de niveau de fusion 2 ou plus.", "humain"],
	"kamikaz": ["Kamikaz", 7, 3, 4, 3, ["rale"], "À sa mort : inflige [1] fois son ATQ à un ennemi au hasard.", "humain"],
	"jason": ["Jason", 6, 7, 6, 4, [], "Gagne {2/2} chaque fois que vous lancez un sort Technologie.", "humain"],
	"h_scientifique": ["Scientifique", 3, 6, 4, 4, ["fin"], "Fin du tour : ajoute un sort Technologie à votre main.", "humain"],
	"h_general": ["Général", 5, 6, 5, 4, ["cri"], "Une fois posé : {2/2} à tous vos autres serviteurs.", "humain"],
	"clone": ["Clone", 5, 5, 5, 4, ["cri"], "Une fois posé : devient une copie d'un autre Humain posé de votre choix, en gardant ses propres stats. Il peut fusionner avec lui.", "humain"],
	"moine": ["Moine", 5, 11, 5, 4, ["fin"], "Fin du tour : {1/1} à tous vos serviteurs.", "humain"],
	"megastattam": ["MégaStattam", 11, 10, 6, 5, [], "Chaque fusion que vous faites donne {3/3} à tous vos serviteurs.", "humain"],
	"h_ingenieure": ["Ingénieure", 6, 8, 6, 5, ["rale"], "À sa mort : un allié au hasard gagne 1 niveau de fusion, pour toute la partie.", "humain"],
	"paladin": ["Paladin", 10, 14, 7, 5, ["bouclier", "aura"], "Aura : vos sorts Technologie ont leur effet une fois de plus.", "humain"],
	"baron": ["Baron", 13, 11, 8, 5, ["distance"], "Tire 2 balles sur des ennemis au hasard, sans riposte ([50] % de son ATQ chacune).", "humain"],

	# --- Bêtes : faibles seules, elles grandissent quand les autres meurent ---
	"chat": ["Chat", 1, 1, 1, 3, ["renaissance", "rale"], "À sa mort : {1/0} à vos autres serviteurs.", "bete"],
	"croco": ["Croco", 2, 4, 1, 3, [], "Gagne {0/1} chaque fois qu'une autre de vos Bêtes meurt.", "bete"],
	"b_corbeau": ["Corbeau", 2, 1, 1, 3, ["cri"], "Une fois posé : invoque [1] autre Corbeau sur votre plateau.", "bete"],
	"porkipic": ["Porkipic", 1, 6, 2, 3, [], "Chaque fois qu'il est frappé : {1/1} à vos serviteurs.", "bete"],
	"b_louve": ["Louve", 2, 2, 2, 3, ["rale"], "À sa mort : invoque <2> Louveteaux [1]/[1].", "bete"],
	"b_hyene": ["Hyène", 3, 2, 2, 3, ["rale"], "À sa mort : ajoute [1] Bête avec « À sa mort » au hasard à votre main.", "bete"],
	"lion": ["Lion", 3, 3, 3, 3, ["fin"], "Fin du tour : donne Renaissance à [1] serviteur au hasard. S'ils l'ont tous, il gagne une charge de plus.", "bete"],
	"cameleon": ["Caméléon", 1, 5, 3, 3, ["combat"], "Début du combat : devient une copie exacte de votre serviteur le plus à gauche, niveau de fusion compris, en gardant ses propres stats. Il redevient Caméléon après le combat.", "bete"],
	"ours": ["Ours", 2, 4, 3, 3, ["rale"], "À sa mort : invoque <2> Chats avec {1/1}.", "bete"],
	"b_chef": ["Chef de Meute", 3, 4, 3, 3, ["fin"], "Fin du tour : ajoute [1] sort au hasard à votre main, et Puissance +[1]/+[1].", "bete"],
	"b_berger": ["Berger", 2, 4, 2, 3, ["fin"], "Fin du tour : ajoute [1] Bête au hasard à votre main, de votre niveau de taverne ou moins.", "bete"],
	"b_hurleur": ["Hurleur", 5, 5, 5, 4, ["fin"], "Fin du tour : +[1]/+[1] à vos serviteurs pour chaque allié mort au dernier combat, plus la Puissance.", "bete"],
	"gorille": ["Gorille", 3, 9, 4, 4, ["rale"], "À sa mort : les prochaines Bêtes invoquées pendant ce combat ont leurs stats doublées (+[100] %).", "bete"],
	"rhyno": ["Rhyno", 4, 5, 4, 4, ["combat"], "Début du combat : charge l'ennemi d'en face et lui inflige [1] fois son ATQ. Chaque ennemi qu'il tue lui donne {2/2}, puis 1 de plus à chaque fois.", "bete"],
	"b_sanglier": ["Sanglier", 4, 4, 2, 4, ["cri"], "Une fois posé : {2/2} à tous vos autres serviteurs.", "bete"],
	"trex": ["T-Rex", 5, 5, 5, 4, [], "Vise l'ennemi qui a le moins de PV. Chaque ennemi tué lui donne {2/2}, puis 1 de plus à chaque fois.", "bete"],
	"loup_garou": ["Loup-Garou", 4, 5, 5, 4, [], "Chaque fois qu'un de vos serviteurs meurt : {1/1} à tous vos serviteurs.", "bete"],
	"b_serpent": ["Serpent à Deux Têtes", 4, 6, 5, 4, ["rale"], "À sa mort : invoque <2> Serpents [3]/[3].", "bete"],
	"ours_alpha": ["Ours Alpha", 4, 8, 6, 5, ["cri", "rale"], "Une fois posé et à sa mort : ajoute [1] Bête au hasard à votre main.", "bete"],
	"phenix": ["Phénix", 5, 5, 7, 5, ["renaissance"], "Quand il renaît, réanime aussi vos [1] dernières Bêtes mortes avec la moitié de leurs PV.", "bete"],
	"b_mammouth": ["Mammouth", 6, 9, 6, 5, ["rale"], "À sa mort : {3/3} à tous vos serviteurs, puis ce bonus augmente de +[1]/+[1] pour toute la partie.", "bete"],
	"leviathan": ["Léviathan", 7, 9, 7, 6, [], "Chaque fois qu'il tue sa cible, gagne {3/3} et attaque une nouvelle fois.", "bete"],
	"dragon": ["Dragon", 8, 10, 8, 6, [], "Son souffle inflige [50] % de son ATQ aux ennemis à côté de sa cible. Gagne {2/2} par Bête morte.", "bete"],

	# --- Nature : tout fait grandir la Forêt, c'est-à-dire tous vos Arbres ---
	"arbre": ["Arbre", 1, 1, 1, 3, [], "Profite de tous les bonus de Forêt (multipliés par [1]). Chaque Arbre posé ou invoqué en combat donne Forêt +1/+1. Ses copies ne fusionnent pas : posez-en le plus possible.", "nature"],
	"champi": ["Champi", 1, 2, 1, 3, ["cri"], "Une fois posé : Forêt {1/1}.", "nature"],
	"nuage": ["Nuage", 2, 3, 1, 3, ["vente"], "Vente : Forêt {1/1}.", "nature"],
	"n_graine": ["Graine Volante", 1, 1, 1, 3, ["rale"], "À sa mort : Forêt {1/0}.", "nature"],
	"bonzai": ["Bonzaï", 1, 4, 2, 3, ["fin"], "Fin du tour : Forêt {1/1}.", "nature"],
	"sapin": ["Sapin", 2, 3, 2, 3, ["rale"], "À sa mort : invoque [1] Arbre (4 au maximum).", "nature"],
	"n_fee": ["Fée des Bois", 2, 2, 2, 3, ["cri"], "Une fois posé : ajoute [1] carte Nature avec « Une fois posé » au hasard à votre main.", "nature"],
	"chamane": ["Chamane", 2, 4, 3, 3, ["cri"], "Une fois posé : Forêt {2/2}.", "nature"],
	"golem": ["Golem", 2, 7, 3, 3, ["fin"], "Fin du tour : donne Renaissance à [1] allié au hasard.", "nature"],
	"n_ecureuil": ["Écureuil", 3, 2, 3, 3, ["rale"], "À sa mort : invoque [1] Arbre (3 au maximum).", "nature"],
	"n_jardinier": ["Jardinier", 2, 5, 3, 3, ["fin"], "Fin du tour : Forêt {1/1} pour chaque Arbre posé (3 au maximum).", "nature"],
	"n_goutte": ["Goutte de Rosée", 1, 3, 1, 3, ["fin"], "Fin du tour : Forêt {0/1}.", "nature"],
	"n_druide_lune": ["Druide de Lune", 4, 6, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"sylvain": ["Sylvain", 3, 5, 4, 4, ["rale"], "À sa mort : invoque [2] Arbres (6 au maximum).", "nature"],
	"vague": ["Raz-de-marée", 3, 6, 4, 4, [], "Profite des bonus de Forêt comme un Arbre. Chaque fois qu'il tue un ennemi : Forêt {1/1}.", "nature"],
	"n_dryade": ["Dryade", 3, 6, 4, 4, ["cri"], "Une fois posé : Forêt {2/2}, et ajoute [1] Arbre à votre main.", "nature"],
	"chene": ["Vieux Chêne", 3, 10, 5, 4, [], "Profite des bonus de Forêt comme un Arbre. Après chacune de ses attaques, soigne 2 alliés de [1] fois son ATQ.", "nature"],
	"geant_glace": ["Géant de Glace", 3, 14, 5, 4, [], "Profite des bonus de Forêt comme un Arbre. Gèle l'ennemi qu'il frappe ou qui le frappe : cet ennemi saute sa prochaine attaque (sauf un boss).", "nature"],
	"n_marais": ["Esprit du Marais", 4, 6, 5, 4, ["rale"], "À sa mort : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"n_mere": ["Mère Forêt", 5, 9, 6, 5, ["aura"], "Aura : les cartes Nature coûtent [1] or de moins à la taverne.", "nature"],
	"n_cerf": ["Cerf Ancien", 6, 8, 6, 5, ["rale"], "À sa mort : Forêt {3/3}.", "nature"],
	"dieu_nature": ["Dieu Nature", 6, 10, 7, 6, ["aura", "rale"], "Aura : les bonus de Forêt sont donnés [1] fois de plus (3 au maximum). À sa mort : invoque 3 Arbres.", "nature"],
	"n_yggdrasil": ["Yggdrasil", 5, 15, 8, 6, ["combat"], "Début du combat : gagne [4] fois les stats d'un Arbre, Forêt comprise.", "nature"],

	# --- Morts-vivants : peu de PV, beaucoup d'effets « À sa mort », et le Fléau ---
	"tombe": ["Tombe", 1, 3, 1, 3, ["rale"], "À sa mort : invoque un Squelette [2]/[1].", "mort"],
	"main": ["Main Maudite", 2, 1, 1, 3, ["rale"], "À sa mort : toutes les 10 fois qu'une de vos Mains Maudites meurt, +1 or maximum.", "mort"],
	"m_rat": ["Rat Pestiféré", 1, 2, 2, 3, ["cri"], "Une fois posé : déclenche tout de suite l'effet « À sa mort » d'un autre serviteur de votre choix. Fusionné : 2 cibles.", "mort"],
	"box": ["Boîte à Clown", 1, 2, 2, 3, ["rale"], "À sa mort : libère un Clown [2]/[2].", "mort"],
	"zombie": ["Zombie", 2, 2, 2, 3, ["renaissance", "rale"], "À sa mort : invoque un Petit Zombie [1]/[1].", "mort"],
	"m_fossoyeur": ["Fossoyeur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Mort-vivant avec « À sa mort » au hasard à votre main.", "mort"],
	"clown": ["Clown", 3, 2, 3, 3, ["rale"], "À sa mort : donne Renaissance à [1] allié au hasard pour ce combat (une fois par allié).", "mort"],
	"croque": ["Croque-mitaine", 3, 3, 3, 3, [], "Gagne {1/0} chaque fois qu'un autre de vos serviteurs meurt.", "mort"],
	"m_goule": ["Goule", 3, 3, 3, 3, ["fin"], "Fin du tour : ajoute [1] serviteur d'un niveau au-dessus de votre taverne à votre main.", "mort"],
	"m_croque": ["Croque-mort", 2, 2, 2, 3, ["fin"], "Fin du tour : ajoute [1] copie d'un autre serviteur posé au hasard à votre main (3 au maximum).", "mort"],
	"m_glas": ["Sonneur de Glas", 5, 4, 5, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs, et +[1]/+[1] de plus pour chaque allié mort au dernier combat.", "mort"],
	"liche": ["Liche", 3, 3, 4, 4, ["rale"], "À sa mort : invoque <2> Spectres [2]/[2].", "mort"],
	"boucher": ["Le Boucher", 5, 3, 4, 4, ["rale"], "À sa mort : inflige [1] fois son ATQ à 2 ennemis au hasard.", "mort"],
	"m_pretre": ["Prêtre Noir", 3, 4, 4, 4, ["cri"], "Une fois posé : donne Renaissance à un autre serviteur de votre choix, pour toute la partie. Fusionné : 2 cibles.", "mort"],
	"demon": ["Démon", 6, 3, 5, 4, ["rale"], "À sa mort : invoque une copie de vos [1] premiers Morts-vivants morts pendant ce combat (3 au maximum, sauf un Démon).", "mort"],
	"vampire": ["Vampire", 5, 4, 5, 4, [], "Gagne {1/1} chaque fois qu'un allié est invoqué.", "mort"],
	"m_banshee": ["Banshee", 4, 3, 5, 4, ["rale"], "À sa mort : ajoute [1] Mort-vivant au hasard à votre main.", "mort"],
	"necromancien": ["Nécromancien", 4, 5, 6, 5, [], "En combat, réanime avec 1 PV vos [1] premiers Morts-vivants tombés, et leur donne Renaissance.", "mort"],
	"m_cavalier": ["Cavalier Sans Tête", 6, 4, 6, 5, ["rale"], "À sa mort : invoque <1> Destrier [4]/[4] avec Renaissance (3 au maximum).", "mort"],
	"vlad": ["Vlad", 8, 6, 7, 6, ["aura"], "Aura : vos serviteurs invoqués gagnent {1/1}, et +1/+1 de plus toutes les 5 invocations de la partie.", "mort"],
	"m_faucheuse": ["La Faucheuse", 10, 2, 8, 6, ["aura"], "Aura : toutes les 5 morts d'alliés, ajoute [1] Mort-vivant au hasard à votre main.", "mort"],

	# --- Mécas : la classe équilibrée ---
	"robot": ["Robot", 2, 2, 1, 3, ["bouclier"], "Bouclier. Quand il le perd, gagne {1/1}.", "meca"],
	"aigle": ["Aigle Méca", 3, 2, 1, 3, ["rale"], "À sa mort : ajoute [1] Méca au hasard à votre main (3 au maximum).", "meca"],
	"k_boulon": ["Boulon", 2, 2, 1, 3, ["cri"], "Une fois posé : {1/1} à un autre serviteur de votre choix. Fusionné : 2 cibles.", "meca"],
	"bombe": ["Bombe", 1, 2, 2, 3, ["rale"], "À sa mort : inflige [10] % de son ATQ à tous les ennemis (30 % au maximum).", "meca"],
	"dogmeca": ["Dogméca", 3, 3, 2, 3, ["rale"], "À sa mort : invoque un Robot [2]/[2] avec Bouclier.", "meca"],
	"k_assembleur": ["Assembleur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Méca au hasard à votre main.", "meca"],
	"demolisseur": ["Démolisseur", 4, 5, 3, 3, [], "Gagne {2/2} chaque fois qu'un de vos serviteurs reçoit ou perd un Bouclier.", "meca"],
	"k_drone": ["Drone Réparateur", 2, 5, 3, 3, ["rale"], "À sa mort : {2/2} à un autre Méca au hasard, qu'il soigne de [1] fois son ATQ.", "meca"],
	"k_mine": ["Mine", 1, 4, 3, 3, ["rale"], "À sa mort : donne [1] charge de Bouclier à un allié au hasard (3 au maximum).", "meca"],
	"dino": ["Dino Méca", 7, 9, 4, 4, [], "Son souffle inflige [30] % de son ATQ aux voisins de sa cible.", "meca"],
	"k_usine": ["Usine", 2, 7, 4, 4, ["fin"], "Fin du tour : {1/1} à tous vos serviteurs, 2 fois, et 1 fois de plus par fusion (4 au maximum). Doublé pour ceux qui ont un Bouclier.", "meca"],
	"k_grue": ["Grue", 4, 5, 4, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs qui ont un Bouclier, 2 fois. Fusionné : 3 fois.", "meca"],
	"k_soudeur": ["Soudeur", 2, 4, 2, 3, ["fin"], "Fin du tour : donne un Bouclier à [1] serviteur au hasard qui n'en a pas.", "meca"],
	"k_turbine": ["Turbine", 6, 6, 5, 4, ["fin"], "Fin du tour : ajoute [1] copie d'un Méca posé au hasard à votre main, et Puissance +[1]/+[1].", "meca"],
	"alien": ["Alien", 5, 8, 5, 4, [], "Chaque ennemi qu'il tue : Puissance +[1]/+[1].", "meca"],
	"mecagodzilla": ["Mécagodzilla", 6, 9, 7, 4, [], "Inflige [10] % de son ATQ à tous les autres ennemis à chaque attaque.", "meca"],
	"k_tank": ["Tank", 5, 8, 5, 4, ["rale"], "À sa mort : invoque <2> Robots [3]/[3] avec Bouclier.", "meca"],
	"mecafeu": ["Méca Brasier", 8, 10, 6, 5, ["bouclier"], "Bouclier. A +[1]/+[1] pour chaque Bouclier perdu par vos serviteurs depuis le début de la partie.", "meca"],
	"k_reacteur": ["Réacteur Vivant", 5, 9, 4, 2, ["cri"], "Une fois posé : ajoute [1] sort au hasard à votre main, et Puissance +[1]/+[1].", "meca"],
	"mecaange": ["MécaAnge", 7, 12, 7, 6, ["bouclier", "renaissance"], "Après son attaque, donne un Bouclier et {2/2} à votre Méca le plus blessé.", "meca"],
	"k_titan": ["Titan Oméga", 10, 14, 8, 6, ["combat"], "Début du combat : gagne [10] % de l'ATQ et des PV de vos autres serviteurs.", "meca"],

	# --- Sorciers : rien en combat, tout pour les stats, les sorts et l'or ---
	"feu_follet": ["Feu Follet", 2, 2, 1, 3, ["cri"], "Une fois posé : invoque [1] autre Feu Follet sur votre plateau.", "sorcier"],
	"w_apprentie": ["Apprentie", 1, 3, 1, 3, [], "Gagne {0/1} chaque fois que vous lancez un sort.", "sorcier"],
	"w_familier": ["Familier", 2, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", "sorcier"],
	"grimoire": ["Grimoire Vivant", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] sort à votre main.", "sorcier"],
	"naga": ["Naga", 2, 4, 2, 3, [], "Gagne {1/1} chaque fois que vous lancez un sort.", "sorcier"],
	"w_alchimiste": ["Alchimiste", 2, 5, 3, 3, ["cri"], "Une fois posé : échange l'ATQ et les PV d'un autre serviteur de votre choix. Fusionné : 2 cibles.", "sorcier"],
	"ifrit": ["Ifrit", 4, 3, 3, 3, ["vente"], "Vente : donne son ATQ et ses PV à votre serviteur le plus à droite.", "sorcier"],
	"w_invocatrice": ["Invocatrice", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] Sorcier avec « Une fois posé » au hasard à votre main.", "sorcier"],
	"genie": ["Génie", 2, 5, 7, 5, ["cri"], "Une fois posé : choisissez [1] souhait (or, or maximum, stats ou carte spéciale).", "sorcier"],
	"w_sorciere": ["Sorcière", 3, 5, 4, 4, ["aura"], "Aura : à chaque tour, vos [1] premiers sorts sont lancés une fois de plus (3 au maximum).", "sorcier"],
	"w_temps": ["Mage du Temps", 3, 5, 4, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs, et +[1]/+[1] de plus pour chaque sort lancé ce tour.", "sorcier"],
	"w_astrologue": ["Astrologue", 2, 3, 4, 3, ["fin"], "Fin du tour : Puissance +[1]/+[1].", "sorcier"],
	"w_sablier": ["Sablier Enchanté", 4, 6, 4, 4, ["fin"], "Fin du tour : Puissance +[1]/+[1].", "sorcier"],
	"thor": ["Thor", 4, 8, 5, 4, [], "Tous les 5 or dépensés : {1/1} à tous vos serviteurs, 2 fois.", "sorcier"],
	"w_enchanteresse": ["Enchanteresse", 4, 7, 5, 4, ["cri"], "Une fois posé : {3/3} à tous vos autres serviteurs.", "sorcier"],
	"poseidon": ["Poséidon", 5, 9, 6, 5, [], "Chaque sort lancé donne {1/1} à tous vos serviteurs.", "sorcier"],
	"w_erudit": ["Fantôme Érudit", 5, 6, 6, 5, ["rale"], "À sa mort : ajoute [2] sorts au hasard à votre main.", "sorcier"],
	"zeus": ["Zeus", 7, 10, 7, 6, ["combat"], "Début du combat : double ses propres stats, pour ce combat seulement. Fusionné : les triple, le maximum.", "sorcier"],
	"w_archimage": ["Archimage", 8, 12, 8, 6, ["aura"], "Aura : vos sorts qui donnent des stats ont leur effet [1] fois de plus (3 au maximum).", "sorcier"],

	# --- Neutres : économie, stats, cartes en plus, Puissance et soutien ---
	"reroll1": ["Reroll I", 2, 3, 1, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 1 à votre main.", ""],
	"marchande": ["Marchande", 3, 2, 1, 3, ["cri"], "Une fois posé : +[1] or.", ""],
	"x_mineur": ["Mineur", 3, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", ""],
	"reroll2": ["Reroll II", 2, 2, 2, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 2 à votre main.", ""],
	"heraut": ["Héraut", 2, 3, 2, 3, ["cri"], "Une fois posé : renvoie dans votre main un autre serviteur de votre choix, sauf un Héraut. Fusionné : 2 cibles.", ""],
	"x_banquier": ["Banquier", 1, 4, 2, 3, ["vente"], "Vente : +[5] or au prochain tour.", ""],
	"x_porte": ["Porte-Étendard", 2, 4, 2, 3, ["cri"], "Une fois posé : donne Cible et {0/2} à un autre serviteur de votre choix. Fusionné : 2 cibles.", ""],
	"x_maitre_armes": ["Maître d'Armes", 3, 2, 2, 3, ["cri"], "Une fois posé : Puissance +[1] ATQ.", ""],
	"x_herboriste": ["Herboriste", 1, 5, 2, 3, ["cri"], "Une fois posé : Puissance +[1] PV.", ""],
	"x_crieur": ["Crieur Public", 2, 3, 2, 3, ["cri"], "Une fois posé : Puissance +[1]/+[1].", ""],
	"x_tirelire": ["Tirelire", 0, 4, 2, 3, ["vente"], "Vente : rend [1] or de plus par tour passé sur le plateau.", ""],
	"x_colporteur": ["Colporteur", 2, 2, 2, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", ""],
	"reroll3": ["Reroll III", 3, 3, 3, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 3 à votre main.", ""],
	"gobelin": ["Gobelin", 2, 4, 3, 3, ["aura"], "Aura : tous les 20 ennemis morts depuis qu'il est posé, +[1] or maximum.", ""],
	"x_eclaireur": ["Éclaireur", 3, 3, 3, 6, ["cri"], "Une fois posé : +[1] or maximum.", ""],
	"x_medium": ["Médium", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_contrebandier": ["Contrebandier", 3, 3, 5, 3, ["fin"], "Fin du tour : Puissance +[3]/+[3].", ""],
	"x_aubergiste": ["Aubergiste", 2, 5, 7, 3, ["fin"], "Fin du tour : ajoute [1] carte spéciale à votre main.", ""],
	"x_veilleur": ["Veilleur", 2, 3, 2, 3, ["fin"], "Fin du tour, tous les 3 tours : +[1] or maximum.", ""],
	"x_tavernier": ["Tavernier", 3, 4, 4, 3, ["fin"], "Fin du tour : Puissance +[4] PV.", ""],
	"reroll4": ["Reroll IV", 4, 4, 4, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 4 à votre main.", ""],
	"x_horloger": ["Horloger", 2, 5, 4, 4, ["aura"], "Aura : vos effets de Fin du tour se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_pretresse": ["Prêtresse", 2, 6, 4, 4, ["cri"], "Une fois posé : donne Renaissance pour toute la partie, et {0/2}, à un autre serviteur de votre choix. Fusionné : 2 cibles.", ""],
	"x_grand_maitre": ["Grand Maître", 4, 4, 4, 4, ["cri"], "Une fois posé : Puissance +[1]/+[1].", ""],
	"x_urne": ["Urne Funéraire", 1, 6, 4, 4, ["rale"], "À sa mort : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_investisseur": ["Investisseur", 3, 4, 4, 5, [], "+1 or maximum pour chaque niveau de fusion gagné par vos serviteurs.", ""],
	"photocopieuse": ["Photocopieuse", 1, 4, 4, 5, ["cri"], "Une fois posé : ajoute [1] copie d'un autre serviteur posé au hasard à votre main (sauf une Photocopieuse ou un Héraut).", ""],
	"reroll5": ["Reroll V", 5, 5, 5, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 5 à votre main.", ""],
	"brann": ["Brann", 2, 4, 5, 4, ["aura"], "Aura : vos effets « Une fois posé » se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_maitre_etoiles": ["Maître des Étoiles", 3, 5, 5, 5, ["cri"], "Une fois posé : un autre serviteur de votre choix gagne 1 niveau de fusion et {3/3}. Fusionné : 2 cibles.", ""],
	"x_collectionneuse": ["Collectionneuse", 3, 6, 5, 4, ["cri"], "Une fois posé : découvrez [1] serviteur d'un niveau au-dessus de votre taverne.", ""],
	"x_menestrel": ["Ménestrel", 4, 4, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte avec « Une fois posé » au hasard à votre main.", ""],
	"reroll6": ["Reroll VI", 6, 6, 6, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 6 à votre main.", ""],
	"titus": ["Titus", 5, 7, 6, 5, ["aura"], "Aura : vos effets « À sa mort » se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_ange": ["Ange Gardien", 5, 8, 6, 5, [], "En combat, toutes les 3 morts d'alliés : invoque [1] serviteur de niveau 1 à sa gauche.", ""],
	"x_oracle": ["Oracle", 3, 9, 6, 5, ["rale"], "À sa mort : Puissance +[3]/+[3].", ""],
	"x_roi_voleurs": ["Roi des Voleurs", 4, 7, 6, 5, ["aura"], "Aura : vos sorts qui visent un serviteur sont lancés [1] fois de plus (3 au maximum).", ""],
	"reroll7": ["Reroll VII", 7, 7, 7, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 7 à votre main.", ""],
	"x_tresorier": ["Trésorier Royal", 4, 10, 7, 5, ["fin"], "Fin du tour : +[1] or maximum.", ""],
	"x_mecene": ["Mécène", 5, 9, 7, 5, ["tour"], "Début du tour : découvrez 3 sorts de votre niveau de taverne ou moins, et 1 de plus par fusion (5 au maximum).", ""],
	"reroll8": ["Reroll VIII", 8, 8, 8, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 8 à votre main.", ""],
	"l": ["L", 3, 8, 8, 3, ["tour"], "Début du tour : +[1] or maximum, et un commentaire désobligeant.", ""],
	"x_decouv1": ["Fouineur", 1, 2, 1, 3, ["cri"], "Une fois posé : choisissez un serviteur de niveau 1 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv2": ["Pisteur", 2, 2, 2, 3, ["cri"], "Une fois posé : choisissez un serviteur de niveau 2 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv3": ["Cartographe", 2, 4, 3, 3, ["cri"], "Une fois posé : choisissez un serviteur de niveau 3 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv4": ["Explorateur", 3, 5, 4, 4, ["cri"], "Une fois posé : choisissez un serviteur de niveau 4 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv5": ["Aventurière", 4, 6, 5, 5, ["cri"], "Une fois posé : choisissez un serviteur de niveau 5 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv6": ["Chasseur de Trésors", 5, 7, 6, 5, ["cri"], "Une fois posé : choisissez un serviteur de niveau 6 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"x_decouv7": ["Archéologue", 6, 9, 7, 5, ["cri"], "Une fois posé : choisissez un serviteur de niveau 7 parmi 2, il rejoint votre main. Fusionné : deux fois.", ""],
	"b_dresseuse": ["Dresseuse", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Bête au hasard à votre main, de votre niveau de taverne ou moins.", "bete"],
	"w_conjurateur": ["Conjurateur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Sorcier au hasard à votre main, de votre niveau de taverne ou moins.", "sorcier"],
	"h_sergent": ["Sergent Recruteur", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Humains au hasard à votre main, de votre niveau de taverne ou moins.", "humain"],
	"b_maitre": ["Maître des Bêtes", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Bêtes au hasard à votre main, de votre niveau de taverne ou moins.", "bete"],
	"n_semeuse": ["Semeuse", 2, 5, 4, 4, ["cri"], "Une fois posé : ajoute [2] cartes Nature au hasard à votre main, de votre niveau de taverne ou moins.", "nature"],
	"m_crypte": ["Gardien de Crypte", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Morts-vivants au hasard à votre main, de votre niveau de taverne ou moins.", "mort"],
	"k_contremaitre": ["Contremaître", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Mécas au hasard à votre main, de votre niveau de taverne ou moins.", "meca"],
	"w_convocateur": ["Mage Convocateur", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Sorciers au hasard à votre main, de votre niveau de taverne ou moins.", "sorcier"],
	"x_dragon_or": ["Dragon d'Or", 8, 12, 8, 6, ["fin"], "Fin du tour : donne à un serviteur au hasard « À sa mort : invoque [1] Loup », cumulable, pour toute la partie.", ""],
}

## Cartes dont l'effet « Une fois posé » vise un serviteur choisi. Valeur : le set visé ("" : tous).
## Fusionnées, elles gardent leur bonus mais visent 2 serviteurs.
const AIMED := {
	"h_medecin": "", "forgeron": "", "x_porte": "", "x_pretresse": "", "x_maitre_etoiles": "",
	"clone": "humain", "m_pretre": "", "k_boulon": "", "w_alchimiste": "", "m_rat": "", "heraut": "", "sp_double": "",
}

## Les Humains qui évoluent : [[nom au niveau 5, effet en plus], [nom au niveau 10, effet en plus]].
## Chaque évolution donne aussi +50 % d'ATQ et de PV.
const EVOLUTIONS := {
	"sniper": [["Tireur d'Élite", "Vise l'ennemi qui a le plus d'ATQ."], ["Fantôme", "Attaque deux fois."]],
	"swat": [["Commandant Swat", "Son Bouclier a deux charges."], ["Forteresse", "Donne un Bouclier à ses voisins au début du combat."]],
	"assassin": [["Ombre", "Ses coups ont une chance sur deux d'être doublés."], ["Maître des Ombres", "Chaque ennemi tué lui donne son bonus deux fois."]],
	"jason": [["Champion Jason", "Frappe aussi un voisin de sa cible."], ["Légende du Ring", "Assomme sa cible, qui saute sa prochaine attaque (sauf un boss)."]],
	"chope": [["Chope Dorée", "Donne {2/2} au lieu de {0/1}."], ["Tonneau Royal", "Donne {4/4} au lieu de {0/1}."]],
	"martyr": [["Martyr Béni", "Son effet « À sa mort » est doublé."], ["Saint Martyr", "Son effet « À sa mort » est triplé."]],
	"kamikaz": [["Artificier", "Frappe 2 ennemis au hasard."], ["Apocalypse", "Frappe 3 ennemis au hasard."]],
	"h_scientifique": [["Chercheuse", "Ajoute 2 sorts."], ["Prix Nobel", "Donne aussi Puissance +1/+1."]],
	"moine": [["Maître Moine", "Donne son bonus 2 fois."], ["Grand Sage", "Donne son bonus 3 fois."]],
	"paladin": [["Croisé", "Les sorts Technologie ont leur effet 2 fois de plus."], ["Champion de Lumière", "Les sorts Technologie ont leur effet 3 fois de plus."]],
	"baron": [["Parrain", "Tire 3 balles."], ["Don", "Tire 4 balles."]],
	"h_garde_nuit": [["Guetteur", "Donne aussi un bonus égal au niveau de fusion de ce serviteur."], ["Gardien de l'Aube", "Tous les 2 tours, un serviteur au hasard gagne 1 niveau de fusion."]],
	"h_veteran": [["Vétéran Décoré", "Ajoute 2 sorts."], ["Héros de Guerre", "Ajoute 3 sorts."]],
	"h_sentinelle": [["Sentinelle d'Élite", "Donne son bonus à vos 4 serviteurs les plus à gauche."], ["Rempart", "Son bonus augmente de +1/+1 à chaque déclenchement."]],
	"h_capitaine": [["Commandant", "Gagne une charge de Renaissance."], ["Maréchal", "Donne aussi à chaque serviteur un bonus égal à son niveau de fusion."]],
	"h_ingenieure": [["Ingénieure en Chef", "Donne 2 niveaux de fusion."], ["Génie Mécanique", "Donne 3 niveaux de fusion."]],
	"megastattam": [["GigaStattam", "Sans riposte, et frappe tous les ennemis une attaque sur deux."], ["StattamPrime", "Frappe tous les ennemis à chaque attaque."]],
}

## Invocations et ennemis : jamais proposés à la taverne. Même format que les serviteurs.
const TOKENS := {
	"squelette": ["Squelette", 1, 1, 1, 1, [], "Sorti de sa Tombe.", "mort"],
	"spectre": ["Spectre", 2, 2, 1, 1, [], "Serviteur de la Liche.", "mort"],
	"zombie2": ["Petit Zombie", 1, 1, 1, 1, ["rale"], "À sa mort : laisse un Rampant 1/1.", "mort"],
	"zombie3": ["Rampant", 1, 1, 1, 1, [], "Il rampe. C'est tout.", "mort"],
	"m_destrier": ["Destrier", 4, 4, 1, 1, ["renaissance"], "Le cheval du Cavalier Sans Tête.", "mort"],
	"b_loup": ["Loup", 2, 2, 1, 1, [], "Appelé par la meute : il attaque dès son arrivée.", "bete"],
	"b_louveteau": ["Louveteau", 1, 1, 1, 1, [], "Le petit de la Louve.", "bete"],
	"b_serpenteau": ["Serpent", 3, 3, 1, 1, [], "Une des têtes du Serpent.", "bete"],
	"n_racine": ["Racine Maudite", 1, 1, 1, 1, ["provocation"], "Protège l'Arbre Maudit.", ""],
}

## Cartes spéciales, très fortes : jamais à la taverne ni tirées au hasard. Seuls le Génie, l'Aubergiste,
## le sort Spéciale et le Maître du Jeu en donnent. Même format que les serviteurs.
const SPECIALS := {
	"sp_midas": ["Roi Midas", 8, 12, 8, 3, [], "Tous les 3 ennemis qu'il tue : +[1] or maximum.", ""],
	"sp_bourreau": ["Bourreau Arcanique", 10, 10, 8, 3, [], "Tous les 3 ennemis qu'il tue : Puissance +[1]/+[1].", ""],
	"sp_ravisseur": ["Ravisseur d'Âmes", 12, 10, 8, 3, ["rale"], "À sa mort : invoque dans votre camp une copie exacte de chaque ennemi qu'il a tué pendant ce combat (sauf un boss).", ""],
	"sp_maitre": ["Maître du Jeu", 6, 10, 8, 3, ["fin"], "Fin du tour : ajoute [1] carte spéciale à votre main.", ""],
	"sp_scribe": ["Scribe des Morts", 7, 11, 8, 3, ["aura"], "Aura : toutes les 3 morts, des deux côtés, ajoute [1] sort au hasard à votre main.", ""],
	"sp_double": ["Doppelgänger", 5, 5, 8, 3, ["cri"], "Une fois posé : devient une copie exacte d'un autre serviteur de votre choix, stats et fusion comprises.", ""],
	"sp_echo": ["Écho d'Outre-Tombe", 9, 9, 8, 3, ["rale"], "À sa mort : déclenche les effets « À sa mort » des 2 serviteurs les plus à gauche qui en ont un au début du combat.", ""],
	"sp_martyr": ["Grand Sacrifié", 4, 16, 8, 3, ["provocation", "rale"], "Cible. À sa mort : un allié au hasard gagne [2] niveaux de fusion, pour toute la partie.", ""],
	"sp_peste": ["Roi des Pestes", 9, 12, 8, 3, ["aura"], "Aura : en combat, le Fléau est augmenté de [1] fois l'ATQ de votre Puissance.", "mort"],
	"sp_merlin": ["Merlin", 7, 12, 8, 3, ["aura"], "Aura : à chaque tour, vos [3] premiers sorts sont lancés une fois de plus.", ""],
}

## id: [nom, niveau, coût, cible, description, genre]. Cible : "" (aucune), "any" (un serviteur),
## un genre (un serviteur de ce genre) ou "arbre". Les sorts d'un genre ne sortent qu'avec lui.
const SPELLS := {
	# Technologie (Humains)
	"m_exhume": ["Exhumation", 3, 3, "", "Découvrez un Mort-vivant de votre niveau de taverne ou moins.", "mort"],
	"w_appel": ["Appel Arcanique", 3, 3, "", "Ajoute à votre main un Sorcier au hasard, de votre niveau de taverne ou moins.", "sorcier"],
	"h_renforts": ["Renforts", 5, 4, "", "Invoque 2 Humains au hasard de votre niveau de taverne ou moins dans vos cases vides.", "humain"],
	"b_ruee": ["Ruée Sauvage", 5, 4, "", "Invoque 2 Bêtes au hasard de votre niveau de taverne ou moins dans vos cases vides.", "bete"],
	"n_bourgeon": ["Bourgeonnement", 5, 4, "", "Invoque 2 cartes Nature au hasard de votre niveau de taverne ou moins dans vos cases vides.", "nature"],
	"m_reveil": ["Réveil des Morts", 7, 1, "", "Au début du prochain combat, invoque une copie de votre serviteur le plus à droite.", "mort"],
	"k_ligne": ["Ligne d'Assemblage", 5, 4, "", "Invoque 2 Mécas au hasard de votre niveau de taverne ou moins dans vos cases vides.", "meca"],
	"w_portail": ["Portail Arcanique", 5, 4, "", "Ajoute à votre main 2 Sorciers au hasard, de votre niveau de taverne ou moins.", "sorcier"],
	"t_lame": ["Lame Laser", 1, 1, "any", "{3/0} à un serviteur.", "humain"],
	"t_gilet": ["Gilet Pare-balles", 1, 1, "any", "{0/3} à un serviteur.", "humain"],
	"t_recrutement": ["Recrutement", 2, 2, "", "Ajoute à votre main un Humain au hasard, du niveau de votre taverne ou moins.", "humain"],
	"t_exo": ["Exosquelette", 3, 2, "any", "+1 niveau de fusion à un serviteur.", "humain"],
	"t_drone": ["Drone de Soutien", 4, 3, "", "{2/2} à tous vos serviteurs.", "humain"],
	"t_clonage": ["Clonage", 5, 6, "humain", "Ajoute à votre main une copie neuve d'un Humain posé, pendant 3 tours de suite.", "humain"],
	"t_super": ["Super-Soldat", 5, 4, "any", "{6/6} et Bouclier à un serviteur.", "humain"],
	"t_omega": ["Protocole Oméga", 6, 5, "", "{3/3} à tous vos serviteurs, et +1/+1 de plus tous les 5 sorts Technologie lancés dans la partie.", "humain"],
	# Bêtes
	"b_os": ["Os à Ronger", 3, 3, "any", "Ajoute à votre main un serviteur au hasard du même set que le serviteur choisi.", "bete"],
	"b_traque": ["Traque", 2, 1, "any", "Donne une charge de Renaissance à un serviteur, seulement pour le prochain combat.", "bete"],
	"b_oeuf": ["Œuf Mystérieux", 2, 2, "", "Ajoute à votre main une Bête au hasard, du niveau de votre taverne ou moins.", "bete"],
	"b_instinct": ["Instinct de Meute", 3, 2, "any", "{2/2} à un serviteur, et +1/+1 de plus tous les 4 alliés morts dans la partie.", "bete"],
	"b_rage": ["Rage Sauvage", 4, 3, "", "Puissance +3/+3.", "bete"],
	"b_sang": ["Lien du Sang", 4, 3, "any", "+1/+1 à un serviteur pour chaque Bête morte au dernier combat, plus la Puissance.", "bete"],
	"b_cri_chef": ["Cri du Chef", 5, 4, "", "Au prochain combat, la première Bête qui meurt compte comme deux morts.", "bete"],
	"b_jungle": ["Appel de la Jungle", 6, 6, "", "La Loi de la meute donne +1/+1 de plus, pour toute la partie.", "bete"],
	# Nature
	"n_engrais": ["Engrais", 1, 1, "", "Forêt {1/1}.", "nature"],
	"n_graine_s": ["Graine", 2, 3, "", "Ajoute 2 Arbres à votre main dans 2 tours.", "nature"],
	"s_botanique": ["Botanique", 1, 3, "", "Ajoute un Arbre à votre main.", "nature"],
	"n_rosee": ["Rosée", 2, 1, "", "Forêt {0/2}.", "nature"],
	"n_seve": ["Sève Ancienne", 3, 2, "", "Ajoute à votre main une carte Nature au hasard, de votre niveau de taverne ou moins.", "nature"],
	"n_pousse": ["Pousse Sauvage", 4, 4, "", "Au prochain combat, chaque allié qui meurt a une chance sur deux de vous donner une carte Nature.", "nature"],
	"n_pluies": ["Saison des Pluies", 5, 4, "", "Forêt +1/+1 pour chaque carte Nature posée pendant ce tour.", "nature"],
	"n_reboise": ["Reboisement", 6, 4, "", "Remplit vos cases vides avec des Arbres.", "nature"],
	# Morts-vivants
	"m_offrande": ["Offrande", 1, 2, "any", "Donne Renaissance à un serviteur, pour toute la partie.", "mort"],
	"m_profanation": ["Profanation", 2, 2, "", "Au prochain combat : Fléau +1 toutes les 3 morts, des deux côtés.", "mort"],
	"m_fosse": ["Fosse Commune", 2, 3, "", "Ajoute 3 sorts au hasard à votre main dans 2 tours.", "mort"],
	"m_souffle": ["Dernier Souffle", 3, 2, "any", "Au prochain combat, le serviteur choisi déclenche son effet « À sa mort » une fois de plus.", "mort"],
	"m_linceul": ["Linceul", 4, 3, "", "Donne Renaissance à 1 de vos serviteurs au hasard, pour toute la partie.", "mort"],
	"m_rituel": ["Rituel Noir", 5, 4, "", "Au prochain combat : Fléau +1 toutes les 3 morts d'alliés.", "mort"],
	"m_festin": ["Festin des Vers", 5, 4, "", "Ajoute à votre main vos 2 derniers Morts-vivants morts au combat.", "mort"],
	"m_nuit": ["Nuit Éternelle", 6, 5, "mort", "Donne Renaissance à un Mort-vivant, qui en gagne aussi une charge à chaque niveau de fusion.", "mort"],
	# Mécas
	"k_huile": ["Huile de Moteur", 1, 1, "any", "Ajoute à votre main un serviteur au hasard du même set que le serviteur choisi.", "meca"],
	"k_piece": ["Pièce Détachée", 1, 3, "any", "Donne Bouclier à un serviteur, pour toute la partie.", "meca"],
	"k_plan": ["Plan de Montage", 2, 2, "", "Ajoute à votre main un Méca au hasard, du niveau de votre taverne ou moins.", "meca"],
	"k_blindage": ["Blindage", 3, 3, "any", "Donne Cible et Bouclier à un serviteur, pour toute la partie.", "meca"],
	"k_court": ["Court-Circuit", 4, 3, "any", "Au prochain combat, un serviteur déclenche son effet « À sa mort » 2 fois de plus.", "meca"],
	"k_chaine": ["Chaîne de Production", 5, 4, "", "{4/4} à tous vos serviteurs, 2 fois.", "meca"],
	"k_surcharge": ["Surcharge", 5, 4, "", "{3/3} à tous vos serviteurs, 3 fois.", "meca"],
	"k_reacteur_s": ["Réacteur", 6, 10, "", "Remplit votre main de Mécas au hasard.", "meca"],
	# Sorciers
	"w_etincelle": ["Étincelle", 1, 1, "any", "{2/2} à un serviteur.", "sorcier"],
	"w_inversion": ["Inversion", 2, 1, "any", "Renvoie un serviteur dans votre main.", "sorcier"],
	"w_pacte": ["Pacte Arcanique", 3, 2, "any", "{4/4} à un serviteur.", "sorcier"],
	"w_echo": ["Écho", 3, 2, "", "Le prochain sort que vous lancez a son effet une fois de plus.", "sorcier"],
	"w_pluie": ["Pluie d'Étoiles", 4, 3, "", "{2/2} à tous vos serviteurs.", "sorcier"],
	"w_transmut": ["Transmutation", 4, 2, "", "Au prochain combat, une copie exacte de votre premier serviteur mort est invoquée.", "sorcier"],
	"w_sacrifice": ["Sacrifice", 6, 3, "any", "Détruit un serviteur et donne son ATQ et ses PV à votre Sorcier le plus fort.", "sorcier"],
	"w_rituel": ["Grand Rituel", 7, 2, "", "Puissance +2/+2.", "sorcier"],
	# Neutres
	"s_canard": ["Canard", 1, 1, "", "+2 or.", ""],
	"s_benediction": ["Bénédiction", 1, 1, "any", "{1/1} à un serviteur.", ""],
	"s_fortification": ["Fortification", 2, 2, "any", "{3/3} et Cible à un serviteur.", ""],
	"s_nain": ["Nain", 2, 5, "", "+1 or maximum, pour toute la partie.", ""],
	"s_buff_vie": ["Sérum de Vie", 2, 2, "", "Puissance +1 PV.", ""],
	"s_buff_degats": ["Sérum de Rage", 2, 2, "", "Puissance +1 ATQ.", ""],
	"x_provoc": ["Cible", 2, 1, "any", "Donne Cible et {0/2} à un serviteur.", ""],
	"s_frappe": ["Frappe Divine", 3, 3, "any", "{5/5} à un serviteur.", ""],
	"s_pluie_or": ["Pluie d'Or", 6, 10, "", "+3 or maximum.", ""],
	"s_bouclier": ["Gemme de Mana", 3, 2, "any", "Donne Bouclier à un serviteur, pour toute la partie.", ""],
	"x_ordre": ["Ordre de Tir", 3, 3, "", "Puissance +2/+2.", ""],
	"s_grimoire": ["Grimoire", 4, 3, "", "Ajoute 3 sorts de niveau 1 à 3 à votre main.", ""],
	"s_buff_double": ["Sérum Double", 4, 4, "", "Puissance +3/+3.", ""],
	"s_metamorphose": ["Métamorphose", 4, 2, "any", "Change un serviteur posé ou à vendre en un autre d'un niveau supérieur (8 au maximum). Il garde ses bonus.", ""],
	"s_resurrection": ["Résurrection", 5, 4, "any", "Donne Renaissance à un serviteur, pour toute la partie.", ""],
	"s_imprimante": ["Imprimante", 5, 4, "any", "Ajoute à votre main une copie neuve d'un serviteur.", ""],
	"s_fusion": ["Fusion", 6, 3, "any", "+1 niveau de fusion à un serviteur.", ""],
	"s_sabbat": ["Sabbat", 7, 0, "", "La taverne se remplit de sorts à 1 or.", ""],
	"s_speciale": ["Spéciale", 7, 5, "", "Ajoute une carte spéciale à votre main.", ""],
	"s_temple": ["Temple", 7, 10, "", "Débloque la taverne de niveau 8 et ses créatures légendaires. Rare.", ""],
}

const KEYWORDS := {
	"cri": ["Une fois posé", "Se déclenche quand vous posez la carte sur le plateau."],
	"rale": ["À sa mort", "Se déclenche quand le serviteur meurt au combat."],
	"tour": ["Début du tour", "Se déclenche à chaque retour à la taverne."],
	"fin": ["Fin du tour", "Se déclenche quand vous lancez le combat."],
	"combat": ["Début du combat", "Se déclenche avant la première attaque."],
	"provocation": ["Cible", "Les ennemis doivent attaquer ce serviteur en premier."],
	"bouclier": ["Bouclier", "Annule les dégâts du premier coup reçu. Chaque charge annule un coup."],
	"renaissance": ["Renaissance", "Revient à la vie avec 1 PV. Chaque charge sert une fois par combat (2 charges au maximum, sans limite pour les Morts-vivants)."],
	"distance": ["Distance", "Attaque sans subir de riposte."],
	"vente": ["Vente", "Se déclenche quand vous vendez la carte."],
	"aura": ["Aura", "Actif tant que la carte est sur le plateau."],
}

## Cartes qui en créent d'autres : jamais tirées par une autre carte, sinon les chaînes ne
## finiraient jamais.
const MAKERS := ["h_recruteur", "n_druide_lune", "b_hyene", "n_fee", "m_fossoyeur", "k_assembleur", "w_invocatrice",
	"grimoire", "w_familier", "w_erudit", "x_medium", "x_urne", "x_colporteur", "x_menestrel",
	"photocopieuse", "x_collectionneuse", "h_veteran", "h_scientifique", "n_marais", "m_banshee",
	"n_mere", "reroll1", "reroll2", "reroll3", "reroll4", "reroll5", "reroll6", "reroll7", "reroll8",
	"genie", "t_recrutement", "b_oeuf", "k_plan", "s_grimoire", "b_dresseuse", "w_conjurateur",
	"h_sergent", "b_maitre", "n_semeuse", "m_crypte", "k_contremaitre", "w_convocateur", "m_exhume",
	"w_appel", "h_renforts", "b_ruee", "n_bourgeon", "k_ligne", "w_portail", "s_imprimante",
	"t_clonage", "s_sabbat", "m_rat", "m_croque", "m_goule", "b_berger", "b_chef", "k_turbine",
	"aigle", "x_mineur", "k_reacteur", "heraut", "x_mecene", "x_aubergiste", "m_faucheuse", "b_os",
	"k_huile", "k_reacteur_s", "m_fosse", "s_speciale"]


static func is_spell(id: String) -> bool:
	return SPELLS.has(id)


static func exists(id: String) -> bool:
	return MINIONS.has(id) or SPECIALS.has(id) or TOKENS.has(id) or SPELLS.has(id) or Bosses.LIST.has(id)


static func row(id: String) -> Array:
	if MINIONS.has(id):
		return MINIONS[id]
	if SPECIALS.has(id):
		return SPECIALS[id]
	if TOKENS.has(id):
		return TOKENS[id]
	if Bosses.LIST.has(id):
		return Bosses.row(id)
	return SPELLS[id]


static func card_name(id: String) -> String:
	return row(id)[0]


## Nom d'un serviteur à son niveau de fusion : certains Humains évoluent aux niveaux 5 et 10.
static func title_at(id: String, stars: int) -> String:
	if EVOLUTIONS.has(id) and stars >= 5:
		return EVOLUTIONS[id][1 if stars >= 10 else 0][0]
	return card_name(id)


static func tier(id: String) -> int:
	return row(id)[1] if is_spell(id) else row(id)[3]


static func cost(id: String) -> int:
	return row(id)[2] if is_spell(id) else row(id)[4]


static func genre(id: String) -> String:
	if is_spell(id):
		return SPELLS[id][5]
	var r := row(id)
	return r[7] if r.size() > 7 else ""


## Cible d'un sort : "", "any", un genre ou "arbre".
static func target_kind(id: String) -> String:
	return SPELLS[id][3] if is_spell(id) else ""


static func needs_target(id: String) -> bool:
	return target_kind(id) != ""


static func tags(id: String) -> Array:
	return [] if is_spell(id) else row(id)[5]


static func is_token(id: String) -> bool:
	return TOKENS.has(id) or Bosses.LIST.has(id)


static var _art := {}


## Cartes qui empruntent l'image d'une autre.
const ART_ALIAS := {"b_loup": "loup_garou", "sp_midas": "gobelin", "sp_bourreau": "boucher", "sp_ravisseur": "mort",
	"sp_maitre": "photocopieuse", "sp_scribe": "necromancien", "sp_double": "cameleon", "sp_echo": "liche",
	"sp_martyr": "martyr", "sp_peste": "m_faucheuse", "sp_merlin": "poseidon"}

static func art(id: String) -> Texture2D:
	# Un boss emprunte l'image d'une carte, sauf s'il a la sienne.
	if Bosses.LIST.has(id) and not ResourceLoader.exists("res://assets/cards/%s.webp" % id):
		id = Bosses.LIST[id]["art"]
	if ART_ALIAS.has(id) and not ResourceLoader.exists("res://assets/cards/%s.webp" % id):
		id = ART_ALIAS[id]
	if not _art.has(id):
		var path := "res://assets/cards/%s.webp" % id
		_art[id] = load(path) if ResourceLoader.exists(path) else load("res://assets/cards/reroll1.webp")
	return _art[id]


## Serviteurs vendus à la taverne. `sets` : genres autorisés (vide : tous). `neutral` : avec les neutres.
static func minions(min_tier: int, max_tier: int, sets: Array = [], neutral := true) -> Array[String]:
	var out: Array[String] = []
	for id: String in MINIONS:
		var g := genre(id)
		var t: int = MINIONS[id][3]
		if t >= min_tier and t <= max_tier and ((g == "" and neutral) or (g != "" and (sets.is_empty() or g in sets))):
			out.append(id)
	return out


## Cartes spéciales possibles avec ces sets : le Roi des Pestes demande les Morts-vivants.
static func specials(sets: Array = []) -> Array:
	return SPECIALS.keys().filter(func(id: String) -> bool: return genre(id) == "" or sets.is_empty() or genre(id) in sets)


static func spells(max_tier: int, sets: Array = []) -> Array[String]:
	var out: Array[String] = []
	for id: String in SPELLS:
		var g: String = SPELLS[id][5]
		if SPELLS[id][1] <= max_tier and (g == "" or sets.is_empty() or g in sets):
			out.append(id)
	return out


## Bonus de stats tel qu'il sera écrit : « +2/+3 », « +2 ATQ » ou « +3 PV ».
static func stat_text(a: int, h: int) -> String:
	if a > 0 and h > 0:
		return "+%s/+%s" % [UiKit.short(a), UiKit.short(h)]
	if a > 0:
		return "+%s ATQ" % UiKit.short(a)
	return "+%s PV" % UiKit.short(maxi(0, h))


## Description avec les vrais nombres : niveau de fusion et Puissance. Sans arguments : la forme de base.
## Multiplicateur d'un niveau de fusion : chaque niveau ajoute un pas, plus grand pour les cartes
## chères. Pas = 0,3 + 0,14 × niveau de taverne : au niveau 10, une carte de taverne 1 fait ×5,
## une de taverne 3 ×8, une de taverne 6 ×12. Les effets qui reviennent chaque tour (Fin du tour,
## Début du tour, auras) ou qui créent des cartes avancent à demi-pas. Les effets « Une fois posé »
## sont doublés à la première fusion et ne montent plus ensuite.
static func mult(stars: int, id := "") -> int:
	var s := clampi(stars, 1, 10)
	if id == "" or not exists(id):
		return s
	if AIMED.has(id):
		return 1
	if "cri" in tags(id):
		return mini(s, 2)
	var step := 0.3 + 0.14 * tier(id)
	if is_steady(id):
		step *= 0.5
	return ceili(1.0 + (s - 1) * step - 0.001)


## Nombre de cibles d'un effet « Une fois posé » ciblé.
static func targets(stars: int) -> int:
	return 2 if stars >= 2 else 1


## Compteur d'une carte qui se déclenche toutes les X fois : [où elle en est, X], ou (0, 0).
## tally : compteurs de la partie (voir CombatSim.tally), avec l'or dépensé et les Technologies.
static func progress(c: CardInst, tally: Dictionary) -> Vector2i:
	var n := 0
	var every := 0
	match c.id:
		"main":
			n = int(tally.get("mains", 0))
			every = 10
		"vlad":
			n = int(tally.get("summons", 0))
			every = 5
		"m_faucheuse":
			n = int(tally.get("allies", 0))
			every = 5
		"x_ange":
			n = int(tally.get("allies", 0))
			every = 3
		"b_instinct":
			n = int(tally.get("allies", 0))
			every = 4
		"gobelin":
			n = c.memo
			every = 20
		"sp_scribe":
			n = int(tally.get("allies", 0)) + int(tally.get("foes", 0))
			every = 3
		"x_veilleur", "sp_midas", "sp_bourreau":
			n = c.memo
			every = 3
		"h_garde_nuit":
			n = c.memo
			every = 2 if c.stars >= 10 else 0
		"thor":
			n = int(tally.get("spent", 0))
			every = 5
		"t_omega":
			n = int(tally.get("tech", 0))
			every = 5
	return Vector2i(n % every, every) if every > 0 else Vector2i.ZERO


## Nombre d'unités d'un effet (<2> dans les textes) : +1 tous les 3 niveaux de fusion.
static func count(base: int, stars: int) -> int:
	return base + (clampi(stars, 1, 10) - 1) / 3


## Effets qui reviennent souvent sans en avoir le mot-clé.
const STEADY := ["thor", "necromancien", "vampire", "main", "loup_garou", "x_ange", "clown", "sp_midas", "sp_martyr"]
static var _steady := {}

## Effet qui revient à chaque tour ou qui crée des cartes : sa fusion monte plus doucement.
static func is_steady(id: String) -> bool:
	if not _steady.has(id):
		var t: Array = tags(id)
		var txt: String = row(id)[4] if is_spell(id) else row(id)[6]
		_steady[id] = id in STEADY or "fin" in t or "tour" in t or "aura" in t \
			or txt.contains("ajoute [") or txt.contains("Puissance +[")
	return _steady[id]


## L'Arbre est le seul serviteur dont les copies ne fusionnent pas : il faut en poser beaucoup.
static func can_fuse(id: String) -> bool:
	return id != "arbre"


## Part de la Forêt que reçoit un Arbre selon sa fusion : 1 jusqu'au niveau 4, 2 jusqu'au 8, 3 ensuite.
## Plus douce que mult() : la Forêt grandit déjà toute la partie.
static func tree_mult(stars: int) -> int:
	return ceili(mini(stars, 10) / 4.0)


## Les cartes qui profitent de la Forêt.
static func is_tree(id: String) -> bool:
	return id in ["arbre", "geant_glace", "vague", "chene"]


static func describe(id: String, stars := 1, power_atk := 0, power_hp := 0, evolutions := true) -> String:
	var s: String = row(id)[4] if is_spell(id) else row(id)[6]
	if EVOLUTIONS.has(id) and evolutions:
		for i in 2:
			s += "\n" + evolution(id, i)
	return fill(s, stars, power_atk, power_hp, id)


## Texte d'une évolution (0 : niveau 5, 1 : niveau 10), nombres non remplacés.
static func evolution(id: String, i: int) -> String:
	var e: Array = EVOLUTIONS[id][i]
	return "Niveau %d, %s : %s" % [5 if i == 0 else 10, e[0], e[1]]


## Maximum du nombre [n] d'une carte. Le texte et l'effet le lisent tous les deux ici (voir amount).
const CAPS := {"sapin": 4, "n_ecureuil": 3, "sylvain": 6, "dieu_nature": 3, "m_croque": 3, "demon": 3, "aigle": 3, "bombe": 30,
	"k_mine": 3, "w_sorciere": 3, "w_archimage": 3, "x_roi_voleurs": 3,
	"baron": 100, "dragon": 100, "dino": 100, "mecagodzilla": 100, "k_titan": 100}
## Maximum du nombre d'unités <n>.
const COUNT_CAPS := {"m_cavalier": 3}
## Pluriels irréguliers ou de plusieurs mots, après un nombre.
const PLURALS := {"autre Corbeau": "autres Corbeaux", "autre Feu Follet": "autres Feux Follets", "carte spéciale": "cartes spéciales",
	"Mort-vivant": "Morts-vivants"}
const COUNTED := ["Arbre", "Bête", "Humain", "Méca", "Sorcier", "Loup", "Squelette", "sort", "serviteur", "allié", "souhait", "carte", "copie", "charge", "Destrier"]


## Valeur de [base] pour ce niveau de fusion, plafonnée.
static func amount(id: String, base: int, stars: int) -> int:
	return mini(base * mult(stars, id), CAPS.get(id, 1 << 50))


## Nombre d'unités <base> pour ce niveau de fusion, plafonné.
static func units(id: String, base: int, stars: int) -> int:
	return mini(count(base, stars), COUNT_CAPS.get(id, 1 << 50))


## Met au pluriel le mot qui suit un nombre.
static func _plural(s: String, n: int) -> String:
	if n < 2:
		return s
	for w: String in PLURALS:
		if s.begins_with(w) and not s.begins_with(w + "s"):
			return PLURALS[w] + s.substr(w.length())
	for w: String in COUNTED:
		if s.begins_with(w) and (s.length() == w.length() or s[w.length()] in " .,»"):
			return w + "s" + s.substr(w.length())
	return s


## Remplace {a/h} et [n] par les vrais nombres selon les étoiles et la Puissance.
static func fill(s: String, stars := 1, power_atk := 0, power_hp := 0, id := "") -> String:
	for m in RegEx.create_from_string("\\{(\\d+)/(\\d+)\\}").search_all(s):
		var a := int(m.get_string(1)) * mult(stars, id) + power_atk
		var h := int(m.get_string(2)) * mult(stars, id) + power_hp
		s = s.replace(m.get_string(), stat_text(a, h))
	for pair: Array in [["\\[(\\d+)\\]", amount, CAPS], ["<(\\d+)>", units, COUNT_CAPS]]:
		var re := RegEx.create_from_string(pair[0])
		var m := re.search(s)
		while m:
			var n: int = pair[1].call(id, int(m.get_string(1)), stars)
			var rest := _plural(s.substr(m.get_end() + 1), n)
			var gap := s.substr(m.get_end(), 1)
			if n == pair[2].get(id, 0):
				# Limite atteinte : on le dit au lieu de répéter le nombre.
				rest = RegEx.create_from_string("\\(\\d+( %)? au maximum").sub(rest, "(le maximum")
			s = s.substr(0, m.get_start()) + str(n) + gap + rest
			m = re.search(s)
	return s
