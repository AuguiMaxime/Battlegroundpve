extends SceneTree
## Écrit assets_manquants.txt : les cartes, boss et héros qui n'ont pas encore leur propre image.
##   godot --headless --path . --script res://tools/list_assets.gd

const OUT := "res://assets_manquants.txt"


func _has(id: String) -> bool:
	return ResourceLoader.exists("res://assets/cards/%s.webp" % id)


## Nom lisible d'une image : celui de sa carte, sinon celui du boss qui la porte.
func _name(id: String) -> String:
	return Cards.card_name(id) if Cards.exists(id) and not Bosses.LIST.has("boss_" + id) else Bosses.LIST["boss_" + id]["name"] if Bosses.LIST.has("boss_" + id) and not Cards.MINIONS.has(id) else Cards.card_name(id)


func _init() -> void:
	var hints := _hints()
	var t := "IMAGES MANQUANTES DE MINI BATTLEGROUND\n\n"
	t += "Format : 400 x 600 pixels (portrait), en .webp. Nommez le fichier avec le code de la carte,\n"
	t += "par exemple x_banquier.webp, et déposez-le dans assets/cards. Le jeu le prend tout seul.\n"
	t += "Pour des images .png, envoyez-les à Claude, qui les convertira.\n"
	t += "En attendant, ces cartes empruntent l'image de Reroll I (le gobelin), sauf mention contraire.\n"
	var groups := [["SERVITEURS", Cards.MINIONS.keys()], ["CARTES SPÉCIALES", Cards.SPECIALS.keys()], ["SORTS", Cards.SPELLS.keys()], ["INVOCATIONS", Cards.TOKENS.keys()]]
	var total := 0
	for g: Array in groups:
		var missing: Array = (g[1] as Array).filter(func(id: String) -> bool: return not _has(id))
		total += missing.size()
		t += "\n\n%s SANS IMAGE (%d)\n" % [g[0], missing.size()]
		var by_set := {}
		for id: String in missing:
			var s := Cards.genre(id)
			by_set[s] = by_set.get(s, []) + [id]
		for s: String in ["humain", "bete", "nature", "mort", "meca", "sorcier", ""]:
			if not by_set.has(s):
				continue
			t += "\n%s\n" % (Sets.LIST[s]["name"] if s != "" else "Neutres")
			for id: String in by_set[s]:
				var line := "- %s (code : %s)" % [Cards.card_name(id), id]
				if hints.has(id) or hints.has(Cards.card_name(id)):
					line += " : %s" % hints.get(id, hints.get(Cards.card_name(id)))
				if Cards.ART_ALIAS.has(id) and _has(Cards.ART_ALIAS[id]):
					line += " (utilise l'image de %s)" % _name(Cards.ART_ALIAS[id])
				t += line + "\n"
	t += "\n\nBOSS QUI EMPRUNTENT UNE IMAGE (%d)\n" % Bosses.LIST.keys().filter(func(id: String) -> bool: return not _has(id)).size()
	t += "Pour leur donner la leur, déposez assets/cards/<code du boss>.webp.\n\n"
	for id: String in Bosses.LIST:
		var b: Dictionary = Bosses.LIST[id]
		if not _has(id):
			t += "- %s (code : %s) : utilise l'image de %s\n" % [b["name"], id, _name(b["art"])]
	t += "\n\nHÉROS QUI EMPRUNTENT UNE IMAGE DE CARTE\n\n"
	for id: String in Heroes.LIST:
		if Heroes.LIST[id].has("art") or not ResourceLoader.exists("res://assets/heroes/%s.webp" % id):
			t += "- %s (code : %s) : à déposer dans assets/heroes/%s.webp\n" % [Heroes.LIST[id]["name"], id, id]
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
	f.store_string(t.replace("\n", "\r\n"))
	f.close()
	print("assets_manquants.txt : %d cartes sans image" % total)
	quit()


## Idées d'illustration notées dans l'ancienne proposition de cartes.txt (« Image : ... »).
func _hints() -> Dictionary:
	# Cartes ajoutées depuis cette proposition.
	var out := {
		"k_condensateur": "un robot bobine qui envoie des éclairs bleus autour de lui",
		"k_generateur": "un gros générateur sur pattes entouré d'un bouclier d'énergie doré",
		"x_sacrificateur": "un prêtre encapuchonné avec un poignard de cérémonie",
		"b_matriarche": "une vieille louve blanche couverte de cicatrices devant ses petits",
		"b_fenrir": "un loup géant noir aux yeux de braise qui brise ses chaînes",
		"b_hydre": "une hydre à trois têtes qui sort d'un marais",
		"h_instructeur": "un sergent sévère qui entraîne des recrues à l'épée",
		"h_championne": "une guerrière en armure dorée qui lève sa lance dans une arène",
		"h_stratege": "un général devant une carte de bataille et des pions",
		"k_forteresse": "un robot château fort avec des tourelles et un grand bouclier",
		"k_colosse": "un immense robot d'acier entouré de plaques de bouclier bleues",
		"k_vaisseau": "un vaisseau mère qui largue des petits robots",
		"m_reine": "une reine squelette sur un trône d'os, lueur verte",
		"m_abomination": "un géant cousu de plusieurs corps, crochets et chaînes",
		"m_roi_os": "un roi squelette avec une couronne et une épée d'os",
		"n_gardienne": "une femme d'écorce qui protège de jeunes arbres",
		"n_treant": "un arbre géant très ancien qui marche, visage dans le tronc",
		"n_gaia": "une déesse de la terre couverte de fleurs et de mousse",
		"w_runiste": "un mage qui grave des runes bleues dans l'air",
		"w_archonte": "un être d'énergie violette en robe de sorcier",
		"w_dame": "une grande sorcière entourée de livres et de cristaux flottants",
		"s_heritage": "une âme lumineuse qui quitte un guerrier pour entrer dans un autre",
		"s_maitres": "Brann, Titus et l'Horloger côte à côte dans une lumière dorée",
	}
	var path := "res://tools/image_hints.txt"
	if not FileAccess.file_exists(path):
		return out
	for block in FileAccess.get_file_as_string(path).replace("\r\n", "\n").split("\n\n"):
		var name := ""
		var image := ""
		for l in block.split("\n"):
			if l.begins_with("Nom : "):
				name = l.substr(6).strip_edges()
			elif l.begins_with("Image : "):
				image = l.substr(8).strip_edges()
		if name != "" and image != "" and not image.begins_with("celle de"):
			out[name] = image
	return out
