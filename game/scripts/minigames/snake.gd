extends "res://scripts/minigames/minigame.gd"
## Le serpent gourmand : le serpent avance tout seul ; on le dirige en faisant glisser
## le doigt, en touchant à côté de sa tête, ou avec les flèches du clavier.
## Il traverse les bords (plus doux pour les petits) ; se mordre la queue termine la partie.

const Effects := preload("res://scripts/world/effects.gd")
const COLS := 21
const ROWS := 13
const CELL := 40.0
const START_DELAY := 0.17
const MIN_DELAY := 0.08

var body: Array[Vector2i] = []        ## la tête en premier
var direction := Vector2i.RIGHT
var _queued: Array[Vector2i] = []     ## virages demandés (deux au plus, pour les doigts rapides)
var food := Vector2i.ZERO
var delay := START_DELAY
var rng := RandomNumberGenerator.new()
var _since := 0.0
var _swipe_from := Vector2.ZERO
var _swiping := false


func _init() -> void:
	game_id = "serpent"
	board_size = Vector2(COLS * CELL, ROWS * CELL)
	rng.randomize()


func reset() -> void:
	super.reset()
	var mid := Vector2i(COLS / 2, ROWS / 2)
	body = [mid, mid - Vector2i(1, 0), mid - Vector2i(2, 0)]
	direction = Vector2i.RIGHT
	_queued.clear()
	delay = START_DELAY
	_since = 0.0
	place_food()


func place_food() -> void:
	var free: Array[Vector2i] = []
	for y in ROWS:
		for x in COLS:
			if not body.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	if not free.is_empty():
		food = free[rng.randi_range(0, free.size() - 1)]


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	_since += delta
	if _since >= delay:
		_since = 0.0
		step()


## Un pas du serpent (appelé aussi par les tests). Renvoie false si la partie s'arrête.
func step() -> bool:
	if not _queued.is_empty():
		direction = _queued.pop_front()
	var head := body[0] + direction
	head = Vector2i(posmod(head.x, COLS), posmod(head.y, ROWS))
	var eats := head == food
	if not eats:
		body.pop_back()
	if body.has(head):
		board.queue_redraw()
		game_over("Oups, le serpent s'est mordu la queue !")
		return false
	body.push_front(head)
	if eats:
		add_score(1)
		Sons.play("etincelle", 0.1)
		Effects.spawn(self, board.position + board_transform() * (Vector2(food) * CELL + Vector2(CELL, CELL) / 2.0), "sparkle", 8)
		delay = maxf(MIN_DELAY, delay - 0.004)
		place_food()
	board.queue_redraw()
	return true


## Demande un virage (pas de demi-tour sur place).
func turn(to: Vector2i) -> void:
	var last: Vector2i = _queued.back() if not _queued.is_empty() else direction
	if to == last or to == -last or _queued.size() >= 2:
		return
	_queued.append(to)


func game_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.is_action("ui_up"): turn(Vector2i.UP)
		elif event.is_action("ui_down"): turn(Vector2i.DOWN)
		elif event.is_action("ui_left"): turn(Vector2i.LEFT)
		elif event.is_action("ui_right"): turn(Vector2i.RIGHT)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_swipe_from = event.position
			_swiping = true
		elif _swiping:
			_swiping = false
			var moved: Vector2 = event.position - _swipe_from
			if moved.length() < 30.0:
				_tap_toward(to_board(event.position))
	elif event is InputEventScreenDrag and _swiping:
		var moved: Vector2 = event.position - _swipe_from
		if moved.length() >= 30.0:
			turn(_dominant(moved))
			_swipe_from = event.position


## Toucher à côté de la tête : le serpent tourne de ce côté.
func _tap_toward(point: Vector2) -> void:
	var head := Vector2(body[0]) * CELL + Vector2(CELL, CELL) / 2.0
	var d := point - head
	if direction.x != 0:
		turn(Vector2i.UP if d.y < 0 else Vector2i.DOWN)
	else:
		turn(Vector2i.LEFT if d.x < 0 else Vector2i.RIGHT)


static func _dominant(v: Vector2) -> Vector2i:
	if absf(v.x) > absf(v.y):
		return Vector2i.RIGHT if v.x > 0 else Vector2i.LEFT
	return Vector2i.DOWN if v.y > 0 else Vector2i.UP


func draw_board(c: Control) -> void:
	for y in ROWS:
		for x in COLS:
			c.draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), Color("7cb66a") if (x + y) % 2 == 0 else Color("74ad62"))
	var f := Vector2(food) * CELL + Vector2(CELL, CELL) / 2.0
	c.draw_circle(f, 18, Color(1, 0.9, 0.4, 0.35))
	c.draw_colored_polygon(Effects.star(f, 17, 6, 4), Color("f2c75c"))
	for i in range(body.size() - 1, -1, -1):
		var p := Vector2(body[i]) * CELL + Vector2(CELL, CELL) / 2.0
		var shade := Color("2e8b57") if i % 2 == 0 else Color("3aa76d")
		c.draw_circle(p, CELL * (0.48 if i == 0 else 0.42), shade)
	var head := Vector2(body[0]) * CELL + Vector2(CELL, CELL) / 2.0
	var side := Vector2(-direction.y, direction.x) * 8.0
	var fwd := Vector2(direction) * 6.0
	for s in [side, -side]:
		c.draw_circle(head + fwd + s, 5, Color.WHITE)
		c.draw_circle(head + fwd * 1.4 + s, 2.5, Color("191919"))
