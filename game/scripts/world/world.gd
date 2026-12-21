extends Node2D
## Une zone de l'île : la carte isométrique, le héros, Plume et les interactions.
## Toucher le sol déplace le héros (chemin calculé automatiquement) ;
## les flèches du clavier le déplacent case par case.

signal time_exhausted

const PlayerScript := preload("res://scripts/world/player.gd")
const PlumeScript := preload("res://scripts/world/plume.gd")
const PropScript := preload("res://scripts/world/prop.gd")
const GroundScript := preload("res://scripts/world/ground.gd")
const DialogueBox := preload("res://scripts/ui/dialogue_box.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const BridgePuzzle := preload("res://scripts/puzzles/pont_a_poids.gd")
const Quiz := preload("res://scripts/puzzles/quiz.gd")
const GARDIEN_LETTERS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
const ParentGate := preload("res://scripts/parent/parent_gate.gd")
const ParentDashboard := preload("res://scripts/parent/parent_dashboard.gd")

@export var map_id := "pied_des_montagnes"

var map: Dictionary = {}
var grid: Array[String] = []
var astar := AStarGrid2D.new()
var player: Node2D
var plume: Node2D
var ground: Node2D
var entities: Node2D
var props: Dictionary = {}          ## case -> nœud du décor
var special: Dictionary = {}        ## lettre -> case (P, L, B, C, M)
var gardiens: Dictionary = {}       ## case -> identifiant de la banque de questions
var ui: CanvasLayer
var dialogue: Control
var overlay: Control                ## énigme ou écran parent ouvert
var _pending := ""                  ## action à faire en arrivant ("puzzle", "chest", "stone")
var _input_this_frame := false


func _ready() -> void:
	map = ContentDB.get_map(map_id)
	grid.assign(map.get("lignes", []))
	_build_world()
	_build_ui()
	GameState.play_time_exhausted.connect(func(): time_exhausted.emit())
	if not GameState.has_flag("intro_vue"):
		GameState.set_flag("intro_vue")
		talk("accueil")


# ============================ Construction ============================

func _build_world() -> void:
	ground = Node2D.new()
	ground.set_script(GroundScript)
	ground.grid = grid
	ground.bridge_repaired = GameState.has_flag("pont_repare")
	add_child(ground)

	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)

	astar.region = Rect2i(0, 0, grid[0].length(), grid.size())
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()

	for y in grid.size():
		for x in grid[y].length():
			var cell := Vector2i(x, y)
			var ch := grid[y][x]
			if ch in ["P", "L", "B", "C", "M"]:
				special[ch] = cell
			match ch:
				"T":
					_add_prop(cell, "tree")
				"C":
					var chest := _add_prop(cell, "chest")
					chest.opened = GameState.pages.has(map.get("fiche_coffre", ""))
				"B":
					var socle := _add_prop(cell, "socle")
					socle.label_text = "?"
				"M":
					_add_prop(cell, "stone")
				"R":
					_add_prop(cell, "rock")
			if ch in GARDIEN_LETTERS and map.get("gardiens", {}).has(ch):
				var bank_id: String = map["gardiens"][ch]
				var bank := ContentDB.get_questions(bank_id)
				var g := _add_prop(cell, "gardien")
				g.color = DashboardData.color_for(bank.get("discipline", ""))
				g.label_text = String(bank.get("sigle", String(bank.get("discipline", "?")).substr(0, 1)))
				g.done = GameState.has_flag("gardien_" + bank_id)
				gardiens[cell] = bank_id
			astar.set_point_solid(cell, not is_walkable(cell))

	player = Node2D.new()
	player.set_script(PlayerScript)
	entities.add_child(player)
	player.place_at(special.get("P", Vector2i(1, 1)))
	player.arrived.connect(_on_arrived)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	player.add_child(camera)

	plume = Node2D.new()
	plume.set_script(PlumeScript)
	plume.position = Iso.to_screen(special.get("L", Vector2i(2, 2)))
	plume.target = player
	entities.add_child(plume)


func _add_prop(cell: Vector2i, kind: String) -> Node2D:
	var prop := Node2D.new()
	prop.set_script(PropScript)
	prop.kind = kind
	prop.position = Iso.to_screen(cell)
	entities.add_child(prop)
	props[cell] = prop
	return prop


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var hud := Control.new()
	hud.set_script(Hud)
	hud.parent_requested.connect(_open_parent_gate)
	ui.add_child(hud)
	dialogue = Control.new()
	dialogue.set_script(DialogueBox)
	ui.add_child(dialogue)


# ============================ Carte ============================

func cell_char(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].length():
		return "T"
	return grid[cell.y][cell.x]


func is_walkable(cell: Vector2i) -> bool:
	var ch := cell_char(cell)
	if ch == "=":
		return GameState.has_flag("pont_repare")
	return ch in [".", "s", "P", "L", "B"]


## Chemin vers une case ; si elle est bloquée, vers la case libre voisine la plus proche.
func path_to(target: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = player.cell
	if is_walkable(target):
		return astar.get_id_path(start, target)
	var best: Array[Vector2i] = []
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = target + dir
		if not astar.region.has_point(n) or not is_walkable(n):
			continue
		var p := astar.get_id_path(start, n)
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	return best


# ============================ Commandes ============================

func _input(event: InputEvent) -> void:
	# Toute action de l'enfant (y compris dans une énigme) compte comme activité.
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenDrag:
		_input_this_frame = true


func _unhandled_input(event: InputEvent) -> void:
	if _ui_busy():
		return
	if event is InputEventScreenTouch and event.pressed:
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		_on_tap(point)


func _process(delta: float) -> void:
	var busy := _ui_busy()
	# Le temps compte pendant le jeu et les énigmes, pas dans l'espace parents.
	var in_puzzle: bool = overlay != null and overlay.get_script() in [BridgePuzzle, Quiz]
	if overlay == null or in_puzzle:
		GameState.tick_play_time(delta, _input_this_frame or player.is_moving(), in_puzzle)
	_input_this_frame = false
	if busy or player.is_moving():
		return
	var step := Vector2i.ZERO
	if Input.is_action_just_pressed("ui_up"):
		step = Vector2i(0, -1)
	elif Input.is_action_just_pressed("ui_down"):
		step = Vector2i(0, 1)
	elif Input.is_action_just_pressed("ui_left"):
		step = Vector2i(-1, 0)
	elif Input.is_action_just_pressed("ui_right"):
		step = Vector2i(1, 0)
	if step != Vector2i.ZERO:
		_input_this_frame = true
		_on_cell_tapped(player.cell + step)


func _ui_busy() -> bool:
	return dialogue.is_open() or overlay != null


func _on_tap(point: Vector2) -> void:
	if plume.hit(point):
		talk("aide_apres_pont" if GameState.has_flag("pont_repare") else "aide_avant_pont")
		return
	_on_cell_tapped(Iso.to_cell(point))


func _on_cell_tapped(cell: Vector2i) -> void:
	var ch := cell_char(cell)
	_pending = ""
	match ch:
		"=":
			if not GameState.has_flag("pont_repare"):
				cell = special["B"]
				_pending = "puzzle"
		"B":
			_pending = "puzzle"
		"C":
			_pending = "chest"
		"M":
			_pending = "stone"
	if gardiens.has(cell):
		_pending = "gardien:%d,%d" % [cell.x, cell.y]
	var path := path_to(cell)
	if path.is_empty():
		_pending = ""
		return
	player.follow(path)


func _on_arrived(cell: Vector2i) -> void:
	var action := _pending
	_pending = ""
	match action:
		"puzzle":
			if not GameState.has_flag("pont_repare"):
				open_bridge_puzzle()
		"chest":
			_open_chest()
		"stone":
			_show_fiche(map.get("fiche_pierre", ""))
		_ when action.begins_with("gardien:"):
			var xy := action.trim_prefix("gardien:").split(",")
			open_quiz(Vector2i(int(xy[0]), int(xy[1])))
		_:
			if cell == special.get("B") and not GameState.has_flag("pont_repare"):
				open_bridge_puzzle()


# ============================ Interactions ============================

func talk(key: String) -> void:
	var lines := ContentDB.get_lines(key, {"prenom": GameState.child_name})
	dialogue.show_lines(lines)


func open_bridge_puzzle() -> void:
	var puzzle := Control.new()
	puzzle.set_script(BridgePuzzle)
	ui.add_child(puzzle)
	puzzle.setup(ContentDB.get_puzzle(map.get("enigme_pont", "pont_a_poids")), GameState.level)
	puzzle.solved.connect(_on_bridge_solved)
	puzzle.closed.connect(_close_overlay)
	overlay = puzzle


## Ouvre la série de questions du gardien posé sur cette case.
func open_quiz(cell: Vector2i) -> void:
	var bank_id: String = gardiens.get(cell, "")
	if bank_id == "":
		return
	var quiz := Control.new()
	quiz.set_script(Quiz)
	ui.add_child(quiz)
	quiz.setup(ContentDB.get_questions(bank_id), GameState.level)
	quiz.finished.connect(_on_quiz_finished.bind(cell))
	quiz.closed.connect(_close_overlay)
	overlay = quiz


func _on_quiz_finished(bank_id: String, cell: Vector2i) -> void:
	_close_overlay()
	var bank := ContentDB.get_questions(bank_id)
	var values := {"prenom": GameState.child_name, "gardien": bank.get("gardien", "Le gardien")}
	if GameState.has_flag("gardien_" + bank_id):
		dialogue.show_lines(ContentDB.get_lines("gardien_revu", values))
		return
	# Première série réussie : le gardien confie une page du Grand Livre.
	GameState.set_flag("gardien_" + bank_id)
	GameState.add_page("page_" + bank_id)
	props[cell].done = true
	dialogue.show_lines(ContentDB.get_lines("gardien_page", values))


func _on_bridge_solved(summary: String) -> void:
	_close_overlay()
	GameState.set_flag("pont_repare")
	ground.bridge_repaired = true
	props[special["B"]].label_text = "OK"
	props[special["B"]].queue_redraw()
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] == "=":
				astar.set_point_solid(Vector2i(x, y), false)
	dialogue.show_lines(PackedStringArray([summary]) + ContentDB.get_lines("aide_apres_pont"))


func _open_chest() -> void:
	var page_id: String = map.get("fiche_coffre", "")
	var chest: Node2D = props[special["C"]]
	if GameState.pages.has(page_id):
		_show_fiche(page_id)
		return
	chest.opened = true
	chest.queue_redraw()
	GameState.add_page(page_id)
	GameState.add_to_museum(page_id)
	dialogue.show_lines(ContentDB.get_lines("coffre_ouvert", {"prenom": GameState.child_name}))
	await dialogue.finished
	_show_fiche(page_id)


func _show_fiche(fiche_id: String) -> void:
	var fiche := ContentDB.get_fiche(fiche_id)
	if fiche.is_empty():
		return
	GameState.add_to_museum(fiche_id)
	dialogue.show_lines(PackedStringArray([fiche.get("texte", "")]), fiche.get("titre", "Découverte"))


func _open_parent_gate() -> void:
	var gate := Control.new()
	gate.set_script(ParentGate)
	ui.add_child(gate)
	gate.setup("Saisissez le code parent pour ouvrir l'espace parents.")
	gate.cancelled.connect(_close_overlay)
	gate.accepted.connect(func():
		_close_overlay()
		var panel := Control.new()
		panel.set_script(ParentDashboard)
		ui.add_child(panel)
		panel.closed.connect(_close_overlay)
		overlay = panel)
	overlay = gate


func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
