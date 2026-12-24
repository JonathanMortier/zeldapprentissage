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
var _rotate: CanvasLayer   ## « Tourne ton téléphone » (téléphone tenu en hauteur)


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 10
	add_child(_layer)
	_build_rotate_hint()
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()
	_show_title()


## Taille de l'affichage selon l'écran ; en hauteur sur un téléphone, on demande de le tourner
## (tous les écrans du jeu sont pensés en largeur).
func _fit_screen() -> void:
	_rotate.visible = UiKit.fit_screen(get_window())


func _build_rotate_hint() -> void:
	_rotate = CanvasLayer.new()
	_rotate.layer = 200
	_rotate.visible = false
	add_child(_rotate)
	var bg := ColorRect.new()
	bg.color = UiKit.NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP   # le jeu derrière ne reçoit rien
	_rotate.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotate.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 60)
	center.add_child(column)
	var phone := Control.new()
	phone.custom_minimum_size = Vector2(420, 420)
	phone.draw.connect(func(): _draw_rotate(phone))
	column.add_child(phone)
	var text := UiKit.label("Tourne ton téléphone\npour jouer !", 110, Color.WHITE)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(text)


## Un téléphone couché et une flèche qui tourne.
func _draw_rotate(c: Control) -> void:
	var mid := c.size / 2.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color("3a4870")
	box.border_color = Color.WHITE
	box.set_border_width_all(14)
	box.set_corner_radius_all(40)
	c.draw_style_box(box, Rect2(mid - Vector2(190, 105), Vector2(380, 210)))
	c.draw_circle(mid + Vector2(150, 0), 12, Color.WHITE)
	c.draw_arc(mid, 200, -PI * 0.95, -PI * 0.55, 24, UiKit.GOLD, 16, true)
	var tip := mid + Vector2(cos(-PI * 0.55), sin(-PI * 0.55)) * 200
	c.draw_colored_polygon(PackedVector2Array([tip + Vector2(30, 10), tip + Vector2(-14, -30), tip + Vector2(-20, 26)]), UiKit.GOLD)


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
