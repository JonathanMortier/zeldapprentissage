extends Control
## Bandeau en haut de l'écran : pages retrouvées, sablier du temps restant,
## bouton vers l'espace parents.

signal parent_requested

var _pages: Label
var _time: Label


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 88
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = 12
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_pages = UiKit.label("", 24, Color.WHITE, false)
	_pages.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_pages.add_theme_constant_override("outline_size", 6)
	row.add_child(_pages)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_time = UiKit.label("", 22, Color.WHITE, false)
	_time.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_time.add_theme_constant_override("outline_size", 6)
	row.add_child(_time)
	var parent := UiKit.button("Espace parents", 200)
	parent.add_theme_font_size_override("font_size", 20)
	parent.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.pressed.connect(func(): parent_requested.emit())
	row.add_child(parent)


func _process(_delta: float) -> void:
	_pages.text = "Pages du Grand Livre : %d" % GameState.pages.size()
	var left := GameState.remaining_play_seconds()
	if left < 0:
		_time.text = ""
	else:
		# Le sablier reste discret, puis s'affiche en grand les 5 dernières minutes.
		_time.text = "Sablier : %d min" % ceili(left / 60.0)
		_time.add_theme_font_size_override("font_size", 30 if left <= 300 else 20)
