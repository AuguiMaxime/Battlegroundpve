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
	"martyr": ["Martyr", 4, 3, 3, 3, ["rale"], "À sa mort : {1/1} à vos autres serviteurs.", "humain"],
	"h_veteran": ["Vétéran", 4, 4, 3, 3, ["rale"], "À sa mort : ajoute [1] sort Technologie à votre main.", "humain"],
	"h_sentinelle": ["Sentinelle", 3, 5, 3, 3, ["fin"], "Fin du tour : {1/1} à vos 2 Humains les plus à gauche.", "humain"],
	"h_garde_nuit": ["Garde de Nuit", 2, 3, 2, 3, ["fin"], "Fin du tour : {1/1} à votre Humain qui a le plus haut niveau de fusion.", "humain"],
	"h_capitaine": ["Capitaine", 5, 6, 5, 4, ["fin"], "Fin du tour : {2/2} à vos serviteurs de niveau de fusion 2 ou plus.", "humain"],
	"kamikaz": ["Kamikaz", 7, 3, 4, 3, ["rale"], "À sa mort : inflige [1] fois son ATQ à un ennemi au hasard.", "humain"],
	"jason": ["Jason", 6, 7, 4, 4, [], "Gagne {2/2} chaque fois que vous lancez un sort Technologie.", "humain"],
	"h_scientifique": ["Scientifique", 3, 6, 4, 4, ["tour"], "Début du tour : ajoute [1] sort Technologie à votre main (2 au maximum).", "humain"],
	"h_general": ["Général", 5, 6, 5, 4, ["cri"], "Une fois posé : {2/2} à tous vos autres serviteurs.", "humain"],
	"clone": ["Clone", 5, 5, 5, 4, ["cri"], "Une fois posé : devient une copie d'un autre Humain posé de votre choix, en gardant les stats du Clone.", "humain"],
	"moine": ["Moine", 5, 11, 5, 4, ["fin"], "Fin du tour : {1/1} à tous vos serviteurs.", "humain"],
	"megastattam": ["MégaStattam", 11, 10, 6, 5, [], "Chaque fusion que vous faites donne {3/3} à tous vos serviteurs.", "humain"],
	"h_ingenieure": ["Ingénieure", 6, 8, 6, 5, ["fin"], "Fin du tour : {1/1} à vos serviteurs pour chaque sort Technologie lancé ce tour.", "humain"],
	"paladin": ["Paladin", 10, 14, 7, 5, ["bouclier", "aura"], "Aura : vos sorts Technologie ont leur effet une fois de plus.", "humain"],
	"baron": ["Baron", 13, 11, 8, 5, ["distance"], "Tire 2 balles sur des ennemis au hasard, sans riposte ([50] % de son ATQ chacune).", "humain"],

	# --- Bêtes : faibles seules, elles grandissent quand les autres meurent ---
	"chat": ["Chat", 1, 1, 1, 3, ["renaissance", "rale"], "À sa mort : {1/0} à vos autres serviteurs.", "bete"],
	"croco": ["Croco", 2, 2, 1, 3, [], "Gagne {1/1} chaque fois qu'une autre de vos Bêtes meurt.", "bete"],
	"b_corbeau": ["Corbeau", 2, 1, 1, 3, ["cri"], "Une fois posé : {1/1} à un autre serviteur de votre choix. Fusionné : 2 cibles.", "bete"],
	"porkipic": ["Porkipic", 1, 6, 2, 3, [], "Chaque fois qu'il est frappé : {1/1} à vos serviteurs.", "bete"],
	"b_louve": ["Louve", 2, 2, 2, 3, ["rale"], "À sa mort : invoque <2> Louveteaux [1]/[1].", "bete"],
	"b_hyene": ["Hyène", 3, 2, 2, 3, ["rale"], "À sa mort : ajoute [1] Bête avec « À sa mort » au hasard à votre main.", "bete"],
	"lion": ["Lion", 3, 3, 3, 3, ["combat"], "Début du combat : ses voisins Bêtes gagnent {2/2}.", "bete"],
	"cameleon": ["Caméléon", 1, 5, 3, 3, ["combat"], "Début du combat : devient une copie de votre serviteur le plus à gauche, en gardant les stats du Caméléon.", "bete"],
	"ours": ["Ours", 2, 4, 3, 3, ["rale"], "À sa mort : invoque <2> Chats avec {1/1}.", "bete"],
	"b_chef": ["Chef de Meute", 3, 4, 3, 3, ["fin"], "Fin du tour : {1/1} à vos serviteurs qui ont un effet « À sa mort ».", "bete"],
	"b_berger": ["Berger", 2, 4, 2, 3, ["fin"], "Fin du tour : {1/1} à vos 2 Bêtes les plus à droite.", "bete"],
	"b_hurleur": ["Hurleur", 5, 5, 5, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs pour chaque Bête morte au dernier combat (5 au maximum).", "bete"],
	"gorille": ["Gorille", 3, 9, 4, 4, ["rale"], "À sa mort : {3/0} à tous vos serviteurs.", "bete"],
	"rhyno": ["Rhyno", 4, 5, 4, 4, ["combat"], "Début du combat : charge l'ennemi d'en face et lui inflige [1] fois son ATQ. Chaque ennemi qu'il tue lui donne {2/2}, puis 1 de plus à chaque fois.", "bete"],
	"b_sanglier": ["Sanglier", 4, 4, 4, 4, ["cri"], "Une fois posé : {2/2} à tous vos autres serviteurs.", "bete"],
	"trex": ["T-Rex", 5, 5, 5, 4, [], "Vise l'ennemi qui a le moins de PV. Chaque ennemi tué lui donne {2/2}, puis 1 de plus à chaque fois.", "bete"],
	"loup_garou": ["Loup-Garou", 4, 5, 5, 4, [], "Chaque fois qu'une de vos Bêtes meurt, tous vos serviteurs gagnent {1/0}, et lui {1/1} de plus.", "bete"],
	"b_serpent": ["Serpent à Deux Têtes", 4, 6, 5, 4, ["rale"], "À sa mort : invoque <2> Serpents [3]/[3].", "bete"],
	"ours_alpha": ["Ours Alpha", 4, 8, 6, 5, ["cri", "rale"], "Une fois posé et à sa mort : ajoute [1] Bête au hasard à votre main.", "bete"],
	"phenix": ["Phénix", 5, 5, 6, 5, ["renaissance"], "Quand il renaît, réanime aussi vos [1] dernières Bêtes mortes avec la moitié de leurs PV.", "bete"],
	"b_mammouth": ["Mammouth", 6, 9, 6, 5, ["rale"], "À sa mort : {3/3} à tous vos serviteurs.", "bete"],
	"leviathan": ["Léviathan", 7, 9, 7, 6, [], "Chaque fois qu'il tue sa cible, gagne {3/3} et attaque une nouvelle fois.", "bete"],
	"dragon": ["Dragon", 8, 10, 8, 6, [], "Son souffle inflige [50] % de son ATQ aux ennemis à côté de sa cible. Gagne {2/2} par Bête morte.", "bete"],

	# --- Nature : tout fait grandir la Forêt, c'est-à-dire tous vos Arbres ---
	"arbre": ["Arbre", 1, 1, 1, 3, [], "Profite de tous les bonus de Forêt (multipliés par [1]). Chaque Arbre posé ou invoqué en combat donne Forêt +1/+1.", "nature"],
	"champi": ["Champi", 1, 2, 1, 3, ["cri"], "Une fois posé : Forêt {1/1}.", "nature"],
	"nuage": ["Nuage", 1, 3, 1, 3, ["vente"], "Vente : Forêt {1/1}.", "nature"],
	"n_graine": ["Graine Volante", 1, 1, 1, 3, ["rale"], "À sa mort : Forêt {1/0}.", "nature"],
	"bonzai": ["Bonzaï", 1, 4, 2, 3, ["tour"], "Début du tour : Forêt {1/1}.", "nature"],
	"sapin": ["Sapin", 2, 3, 2, 3, ["rale"], "À sa mort : invoque [1] Arbre (4 au maximum).", "nature"],
	"n_fee": ["Fée des Bois", 2, 2, 2, 3, ["cri"], "Une fois posé : ajoute [1] carte Nature avec « Une fois posé » au hasard à votre main.", "nature"],
	"chamane": ["Chamane", 2, 4, 3, 3, ["cri"], "Une fois posé : ajoute [1] Arbre à votre main.", "nature"],
	"golem": ["Golem", 2, 7, 3, 3, ["tour"], "Début du tour : donne Renaissance à [1] allié au hasard.", "nature"],
	"n_ecureuil": ["Écureuil", 3, 2, 3, 3, ["rale"], "À sa mort : ajoute [1] Arbre à votre main (3 au maximum).", "nature"],
	"n_jardinier": ["Jardinier", 2, 5, 3, 3, ["fin"], "Fin du tour : Forêt {1/1} pour chaque Arbre posé (3 au maximum).", "nature"],
	"n_goutte": ["Goutte de Rosée", 1, 3, 1, 3, ["fin"], "Fin du tour : Forêt {1/0}.", "nature"],
	"n_druide_lune": ["Druide de Lune", 4, 6, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"sylvain": ["Sylvain", 3, 5, 4, 4, ["rale"], "À sa mort : invoque [2] Arbres (6 au maximum).", "nature"],
	"vague": ["Raz-de-marée", 3, 6, 4, 4, [], "Chaque fois qu'il tue un ennemi : Forêt {1/1}.", "nature"],
	"n_dryade": ["Dryade", 3, 6, 4, 4, ["cri"], "Une fois posé : Forêt {2/2}.", "nature"],
	"chene": ["Vieux Chêne", 3, 10, 5, 4, [], "Après chacune de ses attaques, soigne 2 alliés de [1] fois son ATQ.", "nature"],
	"geant_glace": ["Géant de Glace", 3, 14, 5, 4, [], "Profite des bonus de Forêt comme un Arbre. Gèle l'ennemi qu'il frappe, qui saute sa prochaine attaque (sauf un boss).", "nature"],
	"n_marais": ["Esprit du Marais", 4, 6, 5, 4, ["rale"], "À sa mort : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"n_mere": ["Mère Forêt", 5, 9, 6, 5, ["aura"], "Aura : les cartes Nature coûtent [1] or de moins à la taverne.", "nature"],
	"n_cerf": ["Cerf Ancien", 6, 8, 6, 5, ["rale"], "À sa mort : Forêt {3/3}.", "nature"],
	"dieu_nature": ["Dieu Nature", 6, 10, 7, 6, ["aura", "rale"], "Aura : les bonus de Forêt sont donnés [1] fois de plus (3 au maximum). À sa mort : invoque 3 Arbres.", "nature"],
	"n_yggdrasil": ["Yggdrasil", 5, 15, 8, 6, ["combat"], "Début du combat : gagne [4] fois les stats d'un Arbre, Forêt comprise.", "nature"],

	# --- Morts-vivants : peu de PV, beaucoup d'effets « À sa mort », et le Fléau ---
	"tombe": ["Tombe", 0, 3, 1, 3, ["rale"], "À sa mort : invoque un Squelette [1]/[1].", "mort"],
	"main": ["Main Maudite", 2, 1, 1, 3, ["rale"], "À sa mort : Fléau +[1].", "mort"],
	"m_rat": ["Rat Pestiféré", 1, 2, 1, 3, ["cri"], "Une fois posé : Fléau +[1].", "mort"],
	"box": ["Boîte à Clown", 1, 2, 2, 3, ["rale"], "À sa mort : libère un Clown [2]/[2].", "mort"],
	"zombie": ["Zombie", 2, 2, 2, 3, ["renaissance", "rale"], "À sa mort : invoque un Petit Zombie [1]/[1].", "mort"],
	"m_fossoyeur": ["Fossoyeur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Mort-vivant avec « À sa mort » au hasard à votre main.", "mort"],
	"clown": ["Clown", 3, 2, 3, 3, ["rale"], "À sa mort : [2] dégâts à tous les ennemis.", "mort"],
	"croque": ["Croque-mitaine", 3, 3, 3, 3, [], "Gagne {1/0} chaque fois qu'un autre de vos Morts-vivants meurt.", "mort"],
	"m_goule": ["Goule", 3, 3, 3, 3, ["fin"], "Fin du tour : Fléau +[1] si un de vos Morts-vivants est mort au dernier combat.", "mort"],
	"m_croque": ["Croque-mort", 2, 2, 2, 3, ["fin"], "Fin du tour : Fléau +[1] si vous avez 4 Morts-vivants posés ou plus.", "mort"],
	"m_glas": ["Sonneur de Glas", 5, 4, 5, 4, ["fin"], "Fin du tour : {0/1} à vos serviteurs pour chaque point de Fléau (10 au maximum).", "mort"],
	"liche": ["Liche", 3, 3, 4, 4, ["rale"], "À sa mort : invoque <2> Spectres [2]/[2].", "mort"],
	"boucher": ["Le Boucher", 5, 3, 4, 4, ["rale"], "À sa mort : inflige [1] fois son ATQ à un ennemi au hasard.", "mort"],
	"m_pretre": ["Prêtre Noir", 3, 4, 4, 4, ["cri"], "Une fois posé : donne Renaissance à un autre serviteur de votre choix, pour toute la partie. Fusionné : 2 cibles.", "mort"],
	"demon": ["Démon", 6, 3, 5, 4, ["rale"], "À sa mort : Fléau +[2].", "mort"],
	"vampire": ["Vampire", 5, 4, 5, 4, [], "Chaque fois qu'un de vos Morts-vivants revient à la vie : Fléau +[1].", "mort"],
	"m_banshee": ["Banshee", 4, 3, 5, 4, ["rale"], "À sa mort : ajoute [1] Mort-vivant au hasard à votre main.", "mort"],
	"necromancien": ["Nécromancien", 4, 5, 6, 5, [], "En combat, réanime avec 1 PV vos [1] premiers Morts-vivants tombés.", "mort"],
	"m_cavalier": ["Cavalier Sans Tête", 6, 4, 6, 5, ["rale"], "À sa mort : invoque un Destrier [4]/[4] avec Renaissance.", "mort"],
	"vlad": ["Vlad", 8, 6, 7, 6, ["renaissance", "rale"], "À sa mort : Fléau +[1] tous les 3 Morts-vivants morts pendant ce combat.", "mort"],
	"m_faucheuse": ["La Faucheuse", 10, 2, 8, 6, ["rale"], "À sa mort : Fléau +[2], et réanime vos autres Morts-vivants tombés avec 1 PV, une fois par combat.", "mort"],

	# --- Mécas : la classe équilibrée ---
	"robot": ["Robot", 2, 2, 1, 3, ["bouclier"], "Bouclier. Quand il le perd, gagne {1/1}.", "meca"],
	"aigle": ["Aigle Méca", 3, 2, 1, 3, ["distance"], "Attaque sans riposte et inflige [3] dégâts de plus.", "meca"],
	"k_boulon": ["Boulon", 2, 2, 1, 3, ["cri"], "Une fois posé : {1/1} à un autre serviteur de votre choix. Fusionné : 2 cibles.", "meca"],
	"bombe": ["Bombe", 1, 2, 2, 3, ["rale"], "À sa mort : [3] dégâts à tous les ennemis.", "meca"],
	"dogmeca": ["Dogméca", 3, 3, 2, 3, ["rale"], "À sa mort : invoque un Robot [2]/[2] avec Bouclier.", "meca"],
	"k_assembleur": ["Assembleur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Méca avec « À sa mort » au hasard à votre main.", "meca"],
	"demolisseur": ["Démolisseur", 4, 5, 3, 3, ["combat"], "Début du combat : donne un Bouclier et {1/1} à ses voisins.", "meca"],
	"k_drone": ["Drone Réparateur", 2, 5, 3, 3, ["rale"], "À sa mort : {2/2} à un autre Méca au hasard, qu'il soigne de [1] fois son ATQ.", "meca"],
	"k_mine": ["Mine", 1, 4, 3, 3, ["rale"], "À sa mort : inflige [6] dégâts à l'ennemi le plus fort.", "meca"],
	"dino": ["Dino Méca", 7, 9, 4, 4, [], "Son souffle inflige [30] % de son ATQ aux voisins de sa cible.", "meca"],
	"k_usine": ["Usine", 2, 7, 4, 4, ["fin"], "Fin du tour : {1/1} à tous vos serviteurs.", "meca"],
	"k_grue": ["Grue", 4, 5, 4, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs qui ont un Bouclier.", "meca"],
	"k_soudeur": ["Soudeur", 2, 4, 2, 3, ["fin"], "Fin du tour : donne un Bouclier à [1] Méca au hasard qui n'en a pas.", "meca"],
	"k_turbine": ["Turbine", 6, 6, 5, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs pour chaque Méca posé (5 au maximum).", "meca"],
	"alien": ["Alien", 5, 8, 5, 4, [], "Chaque fois qu'un de vos Mécas perd son Bouclier, un de vos serviteurs au hasard gagne {2/2}.", "meca"],
	"mecagodzilla": ["Mécagodzilla", 6, 9, 5, 4, [], "Inflige [10] % de son ATQ à tous les autres ennemis à chaque attaque.", "meca"],
	"k_tank": ["Tank", 5, 8, 5, 4, ["rale"], "À sa mort : invoque <2> Robots [3]/[3] avec Bouclier.", "meca"],
	"mecafeu": ["Méca Brasier", 8, 10, 6, 5, ["bouclier"], "Bouclier. Gagne {3/3} chaque fois qu'un de vos Mécas perd son Bouclier.", "meca"],
	"k_reacteur": ["Réacteur Vivant", 5, 9, 6, 5, ["cri"], "Une fois posé : Bouclier et {2/2} à tous vos autres serviteurs.", "meca"],
	"mecaange": ["MécaAnge", 7, 12, 7, 6, ["bouclier", "renaissance"], "Après son attaque, donne un Bouclier et {2/2} à votre Méca le plus blessé.", "meca"],
	"k_titan": ["Titan Oméga", 10, 14, 8, 6, ["combat"], "Début du combat : gagne [10] % de l'ATQ et des PV de vos autres serviteurs.", "meca"],

	# --- Sorciers : rien en combat, tout pour les stats, les sorts et l'or ---
	"feu_follet": ["Feu Follet", 1, 2, 1, 3, ["cri"], "Une fois posé : {1/1} à vos autres serviteurs.", "sorcier"],
	"w_apprentie": ["Apprentie", 1, 3, 1, 3, [], "Gagne {0/1} chaque fois que vous lancez un sort.", "sorcier"],
	"w_familier": ["Familier", 2, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", "sorcier"],
	"grimoire": ["Grimoire Vivant", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] sort à votre main.", "sorcier"],
	"naga": ["Naga", 2, 4, 2, 3, [], "Gagne {1/1} chaque fois que vous lancez un sort.", "sorcier"],
	"w_alchimiste": ["Alchimiste", 2, 5, 3, 3, ["cri"], "Une fois posé : échange l'ATQ et les PV d'un autre serviteur de votre choix, puis lui donne {3/3}. Fusionné : 2 cibles.", "sorcier"],
	"ifrit": ["Ifrit", 4, 3, 3, 3, ["vente"], "Vente : donne son ATQ et ses PV, plus {3/3}, à votre meilleur serviteur.", "sorcier"],
	"w_invocatrice": ["Invocatrice", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] Sorcier avec « Une fois posé » au hasard à votre main.", "sorcier"],
	"genie": ["Génie", 2, 5, 4, 5, ["cri"], "Une fois posé : choisissez [1] souhait (or, or maximum, stats ou carte).", "sorcier"],
	"w_sorciere": ["Sorcière", 3, 5, 4, 4, [], "Chaque fois que vous relancez l'étal : {1/1} à un serviteur au hasard.", "sorcier"],
	"w_temps": ["Mage du Temps", 3, 5, 4, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs pour chaque or qu'il vous reste (5 au maximum).", "sorcier"],
	"w_astrologue": ["Astrologue", 2, 3, 2, 3, ["fin"], "Fin du tour : Puissance +[1]/+0 si vous avez lancé un sort ce tour.", "sorcier"],
	"w_sablier": ["Sablier Enchanté", 4, 6, 4, 4, ["fin"], "Fin du tour : {1/1} à vos serviteurs pour chaque sort dans votre main (5 au maximum).", "sorcier"],
	"thor": ["Thor", 4, 8, 5, 4, [], "Tous les 5 or dépensés : {1/1} à tous vos serviteurs.", "sorcier"],
	"w_enchanteresse": ["Enchanteresse", 4, 7, 5, 4, ["cri"], "Une fois posé : {3/3} à tous vos autres serviteurs.", "sorcier"],
	"poseidon": ["Poséidon", 5, 9, 6, 5, [], "Chaque sort lancé donne {1/1} à tous vos serviteurs.", "sorcier"],
	"w_erudit": ["Fantôme Érudit", 5, 6, 6, 5, ["rale"], "À sa mort : ajoute [2] sorts au hasard à votre main.", "sorcier"],
	"zeus": ["Zeus", 7, 10, 7, 6, ["tour"], "Début du tour : {2/2} à tous vos serviteurs, et +1/+1 de plus par sort lancé au tour d'avant.", "sorcier"],
	"w_archimage": ["Archimage", 8, 12, 8, 6, ["aura"], "Aura : vos sorts qui donnent des stats ont leur effet [1] fois de plus (3 au maximum).", "sorcier"],

	# --- Neutres : économie, stats, cartes en plus, Puissance et soutien ---
	"reroll1": ["Reroll I", 1, 1, 1, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 1 à votre main.", ""],
	"marchande": ["Marchande", 1, 2, 1, 3, ["cri"], "Une fois posé : +[3] or.", ""],
	"x_mineur": ["Mineur", 2, 2, 1, 3, ["rale"], "À sa mort : +[1] or au prochain tour.", ""],
	"reroll2": ["Reroll II", 2, 2, 2, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 2 à votre main.", ""],
	"heraut": ["Héraut", 2, 3, 2, 3, ["cri"], "Une fois posé : {1/1} à tous vos autres alliés.", ""],
	"x_banquier": ["Banquier", 1, 4, 2, 3, ["vente"], "Vente : +[5] or au prochain tour.", ""],
	"x_porte": ["Porte-Étendard", 2, 4, 2, 3, ["cri"], "Une fois posé : donne Cible et {0/2} à un autre serviteur de votre choix. Fusionné : 2 cibles.", ""],
	"x_maitre_armes": ["Maître d'Armes", 3, 2, 2, 3, ["cri"], "Une fois posé : Puissance +[1] ATQ.", ""],
	"x_herboriste": ["Herboriste", 1, 5, 2, 3, ["cri"], "Une fois posé : Puissance +[1] PV.", ""],
	"x_crieur": ["Crieur Public", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] carte avec « Une fois posé » au hasard à votre main.", ""],
	"x_tirelire": ["Tirelire", 0, 4, 2, 3, ["vente"], "Vente : rend [1] or de plus par tour passé sur le plateau.", ""],
	"x_colporteur": ["Colporteur", 2, 2, 2, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", ""],
	"reroll3": ["Reroll III", 3, 3, 3, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 3 à votre main.", ""],
	"gobelin": ["Gobelin", 2, 4, 3, 3, ["tour"], "Début du tour : +[1] or.", ""],
	"x_eclaireur": ["Éclaireur", 3, 3, 3, 3, ["cri"], "Une fois posé : un autre serviteur de votre choix gagne {2/0} et vise désormais l'ennemi qui a le moins de PV. Fusionné : 2 cibles.", ""],
	"x_medium": ["Médium", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_contrebandier": ["Contrebandier", 3, 3, 3, 3, ["tour"], "Début du tour : [1] relance gratuite.", ""],
	"x_aubergiste": ["Aubergiste", 2, 5, 3, 3, ["fin"], "Fin du tour : +[1] or au prochain tour, et {1/1} à un allié au hasard.", ""],
	"x_veilleur": ["Veilleur", 2, 3, 2, 3, ["fin"], "Fin du tour : {1/1} à votre serviteur le plus à droite.", ""],
	"x_tavernier": ["Tavernier", 3, 4, 4, 3, ["fin"], "Fin du tour : +[1] relance gratuite au prochain tour.", ""],
	"reroll4": ["Reroll IV", 4, 4, 4, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 4 à votre main.", ""],
	"x_horloger": ["Horloger", 2, 5, 4, 4, ["aura"], "Aura : vos effets de Fin du tour se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_pretresse": ["Prêtresse", 2, 6, 4, 4, ["cri"], "Une fois posé : donne Renaissance pour toute la partie, et {0/2}, à un autre serviteur de votre choix. Fusionné : 2 cibles.", ""],
	"x_grand_maitre": ["Grand Maître", 4, 4, 4, 4, ["cri"], "Une fois posé : Puissance +[1]/+[1].", ""],
	"x_urne": ["Urne Funéraire", 1, 6, 4, 4, ["rale"], "À sa mort : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_investisseur": ["Investisseur", 3, 4, 4, 5, ["cri"], "Une fois posé : +[1] or maximum, pour toute la partie.", ""],
	"photocopieuse": ["Photocopieuse", 1, 4, 4, 5, ["cri"], "Une fois posé : ajoute [1] carte avec « Une fois posé » au hasard à votre main.", ""],
	"reroll5": ["Reroll V", 5, 5, 5, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 5 à votre main.", ""],
	"brann": ["Brann", 2, 4, 5, 4, ["aura"], "Aura : vos effets « Une fois posé » se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_maitre_etoiles": ["Maître des Étoiles", 3, 5, 5, 5, ["cri"], "Une fois posé : un autre serviteur de votre choix gagne 1 niveau de fusion et {3/3}. Fusionné : 2 cibles.", ""],
	"x_collectionneuse": ["Collectionneuse", 3, 6, 5, 4, ["cri"], "Une fois posé : ajoute [1] serviteur d'un niveau au-dessus de votre taverne à votre main.", ""],
	"x_menestrel": ["Ménestrel", 4, 4, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte avec « Une fois posé » au hasard à votre main.", ""],
	"reroll6": ["Reroll VI", 6, 6, 6, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 6 à votre main.", ""],
	"titus": ["Titus", 5, 7, 6, 5, ["aura"], "Aura : vos effets « À sa mort » se déclenchent 2 fois. Fusionné : 3 fois, le maximum.", ""],
	"x_ange": ["Ange Gardien", 5, 8, 6, 5, ["vente"], "Vente : donne Renaissance pour toute la partie, et {4/4}, à votre serviteur le plus à gauche.", ""],
	"x_oracle": ["Oracle", 3, 9, 6, 5, ["tour"], "Début du tour : Puissance +[1]/+0.", ""],
	"x_roi_voleurs": ["Roi des Voleurs", 4, 7, 6, 5, ["aura"], "Aura : vos ventes rapportent +[1] or.", ""],
	"reroll7": ["Reroll VII", 7, 7, 7, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 7 à votre main.", ""],
	"x_tresorier": ["Trésorier Royal", 4, 10, 7, 5, ["fin"], "Fin du tour : +[1] or maximum.", ""],
	"x_mecene": ["Mécène", 5, 9, 7, 5, ["fin"], "Fin du tour : Puissance +[1]/+[1] si vous avez dépensé tout votre or.", ""],
	"reroll8": ["Reroll VIII", 8, 8, 8, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 8 à votre main.", ""],
	"l": ["L", 3, 8, 8, 3, ["tour"], "Début du tour : +[2] or, et un commentaire désobligeant.", ""],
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
	"x_dragon_or": ["Dragon d'Or", 8, 12, 8, 6, ["fin"], "Fin du tour : +[3] or au prochain tour, et {2/2} à tous vos alliés.", ""],
}

## Cartes dont l'effet « Une fois posé » vise un serviteur choisi. Valeur : le set visé ("" : tous).
## Fusionnées, elles gardent leur bonus mais visent 2 serviteurs.
const AIMED := {
	"h_medecin": "", "forgeron": "", "b_corbeau": "", "x_porte": "", "x_eclaireur": "",
	"x_pretresse": "", "x_maitre_etoiles": "", "clone": "humain", "m_pretre": "",
	"k_boulon": "", "w_alchimiste": "",
}

## Les Humains qui évoluent : [[nom au niveau 5, effet en plus], [nom au niveau 10, effet en plus]].
## Chaque évolution donne aussi +50 % d'ATQ et de PV.
const EVOLUTIONS := {
	"sniper": [["Tireur d'Élite", "Vise l'ennemi qui a le plus d'ATQ."], ["Fantôme", "Attaque deux fois."]],
	"swat": [["Commandant Swat", "Son Bouclier a deux charges."], ["Forteresse", "Donne un Bouclier à ses voisins au début du combat."]],
	"assassin": [["Ombre", "Ses coups ont une chance sur deux d'être doublés."], ["Maître des Ombres", "Chaque ennemi tué lui donne son bonus deux fois."]],
	"jason": [["Champion Jason", "Frappe aussi un voisin de sa cible."], ["Légende du Ring", "Assomme sa cible, qui saute sa prochaine attaque (sauf un boss)."]],
	"chope": [["Chope Dorée", "Donne {2/2} au lieu de {0/1}."], ["Tonneau Royal", "Donne {4/4} au lieu de {0/1}."]],
	"martyr": [["Martyr Béni", "Son effet « À sa mort » donne aussi +1 or maximum."], ["Saint Martyr", "Son effet « À sa mort » donne aussi Puissance +1/+1."]],
	"kamikaz": [["Artificier", "Frappe 2 ennemis au hasard."], ["Apocalypse", "Frappe 3 ennemis au hasard."]],
	"h_scientifique": [["Chercheuse", "À sa mort : ajoute aussi un sort Technologie à votre main."], ["Prix Nobel", "Fin du tour : ajoute aussi un sort Technologie à votre main."]],
	"moine": [["Maître Moine", "Son bonus est doublé."], ["Grand Sage", "Son bonus est triplé."]],
	"paladin": [["Croisé", "Les sorts Technologie ont leur effet 2 fois de plus."], ["Champion de Lumière", "Les sorts Technologie ont leur effet 3 fois de plus."]],
	"baron": [["Parrain", "Tire 3 balles."], ["Don", "Tire 4 balles."]],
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

## id: [nom, niveau, coût, cible, description, genre]. Cible : "" (aucune), "any" (un serviteur),
## un genre (un serviteur de ce genre) ou "arbre". Les sorts d'un genre ne sortent qu'avec lui.
const SPELLS := {
	# Technologie (Humains)
	"m_exhume": ["Exhumation", 3, 3, "", "Ajoute à votre main un Mort-vivant au hasard, de votre niveau de taverne ou moins.", "mort"],
	"w_appel": ["Appel Arcanique", 3, 3, "", "Ajoute à votre main un Sorcier au hasard, de votre niveau de taverne ou moins.", "sorcier"],
	"h_renforts": ["Renforts", 5, 4, "", "Invoque 2 Humains au hasard de votre niveau de taverne ou moins dans vos cases vides.", "humain"],
	"b_ruee": ["Ruée Sauvage", 5, 4, "", "Invoque 2 Bêtes au hasard de votre niveau de taverne ou moins dans vos cases vides.", "bete"],
	"n_bourgeon": ["Bourgeonnement", 5, 4, "", "Invoque 2 cartes Nature au hasard de votre niveau de taverne ou moins dans vos cases vides.", "nature"],
	"m_reveil": ["Réveil des Morts", 5, 4, "", "Invoque 2 Morts-vivants au hasard de votre niveau de taverne ou moins dans vos cases vides.", "mort"],
	"k_ligne": ["Ligne d'Assemblage", 5, 4, "", "Invoque 2 Mécas au hasard de votre niveau de taverne ou moins dans vos cases vides.", "meca"],
	"w_portail": ["Portail Arcanique", 5, 4, "", "Invoque 2 Sorciers au hasard de votre niveau de taverne ou moins dans vos cases vides.", "sorcier"],
	"t_lame": ["Lame Laser", 1, 1, "any", "{3/0} à un serviteur.", "humain"],
	"t_gilet": ["Gilet Pare-balles", 1, 1, "any", "{0/3} à un serviteur.", "humain"],
	"t_recrutement": ["Recrutement", 2, 2, "", "Ajoute à votre main un Humain au hasard, du niveau de votre taverne ou moins.", "humain"],
	"t_exo": ["Exosquelette", 3, 2, "any", "{4/4} à un serviteur.", "humain"],
	"t_drone": ["Drone de Soutien", 4, 3, "", "{2/2} à tous vos serviteurs.", "humain"],
	"t_clonage": ["Clonage", 5, 4, "humain", "Ajoute à votre main une copie neuve d'un Humain posé.", "humain"],
	"t_super": ["Super-Soldat", 5, 4, "any", "{6/6} et Bouclier à un serviteur.", "humain"],
	"t_omega": ["Protocole Oméga", 6, 5, "", "{3/3} à tous vos serviteurs, et +1/+1 de plus tous les 5 sorts Technologie lancés dans la partie.", "humain"],
	# Bêtes
	"b_os": ["Os à Ronger", 1, 1, "any", "{2/2} à un serviteur.", "bete"],
	"b_traque": ["Traque", 2, 1, "any", "{2/0} à un serviteur, qui vise désormais l'ennemi qui a le moins de PV.", "bete"],
	"b_oeuf": ["Œuf Mystérieux", 2, 2, "", "Ajoute à votre main une Bête au hasard, du niveau de votre taverne ou moins.", "bete"],
	"b_instinct": ["Instinct de Meute", 3, 2, "any", "{2/2} à un serviteur, et +1/+1 de plus par autre Bête posée.", "bete"],
	"b_rage": ["Rage Sauvage", 4, 3, "", "{2/2} à tous vos serviteurs.", "bete"],
	"b_sang": ["Lien du Sang", 4, 3, "any", "+1/+1 à un serviteur pour chaque Bête morte au dernier combat, plus la Puissance.", "bete"],
	"b_cri_chef": ["Cri du Chef", 5, 4, "", "Au prochain combat, la première Bête qui meurt compte comme deux morts.", "bete"],
	"b_jungle": ["Appel de la Jungle", 6, 5, "", "Au prochain combat, la Loi de la meute donne +2/+2 au lieu de +1/+1.", "bete"],
	# Nature
	"n_engrais": ["Engrais", 1, 1, "", "Forêt {1/1}.", "nature"],
	"n_graine_s": ["Graine", 1, 1, "", "Ajoute 2 Arbres à votre main dans 2 tours.", "nature"],
	"s_botanique": ["Botanique", 2, 2, "", "Ajoute un Arbre à votre main.", "nature"],
	"n_rosee": ["Rosée", 2, 1, "", "Forêt {0/2}.", "nature"],
	"n_seve": ["Sève Ancienne", 3, 2, "", "Ajoute à votre main une carte Nature au hasard, de votre niveau de taverne ou moins.", "nature"],
	"n_pousse": ["Pousse Sauvage", 4, 3, "", "Au prochain combat, chaque allié qui meurt a une chance sur deux de vous donner une carte Nature.", "nature"],
	"n_pluies": ["Saison des Pluies", 5, 4, "", "Forêt +1/+1 pour chaque carte Nature posée pendant ce tour.", "nature"],
	"n_reboise": ["Reboisement", 6, 4, "", "Remplit vos cases vides avec des Arbres.", "nature"],
	# Morts-vivants
	"m_offrande": ["Offrande", 1, 1, "mort", "Détruit un de vos Morts-vivants : Fléau +1 et +2 or.", "mort"],
	"m_profanation": ["Profanation", 2, 2, "", "Fléau +1.", "mort"],
	"m_fosse": ["Fosse Commune", 2, 2, "", "Ajoute 2 Squelettes à votre main.", "mort"],
	"m_souffle": ["Dernier Souffle", 3, 2, "any", "Au prochain combat, le serviteur choisi déclenche son effet « À sa mort » une fois de plus.", "mort"],
	"m_linceul": ["Linceul", 4, 3, "", "Donne Renaissance à 1 de vos serviteurs au hasard, pour toute la partie.", "mort"],
	"m_rituel": ["Rituel Noir", 5, 4, "", "Au prochain combat : Fléau +1 tous les 3 Morts-vivants morts.", "mort"],
	"m_festin": ["Festin des Vers", 5, 4, "", "Ajoute à votre main vos 2 derniers Morts-vivants morts au combat.", "mort"],
	"m_nuit": ["Nuit Éternelle", 6, 5, "", "Fléau +5.", "mort"],
	# Mécas
	"k_huile": ["Huile de Moteur", 1, 1, "any", "{2/2} à un serviteur.", "meca"],
	"k_piece": ["Pièce Détachée", 1, 1, "", "{1/1} à 2 de vos serviteurs au hasard.", "meca"],
	"k_plan": ["Plan de Montage", 2, 2, "", "Ajoute à votre main un Méca au hasard, du niveau de votre taverne ou moins.", "meca"],
	"k_blindage": ["Blindage", 3, 2, "any", "{0/3} et Bouclier à un serviteur.", "meca"],
	"k_court": ["Court-Circuit", 4, 3, "any", "Au prochain combat, un serviteur déclenche son effet « À sa mort » 2 fois de plus.", "meca"],
	"k_chaine": ["Chaîne de Production", 5, 4, "meca", "Ajoute à votre main 2 copies neuves d'un Méca de niveau 1 à 3.", "meca"],
	"k_surcharge": ["Surcharge", 5, 4, "", "{3/3} à tous vos serviteurs.", "meca"],
	"k_reacteur_s": ["Réacteur", 6, 5, "", "{3/3} et Bouclier à tous vos serviteurs.", "meca"],
	# Sorciers
	"w_etincelle": ["Étincelle", 1, 1, "any", "{2/2} à un serviteur.", "sorcier"],
	"w_inversion": ["Inversion", 2, 1, "any", "Échange l'ATQ et les PV d'un serviteur.", "sorcier"],
	"w_pacte": ["Pacte Arcanique", 3, 2, "any", "{4/4} à un serviteur.", "sorcier"],
	"w_echo": ["Écho", 3, 2, "", "Le prochain sort que vous lancez a son effet une fois de plus.", "sorcier"],
	"w_pluie": ["Pluie d'Étoiles", 4, 3, "", "{2/2} à tous vos serviteurs.", "sorcier"],
	"w_transmut": ["Transmutation", 4, 2, "", "+1 or par Sorcier posé.", "sorcier"],
	"w_sacrifice": ["Sacrifice", 5, 3, "any", "Détruit un serviteur et donne son ATQ et ses PV à votre Sorcier le plus fort.", "sorcier"],
	"w_rituel": ["Grand Rituel", 6, 5, "", "{5/5} à tous vos serviteurs.", "sorcier"],
	# Neutres
	"s_canard": ["Canard", 1, 1, "", "+2 or.", ""],
	"s_benediction": ["Bénédiction", 1, 1, "any", "{1/1} à un serviteur.", ""],
	"s_fortification": ["Fortification", 2, 2, "any", "{3/3} à un serviteur.", ""],
	"s_nain": ["Nain", 2, 3, "", "+1 or maximum, pour toute la partie.", ""],
	"s_buff_vie": ["Sérum de Vie", 2, 2, "", "Puissance +1 PV.", ""],
	"s_buff_degats": ["Sérum de Rage", 2, 2, "", "Puissance +1 ATQ.", ""],
	"x_provoc": ["Cible", 2, 1, "any", "Donne Cible et {0/2} à un serviteur.", ""],
	"s_frappe": ["Frappe Divine", 3, 3, "any", "{5/5} à un serviteur.", ""],
	"s_pluie_or": ["Pluie d'Or", 6, 10, "", "+3 or maximum.", ""],
	"s_bouclier": ["Gemme de Mana", 3, 2, "any", "Donne Bouclier à un serviteur, pour toute la partie.", ""],
	"x_ordre": ["Ordre de Tir", 3, 1, "any", "Un serviteur vise désormais l'ennemi qui a le plus d'ATQ.", ""],
	"s_grimoire": ["Grimoire", 4, 3, "", "Ajoute 3 sorts de niveau 1 à 3 à votre main.", ""],
	"s_buff_double": ["Sérum Double", 4, 3, "", "Puissance +1/+1.", ""],
	"s_metamorphose": ["Métamorphose", 4, 2, "any", "Change un serviteur en un autre d'un niveau supérieur. Il garde ses bonus.", ""],
	"s_resurrection": ["Résurrection", 5, 4, "any", "Donne Renaissance à un serviteur, pour toute la partie.", ""],
	"s_imprimante": ["Imprimante", 5, 4, "any", "Ajoute à votre main une copie neuve d'un serviteur.", ""],
	"s_fusion": ["Fusion", 6, 7, "any", "+1 niveau de fusion à un serviteur.", ""],
	"s_sabbat": ["Sabbat", 7, 3, "", "La taverne se remplit de sorts à 1 or.", ""],
	"s_temple": ["Temple", 7, 10, "", "Débloque la taverne de niveau 8 et ses créatures légendaires. Rare.", ""],
}

const KEYWORDS := {
	"cri": ["Une fois posé", "Se déclenche quand vous posez la carte sur le plateau."],
	"rale": ["À sa mort", "Se déclenche quand le serviteur meurt au combat."],
	"tour": ["Début du tour", "Se déclenche à chaque retour à la taverne."],
	"fin": ["Fin du tour", "Se déclenche quand vous lancez le combat."],
	"combat": ["Début du combat", "Se déclenche avant la première attaque."],
	"provocation": ["Cible", "Les ennemis doivent attaquer ce serviteur en premier."],
	"bouclier": ["Bouclier", "Annule les dégâts du premier coup reçu."],
	"renaissance": ["Renaissance", "Revient à la vie une fois par combat, avec 1 PV."],
	"distance": ["Distance", "Attaque sans subir de riposte."],
	"vente": ["Vente", "Se déclenche quand vous vendez la carte."],
	"aura": ["Aura", "Actif tant que la carte est sur le plateau."],
}

## Cartes qui en créent d'autres : jamais tirées par une autre carte, sinon les chaînes ne
## finiraient jamais.
const MAKERS := ["h_recruteur", "n_druide_lune", "b_hyene", "n_fee", "m_fossoyeur", "k_assembleur", "w_invocatrice", "grimoire",
	"w_familier", "w_erudit", "x_crieur", "x_medium", "x_urne", "x_colporteur", "x_menestrel", "photocopieuse",
	"x_collectionneuse", "h_veteran", "h_scientifique", "n_marais", "m_banshee", "chamane", "n_ecureuil", "n_mere",
	"reroll1", "reroll2", "reroll3", "reroll4", "reroll5", "reroll6", "reroll7", "reroll8", "genie",
	"t_recrutement", "b_oeuf", "k_plan", "s_grimoire", "b_dresseuse", "w_conjurateur", "h_sergent", "b_maitre", "n_semeuse", "m_crypte", "k_contremaitre", "w_convocateur", "m_exhume", "w_appel", "h_renforts", "b_ruee", "n_bourgeon", "m_reveil", "k_ligne", "w_portail",
	 "s_imprimante", "t_clonage", "k_chaine", "s_sabbat"]


static func is_spell(id: String) -> bool:
	return SPELLS.has(id)


static func exists(id: String) -> bool:
	return MINIONS.has(id) or TOKENS.has(id) or SPELLS.has(id) or Bosses.LIST.has(id)


static func row(id: String) -> Array:
	if MINIONS.has(id):
		return MINIONS[id]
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
const ART_ALIAS := {"b_loup": "loup_garou"}

static func art(id: String) -> Texture2D:
	# Un boss emprunte l'image d'une carte, sauf s'il a la sienne.
	if Bosses.LIST.has(id) and not ResourceLoader.exists("res://assets/cards/%s.webp" % id):
		id = Bosses.LIST[id]["art"]
	id = ART_ALIAS.get(id, id)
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


## Nombre d'unités d'un effet (<2> dans les textes) : +1 tous les 3 niveaux de fusion.
static func count(base: int, stars: int) -> int:
	return base + (clampi(stars, 1, 10) - 1) / 3


## Effets qui reviennent souvent sans en avoir le mot-clé.
const STEADY := ["thor", "necromancien", "vampire", "main"]
static var _steady := {}

## Effet qui revient à chaque tour ou qui crée des cartes : sa fusion monte plus doucement.
static func is_steady(id: String) -> bool:
	if not _steady.has(id):
		var t: Array = tags(id)
		var txt: String = row(id)[4] if is_spell(id) else row(id)[6]
		_steady[id] = id in STEADY or "fin" in t or "tour" in t or "aura" in t \
			or txt.contains("ajoute [") or txt.contains("Puissance +[")
	return _steady[id]


## Part de la Forêt que reçoit un Arbre selon sa fusion : 1 jusqu'au niveau 4, 2 jusqu'au 8, 3 ensuite.
## Plus douce que mult() : la Forêt grandit déjà toute la partie.
static func tree_mult(stars: int) -> int:
	return ceili(mini(stars, 10) / 4.0)


## L'Arbre et le Géant de Glace profitent de la Forêt.
static func is_tree(id: String) -> bool:
	return id == "arbre" or id == "geant_glace"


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


## Remplace {a/h} et [n] par les vrais nombres selon les étoiles et la Puissance.
static func fill(s: String, stars := 1, power_atk := 0, power_hp := 0, id := "") -> String:
	for m in RegEx.create_from_string("\\{(\\d+)/(\\d+)\\}").search_all(s):
		var a := int(m.get_string(1)) * mult(stars, id) + power_atk
		var h := int(m.get_string(2)) * mult(stars, id) + power_hp
		s = s.replace(m.get_string(), stat_text(a, h))
	for m in RegEx.create_from_string("\\[(\\d+)\\]").search_all(s):
		s = s.replace(m.get_string(), str(int(m.get_string(1)) * mult(stars, id)))
	for m in RegEx.create_from_string("<(\\d+)>").search_all(s):
		s = s.replace(m.get_string(), str(count(int(m.get_string(1)), stars)))
	return s
