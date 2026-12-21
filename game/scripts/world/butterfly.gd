extends Node2D
## Un papillon qui voltige autour des fleurs. Il s'éloigne quand le héros approche.

var home := Vector2.ZERO
var color := Color("ee7fac")
var avoid: Node2D          ## le héros
var _time := 0.0
var _target := Vector2.ZERO
var _velocity := Vector2.ZERO


func _ready() -> void:
	_time = randf() * TAU
	position = home
	_target = home
	z_index = 20


func _process(delta: float) -> void:
	_time += delta
	if position.distance_to(_target) < 8.0:
		_target = home + Vector2(randf_range(-70, 70), randf_range(-40, 40))
	var desired := (_target - position).normalized() * 50.0
	if avoid and avoid.position.distance_to(position) < 70.0:
		desired = (position - avoid.position).normalized() * 160.0
		_target = position + desired
	_velocity = _velocity.lerp(desired, clampf(delta * 3.0, 0.0, 1.0))
	position += _velocity * delta
	queue_redraw()


func _draw() -> void:
	var flap := absf(sin(_time * 16.0))
	var y := -40.0 + sin(_time * 4.0) * 4.0
	var w := 4.0 + flap * 7.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(-w, y - 7), Vector2(-w * 0.8, y + 4)]), color)
	draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(w, y - 7), Vector2(w * 0.8, y + 4)]), color)
	draw_line(Vector2(0, y - 3), Vector2(0, y + 4), Color("3d2b1f"), 2.0)
