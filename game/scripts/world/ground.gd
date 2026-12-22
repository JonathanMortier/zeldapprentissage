extends Node2D
## Le sol de l'île. Pour rester léger sur téléphone :
## - la mer (et les rivières) est un seul grand rectangle animé par la carte graphique ;
## - les cases de terre sont dessinées une seule fois, par morceaux de 8 × 8 cases,
##   et Godot ne dessine que les morceaux visibles à l'écran ;
## - rien n'est redessiné à chaque image (sauf quand le pont est réparé).

const CHUNK := 8
const SeaShader := preload("res://assets/shaders/mer.gdshader")

## Couleurs de l'herbe selon le décor du monde (« theme » dans la carte).
const THEMES := {
	"": {"herbe": Color("8fcf6a"), "herbe_sombre": Color("7cbf5a"), "touffe": Color("5f9e45")},
	"automne": {"herbe": Color("b9c763"), "herbe_sombre": Color("a8b955"), "touffe": Color("7f8a3a")},
}
var theme := ""
const PATH := Color("e4cd96")
const BEACH := Color("f1e1b0")
const CLIFF_TOP := Color("9a6a3d")
const CLIFF_BOTTOM := Color("6b4527")
const WOOD := Color("b07a3f")
const WOOD_DARK := Color("5f3a1a")
const FOAM := Color(1, 1, 1, 0.55)
const SHALLOW := Color(0.62, 0.9, 0.95, 0.35)

var grid: Array[String] = []
var bridge_repaired := false:
	set(value):
		bridge_repaired = value
		for c in _tile_chunks:
			c.queue_redraw()
var redraw_count := 0   ## nombre de morceaux redessinés (vérifié par les tests)
var _tile_chunks: Array[Node2D] = []


func _ready() -> void:
	if grid.is_empty():
		return
	_add_sea()
	var shallow := Node2D.new()   # eau claire près des rives
	add_child(shallow)
	var edges := Node2D.new()     # falaises et écume : sous les cases
	add_child(edges)
	var tiles := Node2D.new()
	add_child(tiles)
	for cy in range(0, grid.size(), CHUNK):
		for cx in range(0, grid[0].length(), CHUNK):
			shallow.add_child(_chunk(Vector2i(cx, cy), _draw_shallow))
			edges.add_child(_chunk(Vector2i(cx, cy), _draw_edges))
			var t := _chunk(Vector2i(cx, cy), _draw_tiles)
			tiles.add_child(t)
			_tile_chunks.append(t)


func _add_sea() -> void:
	var sea := Polygon2D.new()
	var w := grid[0].length()
	var h := grid.size()
	var corners := [Iso.to_screen(Vector2i(0, 0)), Iso.to_screen(Vector2i(w, 0)), Iso.to_screen(Vector2i(w, h)), Iso.to_screen(Vector2i(0, h))]
	var area := Rect2(corners[0], Vector2.ZERO)
	for c in corners:
		area = area.expand(c)
	area = area.grow(2400)   # la mer continue au-delà de la carte
	sea.polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	var material := ShaderMaterial.new()
	material.shader = SeaShader
	sea.material = material
	add_child(sea)


func _chunk(origin: Vector2i, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.draw.connect(func():
		redraw_count += 1
		for y in range(origin.y, mini(origin.y + CHUNK, grid.size())):
			for x in range(origin.x, mini(origin.x + CHUNK, grid[y].length())):
				painter.call(node, Vector2i(x, y)))
	return node


func char_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].length():
		return "o"
	return grid[cell.y][cell.x]


static func is_water(ch: String) -> bool:
	return ch == "o" or ch == "~" or ch == "="


## Petit nombre pseudo-aléatoire fixe pour chaque case (pour varier sans tout redessiner).
static func cell_hash(cell: Vector2i, salt := 0) -> float:
	var n := (cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float(n & 0xffff) / 65535.0


# ------------------------------------------------------------------ bords
func _draw_shallow(c: Node2D, cell: Vector2i) -> void:
	if not is_water(char_at(cell)):
		return
	for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]:
		if not is_water(char_at(cell + d)):
			c.draw_colored_polygon(Iso.diamond(cell), SHALLOW)
			return


func _draw_edges(c: Node2D, cell: Vector2i) -> void:
	var ch := char_at(cell)
	var center := Iso.to_screen(cell)
	if is_water(ch):
		return
	# Falaises : les côtés visibles d'une case de terre au bord de l'eau.
	var hw := Iso.TILE_W * 0.5
	var hh := Iso.TILE_H * 0.5
	var right := center + Vector2(hw, 0)
	var bottom := center + Vector2(0, hh)
	var left := center + Vector2(-hw, 0)
	var right_n := char_at(cell + Vector2i(1, 0))
	var left_n := char_at(cell + Vector2i(0, 1))
	if is_water(right_n):
		var h := 22.0 if right_n == "o" else 12.0
		_face(c, right, bottom, h, 1.0)
	if is_water(left_n):
		var h := 22.0 if left_n == "o" else 12.0
		_face(c, left, bottom, h, 0.82)


func _face(c: Node2D, a: Vector2, b: Vector2, h: float, light: float) -> void:
	var down := Vector2(0, h)
	var top := CLIFF_TOP * light
	var low := CLIFF_BOTTOM * light
	top.a = 1.0
	low.a = 1.0
	c.draw_polygon(PackedVector2Array([a, b, b + down, a + down]), PackedColorArray([top, top, low, low]))
	# Quelques pierres dans la falaise, puis l'écume en bas.
	var mid := (a + b) / 2.0 + down * 0.55
	c.draw_circle(mid + (b - a) * 0.15, 2.5, low.darkened(0.25))
	c.draw_line(a + down + Vector2(0, 2), b + down + Vector2(0, 2), FOAM, 4.0)


# ------------------------------------------------------------------ cases
func _draw_tiles(c: Node2D, cell: Vector2i) -> void:
	var ch := char_at(cell)
	if ch == "=":
		_draw_bridge(c, cell)
		return
	if is_water(ch):
		return
	var poly := Iso.diamond(cell)
	var colors: Dictionary = THEMES.get(theme, THEMES[""])
	var base: Color = colors["herbe"] if (cell.x + cell.y) % 2 == 0 else colors["herbe_sombre"]
	match ch:
		"s", "M", "C":
			base = PATH if ch == "s" else base
		"p":
			base = BEACH
	var jitter := (cell_hash(cell) - 0.5) * 0.06
	base = base.lightened(jitter) if jitter > 0 else base.darkened(-jitter)
	# Léger dégradé : plus clair en haut de la case.
	c.draw_polygon(poly, PackedColorArray([base.lightened(0.07), base, base.darkened(0.06), base]))
	var center := Iso.to_screen(cell)
	match ch:
		"s":
			for i in 3:
				var p := center + Vector2((cell_hash(cell, i) - 0.5) * 50, (cell_hash(cell, i + 7) - 0.5) * 22)
				c.draw_circle(p, 2.5, Color("c9ad73"))
		"p":
			if cell_hash(cell, 3) > 0.7:
				var p := center + Vector2((cell_hash(cell, 4) - 0.5) * 40, (cell_hash(cell, 5) - 0.5) * 16)
				c.draw_arc(p, 4, PI, TAU, 6, Color("e8a58c"), 2.5)   # un coquillage
		"f":
			_draw_flowers(c, cell)
		".", "P", "L", "*", "b", "g":
			_draw_tufts(c, cell)
			if theme == "automne":
				_draw_leaves(c, cell)


func _draw_tufts(c: Node2D, cell: Vector2i) -> void:
	var center := Iso.to_screen(cell)
	var dark: Color = THEMES.get(theme, THEMES[""])["touffe"]
	for i in 2:
		if cell_hash(cell, 10 + i) < 0.45:
			continue
		var p := center + Vector2((cell_hash(cell, 20 + i) - 0.5) * 52, (cell_hash(cell, 30 + i) - 0.5) * 22)
		c.draw_line(p, p + Vector2(-3, -6), dark, 2.0)
		c.draw_line(p, p + Vector2(0, -8), dark, 2.0)
		c.draw_line(p, p + Vector2(3, -6), dark, 2.0)


## Feuilles mortes tombées dans l'herbe (monde d'automne).
func _draw_leaves(c: Node2D, cell: Vector2i) -> void:
	var center := Iso.to_screen(cell)
	var colors := [Color("e67e22"), Color("d35400"), Color("f2c75c"), Color("c0392b")]
	for i in 3:
		if cell_hash(cell, 60 + i) < 0.5:
			continue
		var p := center + Vector2((cell_hash(cell, 70 + i) - 0.5) * 54, (cell_hash(cell, 80 + i) - 0.5) * 22)
		var col: Color = colors[int(cell_hash(cell, 90 + i) * colors.size()) % colors.size()]
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(0, -2.5), p + Vector2(4, 0), p + Vector2(0, 2.5)]), col)


func _draw_flowers(c: Node2D, cell: Vector2i) -> void:
	_draw_tufts(c, cell)
	var center := Iso.to_screen(cell)
	var colors := [Color("f2c75c"), Color("ee7fac"), Color("ffffff"), Color("b18cf0")]
	for i in 6:
		var p := center + Vector2((cell_hash(cell, 40 + i) - 0.5) * 56, (cell_hash(cell, 50 + i) - 0.5) * 24)
		var col: Color = colors[(i + cell.x) % colors.size()]
		for k in 4:
			var a := TAU * k / 4.0
			c.draw_circle(p + Vector2(cos(a), sin(a) * 0.6) * 3.0, 2.6, col)
		c.draw_circle(p, 1.8, Color("e67e22"))


func _draw_bridge(c: Node2D, cell: Vector2i) -> void:
	var center := Iso.to_screen(cell)
	# Planches dans le sens de la traversée (axe x de la carte).
	var along := (Iso.to_screen(Vector2i(1, 0)) - Iso.to_screen(Vector2i(0, 0))).normalized()
	var across := (Iso.to_screen(Vector2i(0, 1)) - Iso.to_screen(Vector2i(0, 0))).normalized()
	# Les deux poutres qui portent les planches.
	for side in [-1.0, 1.0]:
		var o: Vector2 = across * 20.0 * side
		c.draw_line(center - along * 30 + o + Vector2(0, 5), center + along * 30 + o + Vector2(0, 5), WOOD_DARK, 5.0)
	var planks := 6
	for i in planks:
		if not bridge_repaired and i in [1, 2, 4]:
			continue   # planches manquantes : le pont est cassé
		var t := (float(i) / (planks - 1) - 0.5) * 50.0
		var mid := center + along * t
		var a := mid - across * 24.0
		var b := mid + across * 24.0
		c.draw_line(a + Vector2(0, 3), b + Vector2(0, 3), WOOD_DARK, 9.0)
		c.draw_line(a, b, WOOD, 7.0)
		c.draw_line(a + Vector2(0, -2), b + Vector2(0, -2), WOOD.lightened(0.25), 2.0)
