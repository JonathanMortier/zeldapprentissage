extends Node2D
## Un ami du héros (écureuil, hérisson, grenouille…) qui se promène autour de sa maison
## et propose des énigmes quand on le touche. Ses énigmes sont dans content/amis/<id>.json.
## Une bulle « ? » flotte au-dessus de lui tant qu'il lui reste des énigmes à résoudre.

const SPEED := 60.0          ## pixels par seconde (il flâne)
const SIZE := 1.15           ## un peu plus grand que le dessin, pour bien le voir

var id := ""
var image := "ami_ecureuil"
var home := Vector2i.ZERO
var cell := Vector2i.ZERO
var world: Node2D            ## pour savoir où il peut marcher
var has_riddles := true      ## il reste des énigmes pas encore résolues
var busy := false:           ## il parle avec le héros : il ne bouge plus
	set(value):
		busy = value
		if busy:
			_path.clear()
var facing := 1.0
var _path: Array[Vector2i] = []
var _wait := 0.0
var _time := 0.0
var _hop := 0.0


func _ready() -> void:
	cell = home
	position = Iso.to_screen(cell)
	_time = randf() * TAU
	_wait = randf_range(1.0, 4.0)


## Zone à toucher pour parler à l'ami.
func hit(point: Vector2) -> bool:
	var h := _height()
	return Rect2(position + Vector2(-34, -h - 6), Vector2(68, h + 16)).has_point(point)


func hop() -> void:
	_hop = 0.5


func look_at_cell(target: Vector2i) -> void:
	var dx := Iso.to_screen(target).x - position.x
	if absf(dx) > 1.0:
		facing = signf(dx)


func _process(delta: float) -> void:
	_time += delta
	_hop = maxf(0.0, _hop - delta)
	if not busy:
		if _path.is_empty():
			_wait -= delta
			if _wait <= 0.0:
				_choose_walk()
		else:
			var target := Iso.to_screen(_path[0])
			if absf(target.x - position.x) > 1.0:
				facing = signf(target.x - position.x)
			position = position.move_toward(target, SPEED * delta)
			if position.is_equal_approx(target):
				cell = _path.pop_front()
	queue_redraw()


## Une petite balade : une case libre à au plus 2 pas de sa maison.
func _choose_walk() -> void:
	_wait = randf_range(2.0, 5.0)
	var options: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := home + Vector2i(dx, dy)
			if c != cell and world != null and world.is_walkable(c):
				options.append(c)
	if options.is_empty():
		return
	var goal: Vector2i = options[randi() % options.size()]
	# Pas à pas, en ligne droite : on s'arrête au premier obstacle.
	var c := cell
	while c != goal:
		var step := Vector2i(signi(goal.x - c.x), 0) if c.x != goal.x else Vector2i(0, signi(goal.y - c.y))
		if not world.is_walkable(c + step):
			break
		c += step
		_path.append(c)


func _height() -> float:
	var tex := Art.texture(image)
	return tex.get_height() * Art.SCALE * 0.9 * SIZE if tex else 50.0


func _draw() -> void:
	var walking := not _path.is_empty()
	var lift := -absf(sin(_time * 9.0)) * 4.0 if walking else 0.0
	if _hop > 0.0:
		lift -= sin(_hop / 0.5 * PI) * 16.0
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(0, -7), Vector2(20, 0), Vector2(0, 7)]), Color(0, 0, 0, 0.14))
	# Une légère respiration quand il est immobile.
	var breathe := 1.0 + sin(_time * 2.4) * 0.02
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(SIZE, SIZE * breathe))
	Art.draw(self, image, Vector2.ZERO, facing < 0.0)
	draw_set_transform(Vector2.ZERO)
	_draw_bubble(Vector2(0, -_height() - 18 + lift + sin(_time * 3.0) * 3.0))


## Bulle au-dessus de la tête : « ? » s'il a des énigmes, un cœur sinon.
func _draw_bubble(at: Vector2) -> void:
	var ink := Color("3f3a30")
	draw_circle(at, 15, ink)
	draw_circle(at, 12.5, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 11), at + Vector2(3, 11), at + Vector2(-4, 20)]), ink)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-3.5, 10), at + Vector2(1.5, 10), at + Vector2(-3, 16)]), Color.WHITE)
	if has_riddles:
		var font := ThemeDB.fallback_font
		draw_string(font, at + Vector2(-6, 8), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("d35400"))
	else:
		var c := at + Vector2(0, 1)
		var red := Color("e74c3c")
		draw_circle(c + Vector2(-3.2, -2), 4.2, red)
		draw_circle(c + Vector2(3.2, -2), 4.2, red)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7.2, -0.8), c + Vector2(7.2, -0.8), c + Vector2(0, 7)]), red)
