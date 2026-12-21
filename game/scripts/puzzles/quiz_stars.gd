extends Control
## Les étoiles de fin de série : elles apparaissent une à une en grossissant.

const Effects := preload("res://scripts/world/effects.gd")

var earned := 0
var total := 3
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time > 0.4 * total + 0.6:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var gap := 130.0
	var start := size.x / 2.0 - gap * (total - 1) / 2.0
	for i in total:
		var center := Vector2(start + gap * i, size.y / 2.0)
		var t := clampf((_time - 0.4 * i) / 0.35, 0.0, 1.0)
		var grow := 1.0 + sin(t * PI) * 0.35   # petit rebond
		var r := 52.0 * (t * grow if i < earned else 1.0)
		if i < earned:
			draw_colored_polygon(Effects.star(center, r + 5, (r + 5) * 0.45), Color("b8860b"))
			if r > 1.0:
				draw_colored_polygon(Effects.star(center, r, r * 0.45), Color("f2c75c"))
		else:
			draw_colored_polygon(Effects.star(center, 52, 23), Color("d9d4c7"))
