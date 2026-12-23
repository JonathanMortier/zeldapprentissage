extends Control
## Boîte de dialogue en bas de l'écran (Plume, fiches culturelles).
## Les textes ne sont pas lus à voix haute (seul le bouton « Écouter » des questions
## d'anglais utilise la voix de l'appareil).

signal finished

var _lines: PackedStringArray = []
var _index := 0
var _speaker: Label
var _text: Label
var _next: Button


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	anchor_top = 1.0
	offset_top = -230
	offset_left = 24
	offset_right = -24
	offset_bottom = -20
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_speaker = UiKit.label("Plume", 22, Color("8a5a00"))
	column.add_child(_speaker)
	_text = UiKit.label("", 26)
	column.add_child(_text)
	_next = UiKit.button("Suivant", 170)
	_next.size_flags_vertical = Control.SIZE_SHRINK_END
	_next.pressed.connect(_advance)
	row.add_child(_next)
	hide()


func show_lines(lines: PackedStringArray, speaker := "Plume") -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_index = 0
	_speaker.text = speaker
	show()
	_show_current()


func is_open() -> bool:
	return visible


func _show_current() -> void:
	_text.text = _lines[_index]
	_next.text = "Suivant" if _index < _lines.size() - 1 else "D'accord"


## Entrée = « Suivant » (ou « D'accord »).
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and UiKit.is_enter(event, get_viewport()):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		hide()
		finished.emit()
	else:
		_show_current()
