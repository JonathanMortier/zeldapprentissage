extends Node2D
## Le héros : se déplace de case en case en suivant un chemin calculé.

signal arrived(cell: Vector2i)

const SPEED := 220.0   ## pixels par seconde

var cell := Vector2i.ZERO
var _path: Array[Vector2i] = []
var _time := 0.0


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


func _process(delta: float) -> void:
	_time += delta
	if not _path.is_empty():
		var target := Iso.to_screen(_path[0])
		position = position.move_toward(target, SPEED * delta)
		if position.is_equal_approx(target):
			cell = _path.pop_front()
			if _path.is_empty():
				arrived.emit(cell)
	queue_redraw()


func _draw() -> void:
	var bob := absf(sin(_time * 10.0)) * 3.0 if is_moving() else 0.0
	draw_set_transform(Vector2(0, -bob))
	draw_colored_polygon(_ellipse(Vector2(0, 2 + bob), 16, 6), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-12, -40, 24, 30), Color("2f6db5"))              # tunique
	draw_rect(Rect2(-10, -12, 8, 12), Color("5a3a18"))               # jambes
	draw_rect(Rect2(2, -12, 8, 12), Color("5a3a18"))
	draw_circle(Vector2(0, -52), 13, Color("f1c9a5"))                 # tête
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -56), Vector2(0, -78), Vector2(15, -56)]), Color("f2c75c"))  # chapeau
	draw_circle(Vector2(-4, -52), 2, Color("191919"))
	draw_circle(Vector2(4, -52), 2, Color("191919"))


static func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points
