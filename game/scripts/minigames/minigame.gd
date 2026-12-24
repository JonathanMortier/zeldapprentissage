extends Control
## Base commune des mini-jeux : titre, score, record, bouton Quitter,
## écran « touche pour commencer » et écran de fin.
## Chaque jeu dessine dans un plateau de taille fixe (BOARD), agrandi pour remplir l'écran.

signal closed

enum State { READY, PLAYING, OVER }

var game_id := ""
var board_size := Vector2(800, 520)   ## taille « virtuelle » du plateau, redéfinie par chaque jeu
var state := State.READY
var score := 0
var board: Control
var _score_label: Label
var _best_label: Label
var _message: Label
var _shade: ColorRect      ## voile sombre derrière les messages, pour bien les lire
var _over_box: VBoxContainer
var _info: Dictionary = {}


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_info = ContentDB.load_json("minijeux.json").get("minijeux", {}).get(game_id, {})
	var bg := ColorRect.new()
	bg.color = Color("16213e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 20
	top.offset_right = -20
	top.offset_top = 10
	top.offset_bottom = 80
	top.add_theme_constant_override("separation", 24)
	add_child(top)
	top.add_child(UiKit.label(_info.get("nom", "Mini-jeu"), 28, UiKit.GOLD, false))
	_score_label = UiKit.label("", 24, Color.WHITE, false)
	top.add_child(_score_label)
	_best_label = UiKit.label("", 22, Color("b8c2d9"), false)
	top.add_child(_best_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var quit := UiKit.button("Quitter", 150)
	quit.pressed.connect(func(): closed.emit())
	top.add_child(quit)
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 86
	board.offset_bottom = -12
	board.offset_left = 12
	board.offset_right = -12
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_on_board_draw)
	add_child(board)
	_build_controls()
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.55)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.offset_top = 86
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_message = UiKit.label("", 26, Color.WHITE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.offset_left = 220
	_message.offset_right = -220
	_message.offset_top = 90
	_message.offset_bottom = -60
	_message.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_message.add_theme_constant_override("outline_size", 8)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_message)
	_over_box = VBoxContainer.new()
	_over_box.add_theme_constant_override("separation", 14)
	_over_box.visible = false
	add_child(_over_box)
	reset()
	_show_ready()


## Prépare une nouvelle partie (chaque jeu la complète).
func reset() -> void:
	score = 0
	_update_score()


func _show_ready() -> void:
	state = State.READY
	_over_box.visible = false
	_message.text = _info.get("regle", "") + "\n\nTouche l'écran pour commencer !"
	_shade.visible = true
	board.queue_redraw()


func start() -> void:
	state = State.PLAYING
	_message.text = ""
	_shade.visible = false


func add_score(points: int) -> void:
	score += points
	_update_score()


func best() -> int:
	return int(GameState.flags.get("record_" + game_id, 0))


func _update_score() -> void:
	_score_label.text = "Score : %d" % score
	_best_label.text = "Record : %d" % best()


## Fin de partie : le record est gardé, on propose de rejouer.
func game_over(title := "Partie terminée !") -> void:
	if state == State.OVER:
		return
	state = State.OVER
	var record := score > best()
	if record:
		GameState.set_flag("record_" + game_id, score)
		Sons.play("recompense")
	else:
		Sons.play("erreur")
	_update_score()
	_message.text = "%s\nScore : %d%s" % [title, score, "\nNouveau record !" if record else ""]
	_shade.visible = true
	board.queue_redraw()   # le plateau ne montre plus les consignes de jeu
	for child in _over_box.get_children():
		child.queue_free()
	var again := UiKit.button("Rejouer", 220)
	again.add_theme_stylebox_override("normal", UiKit._box(Color("2e9e5b"), 14))
	again.pressed.connect(func():
		reset()
		_show_ready())
	_over_box.add_child(again)
	_over_box.position = Vector2(size.x / 2.0 - 110, size.y / 2.0 + 90)
	_over_box.visible = true


func _gui_input(event: InputEvent) -> void:
	if state == State.READY and (event is InputEventScreenTouch and event.pressed or event is InputEventKey and event.pressed):
		start()
		accept_event()
		return
	if state == State.PLAYING:
		game_input(event)


func _unhandled_key_input(event: InputEvent) -> void:
	if state == State.READY and event.pressed:
		start()
	elif state == State.PLAYING:
		game_input(event)


## Échelle et décalage pour passer du plateau virtuel à l'écran.
func board_transform() -> Transform2D:
	var s := minf(board.size.x / board_size.x, board.size.y / board_size.y)
	var offset := (board.size - board_size * s) / 2.0
	return Transform2D(0.0, Vector2(s, s), 0.0, offset)


## Point de l'écran (coordonnées de ce nœud) vers le plateau virtuel.
func to_board(point: Vector2) -> Vector2:
	return board_transform().affine_inverse() * (point - board.position)


func _on_board_draw() -> void:
	board.draw_set_transform_matrix(board_transform())
	draw_board(board)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)


# --- À redéfinir par chaque jeu ---
func _build_controls() -> void:
	pass


func game_input(_event: InputEvent) -> void:
	pass


func draw_board(_canvas: Control) -> void:
	pass


## Bouton avec une flèche dessinée (la police du web n'a pas les symboles).
static func arrow_button(direction: String, size_px := 96) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size_px, size_px)
	b.focus_mode = Control.FOCUS_NONE
	b.draw.connect(_draw_arrow.bind(b, direction))
	return b


static func _draw_arrow(b: Button, direction: String) -> void:
	var c := b.size / 2.0
	var r := b.size.x * 0.26
	var white := Color.WHITE
	match direction:
		"left":
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(r * 0.7, -r), c + Vector2(r * 0.7, r)]), white)
		"right":
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0), c + Vector2(-r * 0.7, -r), c + Vector2(-r * 0.7, r)]), white)
		"down":
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r), c + Vector2(-r, -r * 0.7), c + Vector2(r, -r * 0.7)]), white)
		"rotate":
			b.draw_arc(c, r, -PI * 0.9, PI * 0.6, 16, white, 6.0)
			var tip := c + Vector2(cos(PI * 0.6), sin(PI * 0.6)) * r
			b.draw_colored_polygon(PackedVector2Array([tip + Vector2(-10, -2), tip + Vector2(8, -8), tip + Vector2(2, 10)]), white)
