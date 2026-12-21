extends Control
## Boîte de dialogue en bas de l'écran (Plume, fiches culturelles).
## Les textes sont lus à voix haute quand la synthèse vocale est disponible ;
## dans le jeu final, ils seront enregistrés (voir le plan, §9).

signal finished

var _lines: PackedStringArray = []
var _index := 0
var _speaker: Label
var _text: Label
var _next: Button
var _voice := ""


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
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("fr")
		if not voices.is_empty():
			_voice = voices[0]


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
	if _voice != "":
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(_lines[_index], _voice)


func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		hide()
		if _voice != "":
			DisplayServer.tts_stop()
		finished.emit()
	else:
		_show_current()
