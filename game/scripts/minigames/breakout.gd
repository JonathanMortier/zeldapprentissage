extends "res://scripts/minigames/minigame.gd"
## Casse-briques : on déplace la barre avec le doigt (ou les flèches) et on renvoie la balle.
## Trois balles par partie ; quand toutes les briques sont cassées, un nouveau mur arrive,
## un peu plus rapide.

const Effects := preload("res://scripts/world/effects.gd")
const W := 800.0
const H := 540.0
const PADDLE_Y := 500.0
const PADDLE_H := 16.0
const BALL_R := 9.0
const COLS := 10
const ROWS := 5
const BRICK_H := 26.0
const TOP := 50.0
const COLORS := [Color("257de0"), Color("f47230"), Color("00b894"), Color("f2a600"), Color("ee7fac")]

var paddle_x := W / 2.0
var paddle_w := 130.0
var ball := Vector2.ZERO
var velocity := Vector2.ZERO
var speed := 340.0
var attached := true     ## la balle attend sur la barre qu'on la lance
var lives := 3
var level := 1
var bricks: Dictionary = {}   ## Vector2i(colonne, ligne) -> couleur
var _keys := 0.0
var _pressed := false   ## le doigt s'est posé pendant la partie (pas le toucher qui l'a lancée)


func _init() -> void:
	game_id = "briques"
	board_size = Vector2(W, H)


func reset() -> void:
	super.reset()
	_pressed = false
	lives = 3
	level = 1
	speed = 340.0
	_build_wall()
	_attach()


func _build_wall() -> void:
	bricks.clear()
	for row in ROWS:
		for col in COLS:
			# Des murs différents selon le niveau, pour varier.
			if level % 3 == 2 and (col + row) % 2 == 1:
				continue
			if level % 3 == 0 and (col == 4 or col == 5) and row < 3:
				continue
			bricks[Vector2i(col, row)] = COLORS[row % COLORS.size()]


func brick_rect(cell: Vector2i) -> Rect2:
	var bw := W / COLS
	return Rect2(cell.x * bw + 3, TOP + cell.y * BRICK_H + 3, bw - 6, BRICK_H - 6)


func _attach() -> void:
	attached = true
	ball = Vector2(paddle_x, PADDLE_Y - BALL_R - 1)
	velocity = Vector2.ZERO


func launch() -> void:
	if not attached:
		return
	attached = false
	velocity = Vector2(0.45, -1).normalized() * speed


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	if _keys != 0.0:
		move_paddle(paddle_x + _keys * 520.0 * delta)
	advance(delta)
	board.queue_redraw()


func move_paddle(x: float) -> void:
	paddle_x = clampf(x, paddle_w / 2.0, W - paddle_w / 2.0)
	if attached:
		ball.x = paddle_x


## Fait avancer la balle (en petits pas, pour ne jamais traverser une brique).
func advance(delta: float) -> void:
	if attached:
		return
	var steps := int(ceil(velocity.length() * delta / 4.0))
	for i in steps:
		_move(delta / steps)
		if attached or state != State.PLAYING:
			return


func _move(dt: float) -> void:
	ball += velocity * dt
	if ball.x < BALL_R:
		ball.x = BALL_R
		velocity.x = absf(velocity.x)
	elif ball.x > W - BALL_R:
		ball.x = W - BALL_R
		velocity.x = -absf(velocity.x)
	if ball.y < BALL_R:
		ball.y = BALL_R
		velocity.y = absf(velocity.y)
	# La barre : l'angle de rebond dépend de l'endroit touché.
	if velocity.y > 0 and ball.y + BALL_R >= PADDLE_Y and ball.y < PADDLE_Y + PADDLE_H and absf(ball.x - paddle_x) <= paddle_w / 2.0 + BALL_R:
		var hit := clampf((ball.x - paddle_x) / (paddle_w / 2.0), -1.0, 1.0)
		velocity = Vector2(hit * 0.85, -1).normalized() * speed
		ball.y = PADDLE_Y - BALL_R
		Sons.play("clic")
	for cell in bricks.keys():
		if _hits(brick_rect(cell)):
			_break(cell)
			break
	if ball.y > H + BALL_R:
		lose_ball()


## La balle touche-t-elle cette brique en allant vers elle ? Si oui, elle rebondit.
func _hits(r: Rect2) -> bool:
	var closest := Vector2(clampf(ball.x, r.position.x, r.end.x), clampf(ball.y, r.position.y, r.end.y))
	var d := ball - closest
	if d.length() > BALL_R:
		return false
	if d == Vector2.ZERO:
		velocity.y = -velocity.y   # centre dans la brique : on repart en sens inverse
		return true
	if absf(d.x) > absf(d.y):
		if velocity.x * d.x >= 0:
			return false
		velocity.x = -velocity.x
	else:
		if velocity.y * d.y >= 0:
			return false
		velocity.y = -velocity.y
	return true


func _break(cell: Vector2i) -> void:
	var center := brick_rect(cell).get_center()
	bricks.erase(cell)
	add_score(10)
	Sons.play("etincelle", 0.15)
	Effects.spawn(self, board.position + board_transform() * center, "sparkle", 6)
	if bricks.is_empty():
		level += 1
		speed += 40.0
		add_score(50)
		Sons.play("recompense")
		_build_wall()
		_attach()


func lose_ball() -> void:
	lives -= 1
	if lives <= 0:
		game_over("Plus de balle !")
		return
	Sons.play("erreur")
	_attach()


func game_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		move_paddle(to_board(event.position).x)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_pressed = true
			move_paddle(to_board(event.position).x)
		elif _pressed:
			_pressed = false
			launch()
	elif event is InputEventKey:
		if event.is_action("ui_left"):
			_keys = -1.0 if event.pressed else 0.0
		elif event.is_action("ui_right"):
			_keys = 1.0 if event.pressed else 0.0
		elif event.pressed and (event.is_action("ui_accept") or event.is_action("ui_up")):
			launch()


func draw_board(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color("0f3460"))
	for cell in bricks:
		var r := brick_rect(cell)
		c.draw_rect(r, bricks[cell])
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(1, 1, 1, 0.25))
	c.draw_rect(Rect2(paddle_x - paddle_w / 2.0, PADDLE_Y, paddle_w, PADDLE_H), Color("f2c75c"))
	c.draw_circle(ball, BALL_R, Color.WHITE)
	for i in lives:
		c.draw_circle(Vector2(20 + i * 26, 22), 8, Color.WHITE)
	c.draw_string(ThemeDB.fallback_font, Vector2(W - 150, 30), "Mur %d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 140, 22, Color.WHITE)
	if attached and state == State.PLAYING:
		c.draw_string(ThemeDB.fallback_font, Vector2(0, 400), "Touche l'écran pour lancer la balle", HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color(1, 1, 1, 0.8))
