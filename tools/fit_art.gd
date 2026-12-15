extends SceneTree
## Met au bon format les images déposées dans assets/cards et assets/heroes : recadrées au centre
## en 2:3, réduites à 400 x 600 et enregistrées en .webp. Les .png et .jpg sont convertis puis retirés.
##   godot --headless --path . --script res://tools/fit_art.gd

const SIZE := Vector2i(400, 600)


func _init() -> void:
	var done := 0
	for dir: String in ["res://assets/cards/", "res://assets/heroes/"]:
		for f in DirAccess.get_files_at(dir):
			var ext := f.get_extension().to_lower()
			if not ext in ["webp", "png", "jpg", "jpeg"]:
				continue
			var path := dir + f
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null:
				push_error("Illisible : " + path)
				continue
			if ext == "webp" and img.get_size() == SIZE:
				continue
			img.convert(Image.FORMAT_RGB8)
			var w := img.get_width()
			var h := img.get_height()
			var cw := mini(w, int(h * 2.0 / 3.0))
			var ch := mini(h, int(w * 1.5))
			# Recadrage centré en largeur, un peu vers le haut en hauteur (les visages restent).
			img = img.get_region(Rect2i((w - cw) / 2, (h - ch) / 3, cw, ch))
			img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
			var out := dir + f.get_basename().to_lower().replace(" ", "_") + ".webp"
			img.save_webp(ProjectSettings.globalize_path(out), true, 0.86)
			if out != path:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			print("Mise au format : ", out)
			done += 1
	print("%d image(s) mises au format" % done)
	quit()
