extends Control
## Série de questions d'un gardien du savoir (toutes matières).
## Les questions viennent de content/questions/<matière>.json : un enseignant peut
## en ajouter sans programmer. Le jeu choisit celles du niveau de l'enfant, en
## commençant par les compétences les moins maîtrisées.
## Une erreur ne fait jamais perdre : la réponse est barrée, un indice s'affiche,
## et l'enfant réessaie. Chaque bonne réponse du premier coup vaut une étoile,
## et chaque étoile une étincelle.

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
	_question = UiKit.label("", 28, UiKit.INK)
	_column.add_child(_question)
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
	if _voice_for("fr") != "":
		var listen := UiKit.button("Écouter", 160)
		listen.pressed.connect(_on_listen)
		row.add_child(listen)
	var later := UiKit.button("Plus tard", 170)
	later.pressed.connect(func(): closed.emit())
	row.add_child(later)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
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
	for child in _choices.get_children():
		child.queue_free()
	var choices: Array = q.get("choix", []).duplicate()
	choices.shuffle()
	var longest := 0
	for c in choices:
		longest = maxi(longest, String(c).length())
	# Réponses courtes : deux colonnes ; longues : une seule, sur toute la largeur.
	_choices.columns = 2 if longest <= 22 else 1
	for c in choices:
		var b := UiKit.button(String(c), 440 if _choices.columns == 2 else 900)
		b.custom_minimum_size.y = 60
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(choose.bind(String(c), b))
		_choices.add_child(b)


## L'enfant choisit une réponse (aussi utilisé par les tests).
func choose(answer: String, button: Button = null) -> bool:
	var q := current()
	if q.is_empty() or _solved:
		return false
	var duration := (Time.get_ticks_msec() - _started_ms) / 1000.0
	if answer == q.get("reponse", ""):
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
		_mark(answer, GOOD)
		for b in _choices.get_children():
			b.disabled = true
		_hint.disabled = true
		_next.text = "Question suivante" if index + 1 < questions.size() else "Terminer"
		_next.visible = true
		return true
	# Erreur : on l'enregistre une fois, on barre la réponse et on aide.
	if not _failed:
		_failed = true
		GameState.record_attempt(q["competence"], false, hints_used, duration)
	_mark(answer, BAD)
	Sons.play("erreur")
	if button:
		_shake(button)
	_feedback.add_theme_color_override("font_color", BAD.darkened(0.2))
	_feedback.text = "Pas encore ! Indice : " + String(q.get("indice", "relis bien la question."))
	return false


func _mark(answer: String, color: Color) -> void:
	for b in _choices.get_children():
		if b.text == answer:
			b.add_theme_stylebox_override("normal", UiKit._box(color, 14))
			b.add_theme_stylebox_override("disabled", UiKit._box(color, 14))
			if color == BAD:
				b.disabled = true


func _on_hint() -> void:
	hints_used += 1
	_feedback.add_theme_color_override("font_color", UiKit.INK)
	_feedback.text = "Indice : " + String(current().get("indice", ""))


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
	finished.emit(bank.get("id", ""))


func is_showing_results() -> bool:
	return _results != null


func _shake(control: Control) -> void:
	var x := control.position.x
	var tween := create_tween()
	for dx in [-10.0, 10.0, -6.0, 6.0, 0.0]:
		tween.tween_property(control, "position:x", x + dx, 0.05)


## Lit la question à voix haute (ou le mot anglais, avec une voix anglaise si l'appareil en a une).
func _on_listen() -> void:
	var q := current()
	var audio: Dictionary = q.get("audio", {})
	var text: String = audio.get("texte", q.get("question", ""))
	var voice := _voice_for(audio.get("langue", "fr"))
	if voice == "":
		voice = _voice_for("fr")
		text = q.get("question", "")
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, voice)


func _voice_for(language: String) -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices_for_language(language)
	return voices[0] if not voices.is_empty() else ""
