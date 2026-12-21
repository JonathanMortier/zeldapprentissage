extends Control
## Énigme « le pont à poids » : poser des blocs dont le total fait exactement
## le nombre gravé. Les nombres sont tirés au hasard selon le niveau scolaire
## (voir content/puzzles/pont_a_poids.json), pour qu'on ne puisse pas
## apprendre la réponse par cœur.
##
## Une erreur ne fait jamais perdre : elle déclenche une aide graduée
## (indice de Plume → rappel → solution guidée).

signal solved(summary: String)
signal closed

var config: Dictionary = {}
var level_config: Dictionary = {}
var competence := ""
var target := 0
var blocks: Array[int] = []
var solution: Array[int] = []    ## indices des blocs d'une solution
var placed: Array[int] = []      ## indices des blocs posés sur le plateau
var hints_used := 0
var _started_at := 0.0
var _finished := false

var _sum_label: Label
var _plate: HFlowContainer
var _stock: HFlowContainer
var _feedback: Label
var _hint_button: Button


## Choisit les réglages du niveau de l'enfant (ou du niveau le plus proche).
static func level_settings(puzzle: Dictionary, child_level: String) -> Dictionary:
	var levels: Dictionary = puzzle.get("niveaux", {})
	if levels.has(child_level):
		return levels[child_level]
	var order := ["PS", "MS", "GS", "CP", "CE1", "CE2", "CM1", "CM2", "6e", "5e", "4e", "3e"]
	var wanted := order.find(child_level)
	var best := ""
	var best_gap := 99
	for key in levels.keys():
		var gap := absi(order.find(key) - wanted)
		if gap < best_gap:
			best_gap = gap
			best = key
	return levels.get(best, {})


## Tire une énigme : renvoie {cible, blocs, solution}. Fonction pure, testée dans tests/.
static func generate(settings: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var count: int = int(settings.get("nb_blocs", 5))
	var lo: int = int(settings.get("min", 1))
	var hi: int = int(settings.get("max", 10))
	var step: int = maxi(1, int(settings.get("pas", 1)))
	var size_range: Array = settings.get("taille_solution", [2, 3])
	var k: int = rng.randi_range(int(size_range[0]), int(size_range[1]))
	var values: Array[int] = []
	while values.size() < count:
		var v := rng.randi_range(int(ceil(float(lo) / step)), hi / step) * step
		if not values.has(v):
			values.append(v)
	var order: Array[int] = []
	for i in count:
		order.append(i)
	# Mélange de Fisher-Yates avec le générateur fourni (tirages reproductibles en test).
	for i in range(count - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp
	var chosen: Array[int] = order.slice(0, k)
	chosen.sort()
	var total := 0
	for i in chosen:
		total += values[i]
	return {"cible": total, "blocs": values, "solution": chosen}


func setup(puzzle: Dictionary, child_level: String) -> void:
	config = puzzle
	level_config = level_settings(puzzle, child_level)
	competence = level_config.get("competence", "")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var draw := generate(level_config, rng)
	target = draw["cible"]
	blocks.assign(draw["blocs"])
	solution.assign(draw["solution"])
	_started_at = Time.get_ticks_msec() / 1000.0
	_build()
	_refresh()


func _build() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := UiKit.centered_card(self, Color(0.05, 0.08, 0.15, 0.72), 900)
	column.add_child(UiKit.label(config.get("titre", "Énigme"), 34, UiKit.NIGHT))
	column.add_child(UiKit.label(config.get("consigne", ""), 22, UiKit.MUTED))

	var goal := HBoxContainer.new()
	goal.add_theme_constant_override("separation", 24)
	goal.alignment = BoxContainer.ALIGNMENT_BEGIN
	goal.add_child(UiKit.label("Nombre gravé :", 26, UiKit.INK, false))
	var target_label := UiKit.label(str(target), 56, UiKit.NIGHT, false)
	goal.add_child(target_label)
	goal.add_child(UiKit.label("Sur le plateau :", 26, UiKit.INK, false))
	_sum_label = UiKit.label("0", 56, Color("6a4ce2"), false)
	goal.add_child(_sum_label)
	column.add_child(goal)

	column.add_child(UiKit.label("Plateau (touche un bloc pour l'enlever)", 20, UiKit.MUTED))
	_plate = HFlowContainer.new()
	_plate.custom_minimum_size = Vector2(0, 84)
	_plate.add_theme_constant_override("h_separation", 12)
	column.add_child(_plate)

	column.add_child(UiKit.label("Blocs disponibles (touche un bloc pour le poser)", 20, UiKit.MUTED))
	_stock = HFlowContainer.new()
	_stock.add_theme_constant_override("h_separation", 12)
	_stock.add_theme_constant_override("v_separation", 12)
	column.add_child(_stock)

	_feedback = UiKit.label("", 22, UiKit.INK)
	_feedback.custom_minimum_size = Vector2(0, 64)
	column.add_child(_feedback)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	var check := UiKit.button("Vérifier", 180)
	check.pressed.connect(_on_check)
	actions.add_child(check)
	_hint_button = UiKit.button("Un indice ?", 180)
	_hint_button.pressed.connect(_on_hint)
	actions.add_child(_hint_button)
	var clear := UiKit.button("Tout enlever", 180)
	clear.pressed.connect(func(): placed.clear(); _refresh())
	actions.add_child(clear)
	var leave := UiKit.button("Plus tard", 150)
	leave.pressed.connect(func(): closed.emit())
	actions.add_child(leave)
	column.add_child(actions)


func current_sum() -> int:
	var total := 0
	for i in placed:
		total += blocks[i]
	return total


func _refresh() -> void:
	_sum_label.text = str(current_sum())
	for child in _plate.get_children():
		child.queue_free()
	for child in _stock.get_children():
		child.queue_free()
	for i in placed:
		_plate.add_child(_block_button(i, true))
	for i in blocks.size():
		if not placed.has(i):
			_stock.add_child(_block_button(i, false))


func _block_button(index: int, on_plate: bool) -> Button:
	var b := Button.new()
	b.text = str(blocks[index])
	b.custom_minimum_size = Vector2(96, 76)
	b.add_theme_font_size_override("font_size", 32)
	var glow := hints_used >= 3 and solution.has(index) and not on_plate
	var color := Color("8b6b4a") if not glow else Color("d99a00")
	b.add_theme_stylebox_override("normal", UiKit._box(color, 12))
	b.add_theme_stylebox_override("hover", UiKit._box(color.lightened(0.1), 12))
	b.add_theme_stylebox_override("pressed", UiKit._box(color.darkened(0.2), 12))
	b.pressed.connect(_toggle.bind(index))
	return b


func _toggle(index: int) -> void:
	if _finished:
		return
	if placed.has(index):
		placed.erase(index)
	else:
		placed.append(index)
	_feedback.text = ""
	_refresh()


func _on_check() -> void:
	if _finished:
		return
	var total := current_sum()
	if total == target:
		_finished = true
		var duration := Time.get_ticks_msec() / 1000.0 - _started_at
		GameState.record_attempt(competence, true, hints_used, duration)
		var parts := PackedStringArray()
		for i in placed:
			parts.append(str(blocks[i]))
		var summary := String(config.get("bravo", "Bravo !")).format({"calcul": " + ".join(parts), "cible": target})
		_feedback.add_theme_color_override("font_color", Color("006c10"))
		_feedback.text = summary
		await get_tree().create_timer(1.2).timeout
		solved.emit(summary)
		return
	# Erreur : pas de « Game Over », une explication et l'aide reste disponible.
	GameState.record_attempt(competence, false, hints_used, 0.0)
	_feedback.add_theme_color_override("font_color", Color("8a4b00"))
	if placed.is_empty():
		_feedback.text = "Le plateau est vide : pose des blocs pour commencer."
	elif total < target:
		_feedback.text = "Pas tout à fait : ton plateau fait %d, il faut %d. Il manque %d." % [total, target, target - total]
	else:
		_feedback.text = "Presque ! Ton plateau fait %d, c'est %d de trop. Enlève un bloc." % [total, total - target]


func _on_hint() -> void:
	var hints: Array = config.get("indices", [])
	if hints.is_empty():
		return
	var text := String(hints[mini(hints_used, hints.size() - 1)])
	hints_used = mini(hints_used + 1, hints.size())
	_feedback.add_theme_color_override("font_color", Color("3b2a8c"))
	_feedback.text = text.format({"cible": target, "manque": maxi(0, target - current_sum())})
	_hint_button.text = "Un autre indice ?" if hints_used < hints.size() else "Indice"
	_refresh()
