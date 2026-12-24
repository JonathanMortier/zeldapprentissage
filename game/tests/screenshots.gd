extends SceneTree
## Prend des captures d'écran du prototype (nécessite un affichage, pas --headless) :
##   godot --path game -s res://tests/screenshots.gd -- <dossier_de_sortie> [telephone]
## Avec « telephone » : affichage agrandi comme sur un téléphone tenu en largeur
## (1067 × 600 points, voir UiKit.fit_screen).

var out_dir := "user://captures"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	if args.has("telephone"):
		UiKit.phone = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _run() -> void:
	root.size = Vector2i(1280, 720)
	if UiKit.phone:
		root.content_scale_size = Vector2i(1067, 600)
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://captures_sauvegarde.json"
	gs.flags = {}
	gs.pages = []
	gs.usage = {}

	var setup: Control = Control.new()
	setup.set_script(load("res://scripts/parent/parent_setup.gd"))
	root.add_child(setup)
	await _shot("1_configuration_parent")
	setup.queue_free()

	# Plusieurs enfants : l'écran « Qui joue aujourd'hui ? ».
	gs.parent_hash = "x"
	gs.child_name = "Lina"
	gs.save_game()
	var lina: String = gs.current_child
	gs.flags = {"etincelles": 23}
	gs.pages = ["page_maths", "page_francais"]
	gs.add_child_profile("Tom")
	gs.level = "CE2"
	gs.add_sparks(7)
	gs.add_child_profile("Inès")
	gs.level = "CM2"
	gs.select_child(lina)
	var select: Control = Control.new()
	select.set_script(load("res://scripts/ui/child_select.gd"))
	root.add_child(select)
	await _shot("1b_qui_joue")
	select.queue_free()
	gs.profiles = {}
	gs.profile_order = []
	gs.current_child = ""
	gs.parent_hash = ""
	gs.flags = {}
	gs.pages = []
	gs.level = "CM1"


	var world: Node2D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	for i in 30:
		await process_frame
	await _shot("2_accueil_plume")
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.open_bridge_puzzle()
	var puzzle: Control = world.overlay
	puzzle.placed.assign([puzzle.solution[0]])
	puzzle._refresh()
	puzzle._on_hint()
	await _shot("3_enigme_pont")
	world._close_overlay()
	world._on_bridge_solved("Bravo !")
	while world.dialogue.is_open():
		world.dialogue._advance()
	world.player.place_at(world.special["B"] + Vector2i(3, 0))
	for i in 30:
		await process_frame
	await _shot("4_pont_repare")
	world.player.place_at(_walkable_near(world, world.special["M"] + Vector2i(2, 2)))
	for i in 30:
		await process_frame
	await _shot("4b_village_des_gardiens")
	# Couper un buisson qui cache une étincelle (avec un chapeau de magicien).
	var bush: Vector2i = world.bushes.keys().filter(func(c): return world.bushes[c])[0]
	world.player.place_at(_walkable_near(world, bush + Vector2i(1, 0)))
	world.player.hat = "magicien"
	for i in 20:
		await process_frame
	world.cut_bush(bush)
	for i in 6:
		await process_frame
	await _shot("4e_buisson_coupe")
	for cell in world.gardiens:
		if world.gardiens[cell] == "anglais":
			world.open_quiz(cell)
	var quiz: Control = world.overlay
	# Une question à choix simple pour ces captures.
	var simple: Array = quiz.bank["questions"].filter(func(x): return not x.has("type") and not x.has("image"))
	quiz.questions[0] = simple[0]
	quiz._show_question()
	await _shot("4c0_question_anglais_debut")
	quiz.pick_answer(String(quiz.current()["reponse"]))
	await _shot("4c1_question_anglais_choisie")
	quiz.answer_wrong()
	await _shot("4c_question_anglais")
	quiz.solve_current()
	await _shot("4d_question_reussie")
	for i in 2:
		quiz._on_next()
		quiz.solve_current()
	quiz._on_next()
	for i in 120:
		await process_frame
	await _shot("4f_etoiles_fin_de_serie")
	world._close_overlay()
	for spec in [["histoire", "hi-20", "4n_question_ordre", 2], ["sciences", "sc-21", "4o_question_plusieurs", 2], ["geographie", "ge-22", "4p_question_image", 0]]:
		for cell in world.gardiens:
			if world.gardiens[cell] == spec[0]:
				world.open_quiz(cell)
		var mq: Control = world.overlay
		mq.questions[0] = mq.bank["questions"].filter(func(x): return x["id"] == spec[1])[0]
		mq._show_question()
		var item: Dictionary = mq.current()
		if spec[3] > 0 and item.get("type", "") == "ordre":
			for e in item["elements"].slice(0, spec[3]):
				mq.place(e)
		elif spec[3] > 0:
			for r in item["reponses"].slice(0, spec[3]):
				mq.toggle(r)
		for i in 5:
			await process_frame
		await _shot(spec[2])
		world._close_overlay()
	while world.dialogue.is_open():
		world.dialogue._advance()
	# Le coffre fermé par un cadenas tant que les cristaux ne brillent pas tous.
	world.player.place_at(_walkable_near(world, world.special["C"] + Vector2i(2, 3)))
	for i in 30:
		await process_frame
	await _shot("4g_coffre_ferme")
	# L'arcade : le serpent débloqué (monde terminé), les deux autres encore fermés.
	gs.complete_world("pied_des_montagnes")
	gs.flags["record_serpent"] = 14
	world.open_arcade()
	await _shot("9a_arcade")
	var arcade: Control = world.overlay
	arcade.open_game("serpent")
	var snake: Control = arcade.game
	await process_frame
	await _shot("9b_serpent_regle")
	snake.start()
	for i in 6:
		snake.food = snake.body[0] + snake.direction
		snake.step()
	snake.turn(Vector2i.DOWN)
	for i in 3:
		snake.step()
	snake.set_process(false)
	await _shot("9c_serpent")
	arcade.close_game()
	arcade.parent_mode = true
	arcade.open_game("briques")
	var bk: Control = arcade.game
	await process_frame
	bk.start()
	bk.launch()
	for i in 50:
		await process_frame
	await _shot("9d_casse_briques")
	arcade.close_game()
	arcade.open_game("blocs")
	var bl: Control = arcade.game
	await process_frame
	bl.start()
	for i in 5:
		bl.shift(-2 + i)
		bl.drop()
	for i in 20:
		await process_frame
	await _shot("9e_pluie_de_blocs")
	world._close_overlay()
	world.queue_free()
	await process_frame

	# Le deuxième monde : le Bois d'Automne.
	var world2: Node2D = load("res://scenes/world.tscn").instantiate()
	world2.map_id = "bois_d_automne"
	root.add_child(world2)
	for i in 30:
		await process_frame
	await _shot("4h_bois_d_automne")
	while world2.dialogue.is_open():
		world2.dialogue._advance()
	world2.player.place_at(_walkable_near(world2, world2.special["B"] + Vector2i(2, 1)))
	for i in 30:
		await process_frame
	await _shot("4i_bois_pont")
	var pomme: Node2D = world2.friends["pomme"]
	world2.player.place_at(_walkable_near(world2, pomme.home + Vector2i(1, 1)))
	for i in 40:
		await process_frame
	await _shot("4j_amis_bois")
	world2.talk_to_friend("pomme")
	for i in 10:
		await process_frame
	await _shot("4k_ami_parle")
	while world2.dialogue.is_open():
		world2.dialogue._advance()
	for i in 5:
		await process_frame
	await _shot("4l_ami_enigme")
	world2._close_overlay()
	gs.flags["monde_fini_pied_des_montagnes"] = true
	world2.hud.update_travel()
	world2.open_travel()
	for i in 5:
		await process_frame
	await _shot("4m_carte_des_iles")
	world2._close_overlay()
	world2.queue_free()

	# Tableau de bord parents avec un historique de démonstration.
	gs.level = "CM1"
	gs.seed_demo_data()
	var dash: Control = load("res://scripts/parent/parent_dashboard.gd").new()
	root.add_child(dash)
	await _shot("5_tableau_de_bord_semaine")
	dash.set_period("annee")
	dash._open_disciplines["Mathématiques"] = true
	dash.refresh()
	await _shot("6_tableau_de_bord_annee")
	dash._open_disciplines.clear()
	dash.refresh()
	await process_frame
	dash._scroll.scroll_vertical = 560
	await _shot("7_tableau_de_bord_evolution")
	dash._scroll.scroll_vertical = 100000
	await _shot("8_tableau_de_bord_conseils")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	quit()


func _walkable_near(world: Node2D, cell: Vector2i) -> Vector2i:
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dy)
				if world.is_walkable(c):
					return c
	return cell
