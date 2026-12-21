extends Node2D
## Petits effets visuels qui disparaissent tout seuls : gerbe d'étincelles, feuilles,
## confettis, texte qui s'envole (« +1 »). Ils ne tournent que pendant leur courte vie.

const DURATION := 0.9

var kind := "sparkle"     ## "sparkle", "leaves", "confetti"
var text := ""
var text_color := Color.WHITE
var _particles: Array = []   ## [position, vitesse, couleur, taille, rotation]
var _age := 0.0


## Crée un effet à cet endroit, dans ce parent (le monde ou un calque d'interface).
static func spawn(parent: Node, at: Vector2, effect_kind: String, count := 14, label := "") -> Node2D:
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/world/effects.gd"))
	fx.kind = effect_kind
	fx.text = label
	fx.position = at
	fx.z_index = 50
	fx._make(count)
	parent.add_child(fx)
	return fx


func _make(count: int) -> void:
	var palette: Array
	match kind:
		"leaves":
			palette = [Color("3f7f45"), Color("57a05d"), Color("7cb66a")]
		"confetti":
			palette = [Color("257de0"), Color("f47230"), Color("00b894"), Color("f2a600"), Color("ee7fac"), Color("6a4ce2")]
		_:
			palette = [Color("fff3b0"), Color("f2c75c"), Color.WHITE]
	for i in count:
		var angle := randf() * TAU
		var speed := randf_range(80, 220) if kind != "confetti" else randf_range(200, 520)
		var v := Vector2(cos(angle), sin(angle)) * speed
		if kind == "confetti":
			v.y -= 260
		_particles.append([Vector2.ZERO, v, palette[i % palette.size()], randf_range(3, 7), randf() * TAU])


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	var gravity := 520.0 if kind == "confetti" else 260.0
	for p in _particles:
		p[1].y += gravity * delta
		p[1] *= 0.97
		p[0] += p[1] * delta
		p[4] += delta * 8.0
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _age / DURATION
	for p in _particles:
		var c: Color = p[2]
		c.a = fade
		match kind:
			"sparkle":
				draw_colored_polygon(star(p[0], p[3] * 1.6, p[3] * 0.5, 4), c)
			"leaves":
				draw_set_transform(p[0], p[4])
				draw_colored_polygon(PackedVector2Array([Vector2(-p[3], 0), Vector2(0, -p[3] * 0.5), Vector2(p[3], 0), Vector2(0, p[3] * 0.5)]), c)
				draw_set_transform(Vector2.ZERO)
			_:
				draw_set_transform(p[0], p[4])
				draw_rect(Rect2(-p[3], -p[3] * 0.5, p[3] * 2, p[3]), c)
				draw_set_transform(Vector2.ZERO)
	if text != "":
		var font := ThemeDB.fallback_font
		var y := -30.0 - _age * 60.0
		var outline := Color(0, 0, 0, 0.5 * fade)
		draw_string_outline(font, Vector2(-40, y), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 30, 6, outline)
		draw_string(font, Vector2(-40, y), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 30, Color(text_color, fade))


## Étoile à `points` branches (utilisée aussi pour les étincelles et les étoiles du quiz).
static func star(center: Vector2, outer: float, inner: float, points := 5, rotation := -PI / 2) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rotation + PI * i / points
		poly.append(center + Vector2(cos(a), sin(a)) * r)
	return poly
