extends Node
## Point d'entrée : écran titre → configuration parent (premier lancement)
## → « Qui joue aujourd'hui ? » (choix de l'enfant) → code parent si cet enfant
## ne peut pas lancer seul → aventure.

const TitleScreen := preload("res://scripts/ui/title_screen.gd")
const RestScreen := preload("res://scripts/ui/rest_screen.gd")
const ParentSetup := preload("res://scripts/parent/parent_setup.gd")
const ParentGate := preload("res://scripts/parent/parent_gate.gd")
const ParentDashboard := preload("res://scripts/parent/parent_dashboard.gd")
const ChildSelect := preload("res://scripts/ui/child_select.gd")
const WorldScene := preload("res://scenes/world.tscn")

var _layer: CanvasLayer
var _current: Node


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 10
	add_child(_layer)
	_show_title()


func _swap(node: Node, on_layer := true) -> void:
	if _current:
		_current.queue_free()
	_current = node
	if on_layer:
		_layer.add_child(node)
	else:
		add_child(node)


func _show_title() -> void:
	var title := Control.new()
	title.set_script(TitleScreen)
	title.started.connect(_after_title)
	_swap(title)


func _after_title() -> void:
	if not GameState.has_parent_code():
		var setup := Control.new()
		setup.set_script(ParentSetup)
		setup.done.connect(_start_adventure)
		_swap(setup)
	else:
		show_child_select()


## « Qui joue aujourd'hui ? » : à chaque lancement, et quand on change d'enfant.
func show_child_select() -> void:
	GameState.save_game()
	var select := Control.new()
	select.set_script(ChildSelect)
	select.chosen.connect(_on_child_chosen)
	select.add_requested.connect(_add_child)
	_swap(select)


func _on_child_chosen(child_id: String) -> void:
	GameState.select_child(child_id)
	GameState.save_game()
	_launch_for_child()


## Ajouter un enfant : code parent, puis ses réglages ; il joue ensuite tout de suite.
func _add_child() -> void:
	var gate := Control.new()
	gate.set_script(ParentGate)
	gate.setup("Saisissez le code parent pour ajouter un enfant.")
	gate.cancelled.connect(show_child_select)
	gate.accepted.connect(func():
		var setup := Control.new()
		setup.set_script(ParentSetup)
		setup.new_child = true
		setup.done.connect(_start_adventure)
		setup.cancelled.connect(show_child_select)
		_swap(setup))
	_swap(gate)


func _launch_for_child() -> void:
	if GameState.launch_mode == "code":
		var gate := Control.new()
		gate.set_script(ParentGate)
		gate.setup("Un adulte doit saisir le code parent pour lancer le jeu.", false)
		gate.accepted.connect(_start_adventure)
		_swap(gate)
	else:
		_start_adventure()


func _start_adventure() -> void:
	if GameState.remaining_play_seconds() == 0:
		_show_rest()
		return
	var world := WorldScene.instantiate()
	world.map_id = GameState.current_world()
	if not ContentDB.has_map(world.map_id):
		world.map_id = world.FIRST_WORLD
	world.time_exhausted.connect(_on_time_exhausted)
	world.next_world.connect(func(_id): _start_adventure())
	world.child_change_requested.connect(show_child_select)
	_swap(world, false)


func _on_time_exhausted() -> void:
	# Fin douce : on laisse finir l'énigme ou le dialogue en cours avant de s'arrêter.
	var world := _current
	while is_instance_valid(world) and world._ui_busy():
		await get_tree().create_timer(1.0).timeout
	if world == _current:
		GameState.save_game()
		_show_rest()


func _show_rest() -> void:
	var rest := Control.new()
	rest.set_script(RestScreen)
	rest.setup(ContentDB.get_lines("fin_du_temps", {"retour": "demain"}))
	rest.parent_requested.connect(_open_parent_from_rest)
	rest.child_requested.connect(show_child_select)
	_swap(rest)


func _open_parent_from_rest() -> void:
	var gate := Control.new()
	gate.set_script(ParentGate)
	gate.setup("Saisissez le code parent (par exemple pour accorder du temps bonus).")
	gate.cancelled.connect(_show_rest)
	gate.accepted.connect(func():
		var panel := Control.new()
		panel.set_script(ParentDashboard)
		panel.closed.connect(_start_adventure)
		panel.switch_child.connect(show_child_select)
		_swap(panel))
	_swap(gate)
