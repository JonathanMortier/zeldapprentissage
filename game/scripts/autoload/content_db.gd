extends Node
## Charge le contenu éducatif (fichiers JSON du dossier res://content).
## Le contenu est séparé du code : un enseignant peut ajouter des énigmes,
## des dialogues ou des fiches culturelles sans toucher aux scripts.

const CONTENT_DIR := "res://content/"

var competences: Dictionary = {}
var dialogues: Dictionary = {}
var fiches: Dictionary = {}
var _cache: Dictionary = {}


func _ready() -> void:
	competences = load_json("competences.json")
	dialogues = load_json("dialogues/plume.json")
	fiches = load_json("culture/fiches.json")


## Lit un fichier JSON du dossier content/ (avec mise en cache).
func load_json(relative_path: String) -> Dictionary:
	if _cache.has(relative_path):
		return _cache[relative_path]
	var path := CONTENT_DIR + relative_path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Contenu introuvable : %s" % path)
		return {}
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("JSON invalide : %s" % path)
		return {}
	_cache[relative_path] = data
	return data


## Un ami et ses énigmes (content/amis/<id>.json).
## Les identifiants de tous les amis (un fichier par ami dans content/amis).
func friend_ids() -> Array:
	var ids: Array = []
	for f in DirAccess.get_files_at("res://content/amis"):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	return ids


func get_friend(friend_id: String) -> Dictionary:
	return load_json("amis/%s.json" % friend_id)


func has_map(map_id: String) -> bool:
	return FileAccess.file_exists(CONTENT_DIR + "maps/%s.json" % map_id)


func get_map(map_id: String) -> Dictionary:
	return load_json("maps/%s.json" % map_id)


func get_puzzle(puzzle_id: String) -> Dictionary:
	return load_json("puzzles/%s.json" % puzzle_id)


## Renvoie les répliques d'un dialogue, avec les {variables} remplacées.
func get_lines(key: String, values: Dictionary = {}) -> PackedStringArray:
	var lines := PackedStringArray()
	for line in dialogues.get(key, []):
		lines.append(String(line).format(values))
	return lines


## Banque de questions d'une matière (content/questions/<id>.json).
func get_questions(bank_id: String) -> Dictionary:
	return load_json("questions/%s.json" % bank_id)


func get_fiche(fiche_id: String) -> Dictionary:
	return fiches.get(fiche_id, {})
