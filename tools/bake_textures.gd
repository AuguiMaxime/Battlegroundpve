extends Node
## Fabrique les textures de décor et d'interface avec bake.gdshader.
##   godot --path . res://tools/bake_textures.tscn
##   ajouter -- --only=nom pour n'en refaire qu'une

const GOLD := Vector3(0.98, 0.72, 0.28)

## nom: [mode, taille, teinte, teinte secondaire]
const LIST := {
	"frame_minion": [0, Vector2i(400, 600), Vector3(0.78, 0.42, 0.18), Vector3(0.2, 0.08, 0.03)],
	"frame_gold": [0, Vector2i(400, 600), Vector3(1.0, 0.76, 0.25), Vector3(0.34, 0.17, 0.02)],
	"frame_spell": [0, Vector2i(400, 600), Vector3(0.62, 0.36, 0.95), Vector3(0.14, 0.05, 0.28)],
	"frame_enemy": [0, Vector2i(400, 600), Vector3(0.62, 0.13, 0.1), Vector3(0.16, 0.02, 0.02)],
	"card_back": [16, Vector2i(400, 600), Vector3(0.85, 0.42, 0.14), Vector3(0.24, 0.05, 0.03)],
	"card_shadow": [15, Vector2i(220, 320), GOLD, GOLD],
	"slot": [17, Vector2i(260, 390), GOLD, GOLD],
	"gem_atk": [1, Vector2i(128, 128), Vector3(0.95, 0.5, 0.06), GOLD],
	"gem_hp": [1, Vector2i(128, 128), Vector3(0.85, 0.07, 0.07), GOLD],
	"gem_tier": [1, Vector2i(128, 128), Vector3(0.12, 0.3, 0.62), GOLD],
	"btn_orange": [2, Vector2i(128, 96), Vector3(0.86, 0.36, 0.06), GOLD],
	"btn_red": [2, Vector2i(128, 96), Vector3(0.82, 0.1, 0.06), GOLD],
	"btn_green": [2, Vector2i(128, 96), Vector3(0.22, 0.58, 0.14), GOLD],
	"btn_blue": [2, Vector2i(128, 96), Vector3(0.12, 0.42, 0.78), GOLD],
	"btn_purple": [2, Vector2i(128, 96), Vector3(0.48, 0.2, 0.74), GOLD],
	"btn_gray": [2, Vector2i(128, 96), Vector3(0.3, 0.26, 0.24), GOLD],
	"panel": [3, Vector2i(160, 160), Vector3(0.82, 0.52, 0.22), Vector3(0.17, 0.08, 0.035)],
	"panel_dark": [3, Vector2i(160, 160), Vector3(0.45, 0.44, 0.46), Vector3(0.06, 0.06, 0.08)],
	"awning": [4, Vector2i(2048, 112), GOLD, GOLD],
	"tavern_wall": [5, Vector2i(2048, 400), GOLD, GOLD],
	"shelf": [6, Vector2i(2048, 72), GOLD, GOLD],
	"arena": [7, Vector2i(2048, 1152), Vector3(0.34, 0.27, 0.25), GOLD],
	"board_stone": [8, Vector2i(2048, 512), Vector3(0.2, 0.28, 0.36), GOLD],
	"hand_table": [9, Vector2i(2048, 420), GOLD, GOLD],
	"fx_slash": [10, Vector2i(256, 256), GOLD, GOLD],
	"fx_claws": [11, Vector2i(256, 256), GOLD, GOLD],
	"fx_impact": [12, Vector2i(256, 256), GOLD, GOLD],
	"fx_smoke": [13, Vector2i(128, 128), GOLD, GOLD],
	"fx_rune": [14, Vector2i(512, 512), GOLD, GOLD],
	"parchment": [18, Vector2i(2048, 900), GOLD, GOLD],
}


func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for n: String in LIST:
		if only != "" and n != only:
			continue
		var d: Array = LIST[n]
		var vp := SubViewport.new()
		vp.size = d[1]
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var rect := ColorRect.new()
		rect.size = d[1]
		var m := ShaderMaterial.new()
		m.shader = load("res://tools/bake.gdshader")
		m.set_shader_parameter("mode", d[0])
		m.set_shader_parameter("px", Vector2(d[1]))
		m.set_shader_parameter("tint", d[2])
		m.set_shader_parameter("tint2", d[3])
		rect.material = m
		vp.add_child(rect)
		add_child(vp)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		var big: bool = d[1].x >= 2048
		img.save_webp("res://assets/ui/tex/%s.webp" % n, big, 0.86)
		vp.queue_free()
	print("%d textures" % LIST.size())
	get_tree().quit()
