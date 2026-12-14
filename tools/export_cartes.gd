extends SceneTree
## Écrit cartes.txt : la liste de toutes les cartes, à lire et à modifier dans le Bloc-notes.
##   godot --headless --path . --script res://tools/export_cartes.gd
## Refuse d'écraser un fichier existant, qui peut contenir des modifications. Ajouter -- --ecraser pour forcer.

const OUT := "res://cartes.txt"
const LINE := "============================================================"
const INTRO := """LISTE DES CARTES DE MINI BATTLEGROUND

COMMENT S'EN SERVIR
- Modifier une carte : changez ce que vous voulez après les deux-points.
- Ajouter une carte : copiez le modèle vide ci-dessous dans le bon set et remplissez-le.
- Supprimer une carte : effacez son bloc, ou écrivez SUPPRIMER à côté de son nom.
- Ne touchez pas à la ligne « Code » : elle sert à retrouver la carte, même si vous changez son nom.
- Enregistrez (Ctrl+S), puis dites à Claude que c'est prêt. Le jeu ne change pas tout seul.

À SAVOIR
- Un nombre entre crochets, comme [2], est multiplié par les étoiles de la carte : 2, puis 4, puis 6...
- Niveau : de 1 à 7, le niveau de taverne où la carte apparaît. Le 8 se débloque avec le sort Temple.
- Set : %s ou Neutre. Une carte neutre est disponible dans toutes les parties.
- Pour un effet qui n'existe pas encore, décrivez-le avec vos mots dans « Effet ».

LES TYPES (une carte peut en avoir plusieurs, ou aucun)
%s

MODÈLE VIDE À COPIER

Nom : 
Code : nouvelle
Set : 
Niveau : 
Coût : 3
Attaque : 
Vie : 
Type : 
Effet : 
Image : (le nom de votre fichier, ou une idée d'illustration)
"""


func _init() -> void:
	if FileAccess.file_exists(OUT) and not "--ecraser" in OS.get_cmdline_user_args():
		print("cartes.txt existe déjà : rien n'a été écrit.")
		quit(1)
		return
	var names := Sets.LIST.values().map(func(s: Dictionary) -> String: return s["name"])
	var types := Cards.KEYWORDS.values().map(func(k: Array) -> String: return "- %s : %s" % k)
	var t := INTRO % [", ".join(names), "\n".join(types)]
	for s: String in Sets.LIST:
		var info: Dictionary = Sets.LIST[s]
		var ids: Array = info["cards"].duplicate()
		t += _title("SET : %s (%d cartes)" % [(info["name"] as String).to_upper(), ids.size()])
		t += "Synergie « %s »\n" % info["power"]
		for i in 3:
			t += "- %d cartes posées : %s\n" % [Sets.STEPS[i], Sets.text(s, i + 1)]
		t += _minions(ids)
	var neutral := Cards.MINIONS.keys().filter(func(id: String) -> bool: return Sets.of(id) == "")
	t += _title("CARTES NEUTRES (%d cartes)" % neutral.size()) + _minions(neutral)
	t += _title("SORTS (%d cartes)" % Cards.SPELLS.size())
	t += "Les sérums et certains bonus augmentent les +ATQ/+PV de Bénédiction, Fortification et Frappe Divine.\n"
	var spells := Cards.SPELLS.keys()
	_sort(spells)
	for id: String in spells:
		t += "\nNom : %s\nCode : %s\nNiveau : %d\nCoût : %d\nCible : %s\nEffet : %s\n" % [
			Cards.card_name(id), id, Cards.tier(id), Cards.cost(id), "un serviteur" if Cards.needs_target(id) else "aucune", Cards.describe(id)]
	t += _title("INVOCATIONS ET ENNEMIS (%d cartes)" % Cards.TOKENS.size())
	t += "Jamais vendues à la taverne. Contre vous, leur force dépend surtout du tour.\n" + _minions(Cards.TOKENS.keys())
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	# Marque UTF-8 et fins de ligne Windows, pour les accents dans le Bloc-notes.
	f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
	f.store_string(t.replace("\n", "\r\n"))
	f.close()
	print("cartes.txt : %d serviteurs, %d sorts, %d invocations" % [Cards.MINIONS.size(), Cards.SPELLS.size(), Cards.TOKENS.size()])
	quit()


func _title(text: String) -> String:
	return "\n\n%s\n%s\n%s\n" % [LINE, text, LINE]


func _sort(ids: Array) -> void:
	var order := ids.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return Cards.tier(a) < Cards.tier(b) if Cards.tier(a) != Cards.tier(b) else order.find(a) < order.find(b))


func _minions(ids: Array) -> String:
	_sort(ids)
	var t := ""
	for id: String in ids:
		var r := Cards.row(id)
		var tags: Array = r[5].map(func(k: String) -> String: return Cards.KEYWORDS[k][0])
		var genre := Sets.of(id)
		t += "\nNom : %s\nCode : %s\nSet : %s\nNiveau : %d\nCoût : %d\nAttaque : %d\nVie : %d\nType : %s\nEffet : %s\n" % [
			r[0], id, Sets.LIST[genre]["name"] if genre != "" else "Neutre", r[3], r[4], r[1], r[2], ", ".join(tags) if not tags.is_empty() else "aucun", r[6]]
	return t
