extends SceneTree
## Mesure le temps de calcul d'une image sur la carte (sans le rendu de la carte graphique) :
##   godot --headless --path game -s res://tests/bench_monde.gd
## Sert à vérifier que le jeu reste léger pour les téléphones.

const FRAMES := 300


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://bench_sauvegarde.json"
	gs.flags = {}
	gs.pages = []
	gs.usage = {}
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	while world.dialogue.is_open():
		world.dialogue._advance()
	for i in 30:
		await process_frame
	var immobile := await _measure()
	world.player.follow(world.astar.get_id_path(world.player.cell, Vector2i(9, 15)))
	var moving := await _measure()
	print("Temps de calcul par image : immobile %.2f ms, en marche %.2f ms" % [immobile, moving])
	quit()


## Temps moyen du travail du jeu par image (scripts et dessins), en millisecondes.
func _measure() -> float:
	var total := 0.0
	for i in FRAMES:
		await process_frame
		total += Performance.get_monitor(Performance.TIME_PROCESS)
	return total * 1000.0 / FRAMES
