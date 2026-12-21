extends SceneTree
## Prend des captures d'écran du prototype (nécessite un affichage, pas --headless) :
##   godot --path game -s res://tests/screenshots.gd -- <dossier_de_sortie>

var out_dir := "user://captures"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _run() -> void:
	root.size = Vector2i(1280, 720)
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

	# Écran tactile : le jeu affiche son propre clavier.
	TouchKeyboard.force = true
	setup = Control.new()
	setup.set_script(load("res://scripts/parent/parent_setup.gd"))
	root.add_child(setup)
	await process_frame
	setup._code.grab_focus()
	for d in "418":
		setup.keyboard.press(d)
	await _shot("1b_code_pave_numerique")
	setup._name.grab_focus()
	await _shot("1c_prenom_clavier_lettres")
	setup.queue_free()
	var gate: Control = Control.new()
	gate.set_script(load("res://scripts/parent/parent_gate.gd"))
	gate.setup("Saisissez le code parent pour ouvrir l'espace parents.")
	root.add_child(gate)
	await _shot("1d_code_parent_tactile")
	gate.queue_free()
	TouchKeyboard.force = false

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
	world.player.place_at(Vector2i(10, 4))
	for i in 30:
		await process_frame
	await _shot("4_pont_repare")
	world.queue_free()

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
