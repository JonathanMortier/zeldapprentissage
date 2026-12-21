extends SceneTree
## Tests automatiques du prototype, à lancer sans fenêtre :
##   godot --headless --path game -s res://tests/run_tests.gd
## Ils vérifient la logique (conversions isométriques, code parent, maîtrise,
## temps de jeu, génération d'énigmes) puis jouent la zone de bout en bout :
## aller au pont, résoudre l'énigme, traverser, ouvrir le coffre.

var failures := 0
var checks := 0
var zone_done := false


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("ÉCHEC : ", message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_sauvegarde.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	_reset(gs)

	test_iso()
	test_parent_code(gs)
	test_mastery()
	test_play_time(gs)
	test_puzzle_generation()
	await test_full_zone(gs)

	check(zone_done, "le parcours complet de la zone est allé jusqu'au bout")
	print("%d vérifications, %d échec(s)" % [checks, failures])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	quit(1 if failures > 0 else 0)


func _reset(gs: Node) -> void:
	gs.parent_hash = ""
	gs.mastery = {}
	gs.attempts = []
	gs.flags = {}
	gs.pages = []
	gs.museum = []
	gs.usage = {}
	gs.level = "CM1"
	gs.daily_minutes = 45
	gs.weekly_minutes = 240
	gs.bonus_today = {"date": "", "minutes": 0}


func test_iso() -> void:
	for cell in [Vector2i(0, 0), Vector2i(3, 5), Vector2i(12, 2), Vector2i(7, 7)]:
		var p := Iso.to_screen(cell)
		check(Iso.to_cell(p) == cell, "aller-retour isométrique pour %s" % cell)
		check(Iso.to_cell(p + Vector2(Iso.TILE_W * 0.3, 0)) == cell, "clic dans le losange %s" % cell)


func test_parent_code(gs: Node) -> void:
	check(ParentCode.validate("123456") != "", "123456 refusé")
	check(ParentCode.validate("654321") != "", "654321 refusé")
	check(ParentCode.validate("777777") != "", "777777 refusé")
	check(ParentCode.validate("201505") != "", "année refusée")
	check(ParentCode.validate("12a456") != "", "lettres refusées")
	check(ParentCode.validate("482915") == "", "code correct accepté")
	check(gs.set_parent_code("482915") == "", "création du code")
	check(not gs.parent_hash.contains("482915"), "code non stocké en clair")
	check(gs.check_parent_code("482915"), "bon code accepté")
	for i in 5:
		gs.check_parent_code("000001")
	check(gs.parent_lock_remaining() > 0, "blocage après 5 erreurs")
	check(not gs.check_parent_code("482915"), "bon code refusé pendant le blocage")
	gs.locked_until = 0
	gs.failed_attempts = 0


func test_mastery() -> void:
	check(Mastery.update(0, true, 0) == 12, "réussite sans indice")
	check(Mastery.update(0, true, 3) == 2, "réussite avec 3 indices")
	check(Mastery.update(10, false, 0) == 7, "erreur")
	check(Mastery.update(99, true, 0) == 100, "plafond à 100")
	check(Mastery.label(80) == "acquis", "libellé acquis")


func test_play_time(gs: Node) -> void:
	gs.usage = {}
	check(gs.remaining_play_seconds() == 45 * 60, "limite du jour")
	gs.tick_play_time(600.0, true)
	check(gs.remaining_play_seconds() == 35 * 60, "10 min décomptées")
	gs.grant_bonus(15)
	check(gs.remaining_play_seconds() == 50 * 60, "temps bonus")
	gs.weekly_minutes = 20
	check(gs.remaining_play_seconds() == 25 * 60, "la limite de la semaine s'applique en premier (avec le bonus)")
	gs.daily_minutes = 0
	gs.weekly_minutes = 0
	check(gs.remaining_play_seconds() == -1, "sans limite")
	gs.daily_minutes = 45
	gs.weekly_minutes = 240
	gs.usage = {}
	gs.bonus_today = {"date": "", "minutes": 0}


func test_puzzle_generation() -> void:
	var puzzle: Dictionary = root.get_node("ContentDB").get_puzzle("pont_a_poids")
	var Bridge := load("res://scripts/puzzles/pont_a_poids.gd")
	var rng := RandomNumberGenerator.new()
	for lv in ["CP", "CE1", "CE2", "CM1", "CM2", "6e", "3e", "GS"]:
		var settings: Dictionary = Bridge.level_settings(puzzle, lv)
		check(not settings.is_empty(), "réglages trouvés pour %s" % lv)
		for seed in 50:
			rng.seed = seed
			var draw: Dictionary = Bridge.generate(settings, rng)
			var total := 0
			for i in draw["solution"]:
				total += draw["blocs"][i]
			check(total == draw["cible"], "solution juste (%s, tirage %d)" % [lv, seed])
			check(draw["blocs"].size() == int(settings["nb_blocs"]), "nombre de blocs (%s)" % lv)


func test_full_zone(gs: Node) -> void:
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	# L'introduction de Plume s'affiche au premier lancement.
	check(world.dialogue.is_open(), "dialogue d'accueil")
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Le pont est fermé : impossible d'atteindre le coffre.
	check(world.path_to(world.special["C"]).is_empty(), "coffre inaccessible avant l'énigme")
	# Toucher le pont envoie le héros au socle et ouvre l'énigme.
	world._on_cell_tapped(Vector2i(7, 4))
	for i in 600:
		await process_frame
		if world.overlay != null:
			break
	check(world.overlay != null, "énigme ouverte en arrivant au socle")
	var puzzle: Control = world.overlay
	# Une erreur ne bloque pas le jeu.
	puzzle.placed.assign([])
	puzzle._on_check()
	check(not puzzle._finished, "plateau vide refusé sans fin de partie")
	puzzle._on_hint()
	check(puzzle.hints_used == 1, "indice compté")
	var competence: String = puzzle.competence
	puzzle.placed.assign(puzzle.solution)
	puzzle._on_check()
	check(puzzle._finished, "bonne réponse acceptée")
	await create_timer(1.5).timeout
	check(gs.has_flag("pont_repare"), "pont réparé")
	check(gs.mastery.get(competence, 0) > 0, "maîtrise enregistrée")
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Le pont est franchissable : on va ouvrir le coffre.
	check(not world.path_to(world.special["C"]).is_empty(), "coffre accessible après l'énigme")
	world._on_cell_tapped(world.special["C"])
	for i in 1200:
		await process_frame
		if world.dialogue.is_open():
			break
	check(gs.pages.size() == 1, "page du Grand Livre trouvée")
	check(gs.museum.has("page_nombres"), "fiche ajoutée au musée")
	world.queue_free()
	await process_frame
	zone_done = true
