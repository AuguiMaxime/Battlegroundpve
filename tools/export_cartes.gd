extends SceneTree
## Écrit cartes.txt à partir des cartes du jeu : la liste à lire et à modifier dans le Bloc-notes.
##   godot --headless --path . --script res://tools/export_cartes.gd -- --ecraser
## Sans --ecraser, refuse d'écraser un fichier existant, qui peut contenir des modifications.
## Garde l'introduction et les « Principe » du fichier existant : seules les cartes sont réécrites.

const OUT := "res://cartes.txt"
const LINE := "============================================================"
const TARGETS := {"": "aucune", "any": "un serviteur", "arbre": "un Arbre", "humain": "un Humain", "bete": "une Bête",
	"nature": "une carte Nature", "mort": "un Mort-vivant", "meca": "un Méca", "sorcier": "un Sorcier"}
const SPELL_TITLES := {"humain": "sorts Technologie", "bete": "sorts des Bêtes", "nature": "sorts de la Nature",
	"mort": "sorts des Morts-vivants", "meca": "sorts des Mécas", "sorcier": "sorts des Sorciers", "": "sorts neutres"}
const MOMENTS := {"debut": "Début de partie", "milieu": "Milieu de partie", "fin": "Fin de partie", "dernier": "Dernier boss"}

var _old := ""


func _init() -> void:
	if FileAccess.file_exists(OUT):
		if not "--ecraser" in OS.get_cmdline_user_args():
			print("cartes.txt existe déjà : rien n'a été écrit. Ajouter -- --ecraser.")
			quit(1)
			return
		_old = FileAccess.get_file_as_string(OUT).replace("\r\n", "\n").trim_prefix("\uFEFF")
	var t := _intro() + _heroes() + _bonuses()
	for s: String in Sets.LIST:
		var info: Dictionary = Sets.LIST[s]
		var ids := Sets.cards(s)
		var spells := Sets.spells(s)
		var title := "SET : %s (%d cartes, %d sorts)" % [(info["name"] as String).to_upper(), ids.size(), spells.size()]
		t += _title(title) + _principle("SET : %s " % (info["name"] as String).to_upper())
		t += "Synergie « %s » : %s\n" % [info["power"], info["desc"]]
		for i in 3:
			t += "- %d %s sur le plateau : %s\n" % [Sets.steps(s)[i], info["name"], Sets.text(s, i + 1)]
		t += _minions(ids) + "\n--- %s ---\n" % SPELL_TITLES[s] + _spells(spells)
	var neutral := Cards.MINIONS.keys().filter(func(id: String) -> bool: return Cards.genre(id) == "")
	var nspells := Cards.SPELLS.keys().filter(func(id: String) -> bool: return Cards.genre(id) == "")
	t += _title("CARTES NEUTRES (%d cartes, %d sorts)" % [neutral.size(), nspells.size()]) + _principle("CARTES NEUTRES")
	t += _minions(neutral) + "\n--- %s ---\n" % SPELL_TITLES[""] + _spells(nspells)
	t += _title("CARTES SPÉCIALES (%d cartes)" % Cards.SPECIALS.size()) + "Jamais vendues à la taverne : seuls le Génie, l'Aubergiste, le sort Spéciale et le Maître du Jeu en donnent.\n" + _minions(Cards.SPECIALS.keys(), false)
	t += _title("INVOCATIONS (%d cartes)" % Cards.TOKENS.size()) + "Jamais vendues à la taverne.\n" + _minions(Cards.TOKENS.keys(), false)
	t += _title("BOSS (%d)" % Bosses.LIST.size())
	t += "Les boss sont tirés au hasard à chaque partie, et le même ne revient pas deux fois avant d'avoir vu les autres.\n"
	t += "- Campagne : 10 missions, boss des manches 5, 10 et 15 au hasard, boss final de la mission à la manche 20 (Satan pour la dernière).\n- Survie : tours 5, 10 et 13 au hasard, Satan au tour 15.\n"
	t += "- Marathon : un boss au hasard toutes les 5 étapes, Satan compris.\n"
	t += "Leur force dépend de la manche. Leur pouvoir est affiché avant le combat pour que vous puissiez vous préparer.\n"
	for id: String in Bosses.LIST:
		var b: Dictionary = Bosses.LIST[id]
		t += "\nNom : %s\nCode : %s\nMoment : %s\nPouvoir : %s\nImage : %s\n" % [b["name"], id, MOMENTS[b["when"]], b["power"], b["art"]]
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	# Marque UTF-8 et fins de ligne Windows, pour les accents dans le Bloc-notes.
	f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
	f.store_string(t.replace("\n", "\r\n"))
	f.close()
	print("cartes.txt : %d serviteurs, %d sorts, %d invocations, %d boss" % [Cards.MINIONS.size(), Cards.SPELLS.size(), Cards.TOKENS.size(), Bosses.LIST.size()])
	quit()


## L'introduction du fichier existant, avec la liste des types tenue à jour.
func _intro() -> String:
	var cut := _old.find("\n" + LINE)
	var t := _old.substr(0, cut) if cut > 0 else "LISTE DES CARTES DE MINI BATTLEGROUND\n"
	t = t.replace("PROPOSITION DE REFONTE : rien n'est encore changé dans le jeu.", "Ce fichier décrit les cartes telles qu'elles sont dans le jeu.")
	var a := t.find("LES TYPES\n")
	var b := t.find("\n\n", a)
	if a >= 0 and b > a:
		var types := Cards.KEYWORDS.values().map(func(k: Array) -> String: return "- %s : %s" % k)
		t = t.substr(0, a) + "LES TYPES\n" + "\n".join(types) + t.substr(b)
	return t.strip_edges(false, true) + "\n"


## Les héros, avec les nombres du premier tour.
func _heroes() -> String:
	var t := _title("HÉROS (%d)" % Heroes.LIST.size())
	t += "Le pouvoir s'utilise une fois par tour, à la taverne, sauf s'il est « automatique » ou « passif » : il agit alors tout seul. Les nombres sont ceux du tour 1 ; « Augmente » veut dire +1 à chaque fois.\n"
	for id: String in Heroes.LIST:
		var h: Dictionary = Heroes.LIST[id]
		t += "\nNom : %s\nCode : %s\nTitre : %s\nNom du pouvoir : %s\nCoût du pouvoir : %s\nPouvoir : %s\n" % [h["name"], id, h["title"], h["power"], ("0, %s" % Heroes.price_text(id)) if Heroes.is_auto(id) else str(h["cost"]), Heroes.text(id)]
	return t


## Ce qui est proposé entre deux combats : bonus et rencontres. Et les souhaits du Génie.
func _bonuses() -> String:
	var t := _title("BONUS ENTRE DEUX COMBATS (%d)" % Bonuses.LIST.size())
	t += "Proposés aux manches 6 et 12 de la campagne, et toutes les 5 étapes du Marathon : 4 au hasard, vous en gardez 1.\n"
	t += _options(Bonuses.LIST.keys())
	t += _title("RENCONTRES ENTRE DEUX COMBATS (%d)" % Events.LIST.size())
	t += "En campagne, après les manches 3, 7, 9, 12, 14 et 18. Chaque rencontre propose ses choix, vous en gardez 1.\n"
	for id: String in Events.LIST:
		var e: Dictionary = Events.LIST[id]
		t += "\n--- Rencontre : %s ---\n" % e["name"] + _options(e["options"])
	t += _title("SOUHAITS DU GÉNIE (%d)" % Bonuses.WISHES.size()) + _options(Bonuses.WISHES.keys())
	return t


func _options(ids: Array) -> String:
	var t := ""
	for id: String in ids:
		t += "\nNom : %s\nCode : %s\nEffet : %s\n" % [Bonuses.info(id)[0], id, Bonuses.info(id)[1]]
	return t


## La ligne « Principe » de la section du fichier existant.
func _principle(title: String) -> String:
	var at := _old.find("\n" + title)
	if at < 0:
		return ""
	var p := _old.find("Principe :", at)
	var next := _old.find("\nNom :", at)
	if p < 0 or (next >= 0 and p > next):
		return ""
	return _old.substr(p, _old.find("\n", p) - p) + "\n\n"


func _title(text: String) -> String:
	return "\n\n%s\n%s\n%s\n" % [LINE, text, LINE]


func _sort(ids: Array) -> Array:
	var order := ids.duplicate()
	var out := ids.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		return Cards.tier(a) < Cards.tier(b) if Cards.tier(a) != Cards.tier(b) else order.find(a) < order.find(b))
	return out


## Le texte brut, avec les bonus écrits comme « +[2]/+[1] » : multipliés par le niveau de fusion.
func _effect(id: String) -> String:
	var s: String = Cards.row(id)[4] if Cards.is_spell(id) else Cards.row(id)[6]
	if Cards.REPEATS.has(id):
		s = s.replace("§", str(Cards.REPEATS[id][0]))
	# Les passages qui changent avec la fusion : la carte seule, puis la carte fusionnée.
	if s.contains("‹"):
		var fused := Cards.pick(s, 2)
		s = Cards.pick(s, 1)
		if fused != s:
			s += "\nEffet fusionné : " + fused
	if Cards.EVOLUTIONS.has(id):
		for i in 2:
			var e: Array = Cards.EVOLUTIONS[id][i]
			s += "\nÉvolution au niveau %d : %s : %s" % [5 if i == 0 else 10, e[0], e[1]]
	for m in RegEx.create_from_string("\\{(\\d+)/(\\d+)\\}").search_all(s):
		var a := int(m.get_string(1))
		var h := int(m.get_string(2))
		var txt := "+[%d]/+[%d]" % [a, h] if a > 0 and h > 0 else "+[%d] ATQ" % a if a > 0 else "+[%d] PV" % h
		s = s.replace(m.get_string(), txt)
	return s


func _set_name(id: String) -> String:
	var g := Cards.genre(id)
	return Sets.LIST[g]["name"] if g != "" else "Neutre"


func _minions(ids: Array, shop := true) -> String:
	var t := ""
	for id: String in _sort(ids):
		var r := Cards.row(id)
		var tags: Array = r[5].map(func(k: String) -> String: return Cards.KEYWORDS[k][0])
		t += "\nNom : %s\nCode : %s\nSet : %s\n" % [r[0], id, _set_name(id)]
		if shop:
			t += "Niveau : %d\nCoût : %d\n" % [r[3], r[4]]
		t += "Attaque : %d\nVie : %d\nType : %s\nEffet : %s\n" % [r[1], r[2], ", ".join(tags) if not tags.is_empty() else "aucun", _effect(id)]
	return t


func _spells(ids: Array) -> String:
	var t := ""
	for id: String in _sort(ids):
		t += "\nNom : %s\nCode : %s\nSet : %s\nNiveau : %d\nCoût : %d\nCible : %s\nEffet : %s\n" % [
			Cards.card_name(id), id, _set_name(id), Cards.tier(id), Cards.cost(id), TARGETS.get(Cards.target_kind(id), "un serviteur"), _effect(id)]
	return t
