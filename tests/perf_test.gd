extends Node
## Mesure le coût d'affichage des écrans les plus chargés.
##   godot --path . --resolution 1280x720 --disable-vsync res://tests/perf_test.tscn

var _main: Main


func _ready() -> void:
	Profile.path = "user://perf_profile.json"
	Profile.settings = Profile.DEFAULT_SETTINGS.duplicate()
	Profile.settings["music"] = 0.0
	Profile.settings["sfx"] = 0.0
	Profile.seen_help = true
	Game.rng.seed = 7
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.5).timeout
	await _measure("menu", 2.0)
	_main.go("collection")
	await get_tree().create_timer(1.0).timeout
	await _measure("collection", 2.0)
	Game.new_run("raph")
	Game._set_level(6)
	for id in ["golem", "swat", "zeus", "mecagodzilla", "phenix", "kamikaz", "thor"]:
		Game.board[Game.board.find(null)] = CardInst.make(id)
	for id in ["ours", "s_frappe", "s_bouclier", "martyr", "liche", "s_canard", "lion", "chat", "croco", "robot"]:
		Game._add(id)
	Game._roll_shop()
	Game.turn = 12
	_main.go("game")
	await get_tree().create_timer(2.0).timeout
	await _measure("taverne pleine", 3.0)
	var t := Time.get_ticks_usec()
	for i in 50:
		Game.changed.emit()
	print("rafraîchir la taverne : %.2f ms" % ((Time.get_ticks_usec() - t) / 50000.0))
	_main.go("combat")
	await get_tree().create_timer(0.6).timeout
	await _measure("combat", 9.0)
	DirAccess.remove_absolute(Profile.path)
	get_tree().quit()


func _measure(what: String, time: float) -> void:
	var frames := 0
	var worst := 0.0
	var sum := 0.0
	var draws := 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var gpu := 0.0
	var cpu := 0.0
	while sum < time:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		var dt := (Time.get_ticks_usec() - t) / 1000000.0
		sum += dt
		worst = maxf(worst, dt)
		frames += 1
		draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("%-16s %5d img/s  pire image %5.1f ms  processeur %.2f ms  carte graphique %.2f ms  %d dessins" % [
		what, frames / sum, worst * 1000, cpu / frames, gpu / frames, draws])
	print("%-16s mémoire vidéo %d Mo" % ["", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576])
