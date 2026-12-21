extends SceneTree
## Tests automatiques du prototype, à lancer sans fenêtre :
##   godot --headless --path game -s res://tests/run_tests.gd
## Ils vérifient la logique (conversions isométriques, code parent, maîtrise,
## temps de jeu, génération d'énigmes) puis jouent la zone de bout en bout :
## aller au pont, résoudre l'énigme, traverser, ouvrir le coffre.
## Enfin, ils vérifient les calculs et l'affichage du tableau de bord parents.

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
	await test_touch_keyboard(gs)
	test_dashboard_data()
	await test_dashboard(gs)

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
	gs.usage_puzzle = {}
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
	var before: float = gs.usage_puzzle.get(gs.today_key(), 0.0)
	for i in 5:
		await process_frame
	check(gs.usage_puzzle.get(gs.today_key(), 0.0) > before, "le temps passé sur l'énigme est compté comme « énigmes »")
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


func test_dashboard_data() -> void:
	# Rythme attendu : part de l'année scolaire écoulée (1er septembre → 30 juin).
	check(DashboardData.school_year_start("2027-03-10") == "2026-09-01", "début d'année scolaire (mars)")
	check(DashboardData.school_year_start("2026-10-02") == "2026-09-01", "début d'année scolaire (octobre)")
	check(is_zero_approx(DashboardData.expected_pace("2026-09-01")), "rythme attendu nul à la rentrée")
	check(is_equal_approx(DashboardData.expected_pace("2027-06-30"), 1.0), "rythme attendu complet fin juin")
	check(is_equal_approx(DashboardData.expected_pace("2027-08-15"), 1.0), "rythme attendu plafonné l'été")
	var mid := DashboardData.expected_pace("2027-01-31")
	check(mid > 0.5 and mid < 0.55, "rythme attendu à mi-année (%.2f)" % mid)
	check(DashboardData.school_months("2026-12-16").size() == 10, "dix mois d'école")
	check(DashboardData.school_months("2026-12-16")[9][2] == "2027-06-30", "dernier jour de juin")

	# Graphique du temps : 16 décembre 2026 = mercredi.
	var usage := {"2026-12-16": 600.0, "2026-12-14": 1200.0, "2026-12-07": 900.0, "2026-10-01": 300.0}
	var puzzle := {"2026-12-16": 300.0, "2026-12-14": 9999.0}
	var week := DashboardData.time_bars(usage, puzzle, "semaine", "2026-12-16")
	check(week.size() == 7, "7 colonnes pour la semaine")
	check(week[6]["label"] == "mer." and is_equal_approx(week[6]["total"], 10.0), "aujourd'hui : 10 min")
	check(is_equal_approx(week[6]["puzzle"], 5.0) and is_equal_approx(week[6]["adventure"], 5.0), "énigmes + aventure = total")
	check(is_equal_approx(week[4]["puzzle"], 20.0), "le temps d'énigmes ne dépasse jamais le temps total")
	var month := DashboardData.time_bars(usage, puzzle, "mois", "2026-12-16")
	check(month.size() == 4, "4 colonnes pour le mois")
	check(is_equal_approx(month[3]["total"], 30.0) and is_equal_approx(month[2]["total"], 15.0), "regroupement par semaine (lundi)")
	var year := DashboardData.time_bars(usage, puzzle, "annee", "2026-12-16")
	check(year.size() == 10 and year[0]["label"] == "sept.", "année scolaire de septembre à juin")
	check(is_equal_approx(year[3]["total"], 45.0) and is_equal_approx(year[1]["total"], 5.0), "regroupement par mois")
	check(year[4]["future"] and not year[3]["future"], "les mois à venir sont marqués")
	check(DashboardData.format_minutes(75) == "1 h 15" and DashboardData.format_minutes(9.6) == "10 min", "format des durées")

	# Maîtrise rejouée à une date donnée.
	var attempts := [
		{"competence": "A", "reussi": true, "indices": 0, "date": "2026-12-01"},
		{"competence": "A", "reussi": true, "indices": 0, "date": "2026-12-10"},
	]
	check(int(DashboardData.mastery_at(attempts, "2026-12-05").get("A", 0)) == 12, "maîtrise au 5 décembre")
	check(int(DashboardData.mastery_at(attempts, "2026-12-31").get("A", 0)) == 24, "maîtrise au 31 décembre")
	check(DashboardData.sentence("Lina", {"minutes": 0.0}, "semaine").contains("pas encore joué"), "phrase sans jeu")


func test_dashboard(gs: Node) -> void:
	var comps: Dictionary = root.get_node("ContentDB").competences
	gs.level = "CM1"
	gs.seed_demo_data()
	var today: String = gs.today_key()
	check(gs.usage.size() > 40, "données de démo : temps de jeu (%d jours)" % gs.usage.size())
	check(not gs.usage.has(today), "données de démo : aujourd'hui reste libre")
	check(gs.attempts.size() > 100, "données de démo : énigmes")
	var ok := true
	for key in gs.usage:
		if float(gs.usage_puzzle.get(key, 0.0)) > float(gs.usage[key]):
			ok = false
	check(ok, "données de démo : énigmes ≤ temps total")

	var groups := DashboardData.level_competences(comps, "CM1")
	var count := 0
	for d in groups:
		count += groups[d].size()
	check(groups.size() == 4 and count == 12, "compétences de CM1 par matière (%d)" % count)
	var rows := DashboardData.discipline_progress(comps, "CM1", gs.mastery, gs.attempts)
	check(rows.size() == 4 and rows[0]["discipline"] == "Français", "matières dans l'ordre de la maquette")
	for r in rows:
		check(r["ratio"] >= 0.0 and r["ratio"] <= 1.0 and r["acquired"] <= r["total"], "progrès borné (%s)" % r["discipline"])
	var s := DashboardData.summary(gs, comps, "annee", today)
	var since_sept := 0
	for at in gs.attempts:
		if at["date"] >= DashboardData.school_year_start(today):
			since_sept += 1
	check(s["attempts"] == since_sept, "résumé : les énigmes depuis la rentrée (%d)" % since_sept)
	check(s["puzzle_minutes"] <= s["minutes"] and s["acquired"] <= s["competences"], "résumé cohérent")
	var series := DashboardData.progress_series(comps, "CM1", gs.attempts, "mois", today)
	check(series["labels"].size() == 4 and series["series"].size() == 4, "courbes : 4 points, 4 matières")
	var advice := DashboardData.strengths_and_gaps(comps, "CM1", gs.mastery, gs.attempts)
	check(advice["strong"].size() <= 3 and advice["weak"].size() <= 3, "au plus 3 points forts et 3 à renforcer")
	for item in advice["weak"]:
		check(item["idee"] != "", "idée hors écran pour %s" % item["id"])

	# L'écran lui-même : chaque période s'affiche, les réglages s'ouvrent et se ferment.
	gs.set_parent_code("418253")
	var hash_before: String = gs.parent_hash
	var dash: Control = load("res://scripts/parent/parent_dashboard.gd").new()
	root.add_child(dash)
	await process_frame
	for p in ["semaine", "mois", "annee"]:
		dash.set_period(p)
		await process_frame
		await process_frame
		check(dash._content.get_child_count() >= 5, "tableau de bord affiché (%s)" % p)
	var limit_shown := false
	dash.set_period("semaine")
	await process_frame
	for node in dash.find_children("*", "Control", true, false):
		if node is Charts.TimeBars:
			limit_shown = node.limit_minutes == 45.0
	check(limit_shown, "limite du jour sur le graphique de la semaine")
	dash.open_settings()
	await process_frame
	var setup: Control = dash.get_child(dash.get_child_count() - 1)
	setup._daily.value = 30
	setup._submit()
	await process_frame
	check(gs.daily_minutes == 30, "réglages modifiés depuis le tableau de bord")
	check(gs.parent_hash == hash_before, "code vide dans les réglages = code inchangé")
	check(not is_instance_valid(setup) or setup.is_queued_for_deletion(), "réglages refermés")
	var closed := [false]
	dash.closed.connect(func(): closed[0] = true)
	dash.closed.emit()
	check(closed[0], "bouton Verrouiller")
	dash.queue_free()
	await process_frame
	_reset(gs)


func test_touch_keyboard(gs: Node) -> void:
	# Sur téléphone, le clavier du système peut ne pas s'ouvrir : le jeu a le sien.
	TouchKeyboard.force = true
	var setup: Control = load("res://scripts/parent/parent_setup.gd").new()
	root.add_child(setup)
	await process_frame
	var kb: TouchKeyboard = setup.keyboard
	check(not kb.visible, "clavier caché au départ")
	setup._code.grab_focus()
	await process_frame
	check(kb.visible and kb.target == setup._code, "pavé numérique sous le champ du code")
	check(kb.get_parent() == setup._code.get_parent() and kb.get_index() == setup._code.get_index() + 1, "pavé placé juste sous le champ")
	for d in "4182539":
		kb.press(d)
	check(setup._code.text == "418253", "6 chiffres au plus")
	kb.press("effacer")
	kb.press("3")
	check(setup._code.text == "418253", "effacement")
	kb.press("OK")
	await process_frame
	check(kb.target == setup._code2, "OK passe au champ de confirmation")
	check(kb.get_index() == setup._code2.get_index() + 1, "pavé déplacé sous le champ de confirmation")
	for d in "418253":
		kb.press(d)
	kb.press("OK")
	await process_frame
	check(kb.target == setup._name and kb._mode == "letters", "clavier de lettres pour le prénom")
	for i in setup._name.text.length():
		kb.press("effacer")
	check(setup._name.text == "", "le prénom proposé s'efface avec « effacer »")
	for k in ["l", "o", "u", "-", "a", "n", "n", "e"]:
		kb.press(k)
	check(setup._name.text == "Lou-Anne", "majuscules automatiques (%s)" % setup._name.text)
	kb.press("OK")
	await process_frame
	check(not kb.visible, "OK referme le clavier des lettres")
	var before: float = setup._daily.value
	for b in setup.find_children("*", "Button", true, false):
		if b.text == "+":
			b.pressed.emit()
			break
	check(setup._daily.value == before + 5, "bouton + du temps par jour")
	setup._submit()
	check(gs.child_name == "Lou-Anne" and gs.has_parent_code(), "configuration faite au clavier du jeu")
	setup.queue_free()

	var gate: Control = load("res://scripts/parent/parent_gate.gd").new()
	gate.setup("test")
	root.add_child(gate)
	await process_frame
	var ok := [false]
	gate.accepted.connect(func(): ok[0] = true)
	check(gate.keyboard.visible, "pavé numérique affiché d'office pour le code parent")
	for d in "418253":
		gate.keyboard.press(d)
	gate.keyboard.press("OK")
	check(ok[0], "code parent accepté avec le pavé du jeu")
	gate.queue_free()
	await process_frame
	TouchKeyboard.force = false
	gs.child_name = "Lina"
	gs.daily_minutes = 45
