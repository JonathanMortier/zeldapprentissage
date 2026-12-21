extends Node2D
## Le héros : se déplace de case en case en suivant un chemin calculé.
## Il peut donner un coup de bâton (pour couper les buissons) et porter un chapeau.


signal arrived(cell: Vector2i)
signal stepped(cell: Vector2i)   ## émis à chaque case atteinte (pour ramasser les étincelles)

const SPEED := 220.0   ## pixels par seconde
const SWING_TIME := 0.3

var cell := Vector2i.ZERO
var hat := "pointu"
var facing := 1.0      ## 1 : regarde à droite, -1 : à gauche
var _path: Array[Vector2i] = []
var _time := 0.0
var _swing := 0.0      ## temps restant du coup de bâton
var _swing_dir := Vector2.RIGHT
var _hop := 0.0        ## petit saut de joie


func place_at(target: Vector2i) -> void:
	cell = target
	position = Iso.to_screen(cell)
	_path.clear()


func follow(path: Array[Vector2i]) -> void:
	_path = path.duplicate()
	if not _path.is_empty() and _path[0] == cell:
		_path.pop_front()
	if _path.is_empty():
		arrived.emit(cell)


func is_moving() -> bool:
	return not _path.is_empty()


## Coup de bâton vers une case voisine.
func swing(toward: Vector2i) -> void:
	_swing = SWING_TIME
	_swing_dir = (Iso.to_screen(toward) - position).normalized()
	if absf(_swing_dir.x) > 0.1:
		facing = signf(_swing_dir.x)


## Petit saut (quand on gagne quelque chose).
func hop() -> void:
	_hop = 0.5


## Zone à toucher pour changer de chapeau.
func hit(point: Vector2) -> bool:
	return Rect2(position + Vector2(-22, -84), Vector2(44, 84)).has_point(point)


func _process(delta: float) -> void:
	_time += delta
	_swing = maxf(0.0, _swing - delta)
	_hop = maxf(0.0, _hop - delta)
	if not _path.is_empty():
		var target := Iso.to_screen(_path[0])
		if absf(target.x - position.x) > 1.0:
			facing = signf(target.x - position.x)
		position = position.move_toward(target, SPEED * delta)
		if position.is_equal_approx(target):
			cell = _path.pop_front()
			stepped.emit(cell)
			if _path.is_empty():
				arrived.emit(cell)
	queue_redraw()


func _draw() -> void:
	var bob := absf(sin(_time * 10.0)) * 3.0 if is_moving() else sin(_time * 2.0) * 0.8
	bob += sin(_hop / 0.5 * PI) * 18.0 if _hop > 0.0 else 0.0
	draw_colored_polygon(_ellipse(Vector2(0, 2), 17 - bob * 0.3, 6), Color(0, 0, 0, 0.2))
	var lift := Vector2(0, -bob)
	# Jambes et bottes, qui alternent pendant la marche.
	var step := sin(_time * 14.0) * 3.0 if is_moving() else 0.0
	for side in [-1.0, 1.0]:
		var foot := lift + Vector2(6.0 * side, -1.0 + step * side)
		draw_line(foot + Vector2(0, -14), foot + Vector2(0, -4), Color("3b2a4a"), 7.0)
		draw_colored_polygon(_ellipse(foot + Vector2(1.5 * facing, -2), 5.5, 3.5), Color("5a3a18"))
	var flip := facing < 0
	Art.draw(self, "heros", lift + Vector2(0, -12), flip)
	Art.draw(self, "chapeau_" + hat, lift + Vector2(0, -58), flip)
	if _swing > 0.0:
		_draw_swing(lift)


func _draw_swing(lift: Vector2) -> void:
	# Le bâton décrit un arc devant le héros.
	var t := 1.0 - _swing / SWING_TIME
	var base := _swing_dir.angle()
	var a := base - 1.2 + t * 2.4
	var hand := lift + Vector2(facing * 20, -18)
	var tip := hand + Vector2(cos(a), sin(a) * 0.6) * 34
	draw_arc(hand, 34, base - 1.2, a, 10, Color(1, 1, 1, 0.5 * (1.0 - t)), 6.0)
	draw_line(hand, tip, Color("6f4a26"), 5.0)
	draw_circle(tip, 4, Color("f2c75c"))


static func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points
