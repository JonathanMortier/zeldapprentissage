extends SceneTree

var Quiz: GDScript   ## chargé après les autoloads (le script utilise GameState)
## Tests automatiques du prototype, à lancer sans fenêtre :
##   godot --headless --path game -s res://tests/run_tests.gd
## Ils vérifient la logique (conversions isométriques, code parent, maîtrise,
## temps de jeu, génération d'énigmes) puis jouent la zone de bout en bout :
## aller au pont, résoudre l'énigme, traverser, ouvrir le coffre.
## Enfin, ils vérifient les calculs et l'affichage du tableau de bord parents.

var failures := 0
var checks := 0
var zone_done := false
var _finished: Array[String] = []   ## tests allés jusqu'au bout (une erreur de script en arrête un sans « échec »)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("ÉCHEC : ", message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	Quiz = load("res://scripts/puzzles/quiz.gd")
	gs.save_path = "user://test_sauvegarde.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	_reset(gs)

	test_iso()
	test_parent_code(gs)
	test_mastery()
	test_play_time(gs)
	await test_puzzle_generation()
	await test_full_zone(gs)
	await test_touch_keyboard(gs)
	test_question_banks(gs)
	await test_gardien(gs)
	await test_world_fun(gs)
	await test_minigames(gs)
	await test_friends(gs)
	await test_travel(gs)
	await test_question_modes(gs)
	await test_children(gs)
	await test_enter_key(gs)
	await test_listen(gs)
	await test_hud_and_portraits(gs)
	test_dashboard_data()
	await test_dashboard(gs)

	check(zone_done, "le parcours complet de la zone est allé jusqu'au bout")
	for name in ["test_iso", "test_parent_code", "test_mastery", "test_play_time", "test_puzzle_generation", "test_full_zone", "test_dashboard_data", "test_dashboard", "test_touch_keyboard", "test_question_banks", "test_gardien", "test_world_fun", "test_minigames", "test_friends", "test_travel", "test_question_modes", "test_children", "test_enter_key", "test_listen", "test_hud_and_portraits"]:
		check(_finished.has(name), "le test %s est allé jusqu'au bout (sinon : erreur de script)" % name)
	print("%d vérifications, %d échec(s)" % [checks, failures])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	quit(1 if failures > 0 else 0)


func _reset(gs: Node) -> void:
	gs.parent_hash = ""
	gs.mastery = {}
	gs.attempts = []
	gs.flags = {}
	gs.pages = []
	Quiz.recent.clear()
	gs.museum = []
	gs.usage = {}
	gs.usage_puzzle = {}
	gs.level = "CM1"
	gs.daily_minutes = 45
	gs.weekly_minutes = 240
	gs.bonus_today = {"date": "", "minutes": 0}
	gs.profiles = {}
	gs.profile_order = []
	gs.current_child = ""


func test_iso() -> void:
	for cell in [Vector2i(0, 0), Vector2i(3, 5), Vector2i(12, 2), Vector2i(7, 7)]:
		var p := Iso.to_screen(cell)
		check(Iso.to_cell(p) == cell, "aller-retour isométrique pour %s" % cell)
		check(Iso.to_cell(p + Vector2(Iso.TILE_W * 0.3, 0)) == cell, "clic dans le losange %s" % cell)
	_finished.append("test_iso")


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
	_finished.append("test_parent_code")


func test_mastery() -> void:
	check(Mastery.update(0, true, 0) == 12, "réussite sans indice")
	check(Mastery.update(0, true, 3) == 2, "réussite avec 3 indices")
	check(Mastery.update(10, false, 0) == 7, "erreur")
	check(Mastery.update(99, true, 0) == 100, "plafond à 100")
	check(Mastery.label(80) == "acquis", "libellé acquis")
	_finished.append("test_mastery")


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
	gs.profiles = {}
	gs.profile_order = []
	gs.current_child = ""
	_finished.append("test_play_time")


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
	# Sur un téléphone en largeur (600 points de haut), l'énigme tient sans rien couper,
	# même au niveau qui a le plus de blocs et avec un long message d'aide.
	for lv in ["CP", "6e"]:
		var bridge := Control.new()
		bridge.set_script(Bridge)
		root.add_child(bridge)
		bridge.setup(puzzle, lv)
		bridge._feedback.text = "Rappel : il te manque 125. Cherche un bloc qui vaut 125, ou deux blocs qui font 125 ensemble."
		for f in 3:
			await process_frame
		var card: PanelContainer = bridge.find_children("*", "PanelContainer", true, false)[0]
		var need: Vector2 = card.get_combined_minimum_size()
		check(need.y <= 580 and need.x <= 1060, "énigme du pont : tient sur un téléphone en largeur (%s, %d × %d)" % [lv, need.x, need.y])
		check(bridge.find_child("verifier", true, false) != null, "bouton « Vérifier »")
		bridge.queue_free()
	_finished.append("test_puzzle_generation")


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
	world._on_cell_tapped(world.special["B"] + Vector2i(1, 0))   # une planche du pont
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
	# Le coffre est fermé à clé tant que les six cristaux ne brillent pas.
	check(gs.pages.is_empty() and world.props[world.special["C"]].locked, "coffre fermé tant que les cristaux ne brillent pas")
	check(world.dialogue.is_open(), "Plume explique que le coffre est fermé")
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Toutes les questions réussies : le cadenas s'ouvre.
	for cell in world.gardiens:
		var id: String = world.gardiens[cell]
		for q in Quiz.pool_for(root.get_node("ContentDB").get_questions(id)["questions"], gs.level):
			gs.mark_question_solved(Quiz.key(id, q))
	world.update_objective()
	check(not world.props[world.special["C"]].locked, "cadenas ouvert quand tous les cristaux brillent")
	check(world.hud._objective.text.contains("coffre"), "l'objectif devient : ouvrir le coffre")
	var moved_to := [""]
	world.next_world.connect(func(id): moved_to[0] = id)
	world._on_cell_tapped(world.special["C"])
	for i in 600:
		await process_frame
		if world.dialogue.is_open():
			while world.dialogue.is_open():
				world.dialogue._advance()
				await process_frame
		if moved_to[0] != "":
			break
	check(gs.pages.size() == 1, "page du Grand Livre trouvée")
	check(gs.museum.has("page_nombres"), "fiche ajoutée au musée")
	check(moved_to[0] == "bois_d_automne" and gs.current_world() == "bois_d_automne", "le coffre mène au monde suivant")
	world.queue_free()
	await process_frame
	# Le monde suivant se charge, avec ses propres gardiens et un pont encore cassé.
	var world2: Node2D = load("res://scenes/world.tscn").instantiate()
	world2.map_id = gs.current_world()
	root.add_child(world2)
	await process_frame
	check(world2.gardiens.size() == 6, "six gardiens dans le deuxième monde")
	check(world2.world_progress().x == 0, "les questions du deuxième monde sont nouvelles")
	var bridge2: Vector2i = world2.special["B"] + Vector2i(1, 0)
	if world2.cell_char(bridge2) != "=":
		bridge2 = world2.special["B"] - Vector2i(1, 0)
	check(world2.cell_char(bridge2) == "=" and not world2.is_walkable(bridge2), "le pont du deuxième monde est encore cassé")
	check(world2.dialogue.is_open(), "Plume accueille l'enfant dans le deuxième monde")
	check(world2.props[world2.special["C"]].locked, "le coffre du deuxième monde est fermé")
	world2.queue_free()
	gs.set_current_world("pied_des_montagnes")
	await process_frame
	zone_done = true
	_finished.append("test_full_zone")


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
	_finished.append("test_dashboard_data")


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
	var expected := comps.values().filter(func(c): return c is Dictionary and c.get("classe", "") == "CM1").size()
	check(groups.size() == 5 and count == expected and count > 0, "compétences de CM1 par matière (%d)" % count)
	var rows := DashboardData.discipline_progress(comps, "CM1", gs.mastery, gs.attempts)
	check(rows.size() == 5 and rows[0]["discipline"] == "Français", "matières dans l'ordre de la maquette")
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
	check(series["labels"].size() == 4 and series["series"].size() == 5, "courbes : 4 points, 5 matières")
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
	_finished.append("test_dashboard")


func test_touch_keyboard(gs: Node) -> void:
	# Saisie au clavier du téléphone : on simule ce que fait WebKeyboard
	# (le texte arrive d'un coup, puis text_changed ; Entrée = text_submitted).
	var type_in := func(field: LineEdit, text: String):
		field.text = text
		field.text_changed.emit(text)
	var setup: Control = load("res://scripts/parent/parent_setup.gd").new()
	root.add_child(setup)
	await process_frame
	setup._code.grab_focus()
	await process_frame
	var wk: Node = root.get_node("WebKeyboard")
	check(wk.field == setup._code, "le clavier suit le champ touché")
	type_in.call(setup._code, "418253")
	await process_frame
	check(setup._code2.has_focus(), "6 chiffres : passage automatique à la confirmation")
	type_in.call(setup._code2, "418253")
	await process_frame
	check(not setup._code2.has_focus() and wk.field == null, "confirmation complète : le clavier se ferme")
	setup._name.grab_focus()
	setup._name.text_submitted.emit("Lou")
	setup._name.text = "Lou"
	await process_frame
	check(not setup._name.has_focus(), "Entrée referme le clavier du prénom")
	var before: float = setup._daily.value
	for b in setup.find_children("*", "Button", true, false):
		if b.text == "+":
			b.pressed.emit()
			break
	check(setup._daily.value == before + 5, "bouton + du temps par jour")
	setup._submit()
	check(gs.child_name == "Lou" and gs.has_parent_code(), "configuration faite")
	setup.queue_free()

	var gate: Control = load("res://scripts/parent/parent_gate.gd").new()
	gate.setup("test")
	root.add_child(gate)
	await process_frame
	var ok := [false]
	gate.accepted.connect(func(): ok[0] = true)
	type_in.call(gate._code, "418253")
	check(ok[0], "code parent validé au 6e chiffre")
	gate.queue_free()
	await process_frame
	gs.child_name = "Lina"
	gs.daily_minutes = 45
	_finished.append("test_touch_keyboard")


func test_question_banks(gs: Node) -> void:
	# Chaque banque de questions est bien formée et reliée au référentiel.
	var db: Node = root.get_node("ContentDB")
	var levels := ["CP", "CE1", "CE2", "CM1", "CM2", "6e"]
	var bank_ids: Array[String] = []
	for world_id in ["pied_des_montagnes", "bois_d_automne"]:
		var map: Dictionary = db.get_map(world_id)
		check(map.get("gardiens", {}).size() == 6, "six gardiens dans %s" % world_id)
		for letter in map["gardiens"]:
			check(not map["gardiens"][letter] in bank_ids, "chaque monde a ses propres questions (%s)" % map["gardiens"][letter])
			bank_ids.append(map["gardiens"][letter])
	for bank_id in bank_ids:
		var bank: Dictionary = db.get_questions(bank_id)
		check(not bank.is_empty() and bank.get("id") == bank_id, "banque de questions %s" % bank_id)
		check(DashboardData.DISCIPLINE_COLORS.has(bank.get("discipline", "")), "matière connue (%s)" % bank_id)
		var ids := {}
		for q in bank.get("questions", []):
			var where := "%s/%s" % [bank_id, q.get("id", "?")]
			check(not ids.has(q["id"]), "identifiant unique %s" % where)
			ids[q["id"]] = true
			check(db.competences.has(q.get("competence", "")), "compétence connue %s" % where)
			var why: String = Quiz.problem(q)
			check(why == "", "question bien formée %s %s" % [where, why])
			for lv in q.get("classes", []):
				check(lv in levels, "classe valide %s" % where)
		# Une série de 3 questions différentes pour chaque niveau.
		for lv in levels:
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			var series: Array = Quiz.pick(bank["questions"], lv, {}, rng)
			var distinct := {}
			for q in series:
				distinct[q["id"]] = true
			check(series.size() == 3 and distinct.size() == 3, "série de 3 questions (%s, %s)" % [bank_id, lv])
	# Le niveau compte : en CM1, on ne tire que des questions de CM1.
	var maths: Dictionary = db.get_questions("maths")
	var rng2 := RandomNumberGenerator.new()
	for i in 20:
		for q in Quiz.pick(maths["questions"], "CM1", {}, rng2):
			check("CM1" in q["classes"], "question adaptée au CM1 (%s)" % q["id"])
	# Les compétences les moins maîtrisées passent en premier.
	var strong := {}
	for q in maths["questions"]:
		strong[q["competence"]] = 100
	strong["MATH-C3-CM1-DUREE-04"] = 0
	var first: Array = Quiz.pick(maths["questions"], "CM1", strong, rng2)
	check(first[0]["competence"] == "MATH-C3-CM1-DUREE-04", "la compétence la plus fragile d'abord")
	Quiz.recent.clear()
	_finished.append("test_question_banks")


func test_gardien(gs: Node) -> void:
	gs.flags = {"intro_vue": true}
	gs.pages = []
	gs.attempts = []
	gs.mastery = {}
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(world.gardiens.size() == 6, "six gardiens sur la carte")
	var maths_cell := Vector2i(-1, -1)
	for cell in world.gardiens:
		if world.gardiens[cell] == "maths":
			maths_cell = cell
		var reachable_before: bool = not world.path_to(cell).is_empty()
		var side_before: bool = world.gardiens[cell] in ["maths", "francais"]
		check(reachable_before == side_before, "gardien %s accessible seulement du bon côté du pont" % world.gardiens[cell])
	# Les piliers du savoir occupent 4 cases (2 × 2) et ne coupent aucun chemin.
	for cell in world.gardiens:
		var block: Array = world.gardien_block(cell)
		check(block.size() == 4 and world.props[cell].big > 1.0, "le pilier %s occupe 4 cases" % world.gardiens[cell])
		check(block.all(func(c): return not world.is_walkable(c)), "on ne marche pas sur le pilier %s" % world.gardiens[cell])
		for f in world.friends.values():
			check(not block.has(f.home), "la maison de %s n'est pas sous un pilier" % f.id)
	for id in ["pied_des_montagnes", "bois_d_automne"]:
		var other: Node2D = load("res://scenes/world.tscn").instantiate()
		other.map_id = id
		root.add_child(other)
		await process_frame
		for cell in other.gardiens:
			check(other.gardien_block(cell).size() == 4, "%s : pilier %s sur 4 cases" % [id, other.gardiens[cell]])
		other.queue_free()
		await process_frame
	# Grande zone à toucher : en haut du cristal comme sur une case du pilier.
	var prop: Node2D = world.props[maths_cell]
	check(prop.hit(prop.position + Vector2(0, -92 * prop.big)), "toucher le cristal du pilier")
	check(prop.hit(prop.position + Vector2(-25 * prop.big, -30)), "toucher le bas du pilier")
	var corner: Vector2i = world.gardien_block(maths_cell).filter(func(c): return c != maths_cell)[0]
	world._on_cell_tapped(corner)
	check(world._pending == "gardien:%d,%d" % [maths_cell.x, maths_cell.y], "toucher une autre case du pilier mène au gardien")
	# Toucher le gardien : le héros y va et la série de questions s'ouvre.
	world._on_tap(prop.position + Vector2(0, -92 * prop.big))
	for i in 900:
		await process_frame
		if world.overlay != null:
			break
	check(world.overlay != null and world.overlay.get_script() == Quiz, "questions ouvertes en arrivant au gardien")
	var quiz: Control = world.overlay
	check(quiz.questions.size() == 3, "série de 3 questions")
	# Une erreur, puis la bonne réponse, puis deux bonnes réponses.
	check(not quiz.answer_wrong(), "mauvaise réponse refusée")
	check(quiz._feedback.text.contains("Indice"), "un indice suit l'erreur")
	check(quiz.solve_current(), "bonne réponse acceptée après une erreur")
	check(gs.attempts.size() == 1 and not gs.attempts[0]["reussi"], "l'erreur est enregistrée une seule fois")
	var before: int = gs.played_today_seconds()
	for i in 3:
		await process_frame
	check(float(gs.usage_puzzle.get(gs.today_key(), 0.0)) > 0.0, "le temps des questions compte comme « énigmes »")
	quiz._on_next()
	for i in 2:
		quiz.solve_current()
		quiz._on_next()
	check(gs.attempts.size() == 3 and gs.attempts[1]["reussi"] and gs.attempts[2]["reussi"], "réussites enregistrées")
	check(quiz.is_showing_results() and quiz.stars == 2, "fin de série : 2 étoiles (une erreur à la première question)")
	var sparks_before: int = gs.sparks()
	quiz._finish()
	check(world.overlay == null, "série terminée : retour au jeu")
	check(gs.sparks() == sparks_before + 2, "chaque étoile donne une étincelle")
	check(not world.dialogue.is_open() or not world.dialogue._text.text.contains("questions réussies"), "Plume ne commente plus une série ordinaire")
	var progress: Vector2i = world.bank_progress("maths")
	check(progress.x == 3 and progress.y >= 9, "3 questions réussies sur toutes celles du gardien")
	check(is_equal_approx(world.hud.crystal_part("maths"), 3.0 / progress.y), "le cristal du gardien se remplit dans le bandeau du haut")
	check(not gs.pages.has("page_maths") and not world.props[maths_cell].done, "pas de page tant que toutes les questions ne sont pas réussies")
	check(is_equal_approx(world.props[maths_cell].progress, 3.0 / progress.y), "le cristal se remplit")
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Les séries suivantes proposent d'abord les questions pas encore réussies.
	var rounds := 0
	while world.bank_progress("maths").x < progress.y and rounds < 10:
		rounds += 1
		var before_round: int = world.bank_progress("maths").x
		world.open_quiz(maths_cell)
		quiz = world.overlay
		for i in 3:
			quiz.solve_current()
			quiz._on_next()
		quiz._finish()
		check(world.bank_progress("maths").x == mini(before_round + 3, progress.y), "chaque série apporte des questions nouvelles")
		while world.dialogue.is_open():
			world.dialogue._advance()
	check(quiz.stars == 3, "trois étoiles quand tout est juste du premier coup")
	check(gs.has_flag("gardien_fini_maths") and gs.pages.has("page_maths"), "toutes les questions réussies : le gardien confie une page")
	check(world.props[maths_cell].done, "le cristal du gardien devient doré")
	# Fin de série : « Encore 3 questions » ou « Retour sur l'île ».
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.open_quiz(maths_cell)
	quiz = world.overlay
	for i in 3:
		quiz.solve_current()
		quiz._on_next()
	check(quiz.find_child("encore", true, false) != null and quiz.find_child("retour", true, false) != null, "fin de série : boutons « Encore 3 questions » et « Retour sur l'île »")
	var first: Control = quiz
	quiz.continue_series()
	check(world.overlay != null and world.overlay != first and world.overlay.get_script() == Quiz and world.overlay.questions.size() == 3, "« Encore 3 questions » ouvre une nouvelle série chez le même gardien")
	check(not world.dialogue.is_open(), "pas de dialogue de Plume entre deux séries")
	world._close_overlay()
	# Une série de révision ne redonne pas de page.
	world.open_quiz(maths_cell)
	quiz = world.overlay
	for i in 3:
		quiz.solve_current()
		quiz._on_next()
	quiz._finish()
	check(gs.pages.size() == 1, "pas de deuxième page pour le même gardien")
	world.queue_free()
	await process_frame
	_reset(gs)


## Étincelles, buissons, chapeaux, et un sol qui n'est pas redessiné à chaque image.
	_finished.append("test_gardien")


func test_world_fun(gs: Node) -> void:
	gs.flags = {"intro_vue": true}
	gs.pages = []
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	for i in 3:
		await process_frame
	var draws: int = world.ground.redraw_count
	for i in 20:
		await process_frame
	check(world.ground.redraw_count == draws, "le sol n'est pas redessiné à chaque image (léger sur téléphone)")
	check(world.sparks.size() >= 15 and world.bushes.size() >= 15, "des étincelles et des buissons sur la carte")
	check(world.hud._objective.text.contains("pont"), "premier objectif : réparer le pont")
	# Ramasser une étincelle en marchant dessus.
	var spark_cell := _nearest(world, world.sparks.keys())
	check(world.sparks.has(spark_cell), "une étincelle accessible avant le pont")
	world._on_cell_tapped(spark_cell)
	for i in 600:
		await process_frame
		if not world.player.is_moving():
			break
	check(not world.sparks.has(spark_cell) and gs.sparks() == 1, "étincelle ramassée en passant dessus")
	check(gs.has_flag("etincelle_%d_%d" % [spark_cell.x, spark_cell.y]), "étincelle ramassée retenue dans la sauvegarde")
	# Garder une flèche enfoncée : le héros avance case après case, puis s'arrête au relâché.
	var held := ""
	for a in world.ARROWS:
		var ok := true
		for k in range(1, 5):
			ok = ok and world.is_walkable(world.player.cell + world.ARROWS[a] * k)
		if ok:
			held = a
			break
	check(held != "", "une direction libre sur 4 cases pour tester les flèches")
	if held != "":
		var from: Vector2i = world.player.cell
		Input.action_press(held)
		for i in 600:
			await process_frame
			if world.player.cell == from + world.ARROWS[held] * 3:
				break
		Input.action_release(held)
		check(world.player.cell == from + world.ARROWS[held] * 3, "flèche maintenue : le héros avance plusieurs cases")
		for i in 600:
			await process_frame
			if not world.player.is_moving():
				break
		await process_frame
		check(world.player.cell == from + world.ARROWS[held] * 4 or world.player.cell == from + world.ARROWS[held] * 3,
			"flèche relâchée : le héros s'arrête")
		check(not world.player.is_moving(), "le héros est bien arrêté")
	# Couper un buisson qui cache une étincelle.
	var bush := _nearest(world, world.bushes.keys().filter(func(c): return world.bushes[c]))
	check(world.bushes.get(bush, false), "un buisson à étincelle accessible avant le pont")
	check(not world.is_walkable(bush), "un buisson bloque le passage")
	world._on_cell_tapped(bush)
	for i in 600:
		await process_frame
		if not world.player.is_moving():
			break
	check(not world.bushes.has(bush) and world.is_walkable(bush), "le buisson est coupé en arrivant à côté")
	check(world.sparks.has(bush), "le buisson laisse une étincelle")
	world._on_cell_tapped(bush)
	for i in 600:
		await process_frame
		if not world.player.is_moving():
			break
	check(not world.sparks.has(bush) and gs.has_flag("etincelle_%d_%d" % [bush.x, bush.y]), "l'étincelle du buisson se ramasse")
	# Chapeaux : la 5e étincelle débloque la casquette, toucher le héros en change.
	while world.dialogue.is_open():
		world.dialogue._advance()
	gs.flags["etincelles"] = 4
	world.award_sparks(1)
	check(gs.sparks() == 5 and gs.hat() == "casquette" and world.player.hat == "casquette", "5 étincelles : nouveau chapeau porté")
	check(world.dialogue.is_open(), "Plume annonce le nouveau chapeau")
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.change_hat()
	check(gs.hat() == "pointu", "toucher le héros change de chapeau")
	world.queue_free()
	await process_frame
	# Au retour dans le jeu, le buisson coupé et les étincelles ramassées ne reviennent pas.
	world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(not world.bushes.has(bush) and not world.sparks.has(bush) and not world.sparks.has(spark_cell), "buisson coupé et étincelles ramassées retenus")
	check(world.player.hat == "pointu", "le chapeau choisi est retenu")
	world.queue_free()
	await process_frame
	_reset(gs)


## Mini-jeux : déblocage à la fin du monde, règles de chaque jeu, temps de jeu.
	_finished.append("test_world_fun")


func test_minigames(gs: Node) -> void:
	# Sur téléphone en largeur (1067 × 600 points), le menu des mini-jeux tient à l'écran.
	UiKit.phone = true
	var menu := Control.new()
	menu.set_script(load("res://scripts/minigames/arcade.gd"))
	menu.parent_mode = true
	root.add_child(menu)
	for f in 3:
		await process_frame
	var card: PanelContainer = menu.find_children("*", "PanelContainer", true, false)[0]
	var need: Vector2 = card.get_combined_minimum_size()
	check(need.x <= 1047 and need.y <= 580, "menu des mini-jeux : tient sur un téléphone en largeur (%d × %d)" % [need.x, need.y])
	menu.queue_free()
	UiKit.phone = false
	await process_frame
	gs.flags = {"intro_vue": true, "pont_repare": true}
	gs.pages = []
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	# Au départ, tout est fermé.
	world.open_arcade()
	var arcade: Control = world.overlay
	check(arcade != null and not arcade.is_open("serpent") and not arcade.is_open("briques"), "mini-jeux fermés au départ")
	arcade.open_game("serpent")
	check(arcade.game == null, "un jeu fermé ne s'ouvre pas")
	world._close_overlay()
	# Rallumer les six cristaux termine le monde et débloque le serpent.
	var last_cell := Vector2i(-1, -1)
	for cell in world.gardiens:
		last_cell = cell
	# Toutes les questions réussies, sauf les 3 dernières du dernier gardien.
	for cell in world.gardiens:
		var id: String = world.gardiens[cell]
		var pool: Array = Quiz.pool_for(root.get_node("ContentDB").get_questions(id)["questions"], gs.level)
		for i in pool.size():
			if cell != last_cell or i >= 3:
				gs.mark_question_solved(Quiz.key(id, pool[i]))
	check(not gs.minigame_unlocked("serpent"), "il reste des questions : le monde n'est pas terminé")
	world.open_quiz(last_cell)
	var quiz: Control = world.overlay
	for i in 3:
		quiz.solve_current()
		quiz._on_next()
	quiz._finish()
	check(gs.minigame_unlocked("serpent") and not gs.minigame_unlocked("briques"), "monde terminé : le serpent est débloqué")
	var announced := false
	for line in world.dialogue._lines:
		announced = announced or String(line).contains("Le serpent gourmand")
	check(announced, "Plume annonce le mini-jeu débloqué")
	check(gs.complete_world("pied_des_montagnes") == "", "le déblocage n'est annoncé qu'une fois")
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Le serpent : il mange, grandit, traverse les bords, et se mordre termine la partie.
	world.open_arcade()
	arcade = world.overlay
	check(arcade.is_open("serpent") and not arcade.is_open("blocs"), "l'arcade montre le serpent ouvert, les autres fermés")
	arcade.open_game("serpent")
	var snake: Control = arcade.game
	await process_frame
	check(snake.state == snake.State.READY, "écran « touche pour commencer »")
	var played: int = gs.played_today_seconds()
	snake.start()
	snake.set_process(false)
	snake.food = snake.body[0] + Vector2i.RIGHT
	check(snake.step() and snake.score == 1 and snake.body.size() == 4, "le serpent mange et grandit")
	snake.body[0] = Vector2i(snake.COLS - 1, 3)
	snake.direction = Vector2i.RIGHT
	snake.food = Vector2i(5, 10)
	snake.step()
	check(snake.body[0] == Vector2i(0, 3), "le serpent traverse le bord")
	snake.turn(Vector2i.LEFT)
	check(snake._queued.is_empty(), "pas de demi-tour sur place")
	snake.body.assign([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6)])
	snake.direction = Vector2i.DOWN
	check(not snake.step() and snake.state == snake.State.OVER, "se mordre la queue termine la partie")
	check(int(gs.flags.get("record_serpent", 0)) == 1, "le record est gardé")
	for i in 70:
		await process_frame
	check(gs.played_today_seconds() >= played, "le temps des mini-jeux compte dans le temps de jeu")
	arcade.close_game()
	# Le temps écoulé ferme les mini-jeux tout de suite.
	arcade.open_game("serpent")
	world._on_time_exhausted()
	check(world.overlay == null, "temps écoulé : le mini-jeu se ferme")
	world.queue_free()
	await process_frame
	# Les parents peuvent tout essayer depuis le tableau de bord.
	var dash: Control = load("res://scripts/parent/parent_dashboard.gd").new()
	root.add_child(dash)
	await process_frame
	dash.open_minigames()
	var parent_arcade: Control = dash.get_child(dash.get_child_count() - 1)
	check(parent_arcade.parent_mode and parent_arcade.is_open("briques") and parent_arcade.is_open("blocs"), "mode parent : tous les jeux ouverts")
	# Casse-briques : une brique cassée rapporte des points ; perdre trois balles termine la partie.
	parent_arcade.open_game("briques")
	var bk: Control = parent_arcade.game
	await process_frame
	bk.start()
	bk.set_process(false)
	var count: int = bk.bricks.size()
	var target := Vector2i(0, bk.ROWS - 1)
	bk.attached = false
	bk.ball = bk.brick_rect(target).get_center() + Vector2(0, 40)
	bk.velocity = Vector2(0, -300)
	bk.advance(0.2)
	check(bk.bricks.size() == count - 1 and not bk.bricks.has(target) and bk.score == 10 and bk.velocity.y > 0, "la balle casse la brique du bas et rebondit")
	bk.move_paddle(-500)
	check(bk.paddle_x == bk.paddle_w / 2.0, "la barre reste dans le plateau")
	for i in 3:
		bk.attached = false
		bk.velocity = Vector2(0, 300)
		bk.ball = Vector2(400, bk.H + 20)
		bk.advance(0.01)
	check(bk.lives == 0 and bk.state == bk.State.OVER, "trois balles perdues : fin de partie")
	parent_arcade.close_game()
	# Pluie de blocs : une ligne pleine disparaît, et le haut bloqué termine la partie.
	parent_arcade.open_game("blocs")
	var bl: Control = parent_arcade.game
	await process_frame
	bl.start()
	bl.set_process(false)
	for x in bl.COLS - 1:
		bl.grid[Vector2i(x, bl.ROWS - 1)] = Color.WHITE
	bl.grid[Vector2i(0, bl.ROWS - 2)] = Color.RED
	bl.piece = [Vector2i(0, 0)]
	bl.piece_pos = Vector2i(bl.COLS - 1, 0)
	bl.drop()
	check(bl.lines == 1 and bl.score == 10, "une ligne pleine disparaît")
	check(bl.grid.has(Vector2i(0, bl.ROWS - 1)) and bl.grid.size() == 1, "les blocs au-dessus descendent")
	bl.piece = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	bl.piece_pos = Vector2i(0, 5)
	bl.rotate_piece()
	check(bl.piece.size() == 3 and bl.piece.has(Vector2i(0, 2)), "la pièce tourne")
	bl.piece_pos = Vector2i(0, 5)
	bl.shift(-1)
	check(bl.piece_pos.x == 0, "la pièce ne sort pas du plateau")
	for x in bl.COLS:
		for y in 3:
			if x != 4:
				bl.grid[Vector2i(x, y)] = Color.WHITE
	bl.grid[Vector2i(4, 2)] = Color.WHITE
	bl.next_kind = 4
	check(not bl.spawn() and bl.state == bl.State.OVER, "le haut bloqué termine la partie")
	dash.queue_free()
	await process_frame
	_reset(gs)
	_finished.append("test_minigames")


func test_friends(gs: Node) -> void:
	var db: Node = root.get_node("ContentDB")
	# Les fichiers des amis sont bien formés.
	for world_id in ["pied_des_montagnes", "bois_d_automne"]:
		var homes: Dictionary = db.get_map(world_id).get("amis", {})
		check(homes.size() == 3, "trois amis dans %s" % world_id)
		for id in homes:
			var data: Dictionary = db.get_friend(id)
			check(not data.is_empty() and Art.texture(data.get("image", "")) != null, "ami %s : fichier et dessin" % id)
			for key in ["bonjour", "revoir", "merci", "tout_resolu"]:
				check(not data.get(key, []).is_empty(), "ami %s : répliques « %s »" % [id, key])
			for q in data.get("questions", []):
				var where := "%s/%s" % [id, q.get("id", "?")]
				check(db.competences.has(q.get("competence", "")), "compétence connue %s" % where)
				check(Quiz.problem(q) == "", "énigme bien formée %s %s" % [where, Quiz.problem(q)])
			for lv in ["CE2", "CM1", "CM2"]:
				check(Quiz.pool_for(data["questions"], lv).size() >= 6, "ami %s : assez d'énigmes en %s" % [id, lv])
	gs.flags = {"intro_vue": true}
	gs.pages = []
	gs.level = "CM1"
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(world.friends.size() == 3, "les amis sont dans le monde")
	for f in world.friends.values():
		check(world.is_walkable(f.home) and f.has_riddles, "l'ami %s attend avec une énigme" % f.id)
	# Les amis se promènent, sans s'éloigner de leur maison.
	var pic: Node2D = world.friends["pic"]
	var moved := false
	for i in 1500:
		await process_frame
		if pic.position != Iso.to_screen(pic.home):
			moved = true
			break
	check(moved, "les amis se promènent")
	check(absi(pic.cell.x - pic.home.x) <= 2 and absi(pic.cell.y - pic.home.y) <= 2, "un ami reste près de sa maison")
	# Parler à Noisette : elle dit bonjour, puis pose deux devinettes.
	var noisette: Node2D = world.friends["noisette"]
	var sparks_before: int = gs.sparks()
	world.go_to_friend("noisette")
	check(noisette.busy, "l'ami attend le héros")
	for i in 900:
		await process_frame
		if world.dialogue.is_open():
			break
	check(world.dialogue.is_open() and world.dialogue._speaker.text == "Noisette l'écureuil", "Noisette dit bonjour")
	check(world.player.cell.distance_to(noisette.cell) <= 1.5, "le héros s'arrête à côté de l'ami")
	while world.dialogue.is_open():
		world.dialogue._advance()
	await process_frame
	var quiz: Control = world.overlay
	check(quiz != null and quiz.questions.size() == 2, "l'ami pose deux énigmes")
	if quiz != null:
		for i in quiz.questions.size():
			quiz.solve_current()
			quiz._on_next()
		quiz._finish()
	await process_frame
	check(gs.sparks() == sparks_before + 4, "deux étincelles par énigme réussie du premier coup")
	check(world.friend_progress("noisette").x == 2, "les énigmes résolues sont retenues")
	check(world.dialogue.is_open() and world.dialogue._speaker.text == "Noisette l'écureuil", "Noisette remercie le héros")
	while world.dialogue.is_open():
		world.dialogue._advance()
	await process_frame
	check(not noisette.busy, "l'ami repart se promener")
	# Toutes les énigmes résolues : la bulle « ? » devient un cœur.
	var data: Dictionary = db.get_friend("noisette")
	for q in Quiz.pool_for(data["questions"], gs.level):
		gs.mark_question_solved(Quiz.key(data["id"], q))
	world.open_friend_quiz("noisette")
	var quiz2: Control = world.overlay
	for i in quiz2.questions.size():
		quiz2.solve_current()
		quiz2._on_next()
	quiz2._finish()
	await process_frame
	check(not noisette.has_riddles, "toutes les énigmes de Noisette sont résolues")
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.queue_free()
	await process_frame
	_finished.append("test_friends")


## La case la plus proche du héros (en nombre de pas) parmi celles qu'il peut atteindre.
func _nearest(world: Node2D, cells: Array) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_len := 1 << 30
	for c in cells:
		var path: Array = world.path_to(c)
		if not path.is_empty() and path.size() < best_len:
			best_len = path.size()
			best = c
	return best


func test_travel(gs: Node) -> void:
	# Au début, une seule île : pas de bouton « Îles ».
	gs.flags = {"intro_vue": true}
	gs.pages = []
	check(gs.open_worlds().size() == 1, "au début, seule la première île est ouverte")
	check(not gs.world_unlocked("bois_d_automne"), "le Bois d'Automne est fermé au début")
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(not world.hud._travel.visible, "pas de bouton « Îles » tant qu'aucune île n'est terminée")
	world.queue_free()
	await process_frame
	# Première île terminée, l'enfant est dans le Bois d'Automne : il peut revenir.
	gs.flags = {"intro_vue": true, "bois_d_automne/intro_vue": true, "monde_fini_pied_des_montagnes": true, "monde_actuel": "bois_d_automne"}
	check(gs.world_unlocked("bois_d_automne") and gs.open_worlds().size() == 2, "île terminée : deux îles ouvertes")
	check(not gs.world_unlocked("monde_3"), "un monde sans carte reste fermé")
	world = load("res://scenes/world.tscn").instantiate()
	world.map_id = "bois_d_automne"
	root.add_child(world)
	await process_frame
	check(world.hud._travel.visible, "le bouton « Îles » apparaît")
	world.open_travel()
	await process_frame
	check(world.overlay != null and world.overlay.get_script() == world.TravelMap, "la carte des îles s'ouvre")
	var here: Button = world.overlay.find_child("ile_bois_d_automne", true, false)
	var back: Button = world.overlay.find_child("ile_pied_des_montagnes", true, false)
	check(here != null and here.disabled, "l'île actuelle est grisée (tu es ici)")
	check(back != null and not back.disabled and back.text.contains("terminée"), "l'île précédente est proposée, terminée")
	var went := []
	world.next_world.connect(func(id): went.append(id))
	back.pressed.emit()
	await process_frame
	check(went == ["pied_des_montagnes"], "toucher l'île précédente y emmène")
	check(gs.current_world() == "pied_des_montagnes" and world.overlay == null, "l'île choisie devient l'île actuelle")
	world.travel_to("monde_3")
	check(went.size() == 1, "on ne peut pas aller sur une île fermée")
	world.queue_free()
	await process_frame
	_finished.append("test_travel")


## Les modes de questions : remettre dans l'ordre, plusieurs bonnes réponses, image.
func test_question_modes(gs: Node) -> void:
	var counts := {"ordre": 0, "plusieurs": 0, "image": 0}
	var db: Node = root.get_node("ContentDB")
	for bank_id in ["maths", "francais", "anglais", "histoire", "geographie", "sciences", "maths_2", "francais_2", "anglais_2", "histoire_2", "geographie_2", "sciences_2"]:
		var kinds := {}
		for q in db.get_questions(bank_id)["questions"]:
			kinds[Quiz.type_of(q)] = true
			if q.has("image"):
				kinds["image"] = true
		for k in counts:
			if kinds.has(k):
				counts[k] += 1
	check(counts["ordre"] == 12 and counts["plusieurs"] == 12 and counts["image"] == 12, "chaque matière a des questions à ranger, à plusieurs réponses et avec image")
	var bank := {"id": "essai", "gardien": "Essai", "discipline": "Mathématiques", "questions": [
		{"id": "o", "type": "ordre", "competence": "MATH-C3-CM1-NUM-06", "classes": ["CM1"], "question": "Range", "elements": ["1", "2", "3"], "indice": "i", "explication": "e", "image": "questions/horloge_0315"},
		{"id": "p", "type": "plusieurs", "competence": "MATH-C3-CM1-NUM-06", "classes": ["CM1"], "question": "Pairs", "choix": ["2", "3", "4", "5"], "reponses": ["2", "4"], "indice": "i", "explication": "e"},
		{"id": "c", "competence": "MATH-C3-CM1-NUM-06", "classes": ["CM1"], "question": "Un", "choix": ["1", "2"], "reponse": "1", "indice": "i", "explication": "e"}]}
	for q in bank["questions"]:
		check(Quiz.problem(q) == "", "question d'essai %s bien formée" % q["id"])
	check(Quiz.problem({"type": "plusieurs", "choix": ["a", "b"], "reponses": ["a", "b"], "indice": "i", "explication": "e"}) != "", "« plusieurs » sans mauvais choix est refusé")
	check(Quiz.problem({"type": "ordre", "elements": ["a", "a", "b"], "indice": "i", "explication": "e"}) != "", "« ordre » avec un doublon est refusé")
	check(Quiz.problem({"choix": ["a"], "reponse": "a", "image": "questions/rien", "indice": "i", "explication": "e"}) != "", "image manquante repérée")
	gs.attempts = []
	gs.level = "CM1"
	var quiz: Control = Control.new()
	quiz.set_script(Quiz)
	root.add_child(quiz)
	quiz.setup(bank, "CM1", null, 3)
	await process_frame
	# On range les questions dans l'ordre du fichier pour le test.
	quiz.questions = bank["questions"].duplicate()
	quiz._show_question()
	await process_frame
	# Ordre : l'image s'affiche, un mauvais élément est refusé, puis on range tout.
	check(quiz._picture.visible and quiz._picture.texture != null, "l'image de la question s'affiche")
	check(quiz._order_row.visible and quiz._choices.get_child_count() == 3, "ordre : les éléments sont proposés")
	check(not quiz.place("3"), "ordre : un élément pas à sa place est refusé")
	check(quiz.place("1") and quiz.place("2") and not quiz._solved, "ordre : on range un par un")
	check(quiz.place("3") and quiz._solved, "ordre : tout est rangé, c'est réussi")
	check(quiz._order_row.get_child_count() == 4, "ordre : les éléments rangés s'affichent (avec « Ton ordre : »)")
	quiz._on_next()
	await process_frame
	# Plusieurs : image cachée, une seule bonne cochée ne suffit pas, une mauvaise est barrée.
	check(not quiz._picture.visible and quiz._validate.visible and not quiz._order_row.visible, "plusieurs : bouton « Valider », pas d'image")
	quiz.toggle("2")
	check(not quiz.validate() and quiz._feedback.text.contains("manque"), "plusieurs : il manque une réponse")
	quiz.toggle("3")
	quiz.toggle("4")
	check(not quiz.validate() and quiz._feedback.text.contains("pas bonne"), "plusieurs : une mauvaise réponse est signalée")
	var barred := false
	for b in quiz._choices.get_children():
		if b.text == "3":
			barred = b.disabled and not b.button_pressed
	check(barred, "plusieurs : la mauvaise réponse est barrée et décochée")
	check(quiz.validate() and quiz._solved, "plusieurs : toutes les bonnes réponses, c'est réussi")
	quiz._on_next()
	await process_frame
	check(quiz._validate.visible and quiz._validate.disabled, "choix simple : « Valider » attend qu'on touche une réponse")
	var wrong_one: String = String(quiz.current()["choix"].filter(func(c): return c != quiz.current()["reponse"])[0])
	quiz.pick_answer(wrong_one)
	check(not quiz._solved and quiz.hints_used == 0 and not quiz._validate.disabled and not quiz._failed, "toucher une réponse la choisit sans la vérifier")
	quiz.pick_answer(String(quiz.current()["reponse"]))
	check(quiz.validate() and quiz._solved, "« Valider » vérifie la réponse choisie (on peut changer d'avis avant)")
	check(not quiz._failed, "changer d'avis avant de valider n'est pas une erreur")
	check(quiz.stars == 1, "une étoile : seule la question à choix simple est réussie du premier coup")
	check(gs.attempts.size() == 3 and not gs.attempts[0]["reussi"] and not gs.attempts[1]["reussi"] and gs.attempts[2]["reussi"], "une seule tentative enregistrée par question")
	quiz.queue_free()
	await process_frame
	_finished.append("test_question_modes")


## Plusieurs enfants : chacun sa partie, son niveau, son temps ; écran « Qui joue ? ».
func test_children(gs: Node) -> void:
	_reset(gs)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	# Une ancienne sauvegarde (un seul enfant) devient le profil du premier enfant.
	var old := {"version": 1, "parent": {"salt": "s", "hash": "h", "failed_attempts": 0, "locked_until": 0,
		"launch_mode": "code", "daily_minutes": 30, "weekly_minutes": 200, "bonus_today": {"date": "", "minutes": 0}},
		"child": {"name": "Inès", "level": "CE2"}, "mastery": {"X": 40}, "attempts": [], "flags": {"etincelles": 12},
		"pages": ["page_maths"], "museum": [], "usage": {"2026-12-20": 600.0}, "usage_puzzle": {}, "last_seen_unix": 0}
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	gs.load_game()
	check(gs.children().size() == 1 and gs.child_name == "Inès" and gs.level == "CE2", "ancienne sauvegarde : un profil, prénom et niveau gardés")
	check(gs.sparks() == 12 and gs.pages == ["page_maths"] and gs.launch_mode == "code" and gs.daily_minutes == 30, "ancienne sauvegarde : progression et réglages gardés")
	check(gs.parent_hash == "h", "ancienne sauvegarde : code parent gardé")
	var ines: String = gs.current_child
	# Un deuxième enfant : partie neuve, réglages par défaut.
	var tom: String = gs.add_child_profile("Tom")
	check(gs.current_child == tom and gs.child_name == "Tom" and gs.sparks() == 0 and gs.pages.is_empty(), "nouvel enfant : partie neuve")
	check(gs.launch_mode == "libre" and gs.daily_minutes == 45 and gs.level == "CM1", "nouvel enfant : réglages par défaut")
	gs.level = "CM2"
	gs.add_sparks(5)
	gs.set_flag("pont_repare")
	gs.usage[gs.today_key()] = 1200.0
	check(gs.children().size() == 2 and gs.children()[1]["etincelles"] == 5, "la liste des enfants suit la partie en cours")
	# Revenir à Inès : sa partie n'a pas bougé.
	check(gs.select_child(ines), "on revient au premier enfant")
	check(gs.sparks() == 12 and not gs.has_flag("pont_repare") and gs.level == "CE2", "chaque enfant garde sa partie")
	check(gs.played_today_seconds() == 0 and gs.daily_minutes == 30, "chaque enfant a son temps de jeu et ses limites")
	# Tout est enregistré : on recharge la sauvegarde.
	gs.save_game()
	gs.profiles = {}
	gs.profile_order = []
	gs.current_child = ""
	gs.child_name = "?"
	gs.load_game()
	check(gs.current_child == ines and gs.child_name == "Inès", "rechargement : le dernier enfant choisi")
	check(gs.select_child(tom) and gs.level == "CM2" and gs.sparks() == 5 and gs.played_today_seconds() == 1200, "rechargement : la partie du deuxième enfant")
	# Le parcours : titre → « Qui joue ? » → l'enfant choisi joue.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._after_title()
	await process_frame
	var select: Control = main._current
	check(select.get_script() == load("res://scripts/ui/child_select.gd"), "écran « Qui joue aujourd'hui ? »")
	var b_ines: Button = select.find_child("enfant_" + ines, true, false)
	check(b_ines != null and b_ines.text.contains("Inès") and b_ines.text.contains("CE2"), "un bouton par enfant (prénom, niveau)")
	check(select.find_child("enfant_" + tom, true, false) != null, "le deuxième enfant est proposé")
	b_ines.pressed.emit()
	await process_frame
	check(gs.current_child == ines, "toucher un enfant le choisit")
	check(main._current.get_script() == load("res://scripts/parent/parent_gate.gd"), "Inès ne lance pas seule : code parent demandé")
	main.show_child_select()
	await process_frame
	main._current.find_child("enfant_" + tom, true, false).pressed.emit()
	for i in 3:
		await process_frame
	check(main._current is Node2D and main._current.get("map_id") != null, "Tom lance seul : l'aventure commence")
	check(gs.child_name == "Tom" and gs.has_flag("pont_repare"), "l'aventure est celle de Tom")
	# Depuis l'espace parents : changer d'enfant.
	main._current.child_change_requested.emit()
	await process_frame
	check(main._current.get_script() == load("res://scripts/ui/child_select.gd"), "changer d'enfant ramène à « Qui joue ? »")
	# Ajouter un enfant : code parent, puis ses réglages.
	main._current.find_child("ajouter", true, false).pressed.emit()
	await process_frame
	check(main._current.get_script() == load("res://scripts/parent/parent_gate.gd"), "ajouter un enfant demande le code parent")
	main._current.accepted.emit()
	await process_frame
	var setup: Control = main._current
	check(setup.new_child and not setup._code.visible, "réglages du nouvel enfant, sans code")
	setup._submit()
	check(setup._error.text != "" and gs.children().size() == 2, "il faut un prénom")
	setup._name.text = "Léo"
	setup._submit()
	for i in 3:
		await process_frame
	check(gs.children().size() == 3 and gs.child_name == "Léo" and gs.sparks() == 0, "Léo est ajouté et joue tout de suite")
	# Supprimer un profil : deux appuis, puis retour au choix de l'enfant.
	var edit: Control = load("res://scripts/parent/parent_setup.gd").new()
	edit.edit_mode = true
	root.add_child(edit)
	await process_frame
	var removed := [false]
	edit.removed.connect(func(): removed[0] = true)
	var remove: Button = edit.find_child("supprimer", true, false)
	check(remove != null, "on peut supprimer un profil quand il y a plusieurs enfants")
	remove.pressed.emit()
	check(gs.children().size() == 3 and not removed[0], "premier appui : confirmation demandée")
	remove.pressed.emit()
	check(removed[0] and gs.children().size() == 2 and gs.child_name != "Léo", "deuxième appui : profil supprimé")
	edit.queue_free()
	# Écran de repos : un autre enfant peut jouer.
	var rest: Control = load("res://scripts/ui/rest_screen.gd").new()
	rest.setup(PackedStringArray(["Fini pour aujourd'hui."]))
	root.add_child(rest)
	check(rest.find_child("changer", true, false) != null, "écran de repos : « Changer d'enfant »")
	rest.queue_free()
	check(gs.remove_child_profile(gs.current_child) and gs.children().size() == 1, "on peut supprimer jusqu'à un seul enfant")
	check(not gs.remove_child_profile(gs.current_child) and gs.children().size() == 1, "le dernier enfant ne peut pas être supprimé")
	main.queue_free()
	await process_frame
	_reset(gs)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	_finished.append("test_children")


## Touche Entrée = « Suivant » (dialogues), « Question suivante » / « Continuer » (questions).
func _press_enter() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	root.push_input(e)
	var up := InputEventKey.new()
	up.keycode = KEY_ENTER
	root.push_input(up)


func test_enter_key(gs: Node) -> void:
	_reset(gs)
	gs.flags = {"intro_vue": true}
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.dialogue.show_lines(PackedStringArray(["un", "deux"]))
	await process_frame
	var done := [false]
	world.dialogue.finished.connect(func(): done[0] = true)
	_press_enter()
	await process_frame
	check(world.dialogue.is_open() and world.dialogue._text.text == "deux", "Entrée : réplique suivante")
	_press_enter()
	await process_frame
	check(not world.dialogue.is_open() and done[0], "Entrée : « D'accord » ferme le dialogue")
	# Dans une série de questions.
	var cell: Vector2i = world.gardiens.keys()[0]
	world.open_quiz(cell)
	await process_frame
	var quiz: Control = world.overlay
	_press_enter()
	await process_frame
	check(quiz.index == 0, "Entrée ne passe pas une question pas encore réussie")
	quiz.solve_current()
	_press_enter()
	await process_frame
	check(quiz.index == 1, "Entrée : question suivante")
	quiz.solve_current()
	_press_enter()
	quiz.solve_current()
	_press_enter()
	await process_frame
	check(quiz.is_showing_results(), "Entrée : « Terminer » montre les étoiles")
	var finished := [0]
	quiz.finished.connect(func(_b): finished[0] += 1)
	_press_enter()
	await process_frame
	check(finished[0] == 1, "Entrée : « Continuer » termine la série")
	# Dans un champ de saisie, Entrée garde son rôle.
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.dialogue.show_lines(PackedStringArray(["un", "deux"]))
	var field := LineEdit.new()
	world.ui.add_child(field)
	field.grab_focus()
	await process_frame
	_press_enter()
	await process_frame
	check(world.dialogue._text.text == "un", "Entrée dans un champ de saisie ne fait pas « Suivant »")
	field.queue_free()
	world.queue_free()
	await process_frame
	_reset(gs)
	_finished.append("test_enter_key")


## « Écouter » : seulement pour les mots en anglais, jamais pour le français.
func test_listen(gs: Node) -> void:
	var quiz: Control = Control.new()
	quiz.set_script(Quiz)
	root.add_child(quiz)
	quiz.setup({"id": "essai", "gardien": "Essai", "discipline": "Anglais", "questions": []}, "CM1")
	var english := {"question": "Que veut dire « cat » ?", "audio": {"texte": "cat", "langue": "en"}}
	var french := {"question": "Combien font 7 × 8 ?"}
	var has_en_voice: bool = quiz._voice_for("en") != ""
	check(not quiz.can_listen(french), "pas de « Écouter » pour une question en français")
	check(quiz.can_listen(english) == has_en_voice, "« Écouter » pour un mot anglais (si l'appareil a une voix anglaise)")
	check(not quiz.can_listen({"audio": {"texte": "chat", "langue": "fr"}}), "jamais de lecture en français")
	# Une réponse en anglais ne s'écoute qu'une fois trouvée.
	var red := {"question": "Comment dit-on « rouge » en anglais ?", "choix": ["red", "blue"], "reponse": "red", "audio_reponse": {"texte": "red", "langue": "en"}}
	check(quiz.listen_text(red, false) == "" and quiz.listen_text(red, true) == "red", "« rouge » : on n'entend « red » qu'après l'avoir trouvé")
	check(quiz.listen_text(english, false) == "cat", "« cat » : on peut écouter le mot avant de répondre")
	var leak := {"question": "Comment dit-on « bleu » ?", "choix": ["blue", "red"], "reponse": "blue", "audio": {"texte": "blue", "langue": "en"}, "indice": "x", "explication": "y"}
	check(Quiz.problem(leak).contains("audio"), "une question dont « audio » donne la réponse est signalée")
	for bank_id in ["anglais", "anglais_2"]:
		for q in root.get_node("ContentDB").get_questions(bank_id)["questions"]:
			for field in ["audio", "audio_reponse"]:
				if q.has(field):
					check(q[field].get("langue", "") == "en" and String(q[field].get("texte", "")) != "", "%s anglais valide %s" % [field, q["id"]])
			if q.has("audio"):
				var heard := String(q["audio"]["texte"]).to_lower()
				check(not Quiz.answers_of(q).any(func(r): return heard.contains(String(r).to_lower())), "« Écouter » ne donne pas la réponse : %s" % q["id"])
	# Dans une vraie série : le bouton change après la bonne réponse.
	var round := Control.new()
	round.set_script(Quiz)
	root.add_child(round)
	var qs: Array = []
	for i in 3:
		var q: Dictionary = red.duplicate(true)
		q["id"] = "rouge-%d" % i
		q["competence"] = "essai"
		q["classes"] = ["CM1"]
		q["indice"] = "x"
		q["explication"] = "y"
		qs.append(q)
	round.setup({"id": "essai_ecoute", "gardien": "Essai", "discipline": "Anglais", "questions": qs}, "CM1")
	await process_frame
	check(not round._listen.visible, "avant la réponse : pas de « Écouter » qui donnerait « red »")
	round.solve_current()
	check(round._listen.text == "Écouter la réponse" and round._listen.visible == has_en_voice, "après la bonne réponse : « Écouter la réponse » (si l'appareil a une voix anglaise)")
	round.queue_free()
	quiz.queue_free()
	await process_frame
	_finished.append("test_listen")


## Le haut de l'écran en pastilles, et le portrait de celui qui parle.
func test_hud_and_portraits(gs: Node) -> void:
	_reset(gs)
	gs.child_name = "Lina"
	gs.flags = {"intro_vue": true}
	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud: Control = world.hud
	hud.refresh()
	check(hud._name.text == "Lina" and hud._initial.text == "L", "la carte de l'enfant montre son prénom et son initiale")
	check(hud._pages.text == "0 page", "les pages du Grand Livre")
	check(hud._crystals.size() == world.gardiens.size(), "un cristal par gardien dans le bandeau")
	check(hud._objective.text == "Objectif : réparer le pont", "objectif court, sans « questions 0 / 118 »")
	for id in ["jeux", "son", "parents"]:
		check(hud.find_child(id, true, false) is Button, "bouton rond « %s »" % id)
	var games := [false]
	hud.games_requested.connect(func(): games[0] = true)
	(hud.find_child("jeux", true, false) as Button).pressed.emit()
	check(games[0], "le bouton Jeux ouvre les mini-jeux")
	gs.daily_minutes = 45
	hud.refresh()
	check(hud._hourglass.visible and hud._time.text == "45", "le sablier montre les minutes qui restent")
	# Dialogues : portrait de Plume, d'un ami, de la pierre gravée.
	world.dialogue.show_lines(PackedStringArray(["Bonjour !"]))
	check(world.dialogue.current_portrait() != null and world.dialogue._speaker.text == "Plume", "Plume parle avec son portrait")
	world.dialogue._advance()
	if not world.friends.is_empty():
		var data: Dictionary = root.get_node("ContentDB").get_friend(world.friends.keys()[0])
		world.dialogue.show_lines(PackedStringArray(["Salut !"]), data["nom"])
		check(world.dialogue.current_portrait() != null, "un ami parle avec son portrait")
		world.dialogue._advance()
	world.dialogue.show_lines(PackedStringArray(["Il était une fois…"]), "Découverte", "stele")
	check(world.dialogue.current_portrait() != null, "la pierre gravée a aussi son image")
	world.dialogue.show_lines(PackedStringArray(["un", "deux", "trois"]), "Quelqu'un")
	check(world.dialogue.current_portrait() == null and world.dialogue._dots.visible, "sans portrait connu : pas d'image, des points pour les répliques")
	world.dialogue._advance()
	world.dialogue._advance()
	world.dialogue._advance()
	world.queue_free()
	await process_frame
	_reset(gs)
	_finished.append("test_hud_and_portraits")
