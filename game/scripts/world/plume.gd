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
	var y := -64.0 + sin(_time * 3.0) * 5.0
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(0, -5), Vector2(14, 0), Vector2(0, 5)]), Color(0, 0, 0, 0.15))
	draw_circle(Vector2(0, y), 36, Color(1.0, 0.85, 0.4, 0.16))       # halo de lanterne
	draw_circle(Vector2(0, y), 27, Color(1.0, 0.9, 0.5, 0.14))
	var flip := target != null and target.position.x < position.x
	Art.draw(self, "plume", Vector2(0, y), flip)
