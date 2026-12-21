extends Control
## Demande du code parent (avec protection contre les essais répétés).

signal accepted
signal cancelled

var _code: LineEdit
var _error: Label
var keyboard := TouchKeyboard.new()   ## clavier du jeu (écrans tactiles)


func setup(reason: String, can_cancel := true) -> void:
	var column := UiKit.centered_card(self, Color(0.05, 0.08, 0.15, 0.85), 640)
	column.add_child(UiKit.label("Réservé aux adultes", 34, UiKit.NIGHT))
	column.add_child(UiKit.label(reason, 22, UiKit.MUTED))
	_code = LineEdit.new()
	_code.secret = true
	_code.max_length = ParentCode.LENGTH
	_code.placeholder_text = "Code parent (6 chiffres)"
	_code.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_code.custom_minimum_size = Vector2(0, 64)
	_code.text_submitted.connect(func(_t): _submit())
	column.add_child(_code)
	keyboard.watch(_code, "digits")
	if TouchKeyboard.needed():
		keyboard.sticky = true
		keyboard.open_for(_code, "digits")   # pavé visible tout de suite
	_error = UiKit.label("", 20, Color("a52a1f"))
	column.add_child(_error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var ok := UiKit.button("Valider", 200)
	ok.pressed.connect(_submit)
	row.add_child(ok)
	if can_cancel:
		var back := UiKit.button("Retour", 160)
		back.pressed.connect(func(): cancelled.emit())
		row.add_child(back)
	column.add_child(row)


func _submit() -> void:
	var wait := GameState.parent_lock_remaining()
	if wait > 0:
		_error.text = "Trop d'essais. Réessayez dans %d s." % wait
		return
	if GameState.check_parent_code(_code.text):
		accepted.emit()
	else:
		_code.clear()
		wait = GameState.parent_lock_remaining()
		_error.text = "Code incorrect." if wait == 0 else "Trop d'essais. Réessayez dans %d s." % wait
