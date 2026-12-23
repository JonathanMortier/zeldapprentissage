extends Control
## Bandeau en haut de l'écran : pages retrouvées, objectif du moment, étincelles,
## sablier du temps restant, îles (dès qu'une île est terminée), mini-jeux, bouton du son et bouton vers l'espace parents.
## Les textes ne sont mis à jour que lorsqu'ils changent (léger pour les téléphones).

signal parent_requested
signal games_requested
signal travel_requested

const Effects := preload("res://scripts/world/effects.gd")
const REFRESH := 0.25   ## secondes entre deux mises à jour du sablier

var _pages: Label
var _objective: Label
var _sparks: Label
var _spark_icon: Control
var _time: Label
var _sound: Button
var _travel: Button
var _since := REFRESH
var _shown := {}        ## dernière valeur affichée de chaque texte


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 100
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = 12
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 0)
	row.add_child(left)
	_pages = _outlined(24, Color.WHITE)
	left.add_child(_pages)
	_objective = _outlined(19, Color("fff3b0"))
	left.add_child(_objective)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_spark_icon = Control.new()
	_spark_icon.custom_minimum_size = Vector2(30, 34)
	_spark_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spark_icon.draw.connect(func():
		_spark_icon.draw_colored_polygon(Effects.star(Vector2(15, 18), 15, 5.5, 4), Color("f2c75c"))
		_spark_icon.draw_colored_polygon(Effects.star(Vector2(15, 18), 7, 2.5, 4), Color("fff8d6")))
	row.add_child(_spark_icon)
	_sparks = _outlined(24, Color.WHITE)
	_sparks.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_sparks)
	_time = _outlined(22, Color.WHITE)
	_time.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_time)
	_travel = UiKit.button("Îles", 110)
	_travel.add_theme_font_size_override("font_size", 20)
	_travel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_travel.tooltip_text = "Retourner sur une île déjà visitée"
	_travel.pressed.connect(func(): travel_requested.emit())
	row.add_child(_travel)
	update_travel()
	var games := UiKit.button("Mini-jeux", 150)
	games.add_theme_font_size_override("font_size", 20)
	games.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	games.pressed.connect(func(): games_requested.emit())
	row.add_child(games)
	_sound = UiKit.button("", 64)
	_sound.custom_minimum_size = Vector2(64, 64)
	_sound.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sound.tooltip_text = "Couper ou remettre le son"
	_sound.pressed.connect(func():
		Sons.set_muted(not Sons.is_muted())
		_sound.queue_redraw())
	_sound.draw.connect(_draw_speaker)
	row.add_child(_sound)
	var parent := UiKit.button("Espace parents", 200)
	parent.add_theme_font_size_override("font_size", 20)
	parent.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.pressed.connect(func(): parent_requested.emit())
	row.add_child(parent)
	refresh()


func _outlined(font_size: int, color: Color) -> Label:
	var l := UiKit.label("", font_size, color, false)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	return l


## Le bouton « Îles » n'apparaît que s'il y a une autre île où aller.
func update_travel() -> void:
	_travel.visible = GameState.open_worlds().size() > 1


func set_objective(text: String) -> void:
	_set_text(_objective, "objective", text)


## Petit rebond du compteur d'étincelles quand on en gagne.
func bump_sparks() -> void:
	refresh()
	_sparks.pivot_offset = _sparks.size / 2.0
	var tween := create_tween()
	tween.tween_property(_sparks, "scale", Vector2(1.4, 1.4), 0.1)
	tween.tween_property(_sparks, "scale", Vector2.ONE, 0.2)


func _process(delta: float) -> void:
	_since += delta
	if _since >= REFRESH:
		_since = 0.0
		refresh()


func refresh() -> void:
	_set_text(_pages, "pages", "Pages du Grand Livre : %d" % GameState.pages.size())
	_set_text(_sparks, "sparks", str(GameState.sparks()))
	var left := GameState.remaining_play_seconds()
	var text := "" if left < 0 else "Sablier : %d min" % ceili(left / 60.0)
	if _set_text(_time, "time", text):
		# Le sablier reste discret, puis s'affiche en grand les 5 dernières minutes.
		_time.add_theme_font_size_override("font_size", 30 if left >= 0 and left <= 300 else 20)


func _set_text(label: Label, key: String, text: String) -> bool:
	if _shown.get(key) == text:
		return false
	_shown[key] = text
	label.text = text
	return true


func _draw_speaker() -> void:
	var c := Vector2(32, 32)
	var white := Color.WHITE
	_sound.draw_rect(Rect2(c + Vector2(-16, -6), Vector2(8, 12)), white)
	_sound.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -6), c + Vector2(2, -14), c + Vector2(2, 14), c + Vector2(-8, 6)]), white)
	if Sons.is_muted():
		_sound.draw_line(c + Vector2(7, -7), c + Vector2(17, 7), white, 3.0)
		_sound.draw_line(c + Vector2(17, -7), c + Vector2(7, 7), white, 3.0)
	else:
		_sound.draw_arc(c + Vector2(2, 0), 8, -0.9, 0.9, 8, white, 3.0)
		_sound.draw_arc(c + Vector2(2, 0), 15, -0.9, 0.9, 10, white, 3.0)
