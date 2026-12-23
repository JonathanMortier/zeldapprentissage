class_name Art
## Les illustrations du jeu (fichiers SVG dans assets/images), dessinées deux fois plus
## grandes qu'à l'écran pour rester nettes sur les écrans des téléphones.
## Chaque image a un « point de pied » : l'endroit posé au centre de la case.

const SCALE := 0.5
const FEET := {
	"arbre_rond": Vector2(90, 216), "arbre_clair": Vector2(90, 216), "arbre_automne": Vector2(90, 216), "arbre_roux": Vector2(90, 216), "sapin": Vector2(75, 238),
	"buisson": Vector2(62, 76), "buisson_baies": Vector2(62, 76), "rocher": Vector2(62, 82),
	"coffre": Vector2(56, 92), "coffre_ouvert": Vector2(56, 108), "stele": Vector2(48, 124),
	"colonne": Vector2(48, 128), "socle": Vector2(62, 40), "heros": Vector2(50, 118),
	"plume": Vector2(56, 60),
	"ami_ecureuil": Vector2(60, 112), "ami_herisson": Vector2(60, 88), "ami_grenouille": Vector2(60, 88),
	"ami_renarde": Vector2(58, 118), "ami_tortue": Vector2(60, 84), "ami_lapin": Vector2(56, 128),
	"chapeau_pointu": Vector2(50, 70), "chapeau_casquette": Vector2(50, 68), "chapeau_fleurs": Vector2(50, 66),
	"chapeau_magicien": Vector2(50, 68), "chapeau_couronne": Vector2(50, 70),
}

static var _cache: Dictionary = {}
static var _big_cache: Dictionary = {}


static func texture(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/images/%s.svg" % name)
	return _cache[name]


## Dessine l'image `name` avec son point de pied en `at` (coordonnées du nœud).
static func draw(canvas: CanvasItem, name: String, at := Vector2.ZERO, flip := false, modulate := Color.WHITE) -> void:
	var tex := texture(name)
	if tex == null:
		return
	var foot: Vector2 = FEET.get(name, Vector2(tex.get_width() / 2.0, tex.get_height()))
	var size := tex.get_size() * SCALE
	var rect := Rect2(at - foot * SCALE, size)
	if flip:
		# Miroir autour du point de pied (le personnage regarde de l'autre côté).
		canvas.draw_set_transform(Vector2(2.0 * at.x, 0.0), 0.0, Vector2(-1, 1))
		canvas.draw_texture_rect(tex, rect, false, modulate)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect(tex, rect, false, modulate)


## L'image `name` rendue nette en grand (portraits, gardien de l'écran des questions) :
## le fichier SVG est exporté avec le jeu et redessiné à l'échelle voulue ; à défaut,
## l'image importée est agrandie.
static func big(name: String, scale: float) -> Texture2D:
	var key := "%s@%.2f" % [name, scale]
	if _big_cache.has(key):
		return _big_cache[key]
	var result: Texture2D = null
	var path := "res://assets/images/%s.svg" % name
	if FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string(path), scale) == OK:
			result = ImageTexture.create_from_image(image)
	if result == null and texture(name) != null:
		var img := texture(name).get_image()
		img.resize(int(img.get_width() * scale), int(img.get_height() * scale))
		result = ImageTexture.create_from_image(img)
	_big_cache[key] = result
	return result
