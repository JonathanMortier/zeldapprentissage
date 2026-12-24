extends Node2D
## Élément du décor posé sur une case : arbre, rocher, buisson, étincelle, coffre,
## socle d'énigme, pierre gravée, gardien du savoir.
## Rangé dans un nœud trié par profondeur (y_sort) pour passer devant ou derrière le héros.
## Les illustrations viennent d'assets/images (voir art.gd).

const Effects := preload("res://scripts/world/effects.gd")
const TREES := {
	"": ["arbre_rond", "arbre_rond", "arbre_clair", "sapin"],
	"automne": ["arbre_automne", "arbre_roux", "arbre_automne", "sapin"],
}

var kind := "tree"
var variant := 0           ## arbres : quelle illustration (choisie selon la case)
var opened := false
var locked := false:       ## coffre : fermé à clé tant que les cristaux ne brillent pas tous
	set(value):
		locked = value
		_update_process()
var theme := ""            ## arbres : décor du monde (voir TREES)
var label_text := ""
var color := Color.WHITE   ## couleur de la matière (gardiens)
var done := false          ## gardien : toutes ses questions sont réussies
var big := 1.0            ## gardien : taille du dessin (1.8 quand il occupe 2 × 2 cases)
var progress := 0.0:       ## gardien : part des questions réussies (0 à 1)
	set(value):
		progress = value
		queue_redraw()
var _time := 0.0
var _base_y := 0.0


func _ready() -> void:
	# Seuls les gardiens et les étincelles sont animés : les arbres, rochers et
	# buissons sont dessinés une fois pour toutes.
	_update_process()
	_base_y = position.y
	_time = randf() * TAU


func _update_process() -> void:
	# Le coffre s'anime quand il peut être ouvert (halo) ou quand on le secoue.
	set_process(kind == "gardien" or kind == "spark" or (kind == "chest" and (not locked and not opened or _shake > 0.0)))


var _shake := 0.0


## Le coffre fermé à clé tremble quand on essaie de l'ouvrir.
func shake() -> void:
	_shake = 0.4
	_update_process()


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		if _shake == 0.0:
			_update_process()
	if kind == "spark":
		# L'étincelle flotte : on déplace le nœud, sans le redessiner.
		position.y = _base_y + sin(_time * 3.0) * 4.0
		return
	queue_redraw()


func _draw() -> void:
	match kind:
		"tree":
			var trees: Array = TREES.get(theme, TREES[""])
			Art.draw(self, trees[variant % trees.size()], Vector2.ZERO, variant % 2 == 1)
		"bush":
			Art.draw(self, "buisson_baies" if variant % 2 == 0 else "buisson")
		"rock":
			Art.draw(self, "rocher", Vector2.ZERO, variant % 2 == 1)
		"chest":
			_draw_chest()
		"stone":
			Art.draw(self, "stele")
		"socle":
			Art.draw(self, "socle")
			if label_text != "":
				_label(Vector2(0, -2), label_text, 18, Color("22335b"))
		"spark":
			draw_colored_polygon(_blob(Vector2(0, 2), 10, 4), Color(0, 0, 0, 0.15))
			draw_circle(Vector2(0, -26), 16, Color(1.0, 0.9, 0.4, 0.3))
			draw_colored_polygon(Effects.star(Vector2(0, -26), 15, 5, 4), Color("b8860b"))
			draw_colored_polygon(Effects.star(Vector2(0, -26), 12.5, 4, 4), Color("f2c75c"))
			draw_colored_polygon(Effects.star(Vector2(0, -26), 6, 2.2, 4), Color("fff8d6"))
		"gardien":
			_draw_gardien()


func _draw_chest() -> void:
	var dx := sin(_time * 60.0) * 3.0 * (_shake / 0.4) if _shake > 0.0 else 0.0
	if not opened and not locked:
		# Prêt à être ouvert : un halo doré qui respire.
		var a := 0.25 + 0.15 * sin(_time * 3.0)
		draw_colored_polygon(_blob(Vector2(0, -12), 46, 26), Color(1.0, 0.85, 0.3, a))
	Art.draw(self, "coffre_ouvert" if opened else "coffre", Vector2(dx, 0))
	if locked and not opened:
		# Un gros cadenas sur la face avant.
		var c := Vector2(dx, -12)
		draw_arc(c + Vector2(0, -8), 7.0, PI, TAU, 12, Color("3f3a30"), 5.0)
		draw_arc(c + Vector2(0, -8), 7.0, PI, TAU, 12, Color("9aa3ad"), 2.5)
		var body := Rect2(c + Vector2(-10, -8), Vector2(20, 17))
		draw_rect(body.grow(2), Color("3f3a30"))
		draw_rect(body, Color("e0b23a"))
		draw_rect(Rect2(body.position, Vector2(20, 4)), Color("f5d36b"))
		draw_circle(c + Vector2(0, -1), 3.0, Color("3f3a30"))
		draw_rect(Rect2(c + Vector2(-1.2, 0), Vector2(2.4, 6)), Color("3f3a30"))


## Une colonne de pierre surmontée d'un cristal à la couleur de la matière.
## La jauge autour du cristal se remplit avec les questions réussies ;
## quand tout est réussi, le cristal devient doré.
func _draw_gardien() -> void:
	if big != 1.0:
		# Ombre sous le grand pilier (les 2 × 2 cases), puis tout le pilier agrandi.
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, 30.0 * big, Color(0.15, 0.25, 0.1, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(big, big))
	Art.draw(self, "colonne")
	_label(Vector2(0, -26), label_text, 22, Color("3f3a30"))
	var y := -92.0 + sin(_time * 2.0) * 4.0
	var center := Vector2(0, y)
	var main := Color("f2c75c") if done else color
	# Halo et jauge
	draw_circle(center, 28 + sin(_time * 3.0) * 2.0, Color(main, 0.22 if not done else 0.4))
	draw_arc(center, 25, 0, TAU, 32, Color(0, 0, 0, 0.25), 5.0)
	if progress > 0.0:
		draw_arc(center, 25, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.0, 1.0), 32, Color("fff3b0") if not done else Color.WHITE, 5.0)
	# Cristal à facettes (le côté gauche plus clair).
	var top := center + Vector2(0, -19)
	var bottom := center + Vector2(0, 19)
	var left := center + Vector2(-13, 0)
	var right := center + Vector2(13, 0)
	var light := main.lightened(0.35)
	var dark := main.darkened(0.25)
	draw_colored_polygon(PackedVector2Array([top, left, center]), light)
	draw_colored_polygon(PackedVector2Array([top, right, center]), main)
	draw_colored_polygon(PackedVector2Array([bottom, left, center]), main)
	draw_colored_polygon(PackedVector2Array([bottom, right, center]), dark)
	draw_polyline(PackedVector2Array([top, right, bottom, left, top]), main.darkened(0.6), 2.5)
	draw_circle(center + Vector2(-5, -8), 2.5, Color(1, 1, 1, 0.8))
	if done:
		var t := fmod(_time, 2.5)
		if t < 0.6:   # petit éclat qui passe de temps en temps
			draw_colored_polygon(Effects.star(center + Vector2(8, -12), 8 * sin(t / 0.6 * PI), 2, 4), Color.WHITE)


## Gardien : toucher n'importe où sur le pilier ou son cristal (zone large, pour les doigts).
func hit(point: Vector2) -> bool:
	if kind != "gardien":
		return false
	var w := 70.0 * big
	var top := 150.0 * big
	return Rect2(position + Vector2(-w / 2.0, -top), Vector2(w, top + 24.0 * big)).has_point(point)


func _label(at: Vector2, text: String, size: int, col: Color) -> void:
	if text == "":
		return
	draw_string(ThemeDB.fallback_font, at + Vector2(-20, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, 40, size, col)


static func _blob(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points
