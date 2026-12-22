class_name Cards
extends RefCounted
## Toutes les cartes du jeu. Dans les descriptions :
##   [n]   est multiplié par le niveau de fusion de la carte ;
##   {a/h} est un bonus de stats : multiplié par le niveau de fusion, puis augmenté de la Puissance.
## Les effets de combat sont dans core/combat_sim.gd, ceux de la taverne dans autoload/game.gd.
## Après un changement ici, régénérer cartes.txt (tools/export_cartes.gd).

## Genres : humain, bete, nature, mort, meca, sorcier. "" = neutre.
## id: [nom, ATQ, PV, niveau, coût, mots-clés, description, genre]
## Règle des PV de base : 1 pour « À sa mort », au moins 3 pour tous les autres.
const MINIONS := {
	# --- Humains : de bonnes unités, les sorts Technologie et le niveau de fusion ---
	"sniper": ["Sniper", 5, 4, 1, 3, ["distance"], "Attaque sans subir de riposte.", "humain"],
	"chope": ["La Chope", 3, 5, 1, 3, ["fin"], "Fin du tour : donne ‹{0/1}|{2/2}|{4/4}› à ‹2 autres serviteurs au hasard|4 autres serviteurs au hasard|tous vos autres serviteurs›.", "humain"],
	"h_medecin": ["Médecin", 3, 4, 1, 3, ["cri"], "Une fois posé : donne {1/1} ‹à un autre serviteur au hasard (2 en fusionnant)|à 2 autres serviteurs au hasard›.", "humain"],
	"forgeron": ["Forgeron", 4, 5, 2, 3, ["cri"], "Une fois posé : donne {3/0} ‹à un autre serviteur au hasard (2 en fusionnant)|à 2 autres serviteurs au hasard›.", "humain"],
	"swat": ["Swat", 4, 6, 2, 3, [], "Chaque ennemi qu'il tue : ‹25 % de chances de recevoir 1 or|50 % de chances de recevoir 2 or|vous recevez 2 or› au prochain tour.", "humain"],
	"h_recruteur": ["Recruteur", 3, 4, 2, 3, ["cri"], "Une fois posé : ajoute [1] Humain avec « Une fois posé » au hasard à votre main.", "humain"],
	"assassin": ["Assassin", 7, 4, 3, 3, [], "Attaque l'ennemi qui a le moins de PV, sans subir de riposte. Gagne +[2]/+[2] s'il le tue, sans la Puissance.", "humain"],
	"martyr": ["Martyr", 5, 1, 3, 3, ["rale"], "À sa mort : donne un Bouclier à ‹1 allié|2 alliés|3 alliés› au hasard.", "humain"],
	"h_veteran": ["Vétéran", 5, 1, 3, 3, ["rale"], "À sa mort : ajoute ‹1 sort|2 sorts|3 sorts› Technologie au hasard à votre main.", "humain"],
	"h_sentinelle": ["Sentinelle", 4, 6, 3, 3, ["fin"], "Fin du tour : donne {1/1} à vos ‹2|4|4› serviteurs les plus à gauche.", "humain"],
	"h_garde_nuit": ["Garde de Nuit", 3, 4, 2, 3, ["cri"], "Une fois posé : détruit ‹un autre serviteur de votre choix (2 en fusionnant) et donne son ATQ et ses PV|2 autres serviteurs de votre choix et donne leur ATQ et leurs PV› à un serviteur restant au hasard.", "humain"],
	"h_capitaine": ["Capitaine", 5, 1, 5, 4, ["rale"], "À sa mort : donne {2/2} à vos serviteurs qui ont fusionné au moins une fois.", "humain"],
	"kamikaz": ["Kamikaz", 7, 1, 4, 3, ["rale"], "À sa mort : inflige [1] fois son ATQ à ‹1 ennemi|2 ennemis|3 ennemis› au hasard.", "humain"],
	"jason": ["Jason", 6, 7, 6, 4, [], "Gagne {4/4} chaque fois que vous lancez un sort Technologie.", "humain"],
	"h_scientifique": ["Scientifique", 3, 6, 4, 4, ["fin"], "Fin du tour : ajoute ‹1 sort|2 sorts|2 sorts› Technologie au hasard à votre main‹||, et la Puissance gagne +1/+1›.", "humain"],
	"h_general": ["Général", 5, 6, 5, 4, ["cri"], "Une fois posé : donne {2/2} à tous vos autres serviteurs.", "humain"],
	"clone": ["Clone", 5, 5, 5, 6, ["cri"], "Une fois posé : devient une copie d'un autre Humain de votre choix, mais garde ses propres stats. Il peut fusionner avec lui.", "humain"],
	"moine": ["Moine", 5, 11, 5, 4, ["fin"], "Fin du tour : donne {1/1} à tous vos serviteurs‹|, 2 fois|, 3 fois›.", "humain"],
	"megastattam": ["MégaStattam", 11, 10, 6, 5, [], "Chaque fois que vous fusionnez des cartes : donne {3/3} à tous vos serviteurs.", "humain"],
	"h_instructeur": ["Instructeur", 4, 7, 5, 4, ["fin"], "Fin du tour : ajoute [1] sort Renforts à votre main. Renforts pose 2 Humains au hasard sur votre plateau.", "humain"],
	"h_championne": ["Championne", 7, 8, 7, 5, [], "Chaque fois qu'un autre de vos Humains gagne un niveau de fusion : gagne [1] fois l'Entraînement (jusqu'à 3 en fusionnant).", "humain"],
	"h_stratege": ["Stratège", 8, 1, 7, 6, ["rale"], "À sa mort : ajoute [1] carte spéciale à votre main (jusqu'à 3 en fusionnant).", "humain"],
	"h_ingenieure": ["Ingénieure", 6, 1, 6, 5, ["rale"], "À sa mort : un allié au hasard gagne ‹1 niveau|2 niveaux|3 niveaux› de fusion pour toute la partie.", "humain"],
	"paladin": ["Paladin", 10, 14, 7, 5, ["bouclier", "aura"], "Aura : vos sorts Technologie ont leur effet ‹une fois|2 fois|3 fois› de plus.", "humain"],
	"baron": ["Baron", 13, 11, 8, 5, ["distance"], "Tire ‹2|3|4› balles sur des ennemis au hasard, sans subir de riposte. Chaque balle inflige [50] % de son ATQ.", "humain"],

	# --- Bêtes : faibles seules, elles grandissent quand les autres meurent ---
	"chat": ["Chat", 1, 1, 1, 3, ["renaissance", "rale"], "À sa mort : donne {1/0} à vos autres serviteurs.", "bete"],
	"croco": ["Croco", 2, 4, 1, 3, [], "Gagne +[2] PV chaque fois qu'une autre de vos Bêtes meurt, sans la Puissance.", "bete"],
	"b_corbeau": ["Corbeau", 2, 3, 1, 3, ["cri"], "Une fois posé : invoque [1] autre Corbeau sur votre plateau.", "bete"],
	"porkipic": ["Porkipic", 1, 6, 2, 3, [], "Chaque fois qu'il est frappé : donne +[1]/+[1] à vos serviteurs, sans la Puissance.", "bete"],
	"b_louve": ["Louve", 2, 1, 2, 3, ["rale"], "À sa mort : invoque <2> Louveteaux [1]/[1].", "bete"],
	"b_hyene": ["Hyène", 3, 1, 2, 3, ["rale"], "À sa mort : ajoute [1] Bête avec « À sa mort » au hasard à votre main.", "bete"],
	"lion": ["Lion", 3, 3, 3, 3, ["fin"], "Fin du tour : donne Renaissance à [1] serviteur au hasard, ou une charge de plus s'ils l'ont déjà tous.", "bete"],
	"cameleon": ["Caméléon", 1, 5, 3, 3, ["combat"], "Début du combat : devient une copie de votre serviteur le plus à gauche, avec son niveau de fusion, mais garde ses propres stats. Redevient Caméléon après le combat.", "bete"],
	"ours": ["Ours", 2, 1, 3, 3, ["rale"], "À sa mort : invoque <2> Chats, qui gagnent {1/1}.", "bete"],
	"b_chef": ["Chef de Meute", 3, 4, 3, 3, ["fin"], "Fin du tour : ajoute [1] sort au hasard à votre main.", "bete"],
	"b_berger": ["Berger", 2, 4, 2, 3, ["fin"], "Fin du tour : ajoute [1] Bête au hasard à votre main.", "bete"],
	"b_hurleur": ["Hurleur", 5, 5, 5, 4, ["fin"], "Fin du tour : donne à tous vos serviteurs +[1]/+[1] pour chaque allié mort au dernier combat, puis ajoute votre Puissance une fois.", "bete"],
	"gorille": ["Gorille", 3, 1, 4, 4, ["rale"], "À sa mort : jusqu'à la fin du combat, les Bêtes que vous invoquez ont +[100] % d'ATQ et de PV.", "bete"],
	"rhyno": ["Rhyno", 4, 5, 4, 4, ["combat"], "Début du combat : charge l'ennemi d'en face et lui inflige [1] fois son ATQ. Gagne +[4]/+[4] pour son premier ennemi tué, puis +[2]/+[2] de plus à chaque nouvel ennemi tué pendant ce combat, sans la Puissance.", "bete"],
	"b_sanglier": ["Sanglier", 4, 4, 2, 4, ["cri"], "Une fois posé : donne {2/2} à vos autres serviteurs qui ont Renaissance ou « À sa mort », et {1/1} aux autres.", "bete"],
	"trex": ["T-Rex", 5, 5, 5, 4, [], "Attaque l'ennemi qui a le moins de PV. Gagne +[6]/+[6] pour son premier ennemi tué, puis +[3]/+[3] de plus à chaque nouvel ennemi tué pendant ce combat, sans la Puissance.", "bete"],
	"loup_garou": ["Loup-Garou", 4, 5, 5, 4, [], "Chaque fois qu'un allié meurt : donne +[1]/+[1] à tous vos serviteurs, sans la Puissance. Tous les 3 alliés morts, ce bonus augmente de +[1]/+[1] jusqu'à la fin du combat.", "bete"],
	"b_serpent": ["Serpent à Deux Têtes", 4, 1, 5, 4, ["rale"], "À sa mort : invoque <2> Serpents [3]/[3].", "bete"],
	"ours_alpha": ["Ours Alpha", 4, 1, 6, 5, ["cri", "rale"], "Une fois posé et à sa mort : ajoute [1] Bête au hasard à votre main.", "bete"],
	"phenix": ["Phénix", 5, 5, 7, 5, ["renaissance"], "Quand il renaît : réanime aussi ‹votre dernière Bête morte|vos [1] dernières Bêtes mortes›, avec la moitié des PV.", "bete"],
	"b_mammouth": ["Mammouth", 6, 1, 6, 5, ["rale"], "À sa mort : donne +[3]/+[3] à tous vos serviteurs, sans la Puissance. À chaque déclenchement, ce bonus augmente de +[1]/+[1] pour toute la partie.", "bete"],
	"leviathan": ["Léviathan", 7, 9, 7, 6, [], "Chaque fois qu'il tue l'ennemi attaqué : gagne +[9]/+[9], sans la Puissance, et attaque encore.", "bete"],
	"b_matriarche": ["Matriarche", 5, 1, 5, 4, ["rale"], "À sa mort : donne {2/2} à tous vos serviteurs, puis invoque <1> Loup [4]/[4].", "bete"],
	"b_fenrir": ["Fenrir", 6, 7, 6, 5, [], "En combat, chaque fois qu'un allié ou un ennemi meurt : gagne +[1]/+[1], sans la Puissance. Tous les 5 morts, ce bonus augmente de +[1]/+[1] jusqu'à la fin du combat.", "bete"],
	"b_hydre": ["Hydre", 6, 9, 7, 6, [], "Attaque deux fois. Après chacune de ses attaques : gagne +[6]/+[6], sans la Puissance.", "bete"],
	"dragon": ["Dragon", 8, 10, 8, 6, [], "Inflige aussi [50] % de son ATQ aux voisins de l'ennemi attaqué. Gagne +[4]/+[4] chaque fois qu'une de vos Bêtes meurt, sans la Puissance.", "bete"],

	# --- Nature : tout fait grandir la Forêt, c'est-à-dire tous vos Arbres ---
	"arbre": ["Arbre", 1, 3, 1, 3, [], "Reçoit tous les bonus de Forêt. Chaque Arbre posé, ou invoqué en combat, donne +1/+1 à la Forêt. Les Arbres ne fusionnent pas : posez-en le plus possible.", "nature"],
	"champi": ["Champi", 3, 3, 1, 3, ["cri"], "Une fois posé : la Forêt gagne {1/1}.", "nature"],
	"nuage": ["Nuage", 3, 4, 1, 3, ["vente"], "Vente : la Forêt gagne {1/1}.", "nature"],
	"n_graine": ["Graine Volante", 2, 1, 1, 3, ["rale"], "À sa mort : la Forêt gagne {1/0}.", "nature"],
	"bonzai": ["Bonzaï", 3, 5, 2, 3, ["fin"], "Fin du tour : la Forêt gagne {1/1}.", "nature"],
	"sapin": ["Sapin", 3, 1, 2, 3, ["rale"], "À sa mort : invoque [1] Arbre (jusqu'à 2 en fusionnant).", "nature"],
	"n_fee": ["Fée des Bois", 3, 4, 2, 3, ["cri"], "Une fois posé : donne ‹à un autre serviteur de votre choix (2 en fusionnant)|à 2 autres serviteurs de votre choix› l'ATQ et les PV du serviteur le plus fort à vendre.", "nature"],
	"chamane": ["Chamane", 3, 6, 3, 3, ["cri"], "Une fois posé : la Forêt gagne {2/2}.", "nature"],
	"golem": ["Golem", 2, 7, 3, 3, ["provocation"], "Reçoit les bonus de Forêt, comme un Arbre.", "nature"],
	"n_ecureuil": ["Écureuil", 5, 1, 3, 3, ["rale"], "À sa mort : invoque [1] Arbre (jusqu'à 2 en fusionnant).", "nature"],
	"n_jardinier": ["Jardinier", 3, 7, 3, 3, ["fin"], "Fin du tour : la Forêt gagne {1/1} pour chaque Arbre sur votre plateau (3 Arbres comptés au maximum).", "nature"],
	"n_goutte": ["Goutte de Rosée", 3, 4, 1, 3, ["tour"], "Début du tour : la Forêt gagne +1 PV, jamais plus.", "nature"],
	"n_druide_lune": ["Druide de Lune", 4, 6, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"sylvain": ["Sylvain", 3, 1, 4, 4, ["rale"], "À sa mort : invoque [2] Arbres (jusqu'à 3 en fusionnant).", "nature"],
	"vague": ["Raz-de-marée", 3, 6, 4, 4, [], "Reçoit les bonus de Forêt, comme un Arbre. Tous les 3 ennemis qu'il tue : la Forêt gagne {1/1}.", "nature"],
	"n_dryade": ["Dryade", 3, 6, 4, 4, ["cri"], "Une fois posé : la Forêt gagne {1/1}.", "nature"],
	"chene": ["Vieux Chêne", 3, 10, 5, 4, ["aura"], "Reçoit les bonus de Forêt, comme un Arbre. Aura : chaque fois que vous lancez un sort, la Forêt gagne +[1]/+[1] (jusqu'à 2 en fusionnant).", "nature"],
	"geant_glace": ["Géant de Glace", 3, 14, 5, 4, [], "Reçoit les bonus de Forêt, comme un Arbre. Gèle les ennemis qu'il attaque ou qui l'attaquent : ils sautent leur prochaine attaque (sauf les boss).", "nature"],
	"n_marais": ["Esprit du Marais", 4, 1, 5, 4, ["rale"], "À sa mort : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"n_mere": ["Mère Forêt", 5, 9, 6, 5, ["aura"], "Aura : les cartes Nature coûtent [1] or de moins à la taverne.", "nature"],
	"n_gardienne": ["Gardienne des Racines", 3, 8, 5, 4, [], "En combat, chaque fois qu'un de vos Arbres meurt : la Forêt gagne {2/2}.", "nature"],
	"n_treant": ["Tréant Ancestral", 5, 9, 6, 5, [], "Reçoit les bonus de Forêt (×3), même ceux déjà gagnés. Inflige aussi [50] % de son ATQ aux voisins de l'ennemi attaqué.", "nature"],
	"n_gaia": ["Gaïa", 5, 12, 7, 6, ["combat"], "Début du combat : donne [50] % des bonus de Forêt à tous vos serviteurs, pour ce combat.", "nature"],
	"n_cerf": ["Cerf Ancien", 6, 1, 6, 5, ["rale"], "À sa mort : la Forêt gagne {3/3}.", "nature"],
	"dieu_nature": ["Dieu Nature", 6, 1, 7, 6, ["aura", "rale"], "Aura : chaque bonus de Forêt est donné [1] fois de plus (jusqu'à 3 en fusionnant). À sa mort : invoque 3 Arbres.", "nature"],
	"n_yggdrasil": ["Yggdrasil", 5, 15, 8, 6, ["combat"], "Début du combat : gagne [4] fois les stats d'un Arbre neuf, bonus de Forêt compris.", "nature"],

	# --- Morts-vivants : peu de PV, beaucoup d'effets « À sa mort », et le Fléau ---
	"tombe": ["Tombe", 1, 1, 1, 3, ["rale"], "À sa mort : invoque un Squelette [2]/[1].", "mort"],
	"main": ["Main Maudite", 2, 1, 1, 3, ["rale"], "À sa mort : donne +[1] ATQ à tous vos Morts-vivants, sans la Puissance.", "mort"],
	"m_rat": ["Rat Pestiféré", 1, 3, 2, 3, ["cri"], "Une fois posé : déclenche tout de suite l'effet « À sa mort » ‹d'un autre serviteur de votre choix (2 en fusionnant)|de 2 autres serviteurs de votre choix›.", "mort"],
	"box": ["Boîte à Clown", 1, 1, 2, 3, ["rale"], "À sa mort : invoque un Clown [2]/[2].", "mort"],
	"zombie": ["Zombie", 2, 1, 2, 3, ["renaissance", "rale"], "À sa mort : invoque un Petit Zombie [1]/[1].", "mort"],
	"m_fossoyeur": ["Fossoyeur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Mort-vivant avec « À sa mort » au hasard à votre main.", "mort"],
	"clown": ["Clown", 3, 1, 3, 3, ["rale"], "À sa mort : donne Renaissance à [1] allié au hasard, pour ce combat (une seule fois par allié).", "mort"],
	"croque": ["Croque-mitaine", 3, 3, 3, 3, [], "Gagne {1/0} chaque fois qu'un autre de vos serviteurs meurt.", "mort"],
	"m_goule": ["Goule", 3, 3, 3, 3, ["fin"], "Fin du tour : ajoute à votre main [1] serviteur au hasard du niveau au-dessus de votre taverne.", "mort"],
	"m_croque": ["Croque-mort", 4, 7, 6, 5, ["fin"], "Fin du tour : ajoute à votre main ‹[1] copie d'un de vos autres serviteurs|[1] copies de vos autres serviteurs›, au hasard (jusqu'à 3 en fusionnant).", "mort"],
	"m_glas": ["Sonneur de Glas", 5, 4, 5, 4, ["fin"], "Fin du tour : donne {1/1} à tous vos serviteurs, et +[1]/+[1] de plus pour chaque allié mort au dernier combat.", "mort"],
	"liche": ["Liche", 3, 1, 4, 4, ["rale"], "À sa mort : invoque <2> Spectres [2]/[2].", "mort"],
	"boucher": ["Le Boucher", 5, 1, 4, 4, ["rale"], "À sa mort : inflige [1] fois son ATQ à un ennemi au hasard.", "mort"],
	"m_pretre": ["Prêtre Noir", 3, 4, 4, 4, ["cri"], "Une fois posé : donne Renaissance ‹à un autre serviteur de votre choix (2 en fusionnant)|à 2 autres serviteurs de votre choix›.", "mort"],
	"demon": ["Démon", 6, 1, 5, 4, ["rale"], "À sa mort : invoque une copie ‹de votre premier Mort-vivant mort|de vos [1] premiers Morts-vivants morts› pendant ce combat (jusqu'à 3 en fusionnant). Les Démons ne comptent pas.", "mort"],
	"vampire": ["Vampire", 5, 4, 5, 4, [], "Gagne {1/1} chaque fois qu'un allié est invoqué.", "mort"],
	"m_banshee": ["Banshee", 4, 1, 5, 4, ["rale"], "À sa mort : ajoute [1] Mort-vivant au hasard à votre main (jusqu'à 2 en fusionnant).", "mort"],
	"necromancien": ["Nécromancien", 4, 5, 6, 5, [], "En combat : réanime ‹votre premier Mort-vivant mort|vos [1] premiers Morts-vivants morts› avec 1 PV et Renaissance.", "mort"],
	"m_cavalier": ["Cavalier Sans Tête", 6, 1, 6, 5, ["rale"], "À sa mort : invoque <1> Destrier [4]/[4] avec Renaissance (jusqu'à 3 en fusionnant).", "mort"],
	"vlad": ["Vlad", 8, 6, 7, 6, ["aura"], "Aura : vos serviteurs invoqués gagnent {2/2}, et +1/+1 de plus toutes les 5 invocations de la partie.", "mort"],
	"m_faucheuse": ["La Faucheuse", 10, 3, 8, 6, ["aura"], "Aura : toutes les 5 morts d'alliés, ajoute [1] Mort-vivant au hasard à votre main.", "mort"],
	"m_reine": ["Reine Morte", 4, 6, 5, 4, ["fin"], "Fin du tour : le Fléau gagne +[1]/+[1].", "mort"],
	"m_abomination": ["Abomination", 6, 7, 6, 5, [], "Chaque fois qu'un effet « À sa mort » d'un allié se déclenche : gagne {3/3}.", "mort"],
	"m_roi_os": ["Roi des Os", 8, 1, 7, 6, ["rale"], "À sa mort : le Fléau gagne +[2]/+[2].", "mort"],

	# --- Mécas : la classe équilibrée ---
	"robot": ["Robot", 2, 3, 1, 3, ["bouclier"], "Gagne {1/1} quand il perd son Bouclier.", "meca"],
	"aigle": ["Aigle Méca", 3, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] Méca au hasard à votre main (jusqu'à 3 en fusionnant).", "meca"],
	"k_boulon": ["Boulon", 2, 3, 1, 3, ["cri"], "Une fois posé : ajoute [1] Méca de niveau 1 à votre main. Chaque fois que vous jouez un autre Méca : lui donne {2/2}.", "meca"],
	"bombe": ["Bombe", 1, 1, 2, 3, ["rale"], "À sa mort : inflige [10] % de son ATQ à tous les ennemis (jusqu'à 30 % en fusionnant).", "meca"],
	"dogmeca": ["Dogméca", 3, 1, 2, 3, ["rale"], "À sa mort : invoque un Robot [2]/[2] avec Bouclier.", "meca"],
	"k_assembleur": ["Assembleur", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Méca au hasard à votre main.", "meca"],
	"demolisseur": ["Démolisseur", 4, 5, 3, 3, [], "Tous les 3 Boucliers perdus par vos serviteurs : gagne {2/2}.", "meca"],
	"k_drone": ["Drone Réparateur", 2, 1, 3, 3, ["rale"], "À sa mort : donne {2/2} à un allié au hasard et lui rend [1] fois son ATQ en PV.", "meca"],
	"k_mine": ["Mine", 1, 1, 3, 3, ["rale"], "À sa mort : donne [1] charge de Bouclier à un allié au hasard (jusqu'à 3 en fusionnant).", "meca"],
	"dino": ["Dino Méca", 7, 9, 4, 4, [], "Inflige aussi [50] % de son ATQ aux voisins de l'ennemi attaqué.", "meca"],
	"k_usine": ["Usine", 2, 7, 4, 4, ["fin"], "Fin du tour : donne {1/1} à tous vos serviteurs. Ceux qui ont un Bouclier reçoivent le double.", "meca"],
	"k_grue": ["Grue", 4, 5, 4, 4, ["fin"], "Fin du tour : donne {1/1} à vos serviteurs qui ont un Bouclier, § fois (jusqu'à 3 en fusionnant).", "meca"],
	"k_soudeur": ["Soudeur", 2, 4, 2, 3, ["fin"], "Fin du tour : donne un Bouclier à [1] serviteur au hasard, parmi ceux qui n'en ont pas.", "meca"],
	"k_condensateur": ["Condensateur", 3, 5, 3, 3, ["cri"], "Une fois posé : donne 1 charge de Bouclier ‹à un autre Méca de votre choix (2 en fusionnant)|à 2 autres Mécas de votre choix›.", "meca"],
	"k_generateur": ["Générateur", 5, 8, 5, 4, ["fin"], "Fin du tour : donne 1 charge de Bouclier à un de vos Mécas au hasard. Puis vos Mécas gagnent +[1]/+[1] par charge de Bouclier qu'ils possèdent, sans la Puissance. Ce bonus augmente ensuite de +1/+1 pour toute la partie.", "meca"],
	"k_turbine": ["Turbine", 6, 6, 5, 4, ["fin"], "Fin du tour : ajoute à votre main ‹[1] copie d'un de vos Mécas|[1] copies de vos Mécas›, au hasard, et la Puissance gagne +1/+1.", "meca"],
	"alien": ["Alien", 5, 8, 5, 4, [], "Tous les 3 ennemis qu'il tue : la Puissance gagne +[1]/+[1].", "meca"],
	"mecagodzilla": ["Mécagodzilla", 6, 9, 7, 4, [], "À chaque attaque : inflige aussi [25] % de son ATQ à tous les autres ennemis.", "meca"],
	"k_tank": ["Tank", 5, 1, 5, 4, ["rale"], "À sa mort : invoque <2> Robots [3]/[3] avec Bouclier.", "meca"],
	"mecafeu": ["Méca Brasier", 8, 10, 6, 5, ["bouclier"], "Gagne +[1]/+[1] pour chaque Bouclier perdu par vos serviteurs depuis le début de la partie.", "meca"],
	"k_forteresse": ["Forteresse", 3, 9, 5, 4, ["bouclier", "provocation"], "Chaque fois qu'elle perd un Bouclier : donne {3/3} à vos autres Mécas.", "meca"],
	"k_colosse": ["Colosse d'Acier", 6, 9, 6, 5, ["bouclier", "combat"], "Début du combat : gagne +[2]/+[2] pour chaque charge de Bouclier de vos serviteurs, pour toute la partie.", "meca"],
	"k_vaisseau": ["Vaisseau-Mère", 8, 1, 7, 6, ["rale"], "À sa mort : donne 1 charge de Bouclier et {3/3} à tous vos Mécas.", "meca"],
	"k_reacteur": ["Réacteur Vivant", 5, 9, 4, 2, ["cri"], "Une fois posé : ajoute [1] sort au hasard à votre main, et la Puissance gagne +[1]/+[1].", "meca"],
	"mecaange": ["MécaAnge", 7, 12, 7, 6, ["bouclier", "renaissance"], "Après chacune de ses attaques : donne un Bouclier et {2/2} à votre autre serviteur le plus blessé.", "meca"],
	"k_titan": ["Titan Oméga", 10, 14, 8, 6, ["combat"], "Début du combat : gagne [10] % de l'ATQ et des PV de tous vos autres serviteurs réunis.", "meca"],

	# --- Sorciers : rien en combat, tout pour les stats, les sorts et l'or ---
	"feu_follet": ["Feu Follet", 3, 3, 1, 3, ["cri"], "Une fois posé : invoque [1] autre Feu Follet sur votre plateau.", "sorcier"],
	"w_apprentie": ["Apprentie", 2, 3, 1, 3, [], "Gagne {0/1} tous les 5 sorts lancés depuis qu'elle est posée.", "sorcier"],
	"w_familier": ["Familier", 2, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main, 2 fois si vous avez lancé au moins 2 sorts ce tour.", "sorcier"],
	"grimoire": ["Grimoire Vivant", 3, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] sort au hasard à votre main.", "sorcier"],
	"naga": ["Naga", 3, 4, 2, 3, [], "Gagne {1/1} tous les 5 sorts lancés depuis qu'il est posé.", "sorcier"],
	"w_alchimiste": ["Alchimiste", 2, 5, 3, 3, ["cri"], "Une fois posé : la Puissance gagne +[1] PV.", "sorcier"],
	"ifrit": ["Ifrit", 4, 3, 3, 3, ["vente"], "Vente : donne son ATQ et ses PV à votre serviteur le plus à droite.", "sorcier"],
	"w_invocatrice": ["Invocatrice", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] Sorcier avec « Une fois posé » au hasard à votre main.", "sorcier"],
	"genie": ["Génie", 2, 5, 7, 5, ["cri"], "Une fois posé : choisissez [1] souhait parmi 4 (or, or maximum, stats ou carte spéciale).", "sorcier"],
	"w_runiste": ["Runiste", 4, 6, 5, 4, [], "Chaque fois que vous lancez un sort sur un de vos serviteurs : ce serviteur gagne aussi {3/3}.", "sorcier"],
	"w_archonte": ["Archonte", 6, 8, 6, 5, [], "Chaque fois que vous lancez un sort : gagne {6/6}.", "sorcier"],
	"w_dame": ["Dame des Arcanes", 7, 9, 7, 6, ["fin"], "Fin du tour : gagne [1] fois votre Puissance en ATQ et en PV (jusqu'à 3 en fusionnant).", "sorcier"],
	"w_sorciere": ["Sorcière", 3, 5, 4, 4, ["aura"], "Aura : à chaque tour, ‹votre premier sort a son effet|vos [1] premiers sorts ont leur effet› une fois de plus (jusqu'à 3 sorts en fusionnant).", "sorcier"],
	"w_temps": ["Mage du Temps", 3, 5, 4, 4, ["fin"], "Fin du tour : donne {1/1} à tous vos serviteurs, et +[1]/+[1] de plus pour chaque sort lancé ce tour.", "sorcier"],
	"w_astrologue": ["Astrologue", 3, 4, 4, 3, ["fin"], "Fin du tour : la Puissance gagne +[1]/+[1].", "sorcier"],
	"w_sablier": ["Sablier Enchanté", 4, 6, 4, 4, ["fin"], "Fin du tour : la Puissance gagne +[1]/+[1], deux fois si vous avez lancé au moins 2 sorts ce tour.", "sorcier"],
	"thor": ["Thor", 4, 8, 5, 4, [], "Chaque fois que vous avez dépensé 10 or : donne {1/1} à tous vos serviteurs.", "sorcier"],
	"w_enchanteresse": ["Enchanteresse", 4, 7, 5, 4, ["cri"], "Une fois posé : donne {3/3} à tous vos autres serviteurs.", "sorcier"],
	"poseidon": ["Poséidon", 5, 9, 6, 5, [], "Tous les 5 sorts que vous lancez : donne {1/1} à tous vos serviteurs.", "sorcier"],
	"w_erudit": ["Fantôme Érudit", 5, 1, 6, 5, ["rale"], "À sa mort : ajoute [2] sorts au hasard à votre main.", "sorcier"],
	"zeus": ["Zeus", 7, 10, 7, 6, ["combat"], "Début du combat : ‹double son ATQ et ses PV (les triple en fusionnant)|triple son ATQ et ses PV›, pour ce combat.", "sorcier"],
	"w_archimage": ["Archimage", 8, 12, 8, 6, ["aura"], "Aura : vos sorts qui donnent des stats ont leur effet [1] fois de plus (jusqu'à 3 en fusionnant).", "sorcier"],

	# --- Neutres : économie, stats, cartes en plus, Puissance et soutien ---
	"reroll1": ["Reroll I", 2, 3, 1, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 1 à votre main.", ""],
	"marchande": ["Marchande", 3, 3, 1, 3, ["cri"], "Une fois posé : +[1] or.", ""],
	"x_mineur": ["Mineur", 3, 1, 1, 3, ["rale"], "À sa mort : ajoute [1] sort au hasard à votre main.", ""],
	"reroll2": ["Reroll II", 2, 3, 2, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 2 à votre main.", ""],
	"heraut": ["Héraut", 2, 3, 2, 3, ["cri"], "Une fois posé : renvoie dans votre main ‹un autre serviteur de votre choix (2 en fusionnant)|2 autres serviteurs de votre choix›, sauf un Héraut.", ""],
	"x_banquier": ["Banquier", 1, 4, 2, 3, ["vente"], "Vente : vous recevez [5] or au prochain tour.", ""],
	"x_porte": ["Porte-Étendard", 2, 4, 2, 3, ["cri"], "Une fois posé : donne Cible et {0/2} ‹à un autre serviteur de votre choix (2 en fusionnant)|à 2 autres serviteurs de votre choix›.", ""],
	"x_maitre_armes": ["Maître d'Armes", 3, 3, 2, 3, ["cri"], "Une fois posé : la Puissance gagne +[1] ATQ.", ""],
	"x_herboriste": ["Herboriste", 1, 5, 2, 3, ["tour"], "Début du tour : la Puissance gagne +[1] PV.", ""],
	"x_crieur": ["Crieur Public", 2, 3, 2, 3, ["cri"], "Une fois posé : la Puissance gagne +[1]/+[1].", ""],
	"x_tirelire": ["Tirelire", 0, 4, 2, 3, ["vente"], "Vente : rapporte [1] or de plus pour chaque tour passé sur le plateau.", ""],
	"x_colporteur": ["Colporteur", 2, 1, 2, 3, ["rale"], "À sa mort : ajoute à votre main [1] copie du dernier sort que vous avez lancé (un sort au hasard si vous n'en avez lancé aucun).", ""],
	"reroll3": ["Reroll III", 3, 3, 3, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 3 à votre main.", ""],
	"gobelin": ["Gobelin", 2, 4, 3, 3, ["aura"], "Aura : +[1] or maximum tous les 20 ennemis morts depuis qu'il est posé.", ""],
	"x_eclaireur": ["Éclaireur", 5, 8, 7, 6, ["cri"], "Une fois posé : +1 or maximum, jamais plus, même avec Brann ou en fusionnant.", ""],
	"x_medium": ["Médium", 3, 3, 3, 3, ["cri"], "Une fois posé : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_contrebandier": ["Contrebandier", 3, 3, 5, 3, ["fin"], "Fin du tour : la Puissance gagne +[3]/+[3].", ""],
	"x_aubergiste": ["Aubergiste", 2, 5, 7, 3, ["fin"], "Fin du tour : ajoute [1] carte spéciale à votre main.", ""],
	"x_veilleur": ["Veilleur", 2, 3, 2, 3, ["fin"], "Fin du tour : +[1] or maximum, une fois tous les 3 tours.", ""],
	"x_tavernier": ["Tavernier", 3, 4, 4, 3, ["fin"], "Fin du tour : la Puissance gagne +[2] PV.", ""],
	"reroll4": ["Reroll IV", 4, 4, 4, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 4 à votre main.", ""],
	"x_horloger": ["Horloger", 2, 5, 5, 4, ["aura"], "Aura : vos effets « Fin du tour » se déclenchent § fois (3 fois à partir du niveau de fusion 5).", ""],
	"x_pretresse": ["Prêtresse", 2, 6, 4, 4, ["cri"], "Une fois posé : donne Renaissance et {0/2} ‹à un autre serviteur de votre choix (2 en fusionnant)|à 2 autres serviteurs de votre choix›.", ""],
	"x_sacrificateur": ["Sacrificateur", 3, 3, 3, 3, ["cri"], "Une fois posé : détruit ‹un autre serviteur de votre choix avec « À sa mort » (2 en fusionnant)|2 autres serviteurs de votre choix avec « À sa mort »› et déclenche 2 fois son effet.", ""],
	"x_grand_maitre": ["Grand Maître", 4, 4, 4, 4, ["tour"], "Début du tour : la Puissance gagne +[1]/+[1].", ""],
	"x_urne": ["Urne Funéraire", 1, 1, 4, 4, ["rale"], "À sa mort : ajoute [1] carte avec « À sa mort » au hasard à votre main.", ""],
	"x_investisseur": ["Investisseur", 3, 4, 4, 5, [], "Toutes les 3 fusions de vos serviteurs : +1 or maximum, 1 fois par tour au plus.", ""],
	"photocopieuse": ["Photocopieuse", 1, 4, 4, 5, ["cri"], "Une fois posé : ajoute à votre main ‹[1] copie d'un de vos autres serviteurs|[1] copies de vos autres serviteurs›, au hasard (sauf une Photocopieuse ou un Héraut).", ""],
	"reroll5": ["Reroll V", 5, 5, 5, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 5 à votre main.", ""],
	"brann": ["Brann", 2, 4, 5, 4, ["aura"], "Aura : vos effets « Une fois posé » se déclenchent § fois (3 fois à partir du niveau de fusion 5).", ""],
	"x_maitre_etoiles": ["Maître des Étoiles", 3, 5, 5, 5, ["cri"], "Une fois posé : donne 1 niveau de fusion et {3/3} ‹à un autre serviteur de votre choix (2 en fusionnant)|à 2 autres serviteurs de votre choix›.", ""],
	"x_collectionneuse": ["Collectionneuse", 3, 6, 5, 4, ["cri"], "Une fois posé : découvrez [1] serviteur du niveau au-dessus de votre taverne.", ""],
	"x_menestrel": ["Ménestrel", 4, 4, 5, 4, ["fin"], "Fin du tour : ajoute [1] carte avec « Une fois posé » au hasard à votre main.", ""],
	"reroll6": ["Reroll VI", 6, 6, 6, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 6 à votre main.", ""],
	"titus": ["Titus", 5, 7, 5, 5, ["aura"], "Aura : vos effets « À sa mort » se déclenchent § fois (3 fois à partir du niveau de fusion 5).", ""],
	"x_ange": ["Ange Gardien", 5, 8, 6, 5, [], "En combat, toutes les 3 morts d'alliés : invoque à sa gauche [1] serviteur au hasard de niveau 1.", ""],
	"x_oracle": ["Oracle", 3, 1, 6, 5, ["rale"], "À sa mort : la Puissance gagne +2/+2.", ""],
	"x_roi_voleurs": ["Roi des Voleurs", 4, 1, 6, 5, ["rale"], "À sa mort : donne +[1]/+[1] à tous vos serviteurs, sans la Puissance. À chaque déclenchement, ce bonus augmente de +[1]/+[1] pour toute la partie.", ""],
	"reroll7": ["Reroll VII", 7, 7, 7, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 7 à votre main.", ""],
	"x_tresorier": ["Trésorier Royal", 4, 10, 7, 5, ["fin"], "Fin du tour : +1 or maximum. Jamais plus par tour, même avec l'Horloger, en fusionnant ou avec un autre Trésorier Royal.", ""],
	"x_mecene": ["Mécène", 5, 9, 7, 5, ["tour"], "Début du tour : découvrez [1] sort (jusqu'à 3 en fusionnant).", ""],
	"reroll8": ["Reroll VIII", 8, 8, 8, 3, ["vente"], "Vente : ajoute [1] serviteur de niveau 8 à votre main.", ""],
	"l": ["L", 3, 8, 8, 3, ["tour"], "Début du tour : +[1] or maximum, et un commentaire désobligeant.", ""],
	"x_decouv1": ["Fouineur", 1, 3, 1, 3, ["cri"], "Une fois posé : découvrez ‹un serviteur de niveau 1 (2 en fusionnant)|2 serviteurs de niveau 1›.", ""],
	"x_decouv2": ["Pisteur", 2, 3, 2, 3, ["cri"], "Une fois posé : découvrez ‹un serviteur de niveau 2 (2 en fusionnant)|2 serviteurs de niveau 2›.", ""],
	"x_decouv3": ["Cartographe", 2, 4, 3, 3, ["vente"], "Vente : découvrez ‹un serviteur de niveau 3 (2 en fusionnant)|2 serviteurs de niveau 3›.", ""],
	"x_decouv4": ["Explorateur", 3, 5, 4, 4, ["cri"], "Une fois posé : découvrez ‹un serviteur de niveau 4 (2 en fusionnant)|2 serviteurs de niveau 4›.", ""],
	"x_decouv5": ["Aventurière", 4, 6, 5, 5, ["cri"], "Une fois posé : découvrez ‹un serviteur de niveau 5 (2 en fusionnant)|2 serviteurs de niveau 5›.", ""],
	"x_decouv6": ["Chasseur de Trésors", 5, 7, 6, 5, ["cri"], "Une fois posé : découvrez ‹un sort de votre niveau de taverne ou moins (2 en fusionnant)|2 sorts de votre niveau de taverne ou moins›.", ""],
	"x_decouv7": ["Archéologue", 6, 9, 7, 5, ["vente"], "Vente : découvrez ‹un serviteur de niveau 7 (2 en fusionnant)|2 serviteurs de niveau 7›.", ""],
	"b_dresseuse": ["Dresseuse", 2, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Bête au hasard à votre main.", "bete"],
	"w_conjurateur": ["Conjurateur", 3, 3, 2, 3, ["cri"], "Une fois posé : ajoute [1] Sorcier au hasard à votre main.", "sorcier"],
	"h_sergent": ["Sergent Recruteur", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [1] Humain au hasard à votre main.", "humain"],
	"b_maitre": ["Maître des Bêtes", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Bêtes au hasard à votre main.", "bete"],
	"n_semeuse": ["Semeuse", 2, 5, 4, 4, ["cri"], "Une fois posé : ajoute [1] carte Nature au hasard à votre main.", "nature"],
	"m_crypte": ["Gardien de Crypte", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [2] Morts-vivants au hasard à votre main.", "mort"],
	"k_contremaitre": ["Contremaître", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [1] Méca au hasard à votre main.", "meca"],
	"w_convocateur": ["Mage Convocateur", 3, 4, 4, 4, ["cri"], "Une fois posé : ajoute [1] Sorcier au hasard à votre main.", "sorcier"],
	"x_dragon_or": ["Dragon d'Or", 8, 12, 8, 6, ["fin"], "Fin du tour : un de vos serviteurs au hasard gagne « À sa mort : invoque [1] Loup » pour toute la partie. Cet effet se cumule.", ""],
}

## Cartes dont l'effet « Une fois posé » vise un serviteur choisi. Valeur : le set visé ("" : tous).
## Fusionnées, elles gardent leur bonus mais visent 2 serviteurs.
const AIMED := {
	"x_porte": "", "x_pretresse": "", "x_maitre_etoiles": "",
	"clone": "humain", "m_pretre": "", "m_rat": "", "heraut": "", "sp_double": "",
	"h_garde_nuit": "", "x_sacrificateur": "", "k_condensateur": "meca", "n_fee": "",
}
## Visées facultatives : le joueur peut passer en jouant autre chose.
const OPTIONAL := ["heraut", "h_garde_nuit", "x_sacrificateur"]

## Les Humains qui évoluent : [[nom au niveau 5, effet en plus], [nom au niveau 10, effet en plus]].
## Chaque évolution donne aussi +50 % d'ATQ et de PV.
const EVOLUTIONS := {
	"sniper": [["Tireur d'Élite", "Vise l'ennemi qui a le plus d'ATQ."], ["Fantôme", "Attaque deux fois."]],
	"swat": [["Commandant Swat", "50 % de chances de recevoir 2 or par ennemi tué."], ["Chasseur de Primes", "Reçoit toujours 2 or par ennemi tué."]],
	"assassin": [["Ombre", "A 25 % de chances d'infliger le double de dégâts."], ["Maître des Ombres", "Gagne son bonus 2 fois par ennemi tué."]],
	"jason": [["Champion Jason", "Frappe aussi un voisin de l'ennemi attaqué."], ["Légende du Ring", "L'ennemi attaqué saute sa prochaine attaque (sauf un boss)."]],
	"chope": [["Chope Dorée", "Donne {2/2} à 4 autres serviteurs au hasard."], ["Tonneau Royal", "Donne {4/4} à tous vos autres serviteurs."]],
	"martyr": [["Martyr Béni", "Donne un Bouclier à 2 alliés."], ["Saint Martyr", "Donne un Bouclier à 3 alliés."]],
	"kamikaz": [["Artificier", "Frappe 2 ennemis au hasard."], ["Apocalypse", "Frappe 3 ennemis au hasard."]],
	"h_scientifique": [["Chercheuse", "Ajoute 2 sorts."], ["Prix Nobel", "La Puissance gagne aussi +1/+1."]],
	"moine": [["Maître Moine", "Donne son bonus 2 fois."], ["Grand Sage", "Donne son bonus 3 fois."]],
	"paladin": [["Croisé", "Les sorts Technologie ont leur effet 2 fois de plus."], ["Champion de Lumière", "Les sorts Technologie ont leur effet 3 fois de plus."]],
	"baron": [["Parrain", "Tire 3 balles."], ["Don", "Tire 4 balles."]],
	"h_veteran": [["Vétéran Décoré", "Ajoute 2 sorts."], ["Héros de Guerre", "Ajoute 3 sorts."]],
	"h_sentinelle": [["Sentinelle d'Élite", "Donne son bonus à vos 4 serviteurs les plus à gauche."], ["Rempart", "Son bonus augmente de +1/+1 à chaque tour."]],
	"h_capitaine": [["Commandant", "Gagne Renaissance."], ["Maréchal", "Donne aussi à chacun +1/+1 par niveau de fusion qu'il a."]],
	"h_ingenieure": [["Ingénieure en Chef", "Donne 2 niveaux de fusion."], ["Génie Mécanique", "Donne 3 niveaux de fusion."]],
	"megastattam": [["GigaStattam", "Ne subit plus de riposte, et frappe tous les ennemis une attaque sur deux."], ["StattamPrime", "Frappe tous les ennemis à chaque attaque."]],
}

## Invocations et ennemis : jamais proposés à la taverne. Même format que les serviteurs.
const TOKENS := {
	"squelette": ["Squelette", 1, 1, 1, 1, [], "Invoqué par la Tombe. Aucun effet.", "mort"],
	"spectre": ["Spectre", 2, 2, 1, 1, [], "Invoqué par la Liche. Aucun effet.", "mort"],
	"zombie2": ["Petit Zombie", 1, 1, 1, 1, ["rale"], "À sa mort : invoque un Rampant 1/1.", "mort"],
	"zombie3": ["Rampant", 1, 1, 1, 1, [], "Invoqué par le Petit Zombie. Aucun effet.", "mort"],
	"m_destrier": ["Destrier", 4, 4, 1, 1, ["renaissance"], "Invoqué par le Cavalier Sans Tête.", "mort"],
	"b_loup": ["Loup", 2, 2, 1, 1, [], "Attaque dès son arrivée quand il est appelé par la Loi de la meute.", "bete"],
	"b_louveteau": ["Louveteau", 1, 1, 1, 1, [], "Invoqué par la Louve. Aucun effet.", "bete"],
	"b_serpenteau": ["Serpent", 3, 3, 1, 1, [], "Invoqué par le Serpent à Deux Têtes. Aucun effet.", "bete"],
	"n_racine": ["Racine Maudite", 1, 1, 1, 1, ["provocation"], "Protège l'Arbre Maudit.", ""],
}

## Cartes spéciales, très fortes : jamais à la taverne ni tirées au hasard. Seuls le Génie, l'Aubergiste,
## le sort Spéciale et le Maître du Jeu en donnent. Même format que les serviteurs.
const SPECIALS := {
	"sp_midas": ["Roi Midas", 8, 12, 8, 3, [], "Tous les 3 ennemis qu'il tue : +1 or maximum, 1 fois par tour au plus.", ""],
	"sp_bourreau": ["Bourreau Arcanique", 10, 10, 8, 3, [], "Tous les 3 ennemis qu'il tue : la Puissance gagne +[1]/+[1].", ""],
	"sp_ravisseur": ["Ravisseur d'Âmes", 12, 1, 8, 3, ["rale"], "À sa mort : invoque de votre côté une copie de chaque ennemi qu'il a tué pendant ce combat (sauf les boss).", ""],
	"sp_maitre": ["Maître du Jeu", 6, 10, 8, 3, ["fin"], "Fin du tour : ajoute [1] carte spéciale à votre main.", ""],
	"sp_scribe": ["Scribe des Morts", 7, 11, 8, 3, ["aura"], "Aura : toutes les 3 morts (alliées ou ennemies), ajoute [1] sort au hasard à votre main.", ""],
	"sp_double": ["Doppelgänger", 5, 5, 8, 3, ["cri"], "Une fois posé : devient une copie exacte d'un autre serviteur de votre choix, avec ses stats et son niveau de fusion.", ""],
	"sp_echo": ["Écho d'Outre-Tombe", 9, 1, 8, 3, ["rale"], "À sa mort : déclenche les effets « À sa mort » de vos 2 serviteurs les plus à gauche qui en avaient un au début du combat.", ""],
	"sp_martyr": ["Grand Sacrifié", 4, 1, 8, 3, ["provocation", "rale"], "À sa mort : un allié au hasard gagne [2] niveaux de fusion pour toute la partie.", ""],
	"sp_peste": ["Roi des Pestes", 9, 12, 8, 3, ["aura"], "Aura : en combat, le Fléau augmente de [1] fois l'ATQ de votre Puissance.", "mort"],
	"sp_merlin": ["Merlin", 7, 12, 8, 3, ["aura"], "Aura : à chaque tour, vos [3] premiers sorts ont leur effet une fois de plus.", ""],
}

## id: [nom, niveau, coût, cible, description, genre]. Cible : "" (aucune), "any" (un serviteur),
## un genre (un serviteur de ce genre) ou "arbre". Les sorts d'un genre ne sortent qu'avec lui.
const SPELLS := {
	# Technologie (Humains)
	"m_exhume": ["Exhumation", 3, 3, "", "Découvrez un Mort-vivant de votre niveau de taverne ou moins.", "mort"],
	"w_appel": ["Appel Arcanique", 3, 3, "", "Ajoute 1 Sorcier au hasard à votre main.", "sorcier"],
	"h_renforts": ["Renforts", 5, 4, "", "Pose 2 Humains au hasard sur votre plateau, ou dans votre main s'il est plein.", "humain"],
	"b_ruee": ["Ruée Sauvage", 5, 4, "", "Pose 2 Bêtes au hasard sur votre plateau, ou dans votre main s'il est plein.", "bete"],
	"n_bourgeon": ["Bourgeonnement", 5, 4, "", "Pose 2 cartes Nature au hasard sur votre plateau, ou dans votre main s'il est plein.", "nature"],
	"m_reveil": ["Réveil des Morts", 7, 1, "", "Au début du prochain combat : invoque une copie de votre serviteur le plus à droite.", "mort"],
	"k_ligne": ["Ligne d'Assemblage", 5, 4, "", "Pose 2 Mécas au hasard sur votre plateau, ou dans votre main s'il est plein.", "meca"],
	"w_portail": ["Portail Arcanique", 5, 4, "", "Ajoute 2 Sorciers au hasard à votre main.", "sorcier"],
	"t_lame": ["Lame Laser", 1, 1, "any", "Donne {3/0} à un serviteur.", "humain"],
	"t_gilet": ["Gilet Pare-balles", 1, 1, "any", "Donne {0/3} à un serviteur.", "humain"],
	"t_recrutement": ["Recrutement", 2, 2, "", "Ajoute 1 Humain au hasard à votre main.", "humain"],
	"t_exo": ["Exosquelette", 3, 2, "any", "Donne 1 niveau de fusion à un serviteur.", "humain"],
	"t_drone": ["Drone de Soutien", 4, 3, "", "Donne {2/2} à tous vos serviteurs.", "humain"],
	"t_clonage": ["Clonage", 5, 6, "humain", "Ajoute à votre main une copie neuve d'un de vos Humains, maintenant puis au début des 2 prochains tours.", "humain"],
	"t_super": ["Super-Soldat", 5, 4, "any", "Donne {6/6} et Bouclier à un serviteur.", "humain"],
	"t_omega": ["Protocole Oméga", 6, 5, "", "Donne {3/3} à tous vos serviteurs, et +1/+1 de plus tous les 5 sorts Technologie lancés dans la partie.", "humain"],
	# Bêtes
	"b_os": ["Os à Ronger", 3, 3, "any", "Choisissez un serviteur : ajoute 1 serviteur du même set au hasard à votre main.", "bete"],
	"b_traque": ["Traque", 2, 1, "any", "Donne Renaissance à un serviteur, pour le prochain combat seulement.", "bete"],
	"b_oeuf": ["Œuf Mystérieux", 2, 2, "", "Ajoute 1 Bête au hasard à votre main.", "bete"],
	"b_instinct": ["Instinct de Meute", 3, 2, "any", "Donne {2/2} à un serviteur, et +1/+1 de plus tous les 4 alliés morts dans la partie.", "bete"],
	"b_rage": ["Rage Sauvage", 4, 3, "", "La Puissance gagne +3/+3.", "bete"],
	"b_sang": ["Lien du Sang", 4, 3, "any", "Donne à un serviteur +1/+1 pour chaque Bête alliée morte au dernier combat, puis ajoute votre Puissance une fois.", "bete"],
	"b_cri_chef": ["Cri du Chef", 5, 4, "", "Au prochain combat, la première de vos Bêtes qui meurt compte pour 2 morts.", "bete"],
	"b_jungle": ["Appel de la Jungle", 6, 6, "", "Pour toute la partie, la Loi de la meute donne +1/+1 de plus à chaque fois.", "bete"],
	# Nature
	"n_engrais": ["Engrais", 1, 1, "", "La Forêt gagne {1/1}.", "nature"],
	"n_graine_s": ["Graine", 2, 3, "", "Dans 2 tours : ajoute 2 Arbres à votre main.", "nature"],
	"s_botanique": ["Botanique", 1, 3, "", "Ajoute 1 Arbre à votre main.", "nature"],
	"n_rosee": ["Rosée", 2, 1, "", "La Forêt gagne {0/2}.", "nature"],
	"n_seve": ["Sève Ancienne", 3, 2, "", "Ajoute 1 carte Nature au hasard à votre main.", "nature"],
	"n_pousse": ["Pousse Sauvage", 4, 4, "", "Au prochain combat, chaque allié qui meurt a 50 % de chances d'ajouter 1 carte Nature au hasard à votre main.", "nature"],
	"n_pluies": ["Saison des Pluies", 5, 4, "", "La Forêt gagne +1/+1 pour chaque carte Nature posée ce tour-ci.", "nature"],
	"n_reboise": ["Reboisement", 6, 4, "", "Remplit les cases vides de votre plateau avec des Arbres.", "nature"],
	# Morts-vivants
	"m_offrande": ["Offrande", 1, 2, "any", "Donne Renaissance à un serviteur, pour toute la partie.", "mort"],
	"m_profanation": ["Profanation", 2, 2, "", "Au prochain combat : le Fléau gagne +1 ATQ toutes les 3 morts (alliées ou ennemies).", "mort"],
	"m_fosse": ["Fosse Commune", 2, 3, "", "Dans 2 tours : ajoute 3 sorts au hasard à votre main.", "mort"],
	"m_souffle": ["Dernier Souffle", 3, 2, "any", "Au prochain combat, l'effet « À sa mort » d'un serviteur se déclenche une fois de plus.", "mort"],
	"m_linceul": ["Linceul", 4, 3, "", "Donne Renaissance à un de vos serviteurs au hasard, pour toute la partie.", "mort"],
	"m_rituel": ["Rituel Noir", 5, 4, "", "Au prochain combat : le Fléau gagne +1 ATQ toutes les 3 morts d'alliés.", "mort"],
	"m_festin": ["Festin des Vers", 5, 4, "", "Ajoute à votre main une copie neuve de vos 2 derniers Morts-vivants morts au combat.", "mort"],
	"m_nuit": ["Nuit Éternelle", 6, 5, "mort", "Donne Renaissance à un Mort-vivant, puis une charge de plus à chaque niveau de fusion qu'il gagne.", "mort"],
	# Mécas
	"k_huile": ["Huile de Moteur", 1, 1, "any", "Choisissez un serviteur : ajoute 1 serviteur du même set au hasard à votre main.", "meca"],
	"k_piece": ["Pièce Détachée", 1, 3, "any", "Donne Bouclier à un serviteur, pour toute la partie.", "meca"],
	"k_plan": ["Plan de Montage", 2, 2, "", "Ajoute 1 Méca au hasard à votre main.", "meca"],
	"k_blindage": ["Blindage", 3, 3, "any", "Donne Cible et Bouclier à un serviteur, pour toute la partie.", "meca"],
	"k_court": ["Court-Circuit", 4, 3, "any", "Au prochain combat, l'effet « À sa mort » d'un serviteur se déclenche 2 fois de plus.", "meca"],
	"k_chaine": ["Chaîne de Production", 5, 4, "", "Donne {4/4} à tous vos serviteurs, 2 fois.", "meca"],
	"k_surcharge": ["Surcharge", 5, 4, "", "Donne {3/3} à tous vos serviteurs, 3 fois.", "meca"],
	"k_reacteur_s": ["Réacteur", 6, 10, "", "Remplit votre main de Mécas au hasard.", "meca"],
	# Sorciers
	"w_etincelle": ["Étincelle", 1, 1, "any", "Donne {2/2} à un serviteur.", "sorcier"],
	"w_inversion": ["Résonance", 2, 1, "any", "Donne {2/2} à un serviteur, et +1/+1 de plus pour chaque sort déjà lancé ce tour.", "sorcier"],
	"w_pacte": ["Pacte Arcanique", 3, 2, "any", "Donne {4/4} à un serviteur.", "sorcier"],
	"w_echo": ["Écho", 3, 2, "", "Le prochain sort que vous lancez a son effet une fois de plus.", "sorcier"],
	"w_pluie": ["Pluie d'Étoiles", 4, 3, "", "Donne {2/2} à tous vos serviteurs.", "sorcier"],
	"w_transmut": ["Transmutation", 4, 2, "", "Au prochain combat, une copie de votre premier serviteur mort est invoquée à sa place.", "sorcier"],
	"w_sacrifice": ["Sacrifice", 6, 3, "any", "Détruit un de vos serviteurs et donne son ATQ et ses PV à votre autre serviteur le plus fort.", "sorcier"],
	"w_rituel": ["Grand Rituel", 7, 2, "", "La Puissance gagne +2/+2.", "sorcier"],
	# Neutres
	"s_canard": ["Canard", 1, 1, "", "+2 or.", ""],
	"s_benediction": ["Bénédiction", 1, 1, "any", "Donne {1/1} à un serviteur.", ""],
	"s_fortification": ["Fortification", 2, 2, "any", "Donne {3/3} et Cible à un serviteur.", ""],
	"s_nain": ["Nain", 2, 5, "", "+1 or maximum.", ""],
	"s_buff_vie": ["Sérum de Vie", 2, 2, "", "La Puissance gagne +1 PV.", ""],
	"s_buff_degats": ["Sérum de Rage", 2, 2, "", "La Puissance gagne +1 ATQ.", ""],
	"x_provoc": ["Cible", 2, 1, "any", "Donne Cible et {0/2} à un serviteur.", ""],
	"s_frappe": ["Frappe Divine", 3, 3, "any", "Donne {5/5} à un serviteur.", ""],
	"s_pluie_or": ["Pluie d'Or", 6, 10, "", "+3 or maximum.", ""],
	"s_bouclier": ["Gemme de Mana", 3, 2, "any", "Donne Bouclier à un serviteur, pour toute la partie.", ""],
	"x_ordre": ["Ordre de Tir", 3, 3, "", "La Puissance gagne +2/+2.", ""],
	"s_grimoire": ["Grimoire", 4, 3, "", "Ajoute à votre main 3 sorts au hasard de niveau 1 à 3.", ""],
	"s_buff_double": ["Sérum Double", 4, 4, "", "La Puissance gagne +3/+3.", ""],
	"s_heritage": ["Héritage", 4, 4, "any", "Détruit un de vos serviteurs et donne son ATQ et ses PV à un autre de vos serviteurs, au hasard.", ""],
	"s_metamorphose": ["Métamorphose", 4, 2, "any", "Change un serviteur, posé ou à vendre, en un serviteur au hasard du niveau au-dessus (niveau 8 au maximum). Il garde ses bonus.", ""],
	"s_resurrection": ["Résurrection", 5, 4, "any", "Donne Renaissance à un serviteur, pour toute la partie.", ""],
	"s_imprimante": ["Imprimante", 5, 4, "any", "Ajoute à votre main une copie neuve d'un de vos serviteurs.", ""],
	"s_maitres": ["Appel des Maîtres", 6, 4, "", "Découvrez Brann, Titus ou l'Horloger.", ""],
	"s_fusion": ["Fusion", 6, 3, "any", "Donne 1 niveau de fusion à un serviteur.", ""],
	"s_sabbat": ["Sabbat", 7, 0, "", "Remplace les cartes à vendre par 7 sorts à 1 or.", ""],
	"s_speciale": ["Spéciale", 7, 5, "", "Ajoute 1 carte spéciale au hasard à votre main.", ""],
	"s_temple": ["Temple", 7, 10, "", "Votre taverne passe au niveau 8, celui des créatures légendaires.", ""],
}

const KEYWORDS := {
	"cri": ["Une fois posé", "Se déclenche quand vous posez la carte sur le plateau."],
	"rale": ["À sa mort", "Se déclenche quand le serviteur meurt au combat."],
	"tour": ["Début du tour", "Se déclenche à chaque retour à la taverne."],
	"fin": ["Fin du tour", "Se déclenche quand vous lancez le combat."],
	"combat": ["Début du combat", "Se déclenche avant la première attaque."],
	"provocation": ["Cible", "Les ennemis doivent attaquer ce serviteur en premier."],
	"bouclier": ["Bouclier", "Annule le prochain coup reçu. Chaque charge annule un coup (3 au maximum, 5 pour les Mécas)."],
	"renaissance": ["Renaissance", "À sa mort, revient en combat avec 1 PV. Chaque charge sert une fois par combat (2 au maximum, 5 pour les Morts-vivants)."],
	"distance": ["Distance", "Attaque sans subir de riposte."],
	"vente": ["Vente", "Se déclenche quand vous vendez la carte."],
	"aura": ["Aura", "Actif tant que la carte est sur le plateau."],
}

## Cartes qui en créent d'autres : jamais tirées par une autre carte, sinon les chaînes ne
## finiraient jamais.
const MAKERS := ["h_recruteur", "h_instructeur", "h_stratege", "n_druide_lune", "b_hyene", "m_fossoyeur", "k_assembleur", "w_invocatrice",
	"grimoire", "w_familier", "w_erudit", "x_medium", "x_urne", "x_colporteur", "x_menestrel",
	"photocopieuse", "x_collectionneuse", "h_veteran", "h_scientifique", "n_marais", "m_banshee",
	"n_mere", "reroll1", "reroll2", "reroll3", "reroll4", "reroll5", "reroll6", "reroll7", "reroll8",
	"genie", "t_recrutement", "b_oeuf", "k_plan", "s_grimoire", "b_dresseuse", "w_conjurateur",
	"h_sergent", "b_maitre", "n_semeuse", "m_crypte", "k_contremaitre", "w_convocateur", "m_exhume",
	"w_appel", "h_renforts", "b_ruee", "n_bourgeon", "k_ligne", "w_portail", "s_imprimante",
	"t_clonage", "s_sabbat", "m_rat", "m_croque", "m_goule", "b_berger", "b_chef", "k_turbine",
	"aigle", "x_mineur", "k_reacteur", "heraut", "x_mecene", "x_aubergiste", "m_faucheuse", "b_os",
	"k_huile", "k_reacteur_s", "clone", "m_fosse", "s_speciale", "s_maitres"]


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
	"sp_martyr": "martyr", "sp_peste": "m_faucheuse", "sp_merlin": "poseidon", "s_maitres": "brann", "s_heritage": "x_sacrificateur", "k_condensateur": "k_blindage", "k_generateur": "k_drone",
	"b_matriarche": "b_louve", "b_fenrir": "loup_garou", "b_hydre": "b_serpent", "h_instructeur": "h_veteran", "h_championne": "paladin", "h_stratege": "h_general",
	"k_forteresse": "k_tank", "k_colosse": "k_titan", "k_vaisseau": "k_grue", "m_reine": "m_banshee", "m_abomination": "demon", "m_roi_os": "squelette",
	"n_gardienne": "n_dryade", "n_treant": "chene", "n_gaia": "n_mere", "w_runiste": "w_enchanteresse", "w_archonte": "w_archimage", "w_dame": "w_sorciere"}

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
	# Médecin et Forgeron : la fusion ajoute un serviteur, pas des stats.
	if AIMED.has(id) or id in ["h_medecin", "forgeron"]:
		return 1
	if "cri" in tags(id):
		return mini(s, 2)
	var step := 0.3 + 0.14 * tier(id)
	if is_steady(id):
		step *= 0.5
	return ceili(1.0 + (s - 1) * step - 0.001)


## Multiplicateur des bonus de Forêt. Ils ne reçoivent jamais la Puissance : c'est la fusion qui les
## fait monter, à chaque niveau, même pour « Fin du tour ».
static func forest_mult(stars: int, id: String) -> int:
	# « Une fois posé » : doublé à la fusion, comme partout.
	if not is_spell(id) and "cri" in tags(id):
		return mini(stars, 2)
	return ceili(1.0 + (clampi(stars, 1, 10) - 1) * (1.0 + 0.5 * tier(id)) - 0.001)


## Nombre de cibles d'un effet « Une fois posé » ciblé.
static func targets(stars: int) -> int:
	return 2 if stars >= 2 else 1


## Bonus que donnera le prochain allié mort, pour une carte dont le montant grandit pendant le combat.
static func current(c: CardInst) -> int:
	return mult(c.stars, c.id) * (1 + (c.counter + 1) / 3) if c.id == "loup_garou" else 0


## Compteur d'une carte qui se déclenche toutes les X fois : [où elle en est, X], ou (0, 0).
## tally : compteurs de la partie (voir CombatSim.tally), avec l'or dépensé et les Technologies.
static func progress(c: CardInst, tally: Dictionary) -> Vector2i:
	var n := 0
	var every := 0
	match c.id:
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
		"w_apprentie", "naga", "poseidon":
			n = c.memo
			every = 5
		"x_veilleur", "sp_midas", "sp_bourreau", "demolisseur", "vague", "alien":
			n = c.memo
			every = 3
		"b_fenrir":
			n = c.counter
			every = 5
		"loup_garou":
			# Compteur du combat : il repart à zéro en taverne.
			n = c.counter
			every = 3
		"x_investisseur":
			n = c.memo % 10
			every = 3
		"thor":
			n = int(tally.get("spent", 0))
			every = 10
		"t_omega":
			n = int(tally.get("tech", 0))
			every = 5
	return Vector2i(n % every, every) if every > 0 else Vector2i.ZERO


## Nombre d'unités d'un effet (<2> dans les textes) : +1 tous les 3 niveaux de fusion.
static func count(base: int, stars: int) -> int:
	return base + (clampi(stars, 1, 10) - 1) / 3


## Effets qui reviennent souvent sans en avoir le mot-clé.
const STEADY := ["b_fenrir", "b_hydre", "h_championne", "k_forteresse", "k_colosse", "m_abomination", "w_runiste", "w_archonte",
	"thor", "necromancien", "vampire", "main", "loup_garou", "x_ange", "clown", "sp_midas", "sp_martyr",
	"b_hyene", "n_marais", "m_banshee", "aigle", "alien", "w_familier", "w_erudit", "reroll1", "x_mineur", "reroll2", "x_colporteur", "reroll3", "reroll4", "x_urne", "reroll5", "reroll6", "x_oracle", "reroll7", "reroll8", "sp_bourreau"]
static var _steady := {}

## Effet qui revient à chaque tour ou qui crée des cartes : sa fusion monte plus doucement.
static func is_steady(id: String) -> bool:
	if not _steady.has(id):
		var t: Array = tags(id)
		_steady[id] = id in STEADY or "fin" in t or "tour" in t or "aura" in t
	return _steady[id]


## L'Arbre est le seul serviteur dont les copies ne fusionnent pas : il faut en poser beaucoup.
static func can_fuse(id: String) -> bool:
	return id != "arbre"


## Niveau de fusion maximum : les cartes « Une fois posé » s'arrêtent au niveau 2.
static func max_stars(id: String) -> int:
	return 2 if not is_spell(id) and "cri" in tags(id) else 1 << 30


## Part de la Forêt que reçoit un Arbre selon sa fusion : 1 jusqu'au niveau 4, 2 jusqu'au 8, 3 ensuite.
## Plus douce que mult() : la Forêt grandit déjà toute la partie.
## Le Tréant Ancestral reçoit le triple d'un Arbre.
static func tree_mult(stars: int, id := "") -> int:
	return ceili(mini(stars, 10) / 4.0) * (3 if id == "n_treant" else 1)


## Les cartes qui profitent de la Forêt.
static func is_tree(id: String) -> bool:
	return id in ["arbre", "geant_glace", "vague", "chene", "n_treant", "golem"]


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
const CAPS := {"h_championne": 3, "h_stratege": 3, "w_dame": 3, "n_treant": 100, "n_gaia": 100, "m_banshee": 2, "n_marais": 2, "x_menestrel": 2, "chene": 2, "sapin": 2, "n_ecureuil": 2, "sylvain": 3, "dieu_nature": 3, "m_croque": 3, "demon": 3, "aigle": 3, "bombe": 30,
	"k_mine": 3, "w_sorciere": 3, "w_archimage": 3, "x_mecene": 3,
	"baron": 100, "dragon": 100, "dino": 100, "mecagodzilla": 100, "k_titan": 100}
## Maximum du nombre d'unités <n>.
const COUNT_CAPS := {"m_cavalier": 3}
## Nombre de fois (§ dans les textes) : [au départ, maximum]. Chaque niveau de fusion en ajoute une.
const REPEATS := {"k_grue": [2, 3], "brann": [2, 3], "titus": [2, 3], "x_horloger": [2, 3]}
## Entraînement gagné à chaque fusion d'un Humain : l'Humain qui fusionne reçoit ensuite tout le compteur.
const DRILL_STEP := 3
## Mots expliqués sous la description d'une carte qui les emploie : [mot cherché, titre, explication].
const GLOSSARY := [
	["Entraînement", "Entraînement", "Monte à chaque fusion d'un Humain, qui gagne alors autant d'ATQ et de PV."],
	["Puissance", "Puissance", "S'ajoute à chaque bonus d'ATQ et de PV que vos cartes donnent ou gagnent."],
	["Forêt", "Forêt", "Bonus reçu par tous vos Arbres, même ceux à venir, pour toute la partie."],
	["Fléau", "Fléau", "ATQ et PV en plus pour tous vos Morts-vivants, même ceux à venir, pour toute la partie."],
	["or maximum", "Or maximum", "L'or que vous recevez à chaque tour, pour toute la partie."],
	["de fusion", "Niveau de fusion", "Monte quand vous réunissez des copies d'une carte. Son effet devient plus fort."],
	["écouvrez", "Découvrir", "Choisissez une des cartes proposées : elle rejoint votre main."],
	["au hasard à votre main", "Cartes au hasard", "Elles sont de votre niveau de taverne ou moins."],
	["Technologie", "Technologie", "Les sorts des Humains."],
]
## Pluriels irréguliers ou de plusieurs mots, après un nombre.
const PLURALS := {"autre Corbeau": "autres Corbeaux", "autre Feu Follet": "autres Feux Follets", "carte spéciale": "cartes spéciales",
	"Mort-vivant": "Morts-vivants"}
const COUNTED := ["Arbre", "Bête", "Humain", "Méca", "Sorcier", "Loup", "Squelette", "sort", "serviteur", "allié", "souhait", "carte", "copie", "charge", "Destrier"]


## Valeur de [base] pour ce niveau de fusion, plafonnée.
static func amount(id: String, base: int, stars: int) -> int:
	# Tavernier : +1 par niveau de fusion, au lieu de se multiplier.
	if id == "x_tavernier":
		return base + clampi(stars, 1, 10) - 1
	return mini(base * mult(stars, id), CAPS.get(id, 1 << 50))


## Nombre d'unités <base> pour ce niveau de fusion, plafonné.
static func units(id: String, base: int, stars: int) -> int:
	return mini(count(base, stars), COUNT_CAPS.get(id, 1 << 50))


## Nombre de fois d'un effet répété, plafonné.
## Brann, Titus et l'Horloger ne triplent qu'au niveau de fusion 5 : avant, c'était trop fort trop tôt.
const MASTERS := ["brann", "titus", "x_horloger"]
static func repeats(id: String, stars: int) -> int:
	if id in MASTERS:
		return 3 if stars >= 5 else mini(1 + stars, 2)
	return mini(REPEATS[id][0] + stars - 1, REPEATS[id][1])


## Explications des mots employés par une carte, sans les mots-clés déjà affichés.
static func glossary(id: String, stars: int, known: Array) -> Array:
	var s := describe(id, stars)
	var out := []
	for k: String in ["provocation", "bouclier", "renaissance"]:
		if not k in known and (KEYWORDS[k][0] as String) in s:
			out.append(KEYWORDS[k])
	for g: Array in GLOSSARY:
		if (g[0] as String) in s:
			out.append([g[1], g[2]])
	return out


## Choisit la bonne version des passages ‹seule|fusionnée› ou ‹départ|niveau 5|niveau 10›.
static func pick(s: String, stars: int) -> String:
	for m in RegEx.create_from_string("‹([^›]*)›").search_all(s):
		var v := m.get_string(1).split("|")
		var i := int(stars >= 2) if v.size() == 2 else int(stars >= 5) + int(stars >= 10)
		s = s.replace(m.get_string(), v[i])
	return s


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
	s = pick(s, stars)
	var full := false
	if REPEATS.has(id):
		s = s.replace("§", str(repeats(id, stars)))
		full = repeats(id, stars) == REPEATS[id][1]
	if id in MASTERS and full:
		s = s.replace(" (3 fois à partir du niveau de fusion 5)", "")
	if exists(id) and is_tree(id) and tree_mult(stars, id) > 1:
		s = s.replace("bonus de Forêt (×3)", "bonus de Forêt").replace("bonus de Forêt", "bonus de Forêt (×%d)" % tree_mult(stars, id))
	for m in RegEx.create_from_string("\\{(\\d+)/(\\d+)\\}").search_all(s):
		var forest := "Forêt gagne " + m.get_string() in s
		var k := forest_mult(stars, id) if forest else mult(stars, id)
		var a := int(m.get_string(1)) * k + (0 if forest else power_atk)
		var h := int(m.get_string(2)) * k + (0 if forest else power_hp)
		s = s.replace(m.get_string(), stat_text(a, h))
	for pair: Array in [["\\[(\\d+)\\]", amount, CAPS], ["<(\\d+)>", units, COUNT_CAPS]]:
		var re := RegEx.create_from_string(pair[0])
		var m := re.search(s)
		while m:
			var n: int = pair[1].call(id, int(m.get_string(1)), stars)
			var rest := _plural(s.substr(m.get_end() + 1), n)
			var gap := s.substr(m.get_end(), 1)
			if n == pair[2].get(id, 0):
				full = true
			s = s.substr(0, m.get_start()) + str(n) + gap + rest
			m = re.search(s)
	if full:
		# Limite atteinte : on le dit au lieu de répéter le nombre.
		s = RegEx.create_from_string("\\(jusqu'à [^)]* en fusionnant\\)").sub(s, "(maximum atteint)")
	return s
