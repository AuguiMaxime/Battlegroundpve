extends SceneTree
## Fabrique les icônes du jeu à partir de l'illustration du Phénix.
##   godot --headless --path . -s tools/gen_icons.gd


func _init() -> void:
	var art := Image.new()
	art.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/cards/phenix.webp"))
	art.convert(Image.FORMAT_RGBA8)
	art = art.get_region(Rect2i(10, 60, 380, 380))

	var icon: Image = art.duplicate()
	icon.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	_round(icon, 34.0, 7.0)
	icon.save_png("res://assets/icons/icon_192.png")

	# Icône adaptative : Android rogne les bords, donc le dessin remplit tout le calque.
	var fg: Image = art.duplicate()
	fg.resize(432, 432, Image.INTERPOLATE_LANCZOS)
	fg.save_png("res://assets/icons/icon_fg_432.png")
	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(Color("0e0800"))
	bg.save_png("res://assets/icons/icon_bg_432.png")
	quit()


func _round(img: Image, radius: float, border: float) -> void:
	var n := img.get_width()
	var half := n * 0.5
	for y in n:
		for x in n:
			var q := (Vector2(x + 0.5 - half, y + 0.5 - half)).abs() - Vector2.ONE * (half - radius)
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
			var c := img.get_pixel(x, y)
			if d > -border:
				c = c.lerp(Color("ff5500"), clampf(d + border, 0.0, 1.0))
			c.a = clampf(0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
