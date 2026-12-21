class_name Iso
## Conversions entre les cases de la carte et l'écran, en vue isométrique.
## Une case est un losange de TILE_W × TILE_H pixels.

const TILE_W := 96.0
const TILE_H := 48.0


## Centre d'une case, en coordonnées du monde.
static func to_screen(cell: Vector2i) -> Vector2:
	return Vector2((cell.x - cell.y) * TILE_W * 0.5, (cell.x + cell.y) * TILE_H * 0.5)


## Case située sous un point du monde (par exemple là où l'enfant a touché).
static func to_cell(point: Vector2) -> Vector2i:
	var u := point.x / (TILE_W * 0.5)
	var v := point.y / (TILE_H * 0.5)
	return Vector2i(roundi((u + v) * 0.5), roundi((v - u) * 0.5))


## Les 4 sommets du losange d'une case.
static func diamond(cell: Vector2i) -> PackedVector2Array:
	var c := to_screen(cell)
	var hw := TILE_W * 0.5
	var hh := TILE_H * 0.5
	return PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)])
