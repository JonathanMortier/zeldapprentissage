extends Node2D
## Plume, la chouette-lanterne : elle suit le héros et donne des indices.

var target: Node2D
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if target:
		var goal := target.position + Vector2(-44, -30)
		position = position.lerp(goal, clampf(delta * 3.0, 0.0, 1.0))
	queue_redraw()


## Zone à toucher pour parler à Plume.
func hit(point: Vector2) -> bool:
	return point.distance_to(position + Vector2(0, -60)) < 44.0


func _draw() -> void:
	var y := -60.0 + sin(_time * 3.0) * 5.0
	draw_circle(Vector2(0, y), 30, Color(1.0, 0.85, 0.4, 0.18))       # halo de lanterne
	draw_circle(Vector2(0, y), 18, Color("c98b4a"))                     # corps
	draw_circle(Vector2(0, y + 5), 11, Color("e8c294"))                 # ventre
	draw_circle(Vector2(-7, y - 5), 6, Color.WHITE)
	draw_circle(Vector2(7, y - 5), 6, Color.WHITE)
	draw_circle(Vector2(-7, y - 5), 3, Color("191919"))
	draw_circle(Vector2(7, y - 5), 3, Color("191919"))
	draw_colored_polygon(PackedVector2Array([Vector2(-3, y), Vector2(3, y), Vector2(0, y + 5)]), Color("f2a600"))
	draw_colored_polygon(PackedVector2Array([Vector2(-16, y - 12), Vector2(-10, y - 24), Vector2(-6, y - 14)]), Color("c98b4a"))
	draw_colored_polygon(PackedVector2Array([Vector2(16, y - 12), Vector2(10, y - 24), Vector2(6, y - 14)]), Color("c98b4a"))
