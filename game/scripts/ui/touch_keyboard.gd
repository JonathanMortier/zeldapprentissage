class_name TouchKeyboard
extends VBoxContainer
## Clavier dessiné par le jeu, pour les écrans tactiles.
## Dans un navigateur de téléphone (surtout sur iPhone), le clavier du système
## ne s'ouvre pas toujours pour un jeu : ce clavier-ci marche partout.
## Il se place sous le champ touché : pavé numérique (code parent) ou lettres (prénom).

signal confirmed(field: LineEdit)

const LETTERS := ["azertyuiop", "qsdfghjklm", "wxcvbnéèç"]

static var force := false   ## pour les tests et les captures : afficher même sans écran tactile

var target: LineEdit
var sticky := false   ## reste affiché quand le champ perd le focus (écran du code parent)
var _mode := ""


## Vrai si l'appareil a un écran tactile (téléphone, tablette, navigateur mobile).
static func needed() -> bool:
	return force or DisplayServer.is_touchscreen_available()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	visible = false


## Relie un champ au clavier. mode : "digits" ou "letters".
func watch(field: LineEdit, mode: String) -> void:
	if not needed():
		return
	field.virtual_keyboard_enabled = false   # pas de double clavier
	field.focus_entered.connect(func(): open_for(field, mode))
	field.focus_exited.connect(func():
		if target == field and not sticky:
			visible = false
			target = null)


func open_for(field: LineEdit, mode: String) -> void:
	target = field
	field.caret_column = field.text.length()   # « effacer » enlève la dernière lettre
	# Le clavier se range juste sous le champ.
	var parent := field.get_parent()
	if get_parent() != parent:
		if get_parent():
			get_parent().remove_child(self)
		parent.add_child(self)
	# Si le clavier est au-dessus du champ, l'enlever décale le champ d'un rang.
	var i := field.get_index()
	parent.move_child(self, i if get_index() < i else i + 1)
	if mode != _mode:
		_build(mode)
	visible = true
	_scroll_into_view.call_deferred()


func close() -> void:
	visible = false
	if target and is_instance_valid(target):
		target.release_focus()
	target = null


func _scroll_into_view() -> void:
	# On attend que le clavier (re)construit ait sa taille, puis on montre
	# le clavier ET le champ au-dessus, pour voir ce qu'on écrit.
	await get_tree().process_frame
	await get_tree().process_frame
	var node := get_parent()
	while node and not node is ScrollContainer:
		node = node.get_parent()
	if node and target and is_instance_valid(target):
		node.ensure_control_visible(self)
		node.ensure_control_visible(target)


func _build(mode: String) -> void:
	_mode = mode
	for child in get_children():
		child.queue_free()
	if mode == "digits":
		for row in [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["effacer", "0", "OK"]]:
			_row(row, 120)
	else:
		for letters in LETTERS:
			var keys: Array = []
			for ch in letters:
				keys.append(ch)
			if letters == LETTERS[2]:
				keys.append("effacer")
			_row(keys, 64)
		_row(["-", "espace", "'", "OK"], 64)


func _row(keys: Array, width: int) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for key in keys:
		var b := Button.new()
		b.text = key
		b.focus_mode = Control.FOCUS_NONE   # le champ garde le focus
		b.custom_minimum_size = Vector2(width * (3 if key == "espace" else (2 if key == "effacer" and width < 100 else 1)), 58)
		b.add_theme_font_size_override("font_size", 26)
		if key in ["OK", "effacer"]:
			b.add_theme_stylebox_override("normal", UiKit._box(UiKit.GOLD.darkened(0.1), 12))
			b.add_theme_color_override("font_color", UiKit.INK)
		b.pressed.connect(press.bind(key))
		row.add_child(b)
	add_child(row)


## Appui sur une touche (aussi utilisé par les tests).
func press(key: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	match key:
		"effacer":
			var col := target.caret_column
			if col > 0:
				target.text = target.text.substr(0, col - 1) + target.text.substr(col)
				target.caret_column = col - 1
		"OK":
			var field := target
			confirmed.emit(field)
			field.text_submitted.emit(field.text)
			return   # le champ suivant a pu prendre la main : rien d'autre à faire
		_:
			var ch := " " if key == "espace" else key
			if target.max_length > 0 and target.text.length() >= target.max_length:
				return
			# Majuscule automatique en début de prénom (et après un espace ou un tiret).
			var before := target.text.substr(0, target.caret_column)
			if _mode == "letters" and (before == "" or before.ends_with(" ") or before.ends_with("-")):
				ch = ch.to_upper()
			target.insert_text_at_caret(ch)
	target.text_changed.emit(target.text)
