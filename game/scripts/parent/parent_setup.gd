extends Control
## Premier lancement : le parent crée son code, choisit le niveau de l'enfant,
## le mode de lancement et les limites de temps (voir le plan, §7).
## En mode réglages (edit_mode, depuis l'espace parents), le code peut rester vide
## pour garder l'actuel, et on peut supprimer le profil de l'enfant s'il y en a d'autres.
## En mode nouvel enfant (new_child), pas de code : on crée le profil d'un autre enfant.

signal done
signal cancelled
signal removed   ## le profil de l'enfant a été supprimé

var edit_mode := false   ## à fixer avant d'ajouter le nœud à l'arbre
var new_child := false   ## idem
var _confirm_remove := false

const LEVELS := [
	["Cycle 2", ["CP", "CE1", "CE2"]],
	["Cycle 3", ["CM1", "CM2", "6e"]],
]

var _code: LineEdit
var _code2: LineEdit
var _name: LineEdit
var _level: OptionButton
var _alone: CheckButton
var _daily: SpinBox
var _weekly: SpinBox
var _error: Label


func _ready() -> void:
	var column := UiKit.centered_card(self, UiKit.NIGHT, 820, true)
	var title := "Cette étape est réservée à un adulte."
	if edit_mode:
		title = "Réglages de %s" % GameState.child_name
	elif new_child:
		title = "Ajouter un enfant"
	column.add_child(UiKit.label(title, 30, UiKit.NIGHT))

	_code = _line("Nouveau code parent (vide = garder l'actuel)" if edit_mode else "Créer le code parent (6 chiffres)", true)
	_code2 = _line("Confirmer le nouveau code" if edit_mode else "Confirmer le code parent", true)
	column.add_child(_code)
	column.add_child(_code2)
	_code.visible = not new_child
	_code2.visible = not new_child

	_name = _line("Prénom ou pseudo de l'enfant", false)
	_name.text = "" if new_child else GameState.child_name
	column.add_child(_name)
	# Clavier du téléphone (version web) ; le code passe tout seul au champ suivant
	# (le pavé numérique de l'iPhone n'a pas de touche Entrée).
	WebKeyboard.watch(_code, "digits", "next")
	WebKeyboard.watch(_code2, "digits")
	WebKeyboard.watch(_name, "text")
	_code.text_changed.connect(func(t: String):
		if t.length() == ParentCode.LENGTH:
			_code2.grab_focus())
	_code.text_submitted.connect(func(_t): _code2.grab_focus())
	_code2.text_changed.connect(func(t: String):
		if t.length() == ParentCode.LENGTH:
			_code2.release_focus())
	_code2.text_submitted.connect(func(_t): _code2.release_focus())
	_name.text_submitted.connect(func(_t): _name.release_focus())

	var level_row := HBoxContainer.new()
	var level_label := UiKit.label("Niveau scolaire", 24, UiKit.INK, false)
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_child(level_label)
	_level = OptionButton.new()
	_level.custom_minimum_size = Vector2(260, 64)
	for group in LEVELS:
		_level.add_separator(group[0])
		for lv in group[1]:
			_level.add_item(lv)
			_level.set_item_metadata(_level.item_count - 1, lv)
			if lv == ("CM1" if new_child else GameState.level):
				_level.select(_level.item_count - 1)
	level_row.add_child(_level)
	column.add_child(level_row)

	_alone = CheckButton.new()
	_alone.text = "L'enfant peut lancer le jeu seul (sans code)"
	_alone.button_pressed = new_child or GameState.launch_mode == "libre"
	column.add_child(_alone)

	_daily = _spin(column, "Temps maximum par jour (min, 0 = sans limite)", 45 if new_child else GameState.daily_minutes, 120)
	_weekly = _spin(column, "Temps maximum par semaine (min, 0 = sans limite)", 240 if new_child else GameState.weekly_minutes, 840)

	_error = UiKit.label("", 20, Color("a52a1f"))
	column.add_child(_error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var go := UiKit.button("Enregistrer" if edit_mode else "Commencer l'aventure", 360)
	go.pressed.connect(_submit)
	row.add_child(go)
	if edit_mode or new_child:
		var cancel := UiKit.button("Annuler", 200)
		cancel.pressed.connect(func(): cancelled.emit())
		row.add_child(cancel)
	column.add_child(row)
	if edit_mode and GameState.children().size() > 1:
		var remove := UiKit.button("Supprimer le profil de %s" % GameState.child_name, 360)
		remove.name = "supprimer"
		remove.add_theme_stylebox_override("normal", UiKit._box(Color("a52a1f"), 14))
		remove.pressed.connect(_on_remove.bind(remove))
		column.add_child(remove)


## Deux appuis : le premier demande confirmation (toute la progression est effacée).
func _on_remove(button: Button) -> void:
	if not _confirm_remove:
		_confirm_remove = true
		button.text = "Confirmer : effacer toute la partie de %s" % GameState.child_name
		_error.text = "Attention : la progression de %s sera effacée pour toujours." % GameState.child_name
		return
	if GameState.remove_child_profile(GameState.current_child):
		removed.emit()


func _line(placeholder: String, secret: bool) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.secret = secret
	e.custom_minimum_size = Vector2(0, 60)
	if secret:
		e.max_length = ParentCode.LENGTH
		e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	return e


func _spin(column: VBoxContainer, text: String, value: int, max_value: int) -> SpinBox:
	var row := HBoxContainer.new()
	var l := UiKit.label(text, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var s := SpinBox.new()
	s.min_value = 0
	s.max_value = max_value
	s.step = 5
	s.value = value
	s.custom_minimum_size = Vector2(120, 60)
	if DisplayServer.is_touchscreen_available():
		s.get_line_edit().editable = false   # on règle avec – et +, sans clavier
	# Les petites flèches du SpinBox sont remplacées par les boutons – et +.
	var none := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	for icon in ["updown", "up", "down", "up_hover", "down_hover", "up_pressed", "down_pressed", "up_disabled", "down_disabled"]:
		s.add_theme_icon_override(icon, none)
	s.add_theme_constant_override("buttons_width", 0)
	s.add_theme_constant_override("field_and_buttons_separation", 0)
	s.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Gros boutons – et + (les petites flèches du SpinBox sont difficiles à toucher).
	for direction in [-1, 1]:
		var b := UiKit.button("–" if direction < 0 else "+", 64)
		b.pressed.connect(func(): s.value += direction * s.step)
		row.add_child(b)
		if direction < 0:
			row.add_child(s)
	column.add_child(row)
	return s


func _submit() -> void:
	if new_child:
		if _name.text.strip_edges() == "":
			_error.text = "Indiquez le prénom ou le pseudo de l'enfant."
			return
		GameState.add_child_profile(_name.text.strip_edges())
	elif _code.text != _code2.text:
		_error.text = "Les deux codes ne sont pas identiques."
		return
	elif not (edit_mode and _code.text == ""):
		var problem := GameState.set_parent_code(_code.text)
		if problem != "":
			_error.text = problem
			return
	GameState.child_name = _name.text.strip_edges() if _name.text.strip_edges() != "" else "Héros"
	GameState.level = _level.get_item_metadata(_level.selected)
	GameState.launch_mode = "libre" if _alone.button_pressed else "code"
	GameState.daily_minutes = int(_daily.value)
	GameState.weekly_minutes = int(_weekly.value)
	GameState.save_game()
	done.emit()
