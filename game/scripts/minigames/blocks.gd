extends "res://scripts/minigames/minigame.gd"
## Pluie de blocs : des pièces de 1 à 5 carrés tombent ; on les déplace et on les tourne
## pour remplir des lignes entières, qui disparaissent.
## Commandes : boutons à l'écran, glisser le doigt sur le plateau (toucher = tourner,
## glisser vers le bas = poser), ou flèches du clavier.

const Effects := preload("res://scripts/world/effects.gd")
const COLS := 9
const ROWS := 15
const CELL := 34.0
const SIDE := 170.0       ## colonne de droite : pièce suivante et lignes
## Des pièces simples, pensées pour les enfants.
const PIECES := [
	[Vector2i(0, 0)],
	[Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
]
const COLORS := [Color("ee7fac"), Color("f2a600"), Color("257de0"), Color("00b894"), Color("f47230"), Color("6a4ce2")]
const POINTS := [0, 10, 30, 60, 100, 150]

var grid: Dictionary = {}          ## Vector2i -> couleur des carrés posés
var piece: Array = []              ## cases de la pièce qui tombe (relatives)
var piece_pos := Vector2i.ZERO
var piece_color := Color.WHITE
var next_kind := 0
var lines := 0
var rng := RandomNumberGenerator.new()
var _since := 0.0
var _drag_from := Vector2.ZERO
var _drag_moved := false
var _touching := false


func _init() -> void:
	game_id = "blocs"
	board_size = Vector2(COLS * CELL + SIDE, ROWS * CELL)
	rng.randomize()


func _build_controls() -> void:
	# Gauche : déplacer ; droite : tourner et poser. Assez gros pour les doigts.
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	_place(left, 0.0, 24.0)
	var b_left := arrow_button("left", 104)
	b_left.pressed.connect(func(): _press(func(): shift(-1)))
	var b_right := arrow_button("right", 104)
	b_right.pressed.connect(func(): _press(func(): shift(1)))
	left.add_child(b_left)
	left.add_child(b_right)
	add_child(left)
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	_place(right, 1.0, -24.0 - 104 * 2 - 14)
	var b_rot := arrow_button("rotate", 104)
	b_rot.pressed.connect(func(): _press(rotate_piece))
	var b_drop := arrow_button("down", 104)
	b_drop.pressed.connect(func(): _press(drop))
	right.add_child(b_rot)
	right.add_child(b_drop)
	add_child(right)


## Pose une rangée de boutons en bas de l'écran, à gauche (anchor 0) ou à droite (anchor 1).
func _place(row: Control, anchor_x: float, left: float) -> void:
	row.anchor_left = anchor_x
	row.anchor_right = anchor_x
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = left
	row.offset_right = left + 104 * 2 + 14
	row.offset_top = -134
	row.offset_bottom = -30


func _press(action: Callable) -> void:
	if state == State.READY:
		start()
	elif state == State.PLAYING:
		action.call()


func reset() -> void:
	super.reset()
	grid.clear()
	lines = 0
	_since = 0.0
	next_kind = rng.randi_range(0, PIECES.size() - 1)
	spawn()


func delay() -> float:
	return maxf(0.22, 0.8 - lines * 0.025)


func spawn() -> bool:
	var kind := next_kind
	next_kind = rng.randi_range(0, PIECES.size() - 1)
	piece = PIECES[kind].duplicate()
	piece_color = COLORS[kind]
	var width := 0
	for c in piece:
		width = maxi(width, c.x + 1)
	piece_pos = Vector2i((COLS - width) / 2, 0)
	if not fits(piece, piece_pos):
		game_over("Les blocs touchent le haut !")
		return false
	return true


func fits(cells: Array, at: Vector2i) -> bool:
	for c in cells:
		var p: Vector2i = c + at
		if p.x < 0 or p.x >= COLS or p.y >= ROWS or grid.has(p):
			return false
	return true


func shift(dx: int) -> void:
	if fits(piece, piece_pos + Vector2i(dx, 0)):
		piece_pos.x += dx
		board.queue_redraw()


func rotate_piece() -> void:
	var turned: Array = []
	var min_x := 99
	var min_y := 99
	for c in piece:
		var r := Vector2i(-c.y, c.x)
		turned.append(r)
		min_x = mini(min_x, r.x)
		min_y = mini(min_y, r.y)
	for i in turned.size():
		turned[i] -= Vector2i(min_x, min_y)
	# Si la pièce touche un mur en tournant, on essaie de la décaler un peu.
	for kick in [0, -1, 1, -2, 2]:
		if fits(turned, piece_pos + Vector2i(kick, 0)):
			piece = turned
			piece_pos.x += kick
			Sons.play("clic")
			board.queue_redraw()
			return


## Fait tomber la pièce d'une case ; si elle ne peut plus, elle se pose.
func fall() -> void:
	if fits(piece, piece_pos + Vector2i(0, 1)):
		piece_pos.y += 1
	else:
		lock()
	board.queue_redraw()


func drop() -> void:
	while fits(piece, piece_pos + Vector2i(0, 1)):
		piece_pos.y += 1
	lock()
	board.queue_redraw()


func lock() -> void:
	for c in piece:
		grid[c + piece_pos] = piece_color
	var cleared := clear_lines()
	if cleared > 0:
		lines += cleared
		add_score(POINTS[mini(cleared, POINTS.size() - 1)])
		Sons.play("bonne" if cleared == 1 else "recompense")
	else:
		Sons.play("clic")
	spawn()


func clear_lines() -> int:
	var cleared := 0
	var y := ROWS - 1
	while y >= 0:
		var full := true
		for x in COLS:
			if not grid.has(Vector2i(x, y)):
				full = false
				break
		if not full:
			y -= 1
			continue
		cleared += 1
		Effects.spawn(self, board.position + board_transform() * Vector2(COLS * CELL / 2.0, y * CELL), "sparkle", 14)
		# Tout ce qui est au-dessus descend d'une ligne.
		var moved := {}
		for p in grid:
			if p.y < y:
				moved[p + Vector2i(0, 1)] = grid[p]
			elif p.y > y:
				moved[p] = grid[p]
		grid = moved
	return cleared


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	_since += delta
	if _since >= delay():
		_since = 0.0
		fall()


func game_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.is_action("ui_left"): shift(-1)
		elif event.is_action("ui_right"): shift(1)
		elif event.is_action("ui_up"): rotate_piece()
		elif event.is_action("ui_down"): drop()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touching = true
			_drag_from = event.position
			_drag_moved = false
		elif _touching:
			_touching = false
			if not _drag_moved:
				rotate_piece()
	elif event is InputEventScreenDrag and _touching:
		var d: Vector2 = event.position - _drag_from
		var cell_px := CELL * board_transform().get_scale().x
		if d.y > cell_px * 2.5 and absf(d.y) > absf(d.x) * 2.0:
			_touching = false
			drop()
		elif absf(d.x) >= cell_px:
			shift(signi(int(d.x)))
			_drag_from.x += signf(d.x) * cell_px
			_drag_moved = true


func draw_board(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, COLS * CELL, ROWS * CELL), Color("0f3460"))
	for x in range(1, COLS):
		c.draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, ROWS * CELL), Color(1, 1, 1, 0.05), 1.0)
	for p in grid:
		_square(c, p, grid[p])
	if state != State.OVER:
		# Ombre : là où la pièce va tomber.
		var ghost := piece_pos
		while fits(piece, ghost + Vector2i(0, 1)):
			ghost.y += 1
		for cell in piece:
			c.draw_rect(Rect2(Vector2(cell + ghost) * CELL + Vector2(3, 3), Vector2(CELL - 6, CELL - 6)), Color(1, 1, 1, 0.15), false, 2.0)
		for cell in piece:
			_square(c, cell + piece_pos, piece_color)
	var x0 := COLS * CELL + 24
	var font := ThemeDB.fallback_font
	c.draw_string(font, Vector2(x0, 30), "Suivante", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	for cell in PIECES[next_kind]:
		c.draw_rect(Rect2(Vector2(x0, 50) + Vector2(cell) * 26.0, Vector2(23, 23)), COLORS[next_kind])
	c.draw_string(font, Vector2(x0, 190), "Lignes : %d" % lines, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


func _square(c: Control, cell: Vector2i, color: Color) -> void:
	var r := Rect2(Vector2(cell) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
	c.draw_rect(r, color)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(1, 1, 1, 0.3))
