class_name Missions
extends RefCounted
## Les missions de la Campagne : chacune a ses 20 manches en quatre chapitres, ses ennemis et son
## boss final. Elles reprennent les règles de Campaign (difficultés, force des vagues, boss des
## manches 5, 10 et 15 tirés au hasard). La dernière est la campagne d'origine, contre Satan.
##
## Ajouter une mission : une entrée de plus dans LIST, avec 4 chapitres de 5 manches chacun.
## Chaque manche est [nom, thème] (thèmes : Campaign.THEMES). La 5e manche d'un chapitre est
## celle du boss : son nom est remplacé par celui du boss, son thème donne l'escorte.
## bosses : les boss possibles aux manches 5, 10 et 15, tirés au hasard. final : le boss de la manche 20. stats : son ATQ et ses PV par rapport à Satan.

const LIST := [
	{"id": "foret", "bosses": [["boss_champi", "boss_croco", "boss_golem"], ["boss_geant", "boss_devoreur", "boss_phenix"], ["boss_charognard", "boss_liche"]], "name": "La Forêt Interdite", "final": "boss_arbre", "stats": [0.8, 0.85],
		"desc": "Les arbres se sont réveillés, et ils n'aiment pas les visiteurs.",
		"ending": "L'Arbre Maudit s'effondre dans un craquement immense. Les sentiers s'ouvrent à nouveau, et les oiseaux reviennent chanter.",
		"chapters": [
			{"name": "L'Orée", "color": Color("6f9a4e"), "intro": "Les bûcherons ne reviennent plus de la forêt. On parle de racines qui bougent la nuit.",
				"rounds": [["Les Pousses", "foret"], ["Champignons", "foret"], ["Sous les Feuilles", "meute"], ["Le Sentier Perdu", "foret"], ["", "foret"]]},
			{"name": "Le Bois Profond", "color": Color("3f7a3a"), "intro": "Plus loin, la lumière ne passe plus. Les bêtes de la forêt suivent vos pas.",
				"rounds": [["Les Ronces", "foret"], ["La Meute Verte", "meute"], ["Clairière", "foret"], ["Les Gardiens", "foret"], ["", "meute"]]},
			{"name": "Les Marais", "color": Color("4f7a5a"), "intro": "La forêt se noie dans un marais. Quelque chose y pourrit depuis longtemps.",
				"rounds": [["Brume", "marais"], ["Les Noyés", "marais"], ["Le Gué", "foret"], ["Eaux Mortes", "marais"], ["", "foret"]]},
			{"name": "Le Cœur de la Forêt", "color": Color("2e5a2a"), "intro": "Au centre, un arbre plus vieux que le monde vous attend. Ses racines tiennent toute la forêt.",
				"rounds": [["Racines", "foret"], ["Les Anciens", "foret"], ["La Grande Chasse", "chasse"], ["Le Bois Sacré", "foret"], ["L'Arbre Maudit", "foret"]]},
		]},
	{"id": "royaume", "bosses": [["boss_assassin", "boss_boucher", "boss_golem"], ["boss_reflet", "boss_vampire", "boss_pilleur"], ["boss_titan", "boss_thor"]], "name": "Le Royaume Déchu", "final": "boss_briseur", "stats": [0.8, 0.85],
		"desc": "Le roi a disparu, et sa garde attaque tous ceux qui approchent du château.",
		"ending": "Le Briseur tombe à genoux devant le trône vide. La garde dépose les armes, et le royaume vous acclame.",
		"chapters": [
			{"name": "Les Faubourgs", "color": Color("8a7a5a"), "intro": "Les rues sont vides. Des soldats patrouillent et frappent sans prévenir.",
				"rounds": [["Couvre-feu", "garde"], ["La Patrouille", "garde"], ["Ruelles", "ombres"], ["Le Marché", "garde"], ["", "garde"]]},
			{"name": "Les Remparts", "color": Color("7a6a4a"), "intro": "La muraille est tenue par les meilleurs archers du royaume.",
				"rounds": [["Les Archers", "garde"], ["La Herse", "garde"], ["Assassins", "ombres"], ["Le Chemin de Ronde", "garde"], ["", "garde"]]},
			{"name": "La Forge Royale", "color": Color("c9782f"), "intro": "Sous le château, des machines fabriquent une armée de métal pour le nouveau maître.",
				"rounds": [["Étincelles", "usine"], ["Les Enclumes", "usine"], ["La Garde de Fer", "garde"], ["Le Haut Fourneau", "feu"], ["", "usine"]]},
			{"name": "La Salle du Trône", "color": Color("b3342a"), "intro": "Le Briseur a pris le trône. Il écrase les boucliers comme du verre.",
				"rounds": [["Les Gardes d'Élite", "garde"], ["Trahison", "ombres"], ["Le Conseil", "mages"], ["Les Portes d'Or", "garde"], ["Le Briseur", "garde"]]},
		]},
	{"id": "tour", "bosses": [["boss_champi", "boss_clown", "boss_golem"], ["boss_reflet", "boss_phenix", "boss_dragon", "boss_necro"], ["boss_liche", "boss_briseur"]], "name": "La Tour des Mages", "final": "boss_thor", "stats": [0.7, 0.85],
		"desc": "Les apprentis ont perdu le contrôle de leurs sorts. La tour gronde.",
		"ending": "Le tonnerre se tait enfin. Les mages rangent leurs grimoires et vous offrent une place à leur table.",
		"chapters": [
			{"name": "La Bibliothèque", "color": Color("6a5aa8"), "intro": "Les livres s'envolent et les pages brûlent toutes seules.",
				"rounds": [["Pages Volantes", "mages"], ["Les Apprentis", "mages"], ["Feux Follets", "mages"], ["Le Grimoire", "mages"], ["", "mages"]]},
			{"name": "Les Laboratoires", "color": Color("4f6ab8"), "intro": "Des créatures sortent des chaudrons. Certaines ne devraient pas exister.",
				"rounds": [["Potions", "mages"], ["Les Invoqués", "mages"], ["Golems", "foret"], ["Expérience Ratée", "usine"], ["", "mages"]]},
			{"name": "L'Observatoire", "color": Color("3a4f8a"), "intro": "Le ciel se déchire au-dessus de la tour. Les étoiles tombent.",
				"rounds": [["Pluie d'Étoiles", "mages"], ["Le Givre", "glace"], ["Les Astres", "mages"], ["Éclipse", "ombres"], ["", "mages"]]},
			{"name": "Le Sommet", "color": Color("8a3ab8"), "intro": "Tout en haut, le Dieu du Tonnerre a pris la place de l'Archimage.",
				"rounds": [["L'Orage", "mages"], ["Les Archimages", "mages"], ["Foudre", "mages"], ["Le Dernier Escalier", "mages"], ["Le Dieu du Tonnerre", "mages"]]},
		]},
	{"id": "usine", "bosses": [["boss_golem", "boss_boucher", "boss_clown"], ["boss_reflet", "boss_dragon", "boss_geant"], ["boss_titan", "boss_briseur"]], "name": "L'Usine Infernale", "final": "boss_alien", "stats": [0.35, 0.9],
		"desc": "Une usine fabrique des robots jour et nuit. Personne ne sait qui la dirige.",
		"ending": "L'Alien Suprême explose dans un nuage d'étincelles. Les machines s'arrêtent une à une.",
		"chapters": [
			{"name": "Les Entrepôts", "color": Color("8a8a8a"), "intro": "Des caisses partout, et des robots qui les gardent.",
				"rounds": [["Les Caisses", "usine"], ["Robots Gardiens", "usine"], ["Le Quai", "usine"], ["Les Drones", "usine"], ["", "usine"]]},
			{"name": "La Chaîne de Montage", "color": Color("7a7a6a"), "intro": "Chaque minute, une nouvelle machine sort de la chaîne.",
				"rounds": [["Assemblage", "usine"], ["Les Soudeurs", "usine"], ["Bouclier Activé", "mecas"], ["Contrôle Qualité", "usine"], ["", "mecas"]]},
			{"name": "Les Fourneaux", "color": Color("c9782f"), "intro": "La chaleur fait fondre l'acier. Le feu sert d'arme ici.",
				"rounds": [["Braises", "feu"], ["Les Chaudières", "feu"], ["Métal en Fusion", "usine"], ["La Cheminée", "feu"], ["", "usine"]]},
			{"name": "La Salle de Contrôle", "color": Color("4fa88a"), "intro": "Ce n'est pas un humain qui dirige l'usine. C'est quelque chose venu d'ailleurs.",
				"rounds": [["Les Écrans", "usine"], ["Signal Inconnu", "mecas"], ["La Forteresse", "usine"], ["Le Noyau", "mecas"], ["L'Alien Suprême", "usine"]]},
		]},
	{"id": "marais", "bosses": [["boss_champi", "boss_croco", "boss_clown"], ["boss_necro", "boss_pilleur", "boss_vampire"], ["boss_mort", "boss_charognard", "boss_arbre"]], "name": "Les Marais Maudits", "final": "boss_liche", "stats": [0.8, 0.85],
		"desc": "Les morts sortent de l'eau noire, et une reine glacée les commande.",
		"ending": "La Reine Liche se brise comme de la glace. L'eau du marais redevient claire.",
		"chapters": [
			{"name": "Les Berges", "color": Color("5a7a5a"), "intro": "Le brouillard ne se lève jamais ici. On entend des pas dans l'eau.",
				"rounds": [["Brouillard", "marais"], ["Les Noyés", "marais"], ["Champignons Noirs", "foret"], ["La Barque", "marais"], ["", "marais"]]},
			{"name": "Le Cimetière Englouti", "color": Color("6f9a4e"), "intro": "Les tombes ont glissé dans la vase. Leurs occupants en sortent.",
				"rounds": [["Tombes Noyées", "morts"], ["Les Rampants", "morts"], ["Feux de Marais", "marais"], ["La Crypte", "morts"], ["", "morts"]]},
			{"name": "La Cabane de la Sorcière", "color": Color("7a5a8a"), "intro": "Une sorcière vit au milieu du marais. Elle prépare quelque chose.",
				"rounds": [["Chaudron", "mages"], ["Les Corbeaux", "ombres"], ["Malédiction", "marais"], ["Le Rituel", "mages"], ["", "marais"]]},
			{"name": "Le Palais de Glace", "color": Color("4f94b8"), "intro": "Au fond du marais, un palais de glace. La Reine Liche y attend ses nouveaux sujets.",
				"rounds": [["Le Givre", "glace"], ["Les Revenants", "morts"], ["La Cour Glacée", "glace"], ["Les Portes Gelées", "marais"], ["La Reine Liche", "morts"]]},
		]},
	{"id": "chasse", "bosses": [["boss_croco", "boss_boucher", "boss_assassin"], ["boss_geant", "boss_phenix", "boss_dragon"], ["boss_charognard", "boss_abysses", "boss_briseur"]], "name": "La Grande Chasse", "final": "boss_devoreur", "stats": [0.7, 0.8],
		"desc": "Les bêtes sauvages ont un nouveau chef. Il ne laisse rien derrière lui.",
		"ending": "Le Dévoreur pousse un dernier hurlement. Les bêtes retournent dans leurs tanières.",
		"chapters": [
			{"name": "La Plaine", "color": Color("a8984f"), "intro": "Les troupeaux fuient vers le village. Derrière eux, les prédateurs.",
				"rounds": [["Les Hyènes", "chasse"], ["La Savane", "chasse"], ["Les Loups", "meute"], ["Le Point d'Eau", "chasse"], ["", "chasse"]]},
			{"name": "La Jungle", "color": Color("4f8a3a"), "intro": "Sous les arbres géants, chaque buisson cache une paire d'yeux.",
				"rounds": [["Lianes", "foret"], ["Les Gorilles", "chasse"], ["Serpents", "abysses"], ["Le Temple Perdu", "chasse"], ["", "chasse"]]},
			{"name": "Les Montagnes", "color": Color("4f94b8"), "intro": "Le froid ne gêne pas les bêtes. Il les rend plus féroces.",
				"rounds": [["Le Col", "glace"], ["Les Ours", "meute"], ["Avalanche", "glace"], ["Le Nid", "chasse"], ["", "meute"]]},
			{"name": "La Tanière", "color": Color("8a3a2a"), "intro": "Le Dévoreur garde sa tanière. Chaque proie le rend plus fort.",
				"rounds": [["Les Os", "chasse"], ["Pleine Lune", "meute"], ["Les Géants", "chasse"], ["Le Repaire", "chasse"], ["Le Dévoreur", "meute"]]},
		]},
	{"id": "abysses", "bosses": [["boss_croco", "boss_champi", "boss_clown"], ["boss_geant", "boss_dragon", "boss_vampire"], ["boss_liche", "boss_thor"]], "name": "Les Abysses", "final": "boss_abysses", "stats": [0.8, 0.85],
		"desc": "La mer avale les bateaux, et quelque chose remonte des profondeurs.",
		"ending": "La Bête des Abysses redescend au fond des mers pour très longtemps. Les bateaux reprennent la mer.",
		"chapters": [
			{"name": "Le Port", "color": Color("4f7ab8"), "intro": "Les pêcheurs ne sortent plus. Des créatures montent sur les quais.",
				"rounds": [["Les Quais", "abysses"], ["Crocodiles", "abysses"], ["La Tempête", "mages"], ["Le Phare", "abysses"], ["", "abysses"]]},
			{"name": "La Haute Mer", "color": Color("3a5a8a"), "intro": "Au large, les vagues sont hautes comme des tours.",
				"rounds": [["Raz-de-marée", "abysses"], ["Les Pirates", "garde"], ["Le Kraken", "abysses"], ["Le Brouillard", "ombres"], ["", "abysses"]]},
			{"name": "L'Île aux Glaces", "color": Color("4f94b8"), "intro": "Une île de glace dérive vers la côte. Elle n'est pas vide.",
				"rounds": [["La Banquise", "glace"], ["Les Morses", "glace"], ["Nuit Polaire", "glace"], ["Les Profondeurs", "abysses"], ["", "glace"]]},
			{"name": "Le Fond des Mers", "color": Color("1f3a6a"), "intro": "Tout au fond, la Bête des Abysses ouvre les yeux.",
				"rounds": [["Abysses", "abysses"], ["Les Nagas", "abysses"], ["Le Temple Englouti", "mages"], ["Le Gouffre", "abysses"], ["La Bête des Abysses", "abysses"]]},
		]},
	{"id": "glacier", "bosses": [["boss_golem", "boss_croco", "boss_boucher"], ["boss_geant", "boss_phenix", "boss_devoreur"], ["boss_titan", "boss_thor", "boss_briseur"]], "name": "Le Glacier Éternel", "final": "boss_dragon", "stats": [0.85, 0.85],
		"desc": "Un hiver sans fin descend des montagnes. Un dragon dort sous la glace.",
		"ending": "Le Dragon Ancestral s'envole loin vers le nord. Le printemps revient enfin.",
		"chapters": [
			{"name": "Le Premier Gel", "color": Color("8ab8d8"), "intro": "Il neige depuis des semaines, et les loups descendent au village.",
				"rounds": [["Flocons", "glace"], ["Les Loups Blancs", "meute"], ["Le Lac Gelé", "glace"], ["Tempête de Neige", "glace"], ["", "glace"]]},
			{"name": "Les Cols", "color": Color("4f94b8"), "intro": "Le chemin grimpe entre deux murs de glace.",
				"rounds": [["Avalanche", "glace"], ["Les Yétis", "chasse"], ["Le Pont de Glace", "glace"], ["Les Géants", "glace"], ["", "meute"]]},
			{"name": "La Forteresse Gelée", "color": Color("7a8aa8"), "intro": "Une armée attend dans une forteresse prise par les glaces.",
				"rounds": [["Les Sentinelles", "garde"], ["Machines Gelées", "usine"], ["Le Givre", "glace"], ["Le Donjon", "garde"], ["", "glace"]]},
			{"name": "Le Nid du Dragon", "color": Color("b33a2a"), "intro": "Sous le glacier, un dragon plus vieux que les montagnes se réveille.",
				"rounds": [["Les Œufs", "feu"], ["Les Écailles", "glace"], ["Souffle de Feu", "feu"], ["Le Trésor", "glace"], ["Le Dragon Ancestral", "feu"]]},
		]},
	{"id": "nuit", "bosses": [["boss_assassin", "boss_clown", "boss_boucher"], ["boss_vampire", "boss_necro", "boss_pilleur"], ["boss_liche", "boss_charognard"]], "name": "La Nuit Rouge", "final": "boss_mort", "stats": [0.8, 0.85],
		"desc": "La lune est rouge, les vampires sortent, et la Mort elle-même marche avec eux.",
		"ending": "La Mort range sa faux et disparaît dans la brume. Le soleil se lève sur le village.",
		"chapters": [
			{"name": "Le Crépuscule", "color": Color("8a4a5a"), "intro": "Le soleil se couche plus tôt chaque jour. Les ombres s'allongent.",
				"rounds": [["Les Ombres", "ombres"], ["Chauves-souris", "ombres"], ["Les Rampants", "morts"], ["La Chapelle", "ombres"], ["", "ombres"]]},
			{"name": "Le Manoir", "color": Color("6a2a3a"), "intro": "Un comte invite tout le village à un bal. Personne n'en revient.",
				"rounds": [["Le Bal", "ombres"], ["Les Invités", "ombres"], ["La Cave", "morts"], ["Les Portraits", "ombres"], ["", "ombres"]]},
			{"name": "Les Catacombes", "color": Color("5a5a4a"), "intro": "Sous le manoir, des kilomètres de couloirs remplis d'os.",
				"rounds": [["Les Os", "morts"], ["Les Gardiens", "morts"], ["Le Labyrinthe", "marais"], ["L'Ossuaire", "morts"], ["", "morts"]]},
			{"name": "Minuit", "color": Color("8a1a1a"), "intro": "À minuit, la Mort vient chercher son dû.",
				"rounds": [["La Lune Rouge", "ombres"], ["Les Damnés", "demons"], ["Le Glas", "morts"], ["La Dernière Heure", "ombres"], ["La Mort", "morts"]]},
		]},
]

## La campagne d'origine, toujours en dernier : ses données restent dans Campaign.
const SATAN := "enfers"


static func ids() -> Array:
	var out := LIST.map(func(m: Dictionary) -> String: return m["id"])
	out.append(SATAN)
	return out


static func get_mission(id: String) -> Dictionary:
	for m: Dictionary in LIST:
		if m["id"] == id:
			return m
	return {"id": SATAN, "name": "La Chute de Satan", "final": "boss_satan", "stats": [1.0, 1.0],
		"desc": "La campagne d'origine : du cimetière jusqu'aux Enfers.", "ending": Campaign.ENDING, "chapters": Campaign.CHAPTERS}


## Les 20 manches d'une mission : [nom, thème].
static func rounds(id: String) -> Array:
	var m := get_mission(id)
	if not m["chapters"][0].has("rounds"):
		return Campaign.LIST
	var out := []
	for c: Dictionary in m["chapters"]:
		out.append_array(c["rounds"])
	return out


## Clé des records : la campagne d'origine garde ses anciens records par difficulté.
static func record_key(id: String, difficulty: String) -> String:
	return difficulty if id == SATAN else "%s|%s" % [id, difficulty]
