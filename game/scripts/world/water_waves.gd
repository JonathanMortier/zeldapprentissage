extends Node2D
## Vagues de la rivière. Redessinées une douzaine de fois par seconde seulement :
## c'est bien assez pour l'œil et beaucoup plus léger pour les téléphones.

const FPS := 12.0

var cells: Array[Vector2i] = []
var _time := 0.0
var _since := 0.0


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	if _since >= 1.0 / FPS:
		_since = 0.0
		queue_redraw()


func _draw() -> void:
	var white := Color(1, 1, 1, 0.45)
	for cell in cells:
		var c := Iso.to_screen(cell)
		var shift := sin(_time * 2.0 + cell.x + cell.y) * 6.0
		draw_line(Vector2(c.x - 18 + shift, c.y - 6), Vector2(c.x + 6 + shift, c.y - 6), white, 2.0)
		draw_line(Vector2(c.x - 12 - shift, c.y + 6), Vector2(c.x + 12 - shift, c.y + 6), white, 2.0)
