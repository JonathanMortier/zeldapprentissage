extends Control
## Série de questions d'un gardien du savoir (toutes matières).
## Les questions viennent de content/questions/<matière>.json : un enseignant peut
## en ajouter sans programmer. Le jeu choisit celles du niveau de l'enfant, en
## commençant par les compétences les moins maîtrisées.
## Une erreur ne fait jamais perdre : la réponse est barrée, un indice s'affiche,
## et l'enfant réessaie. Chaque bonne réponse du premier coup vaut une étoile,
## et chaque étoile une étincelle.
##
## Les modes de question (champ « type ») :
## - « choix » (par défaut) : une seule bonne réponse parmi « choix » (« reponse ») ;
## - « plusieurs » : cocher toutes les bonnes réponses (« reponses ») puis valider ;
## - « ordre » : toucher les « elements » dans le bon ordre (ils sont écrits dans l'ordre).
## Chaque question peut aussi montrer une « image » (dans assets/images/questions/).

signal finished(bank_id: String)   ## série terminée (toutes les réponses trouvées)
signal closed                      ## l'enfant a quitté avant la fin

const SERIES := 3
const Effects := preload("res://scripts/world/effects.gd")
const GOOD := Color("2e9e5b")
const BAD := Color("c0392b")

static var recent: Array = []   ## questions posées récemment (pour varier)

var bank: Dictionary = {}
var questions: Array = []
var index := 0
var hints_used := 0
var stars := 0                  ## bonnes réponses du premier coup dans cette série
var _failed := false            ## une erreur a déjà été enregistrée pour cette question
var _solved := false
var _started_ms := 0
var _column: VBoxContainer
var _question: Label
var _progress: Label
var _choices: GridContainer
var _feedback: Label
var _next: Button
var _hint: Button
var _results: Control
var _picture: TextureRect
var _order_row: HFlowContainer   ## mode « ordre » : les éléments déjà rangés
var _placed: Array = []          ## mode « ordre » : éléments rangés jusqu'ici
var _selected: Dictionary = {}   ## mode « plusieurs » : réponses cochées
var _validate: Button            ## mode « plusieurs »
var _listen: Button              ## « Écouter » : seulement pour les mots en anglais
var _finished_sent := false      ## « Continuer » n'agit qu'une fois


## Le mode d'une question : "choix", "plusieurs" ou "ordre".
static func type_of(q: Dictionary) -> String:
	return String(q.get("type", "choix"))


## Ce qui ne va pas dans une question ("" si elle est bien formée) : utilisé par les tests.
static func problem(q: Dictionary) -> String:
	if q.has("image") and not ResourceLoader.exists("res://assets/images/%s.svg" % q["image"]):
		return "image introuvable : %s" % q["image"]
	match type_of(q):
		"choix":
			if not q.get("choix", []).has(q.get("reponse", "")):
				return "la bonne réponse n'est pas parmi les choix"
			if q.get("choix", []).size() < 2:
				return "moins de deux choix"
		"plusieurs":
			var good: Array = q.get("reponses", [])
			var all: Array = q.get("choix", [])
			if good.size() < 2:
				return "moins de deux bonnes réponses"
			if good.any(func(r): return not all.has(r)):
				return "une bonne réponse n'est pas parmi les choix"
			if all.size() <= good.size():
				return "il faut au moins un mauvais choix"
		"ordre":
			var items: Array = q.get("elements", [])
			if items.size() < 3:
				return "moins de trois éléments à ranger"
			var seen := {}
			for e in items:
				seen[e] = true
			if seen.size() != items.size():
				return "deux éléments identiques"
		_:
			return "type inconnu : %s" % type_of(q)
	if String(q.get("indice", "")) == "" or String(q.get("explication", "")) == "":
		return "indice ou explication manquant"
	return ""


## Les questions d'un gardien pour ce niveau (toutes s'il y en a moins de 3 pour ce niveau).
## Ce sont elles qu'il faut toutes réussir pour terminer le monde.
static func pool_for(all: Array, level: String) -> Array:
	var pool: Array = all.filter(func(q): return level in q.get("classes", []))
	return pool if pool.size() >= SERIES else all.duplicate()


## Identifiant d'une question pour la sauvegarde (unique entre les matières).
static func key(bank_id: String, q: Dictionary) -> String:
	return "%s/%s" % [bank_id, q.get("id", "")]


## Choisit les questions d'une série : d'abord celles pas encore réussies, puis les
## compétences les moins maîtrisées, en évitant les questions récentes.
static func pick(all: Array, level: String, mastery: Dictionary, rng: RandomNumberGenerator, count := SERIES, bank_id := "") -> Array:
	var pool: Array = pool_for(all, level)
	var fresh: Array = pool.filter(func(q): return not recent.has(q["id"]))
	if fresh.size() >= count:
		pool = fresh
	var scored: Array = []
	for q in pool:
		var solved := 1000 if bank_id != "" and GameState.is_question_solved(key(bank_id, q)) else 0
		scored.append([solved + int(mastery.get(q["competence"], 0)) + rng.randf() * 25.0, q])
	scored.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for s in scored.slice(0, count):
		out.append(s[1])
	return out


func setup(bank_data: Dictionary, level: String, rng: RandomNumberGenerator = null, count := SERIES) -> void:
	bank = bank_data
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	questions = pick(bank.get("questions", []), level, GameState.mastery, rng, count, bank.get("id", ""))
	for q in questions:
		recent.append(q["id"])
	recent = recent.slice(-12)
	var color := Color(bank["couleur"]) if bank.has("couleur") else DashboardData.color_for(bank.get("discipline", ""))
	_column = UiKit.centered_card(self, Color(0.05, 0.08, 0.15, 0.8), 940)
	var title := UiKit.label("%s · %s" % [bank.get("gardien", "Gardien"), bank.get("discipline", "")], 26, color.darkened(0.25))
	_column.add_child(title)
	_progress = UiKit.label("", 18, UiKit.MUTED)
	_column.add_child(_progress)
	# La question, avec son image à gauche quand elle en a une.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(230, 170)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.visible = false
	head.add_child(_picture)
	_question = UiKit.label("", 28, UiKit.INK)
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_question)
	_column.add_child(head)
	_order_row = HFlowContainer.new()
	_order_row.add_theme_constant_override("h_separation", 10)
	_order_row.add_theme_constant_override("v_separation", 8)
	_order_row.visible = false
	_column.add_child(_order_row)
	_choices = GridContainer.new()
	_choices.add_theme_constant_override("h_separation", 12)
	_choices.add_theme_constant_override("v_separation", 10)
	_column.add_child(_choices)
	_feedback = UiKit.label("", 21, UiKit.INK)
	_column.add_child(_feedback)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_hint = UiKit.button("Un indice ?", 200)
	_hint.pressed.connect(_on_hint)
	row.add_child(_hint)
	_listen = UiKit.button("Écouter", 160)
	_listen.pressed.connect(_on_listen)
	_listen.visible = false
	row.add_child(_listen)
	var later := UiKit.button("Plus tard", 170)
	later.pressed.connect(func(): closed.emit())
	row.add_child(later)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_validate = UiKit.button("Valider", 180)
	_validate.add_theme_stylebox_override("normal", UiKit._box(Color("2f6fb0"), 14))
	_validate.visible = false
	_validate.pressed.connect(validate)
	row.add_child(_validate)
	_next = UiKit.button("Question suivante", 260)
	_next.add_theme_stylebox_override("normal", UiKit._box(GOOD, 14))
	_next.visible = false
	_next.pressed.connect(_on_next)
	row.add_child(_next)
	_column.add_child(row)
	if questions.is_empty():
		_question.text = "Je n'ai pas encore de question pour toi. Reviens bientôt !"
		_hint.visible = false
		return
	_show_question()
	_feedback.text = bank.get("accueil", "")


func current() -> Dictionary:
	return questions[index] if index < questions.size() else {}


func _show_question() -> void:
	var q := current()
	hints_used = 0
	_failed = false
	_solved = false
	_started_ms = Time.get_ticks_msec()
	_progress.text = "Question %d sur %d" % [index + 1, questions.size()]
	_question.text = q.get("question", "")
	_feedback.text = ""
	_feedback.add_theme_color_override("font_color", UiKit.INK)
	_next.visible = false
	_hint.disabled = false
	_placed = []
	_selected = {}
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for child in _order_row.get_children():
		child.queue_free()
	var tex: Texture2D = load("res://assets/images/%s.svg" % q["image"]) if q.has("image") else null
	_picture.texture = tex
	_picture.visible = tex != null
	_listen.visible = can_listen(q)
	var kind := type_of(q)
	_order_row.visible = kind == "ordre"
	_validate.visible = kind == "plusieurs"
	_validate.disabled = false
	if kind == "ordre":
		_order_row.add_child(_order_hint())
	var choices: Array = (q.get("elements", []) if kind == "ordre" else q.get("choix", [])).duplicate()
	choices.shuffle()
	var longest := 0
	for c in choices:
		longest = maxi(longest, String(c).length())
	# Réponses courtes : deux colonnes ; longues : une seule, sur toute la largeur.
	# Avec une image, les boutons sont un peu plus bas pour que tout tienne à l'écran.
	_choices.columns = 2 if longest <= 22 else 1
	for c in choices:
		var b := UiKit.button(String(c), 440 if _choices.columns == 2 else 900)
		b.custom_minimum_size.y = 52 if tex != null or choices.size() > 4 else 60
		b.add_theme_font_size_override("font_size", 24)
		match kind:
			"ordre":
				b.pressed.connect(place.bind(String(c), b))
			"plusieurs":
				b.toggle_mode = true
				b.add_theme_stylebox_override("pressed", UiKit._box(Color("2f6fb0"), 14))
				b.add_theme_stylebox_override("hover_pressed", UiKit._box(Color("2f6fb0"), 14))
				b.toggled.connect(_on_toggled.bind(String(c)))
			_:
				b.pressed.connect(choose.bind(String(c), b))
		_choices.add_child(b)
	if kind == "plusieurs":
		_feedback.text = "Il y a plusieurs bonnes réponses : touche-les toutes, puis « Valider »."
	elif kind == "ordre":
		_feedback.text = "Touche les réponses dans le bon ordre."


func _order_hint() -> Label:
	var l := UiKit.label("Ton ordre :", 20, UiKit.MUTED, false)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## L'enfant choisit une réponse (aussi utilisé par les tests).
func choose(answer: String, button: Button = null) -> bool:
	var q := current()
	if q.is_empty() or _solved:
		return false
	if type_of(q) != "choix":
		return false
	if answer == q.get("reponse", ""):
		_mark(answer, GOOD)
		_succeed(button)
		return true
	# Erreur : on barre la réponse et on aide.
	_mark(answer, BAD)
	_fail(button, "")
	return false


## Mode « ordre » : l'enfant touche l'élément suivant (aussi utilisé par les tests).
func place(item: String, button: Button = null) -> bool:
	var q := current()
	if q.is_empty() or _solved or type_of(q) != "ordre":
		return false
	var items: Array = q.get("elements", [])
	if _placed.size() >= items.size() or item != String(items[_placed.size()]):
		_fail(button, "Ce n'est pas le suivant. ")
		return false
	_placed.append(item)
	var chip := UiKit.label("%d. %s" % [_placed.size(), item], 21, Color.WHITE, false)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit._box(GOOD, 10))
	box.add_child(chip)
	_order_row.add_child(box)
	for b in _choices.get_children():
		if b.text == item:
			b.disabled = true
			b.add_theme_stylebox_override("disabled", UiKit._box(GOOD.lightened(0.45), 14))
	if _placed.size() == items.size():
		_succeed(button)
	else:
		Sons.play("clic")
	return true


## Mode « plusieurs » : coche ou décoche une réponse (aussi utilisé par les tests).
func toggle(answer: String) -> void:
	for b in _choices.get_children():
		if b.text == answer and not b.disabled:
			b.button_pressed = not b.button_pressed   # appelle _on_toggled


func _on_toggled(on: bool, answer: String) -> void:
	if on:
		_selected[answer] = true
	else:
		_selected.erase(answer)


## Mode « plusieurs » : vérifie les réponses cochées.
func validate() -> bool:
	var q := current()
	if q.is_empty() or _solved or type_of(q) != "plusieurs":
		return false
	var good: Array = q.get("reponses", [])
	var wrong: Array = _selected.keys().filter(func(a): return not good.has(a))
	var missing: Array = good.filter(func(a): return not _selected.has(a))
	if wrong.is_empty() and missing.is_empty():
		for a in good:
			_mark(a, GOOD)
		_validate.disabled = true
		_succeed(_validate)
		return true
	# Les mauvaises réponses cochées sont barrées ; les bonnes restent cochées.
	for a in wrong:
		_selected.erase(a)
		_mark(a, BAD)
	var why := ""
	if not wrong.is_empty():
		why = "Une réponse cochée n'est pas bonne. " if wrong.size() == 1 else "%d réponses cochées ne sont pas bonnes. " % wrong.size()
	if not missing.is_empty():
		why += "Il manque une bonne réponse. " if missing.size() == 1 else "Il manque %d bonnes réponses. " % missing.size()
	_fail(_validate, why)
	return false


## Joue la bonne réponse de la question affichée, quel que soit son mode (tests, captures).
func solve_current() -> bool:
	var q := current()
	match type_of(q):
		"ordre":
			for e in q.get("elements", []).slice(_placed.size()):
				place(String(e))
		"plusieurs":
			for a in _selected.keys():
				if not q.get("reponses", []).has(a):
					toggle(a)
			for a in q.get("reponses", []):
				if not _selected.has(a):
					toggle(a)
			validate()
		_:
			choose(String(q.get("reponse", "")))
	return _solved


## Fait une erreur sur la question affichée (tests, captures).
func answer_wrong() -> bool:
	var q := current()
	match type_of(q):
		"ordre":
			var items: Array = q.get("elements", [])
			return place(String(items[items.size() - 1]))
		"plusieurs":
			toggle(String(q.get("choix", []).filter(func(c): return not q.get("reponses", []).has(c))[0]))
			return validate()
		_:
			return choose(String(q.get("choix", []).filter(func(c): return c != q.get("reponse", ""))[0]))


func _succeed(button: Button) -> void:
	var q := current()
	var duration := (Time.get_ticks_msec() - _started_ms) / 1000.0
	_solved = true
	GameState.mark_question_solved(key(bank.get("id", ""), q))
	if not _failed:
		stars += 1
		GameState.record_attempt(q["competence"], true, hints_used, duration)
	Sons.play("bonne")
	if button:
		Effects.spawn(self, button.global_position + button.size / 2.0 - global_position, "sparkle", 16)
	_feedback.add_theme_color_override("font_color", GOOD.darkened(0.2))
	_feedback.text = "Bravo ! " + String(q.get("explication", ""))
	for b in _choices.get_children():
		b.disabled = true
	_hint.disabled = true
	_validate.visible = false
	_next.text = "Question suivante" if index + 1 < questions.size() else "Terminer"
	_next.visible = true


## Une erreur : enregistrée une seule fois par question, puis un indice.
func _fail(button: Button, why: String) -> void:
	var q := current()
	if not _failed:
		_failed = true
		GameState.record_attempt(q["competence"], false, hints_used, (Time.get_ticks_msec() - _started_ms) / 1000.0)
	Sons.play("erreur")
	if button:
		_shake(button)
	_feedback.add_theme_color_override("font_color", BAD.darkened(0.2))
	_feedback.text = "Pas encore ! " + why + "Indice : " + String(q.get("indice", "relis bien la question."))


func _mark(answer: String, color: Color) -> void:
	for b in _choices.get_children():
		if b.text == answer:
			b.add_theme_stylebox_override("normal", UiKit._box(color, 14))
			b.add_theme_stylebox_override("disabled", UiKit._box(color, 14))
			b.add_theme_stylebox_override("pressed", UiKit._box(color, 14))
			if color == BAD:
				b.set_pressed_no_signal(false)
				b.disabled = true


func _on_hint() -> void:
	hints_used += 1
	_feedback.add_theme_color_override("font_color", UiKit.INK)
	_feedback.text = "Indice : " + String(current().get("indice", ""))


## Entrée = « Question suivante », « Terminer », puis « Continuer » à la fin de la série.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not UiKit.is_enter(event, get_viewport()):
		return
	if _results != null:
		get_viewport().set_input_as_handled()
		_finish()
	elif _next != null and _next.visible:
		get_viewport().set_input_as_handled()
		_on_next()


func _on_next() -> void:
	if index >= questions.size():
		return
	index += 1
	if index >= questions.size():
		_show_results()
		return
	Sons.play("clic")
	_show_question()


## Fin de série : les étoiles gagnées apparaissent une à une.
func _show_results() -> void:
	for child in _column.get_children():
		if child != _column.get_child(0):
			child.visible = false
	_results = Control.new()
	_results.set_script(load("res://scripts/puzzles/quiz_stars.gd"))
	_results.custom_minimum_size = Vector2(0, 150)
	_results.earned = stars
	_results.total = questions.size()
	_column.add_child(_results)
	var text := "Série terminée ! "
	if stars == questions.size():
		text += "Tout juste du premier coup, bravo !"
	elif stars > 0:
		text += "Chaque bonne réponse du premier coup donne une étoile."
	else:
		text += "Tu as trouvé toutes les réponses. La prochaine fois, vise une étoile !"
	var line := UiKit.label(text, 22, UiKit.INK)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(line)
	if stars > 0:
		var reward := UiKit.label("+%d étincelle%s" % [stars, "s" if stars > 1 else ""], 26, Color("b8860b"))
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(reward)
	var go := UiKit.button("Continuer", 240)
	go.add_theme_stylebox_override("normal", UiKit._box(GOOD, 14))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_finish)
	_column.add_child(go)
	Sons.play("recompense" if stars == questions.size() else "bonne")


func _finish() -> void:
	if _finished_sent:
		return
	_finished_sent = true
	finished.emit(bank.get("id", ""))


func is_showing_results() -> bool:
	return _results != null


func _shake(control: Control) -> void:
	var x := control.position.x
	var tween := create_tween()
	for dx in [-10.0, 10.0, -6.0, 6.0, 0.0]:
		tween.tween_property(control, "position:x", x + dx, 0.05)


## « Écouter » n'apparaît que pour les questions qui ont un mot ou une phrase en anglais
## (champ « audio »), et seulement si l'appareil a une voix anglaise. Les questions en
## français ne sont jamais lues : les voix de synthèse des navigateurs sont peu agréables.
func can_listen(q: Dictionary) -> bool:
	var audio: Dictionary = q.get("audio", {})
	return String(audio.get("texte", "")) != "" and String(audio.get("langue", "")) == "en" and _voice_for("en") != ""


## Lit le mot ou la phrase en anglais avec la voix anglaise de l'appareil.
func _on_listen() -> void:
	var q := current()
	if not can_listen(q):
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(String(q["audio"]["texte"]), _voice_for("en"))


func _voice_for(language: String) -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices_for_language(language)
	return voices[0] if not voices.is_empty() else ""
