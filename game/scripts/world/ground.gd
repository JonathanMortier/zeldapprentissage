extends Node2D
## Dessine le sol de la carte : herbe, sable, rivière animée et pont.
## Les graphismes sont dessinés par le code pour le prototype ;
## ils seront remplacés par de vraies illustrations (tuiles) plus tard.

var grid: Array[String] = []
var bridge_repaired := false
var _time := 0.0

const GRASS_A := Color("7cb66a")
const GRASS_B := Color("74ad62")
const SAND := Color("e3cf9a")
const WATER := Color("4d9ad1")
const WOOD := Color("a0703f")
const WOOD_DARK := Color("6f4a26")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for y in grid.size():
		for x in grid[y].length():
			_draw_cell(Vector2i(x, y), grid[y][x])


func _draw_cell(cell: Vector2i, ch: String) -> void:
	var poly := Iso.diamond(cell)
	var color := GRASS_A if (cell.x + cell.y) % 2 == 0 else GRASS_B
	match ch:
		"s", "M", "C":
			color = SAND if ch == "s" else color
		"~", "=":
			color = WATER
	draw_colored_polygon(poly, color)
	draw_polyline(_closed(poly), color.darkened(0.12), 1.0)
	if ch == "~" or ch == "=":
		_draw_waves(cell)
	if ch == "=":
		_draw_bridge(cell)
	if ch == "f":
		_draw_flowers(cell)


func _draw_flowers(cell: Vector2i) -> void:
	var c := Iso.to_screen(cell)
	var colors := [Color("f2c75c"), Color("ee7fac"), Color("ffffff"), Color("b18cf0")]
	for i in 5:
		var p := c + Vector2(-24 + i * 12, -4 + (i % 2) * 8)
		draw_circle(p, 4.0, colors[(i + cell.x) % colors.size()])
		draw_circle(p, 1.5, Color("e67e22"))


func _draw_waves(cell: Vector2i) -> void:
	var c := Iso.to_screen(cell)
	var shift := sin(_time * 2.0 + cell.x + cell.y) * 6.0
	for i in 2:
		var y := c.y - 6 + i * 12
		draw_line(Vector2(c.x - 18 + shift, y), Vector2(c.x + 6 + shift, y), Color(1, 1, 1, 0.45), 2.0)


func _draw_bridge(cell: Vector2i) -> void:
	var c := Iso.to_screen(cell)
	# Planches orientées dans le sens de la traversée (axe x de la carte).
	var along := (Iso.to_screen(Vector2i(1, 0)) - Iso.to_screen(Vector2i(0, 0))).normalized()
	var across := (Iso.to_screen(Vector2i(0, 1)) - Iso.to_screen(Vector2i(0, 0))).normalized()
	var planks := 5
	for i in planks:
		if not bridge_repaired and (i == 1 or i == 2 or i == 4):
			continue   # planches manquantes : le pont est cassé
		var t := (float(i) / (planks - 1) - 0.5) * 40.0
		var mid := c + along * t
		var a := mid - across * 18.0
		var b := mid + across * 18.0
		draw_line(a, b, WOOD_DARK, 9.0)
		draw_line(a, b, WOOD, 6.0)


func _closed(poly: PackedVector2Array) -> PackedVector2Array:
	var p := poly.duplicate()
	p.append(poly[0])
	return p
