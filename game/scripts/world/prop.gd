extends Node2D
## Élément du décor posé sur une case : arbre, rocher, buisson, étincelle, coffre,
## socle d'énigme, pierre gravée, gardien du savoir.
## Rangé dans un nœud trié par profondeur (y_sort) pour passer devant ou derrière le héros.

const Effects := preload("res://scripts/world/effects.gd")

var kind := "tree"
var opened := false
var label_text := ""
var color := Color.WHITE   ## couleur de la matière (gardiens)
var done := false          ## gardien : série de questions déjà réussie
var _time := 0.0
var _base_y := 0.0


func _ready() -> void:
	# Seuls les gardiens et les étincelles sont animés : les arbres, rochers et
	# buissons ne coûtent rien à chaque image.
	set_process(kind == "gardien" or kind == "spark")
	_base_y = position.y
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	if kind == "spark":
		# L'étincelle flotte : on déplace le nœud, sans le redessiner.
		position.y = _base_y + sin(_time * 3.0) * 4.0
		return
	queue_redraw()


func _draw() -> void:
	match kind:
		"tree":
			draw_rect(Rect2(-5, -26, 10, 26), Color("6f4a26"))
			draw_circle(Vector2(0, -46), 26, Color("3f7f45"))
			draw_circle(Vector2(-12, -38), 16, Color("4b9152"))
			draw_circle(Vector2(10, -56), 14, Color("57a05d"))
		"chest":
			var body := Color("b07a3a") if not opened else Color("8a5d2b")
			draw_rect(Rect2(-22, -26, 44, 26), body)
			draw_rect(Rect2(-22, -26, 44, 26), Color("5a3a18"), false, 3.0)
			if opened:
				draw_rect(Rect2(-22, -40, 44, 12), Color("c9944f"))
				draw_circle(Vector2(0, -36), 8, Color("f2c75c"))
			else:
				draw_rect(Rect2(-22, -34, 44, 10), Color("c9944f"))
				draw_rect(Rect2(-4, -22, 8, 10), Color("f2c75c"))
		"socle":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -16), Vector2(28, -4), Vector2(0, 8), Vector2(-28, -4)]), Color("9aa0a6"))
			draw_colored_polygon(PackedVector2Array([Vector2(-28, -4), Vector2(0, 8), Vector2(0, 14), Vector2(-28, 2)]), Color("7b8187"))
			draw_colored_polygon(PackedVector2Array([Vector2(28, -4), Vector2(0, 8), Vector2(0, 14), Vector2(28, 2)]), Color("6a7076"))
			if label_text != "":
				draw_string(ThemeDB.fallback_font, Vector2(-16, -1), label_text, HORIZONTAL_ALIGNMENT_CENTER, 32, 16, Color("22335b"))
		"rock":
			draw_colored_polygon(PackedVector2Array([Vector2(-26, 2), Vector2(-20, -22), Vector2(-4, -32), Vector2(16, -26), Vector2(26, 0)]), Color("8d9196"))
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -32), Vector2(16, -26), Vector2(8, -14), Vector2(-8, -18)]), Color("a9adb1"))
		"gardien":
			# Une colonne de pierre surmontée d'un cristal à la couleur de la matière.
			# Le cristal brille tant que la page n'a pas été gagnée.
			draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-14, -48), Vector2(14, -48), Vector2(18, 0)]), Color("b9b2a3"))
			draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-14, -48), Vector2(-6, -48), Vector2(-8, 0)]), Color("a39c8e"))
			draw_rect(Rect2(-20, -54, 40, 8), Color("8f887a"))
			var y := -76 + sin(_time * 2.0) * 4.0
			var crystal := PackedVector2Array([Vector2(0, y - 18), Vector2(13, y), Vector2(0, y + 18), Vector2(-13, y)])
			if not done:
				draw_circle(Vector2(0, y), 24 + sin(_time * 3.0) * 3.0, Color(color, 0.25))
			draw_colored_polygon(crystal, color if not done else Color("f2c75c"))
			draw_polyline(crystal + PackedVector2Array([crystal[0]]), Color(0, 0, 0, 0.35), 2.0)
			if label_text != "":
				draw_string(ThemeDB.fallback_font, Vector2(-14, -20), label_text, HORIZONTAL_ALIGNMENT_CENTER, 28, 20, Color("22335b"))
		"bush":
			draw_colored_polygon(_blob(Vector2(0, -12), 24, 15), Color("2f6b36"))
			draw_colored_polygon(_blob(Vector2(-8, -18), 14, 10), Color("3f8a46"))
			draw_colored_polygon(_blob(Vector2(9, -16), 12, 9), Color("4b9a52"))
			draw_circle(Vector2(-12, -10), 2.5, Color("e74c3c"))
			draw_circle(Vector2(6, -22), 2.5, Color("e74c3c"))
			draw_circle(Vector2(14, -8), 2.5, Color("e74c3c"))
		"spark":
			draw_colored_polygon(_blob(Vector2(0, 2), 10, 4), Color(0, 0, 0, 0.15))
			draw_circle(Vector2(0, -26), 15, Color(1.0, 0.9, 0.4, 0.3))
			draw_colored_polygon(Effects.star(Vector2(0, -26), 14, 5, 4), Color("f2c75c"))
			draw_colored_polygon(Effects.star(Vector2(0, -26), 7, 2.5, 4), Color("fff8d6"))
		"stone":
			draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-14, -40), Vector2(0, -50), Vector2(14, -40), Vector2(16, 0)]), Color("a7a9ac"))
			draw_line(Vector2(-8, -34), Vector2(8, -34), Color("5f6368"), 2.0)
			draw_line(Vector2(-8, -24), Vector2(8, -24), Color("5f6368"), 2.0)
			draw_line(Vector2(-8, -14), Vector2(6, -14), Color("5f6368"), 2.0)


static func _blob(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points
