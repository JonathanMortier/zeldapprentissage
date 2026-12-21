extends Node2D
## Élément du décor posé sur une case : arbre, coffre, socle d'énigme, pierre gravée.
## Rangé dans un nœud trié par profondeur (y_sort) pour passer devant ou derrière le héros.

var kind := "tree"
var opened := false
var label_text := ""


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
		"stone":
			draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-14, -40), Vector2(0, -50), Vector2(14, -40), Vector2(16, 0)]), Color("a7a9ac"))
			draw_line(Vector2(-8, -34), Vector2(8, -34), Color("5f6368"), 2.0)
			draw_line(Vector2(-8, -24), Vector2(8, -24), Color("5f6368"), 2.0)
			draw_line(Vector2(-8, -14), Vector2(6, -14), Color("5f6368"), 2.0)
