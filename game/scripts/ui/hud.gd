extends Control
## Le haut de l'écran quand on se balade, en « pastilles » lisibles sur le décor :
## - à gauche, la carte de l'enfant : initiale, prénom, niveau, pages du Grand Livre,
##   étincelles et le sablier (un rond qui se vide, avec les minutes restantes) ;
## - au centre, l'objectif du moment et un cristal par gardien, qui se remplit avec
##   les questions réussies ;
## - à droite, des boutons ronds avec leur nom : Îles (dès qu'une île est terminée),
##   Jeux, Son et Parents.
## Les textes ne sont mis à jour que lorsqu'ils changent (léger pour les téléphones).

signal parent_requested
signal games_requested
signal travel_requested

const Effects := preload("res://scripts/world/effects.gd")
const REFRESH := 0.25   ## secondes entre deux mises à jour du sablier
const INK := Color("1b2540")
const BUTTON := Color("1f2c52")
const SHADOW := Color(0.06, 0.12, 0.24, 0.3)

var _name: Label
var _level: Label
var _initial: Label
var _pages: Label
var _objective: Label
var _sparks: Label
var _spark_icon: Control
var _time: Label          ## minutes restantes (dans le sablier)
var _hourglass: Control
var _crystals_view: Control
var _crystals: Array = []   ## [{id, couleur, part}] : un cristal par gardien
var _ratio := 1.0           ## part du temps de jeu qui reste aujourd'hui
var _left := -1             ## secondes de jeu qui restent (-1 : pas de limite)
var _sound: Button
var _travel: Button
var _travel_box: Control
var _since := REFRESH
var _shown := {}        ## dernière valeur affichée de chaque texte


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 110
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -18
	row.offset_top = 14
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(_player_card())
	row.add_child(_spacer())
	row.add_child(_objective_pill())
	row.add_child(_spacer())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(buttons)
	_travel_box = _round("Îles", "iles", BUTTON, _draw_map, func(): travel_requested.emit())
	_travel = _travel_box.get_child(0)
	_travel.tooltip_text = "Retourner sur une île déjà visitée"
	buttons.add_child(_travel_box)
	buttons.add_child(_round("Jeux", "jeux", BUTTON, _draw_games, func(): games_requested.emit()))
	var sound_box := _round("Son", "son", BUTTON, _draw_speaker, _toggle_sound)
	_sound = sound_box.get_child(0)
	_sound.tooltip_text = "Couper ou remettre le son"
	buttons.add_child(sound_box)
	var parent_box := _round("Parents", "parents", Color("59647e"), _draw_lock, func(): parent_requested.emit())
	parent_box.get_child(0).tooltip_text = "Espace parents"
	buttons.add_child(parent_box)
	update_travel()
	refresh()


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _card(color: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var box := UiKit._box(color, radius)
	box.content_margin_left = 8
	box.content_margin_right = 16
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	box.shadow_color = SHADOW
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", box)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## La carte de l'enfant.
func _player_card() -> Control:
	var card := _card(UiKit.PAPER, 22)
	card.tooltip_text = "Pages du Grand Livre, étincelles et temps de jeu qui reste"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	_initial = UiKit.label("", 24, Color.WHITE, false)
	_initial.custom_minimum_size = Vector2(50, 50)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var round := UiKit._box(Color("2f6fb0"), 25)
	round.set_content_margin_all(0)
	_initial.add_theme_stylebox_override("normal", round)
	row.add_child(_initial)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(names)
	_name = UiKit.label("", 19, INK, false)
	names.add_child(_name)
	_level = UiKit.label("", 14, Color("59647e"), false)
	names.add_child(_level)
	var bar := ColorRect.new()
	bar.color = Color("e2dac7")
	bar.custom_minimum_size = Vector2(2, 38)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var book := Control.new()
	book.custom_minimum_size = Vector2(26, 26)
	book.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	book.draw.connect(func(): _draw_book(book))
	row.add_child(book)
	_pages = UiKit.label("", 20, INK, false)
	_pages.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_pages)
	_spark_icon = Control.new()
	_spark_icon.custom_minimum_size = Vector2(28, 30)
	_spark_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_spark_icon.draw.connect(func():
		_spark_icon.draw_colored_polygon(Effects.star(Vector2(14, 15), 14, 5, 4), Color("e2a400"))
		_spark_icon.draw_colored_polygon(Effects.star(Vector2(14, 15), 11, 4, 4), Color("f2c75c"))
		_spark_icon.draw_colored_polygon(Effects.star(Vector2(14, 15), 5, 2, 4), Color("fff8d6")))
	row.add_child(_spark_icon)
	_sparks = UiKit.label("", 20, INK, false)
	_sparks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_sparks)
	_hourglass = Control.new()
	_hourglass.custom_minimum_size = Vector2(44, 44)
	_hourglass.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hourglass.draw.connect(_draw_hourglass)
	row.add_child(_hourglass)
	_time = UiKit.label("", 14, INK, false)
	_time.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hourglass.add_child(_time)
	return card


## L'objectif et les cristaux des gardiens.
func _objective_pill() -> Control:
	var pill := _card(Color(0.06, 0.12, 0.24, 0.82), 22)
	var box: StyleBoxFlat = pill.get_theme_stylebox("panel")
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.shadow_size = 0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	pill.add_child(column)
	_objective = UiKit.label("", 18, Color.WHITE, false)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_objective)
	_crystals_view = Control.new()
	_crystals_view.custom_minimum_size = Vector2(0, 26)
	_crystals_view.draw.connect(_draw_crystals)
	column.add_child(_crystals_view)
	return pill


## Bouton rond avec son nom en dessous ; renvoie la colonne (le bouton est son 1er enfant).
func _round(text: String, id: String, color: Color, icon: Callable, action: Callable) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(60, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed"]:
		var c := color if state == "normal" else (color.lightened(0.15) if state == "hover" else color.darkened(0.2))
		var box := UiKit._box(c, 30, Color.WHITE)
		box.shadow_color = SHADOW
		box.shadow_size = 1
		box.shadow_offset = Vector2(0, 4)
		b.add_theme_stylebox_override(state, box)
	b.draw.connect(func(): icon.call(b))
	b.pressed.connect(action)
	column.add_child(b)
	var label := UiKit.label(text, 14, Color.WHITE, false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag := UiKit._box(Color(0.06, 0.12, 0.24, 0.72), 10)
	tag.content_margin_left = 8
	tag.content_margin_right = 8
	tag.content_margin_top = 0
	tag.content_margin_bottom = 1
	label.add_theme_stylebox_override("normal", tag)
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(label)
	return column


## Le bouton « Îles » n'apparaît que s'il y a une autre île où aller.
func update_travel() -> void:
	_travel_box.visible = GameState.open_worlds().size() > 1
	_travel.visible = _travel_box.visible


func set_objective(text: String) -> void:
	_set_text(_objective, "objective", text)


## Les cristaux des gardiens : [{id, couleur, part}] (part de 0 à 1 des questions réussies).
func set_crystals(list: Array) -> void:
	_crystals = list
	_crystals_view.custom_minimum_size.x = list.size() * 28
	_crystals_view.visible = not list.is_empty()
	_crystals_view.queue_redraw()


## Part des questions réussies chez un gardien, telle qu'affichée (tests).
func crystal_part(bank_id: String) -> float:
	for c in _crystals:
		if c["id"] == bank_id:
			return c["part"]
	return -1.0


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
	var child := GameState.child_name if GameState.child_name != "" else "Moi"
	_set_text(_name, "name", child)
	_set_text(_initial, "initial", child.left(1).to_upper())
	_set_text(_level, "level", GameState.level)
	var n := GameState.pages.size()
	_set_text(_pages, "pages", "%d page%s" % [n, "s" if n > 1 else ""])
	_set_text(_sparks, "sparks", str(GameState.sparks()))
	var left := GameState.remaining_play_seconds()
	_left = left
	_hourglass.visible = left >= 0
	if left >= 0:
		var limit := GameState.daily_minutes * 60 if GameState.daily_minutes > 0 else GameState.weekly_minutes * 60
		var ratio := clampf(float(left) / maxf(1.0, limit), 0.0, 1.0)
		if _set_text(_time, "time", str(ceili(left / 60.0))) or absf(ratio - _ratio) > 0.01:
			_ratio = ratio
			_hourglass.tooltip_text = "Encore %d min de jeu aujourd'hui" % ceili(left / 60.0)
			_hourglass.queue_redraw()


func _set_text(label: Label, key: String, text: String) -> bool:
	if _shown.get(key) == text:
		return false
	_shown[key] = text
	label.text = text
	return true


# ============================ Dessins ============================

func _draw_hourglass() -> void:
	var c := Vector2(22, 22)
	# Les 5 dernières minutes, le rond passe au rouge.
	var color := Color("d9534f") if _left >= 0 and _left <= 300 else Color("2e9e5b")
	_hourglass.draw_arc(c, 18, 0, TAU, 40, Color("e2dac7"), 6.0, true)
	if _ratio > 0.0:
		_hourglass.draw_arc(c, 18, -PI / 2, -PI / 2 + TAU * _ratio, 40, color, 6.0, true)


func _draw_crystals() -> void:
	for i in _crystals.size():
		var item: Dictionary = _crystals[i]
		var c := Vector2(14 + i * 28, 13)
		var color: Color = item["couleur"]
		var part: float = item["part"]
		var pts := PackedVector2Array([c + Vector2(0, -12), c + Vector2(9, -3), c + Vector2(0, 12), c + Vector2(-9, -3)])
		if part >= 1.0:
			_crystals_view.draw_circle(c, 13, Color(UiKit.GOLD, 0.35))
			_crystals_view.draw_colored_polygon(pts, UiKit.GOLD)
		elif part > 0.0:
			# Rempli depuis le bas, selon la part des questions réussies.
			var y := c.y + 12 - 24 * part
			var clip := Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2(c.x - 10, y), Vector2(c.x + 10, y), Vector2(c.x + 10, c.y + 13), Vector2(c.x - 10, c.y + 13)]))
			for poly in clip:
				_crystals_view.draw_colored_polygon(poly, color)
		pts.append(pts[0])
		_crystals_view.draw_polyline(pts, color.lightened(0.35) if part < 1.0 else Color.WHITE, 2.5, true)


func _toggle_sound() -> void:
	Sons.set_muted(not Sons.is_muted())
	_sound.queue_redraw()


func _draw_speaker(b: Button) -> void:
	var c := b.size / 2.0 + Vector2(-2, 0)
	var white := Color.WHITE
	b.draw_rect(Rect2(c + Vector2(-12, -5), Vector2(7, 10)), white)
	b.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -5), c + Vector2(3, -12), c + Vector2(3, 12), c + Vector2(-6, 5)]), white)
	if Sons.is_muted():
		b.draw_line(c + Vector2(7, -6), c + Vector2(16, 6), white, 3.0)
		b.draw_line(c + Vector2(16, -6), c + Vector2(7, 6), white, 3.0)
	else:
		b.draw_arc(c + Vector2(3, 0), 7, -0.9, 0.9, 8, white, 2.5)
		b.draw_arc(c + Vector2(3, 0), 13, -0.9, 0.9, 10, white, 2.5)


func _draw_map(b: Button) -> void:
	var c := b.size / 2.0
	var pts := PackedVector2Array([c + Vector2(-13, -8), c + Vector2(-4, -12), c + Vector2(4, -8), c + Vector2(13, -12), c + Vector2(13, 9), c + Vector2(4, 13), c + Vector2(-4, 9), c + Vector2(-13, 13), c + Vector2(-13, -8)])
	b.draw_polyline(pts, Color.WHITE, 2.5, true)
	b.draw_line(c + Vector2(-4, -12), c + Vector2(-4, 9), Color.WHITE, 2.5, true)
	b.draw_line(c + Vector2(4, -8), c + Vector2(4, 13), Color.WHITE, 2.5, true)


func _draw_games(b: Button) -> void:
	var c := b.size / 2.0
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_border_width_all(3)
	box.border_color = Color.WHITE
	box.set_corner_radius_all(8)
	b.draw_style_box(box, Rect2(c + Vector2(-15, -9), Vector2(30, 18)))
	b.draw_line(c + Vector2(-8, -4), c + Vector2(-8, 4), Color.WHITE, 2.5)
	b.draw_line(c + Vector2(-12, 0), c + Vector2(-4, 0), Color.WHITE, 2.5)
	b.draw_circle(c + Vector2(6, -2), 2.2, Color.WHITE)
	b.draw_circle(c + Vector2(10, 3), 2.2, Color.WHITE)


func _draw_lock(b: Button) -> void:
	var c := b.size / 2.0 + Vector2(0, 3)
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(3)
	b.draw_style_box(box, Rect2(c + Vector2(-10, -3), Vector2(20, 14)))
	b.draw_arc(c + Vector2(0, -5), 6.5, PI, TAU, 12, Color.WHITE, 3.0, true)
	b.draw_line(c + Vector2(-6.5, -5), c + Vector2(-6.5, -2), Color.WHITE, 3.0)
	b.draw_line(c + Vector2(6.5, -5), c + Vector2(6.5, -2), Color.WHITE, 3.0)


func _draw_book(book: Control) -> void:
	var brown := Color("8a5a00")
	var c := Vector2(13, 13)
	b_line(book, [c + Vector2(0, -8), c + Vector2(-11, -10), c + Vector2(-11, 8), c + Vector2(0, 10), c + Vector2(11, 8), c + Vector2(11, -10), c + Vector2(0, -8), c + Vector2(0, 10)], brown)


func b_line(canvas: CanvasItem, points: Array, color: Color) -> void:
	canvas.draw_polyline(PackedVector2Array(points), color, 2.5, true)
