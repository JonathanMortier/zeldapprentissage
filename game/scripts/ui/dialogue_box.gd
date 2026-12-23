extends Control
## Boîte de dialogue en bas de l'écran (Plume, les amis, les fiches culturelles).
## Compacte pour laisser voir le monde : le portrait de celui qui parle dans un rond à
## gauche, son nom sur une étiquette, le texte, des petits points pour la réplique en cours,
## et « Suivant » (touche Entrée).
## Les textes ne sont pas lus à voix haute (seul le bouton « Écouter » des questions
## d'anglais utilise la voix de l'appareil).

signal finished

const PORTRAIT := 140.0
const INK := Color("1b2540")

## Portrait et couleur de chaque personnage, par nom affiché (les amis s'y ajoutent).
var characters := {"Plume": {"image": "plume", "couleur": Color("8a5a00"), "fond": Color("ffe9b0")}}

var _lines: PackedStringArray = []
var _index := 0
var _speaker: Label
var _tag: PanelContainer
var _text: Label
var _next: Button
var _enter: Label
var _dots: Control
var _portrait: Control
var _picture: Texture2D
var _picture_bg := Color("ffe9b0")
var _panel: PanelContainer
var _shade: Control


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Léger dégradé sombre en bas, pour que la boîte se détache du décor.
	_shade = Control.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_shade.offset_top = -260
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 60
	_panel.offset_right = -60
	_panel.offset_bottom = -24
	_panel.offset_top = -174
	var paper := UiKit._box(UiKit.PAPER, 28)
	paper.content_margin_left = 176
	paper.content_margin_right = 22
	paper.content_margin_top = 22
	paper.content_margin_bottom = 18
	paper.shadow_color = Color(0.06, 0.12, 0.24, 0.3)
	paper.shadow_size = 2
	paper.shadow_offset = Vector2(0, 8)
	_panel.add_theme_stylebox_override("panel", paper)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_panel.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	_text = UiKit.label("", 26, INK)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_text)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(120, 10)
	_dots.draw.connect(_draw_dots)
	column.add_child(_dots)
	_next = UiKit.button("Suivant", 170)
	_next.name = "suivant"
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next.pressed.connect(_advance)
	# Styles propres à ce bouton (la marge droite fait de la place au rappel « Entrée »).
	for state in ["normal", "hover", "pressed"]:
		var base := {"normal": UiKit.NIGHT, "hover": UiKit.NIGHT.lightened(0.12), "pressed": UiKit.NIGHT.darkened(0.2)}
		_next.add_theme_stylebox_override(state, UiKit._box(base[state], 16))
	row.add_child(_next)
	# Rappel « Entrée » sur le bouton (pas sur téléphone ni tablette).
	_enter = UiKit.label("Entrée", 14, Color(1, 1, 1, 0.85), false)
	var key := UiKit._box(Color(1, 1, 1, 0.18), 8)
	key.content_margin_left = 8
	key.content_margin_right = 8
	key.content_margin_top = 2
	key.content_margin_bottom = 2
	_enter.add_theme_stylebox_override("normal", key)
	_enter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enter.visible = not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"))
	_next.add_child(_enter)
	# Portrait dans un rond, qui déborde un peu au-dessus de la boîte.
	_portrait = Control.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.position = Vector2(14, -6)
	_portrait.size = Vector2(PORTRAIT, PORTRAIT)
	_portrait.draw.connect(_draw_portrait)
	add_child(_portrait)
	# Le nom de celui qui parle, sur une étiquette à cheval sur le bord.
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker = UiKit.label("Plume", 18, Color.WHITE, false)
	_tag.add_child(_speaker)
	add_child(_tag)
	_panel.resized.connect(_place_extras)
	resized.connect(_place_extras)
	_next.resized.connect(_place_enter)
	hide()


## `portrait` : nom d'une image (assets/images) ; par défaut, celle du personnage `speaker`.
func show_lines(lines: PackedStringArray, speaker := "Plume", portrait := "") -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_index = 0
	_speaker.text = speaker
	var who: Dictionary = characters.get(speaker, {})
	var image := portrait if portrait != "" else String(who.get("image", ""))
	_picture = Art.big(image, 1.1) if image != "" else null
	_picture_bg = who.get("fond", Color("e3ecf8"))
	var color: Color = who.get("couleur", Color("2f6fb0"))
	var tag := UiKit._box(color, 16)
	tag.content_margin_left = 16
	tag.content_margin_right = 16
	tag.content_margin_top = 4
	tag.content_margin_bottom = 4
	_tag.add_theme_stylebox_override("panel", tag)
	var paper: StyleBoxFlat = _panel.get_theme_stylebox("panel")
	paper.content_margin_left = 176 if _picture else 30
	_portrait.visible = _picture != null
	show()
	_show_current()
	_place_extras.call_deferred()


## Ajoute (ou met à jour) un personnage : son portrait et la couleur de son étiquette.
func add_character(name: String, image: String, color: Color) -> void:
	characters[name] = {"image": image, "couleur": color.darkened(0.15), "fond": color.lightened(0.7)}


func is_open() -> bool:
	return visible


func current_portrait() -> Texture2D:
	return _picture


func _show_current() -> void:
	_text.text = _lines[_index]
	_next.text = "Suivant" if _index < _lines.size() - 1 else "D'accord"
	_dots.visible = _lines.size() > 1
	_dots.queue_redraw()
	_place_enter.call_deferred()


func _place_extras() -> void:
	var paper: StyleBoxFlat = _panel.get_theme_stylebox("panel")
	_tag.size = _tag.get_combined_minimum_size()
	_tag.position = _panel.position + Vector2(paper.content_margin_left - 6, -_tag.size.y / 2.0)
	_portrait.position = _panel.position + Vector2(14, _panel.size.y - PORTRAIT - 14)


func _place_enter() -> void:
	if not _enter.visible:
		return
	var w := _enter.get_combined_minimum_size()
	for state in ["normal", "hover", "pressed"]:
		var b: StyleBox = _next.get_theme_stylebox(state)
		b.content_margin_right = w.x + 26
	_enter.position = Vector2(_next.size.x - w.x - 14, (_next.size.y - w.y) / 2.0)
	_enter.size = w


func _draw_portrait() -> void:
	var c := Vector2(PORTRAIT, PORTRAIT) / 2.0
	_portrait.draw_circle(c + Vector2(0, 6), PORTRAIT / 2.0, Color(0.06, 0.12, 0.24, 0.25))
	_portrait.draw_circle(c, PORTRAIT / 2.0, Color.WHITE)
	_portrait.draw_circle(c, PORTRAIT / 2.0 - 5, _picture_bg)
	if _picture:
		var s := _picture.get_size()
		var k := minf((PORTRAIT - 30) / s.x, (PORTRAIT - 30) / s.y)
		_portrait.draw_texture_rect(_picture, Rect2(c - s * k / 2.0, s * k), false)


func _draw_dots() -> void:
	var x := 0.0
	for i in _lines.size():
		var w := 24.0 if i == _index else 10.0
		var box := StyleBoxFlat.new()
		box.bg_color = Color("8a5a00") if i == _index else Color("d9cba8")
		box.set_corner_radius_all(5)
		_dots.draw_style_box(box, Rect2(x, 0, w, 10))
		x += w + 6


func _draw_shade() -> void:
	var h := _shade.size.y
	var steps := 12
	for i in steps:
		var a := 0.42 * float(i + 1) / steps
		_shade.draw_rect(Rect2(0, h * i / steps, _shade.size.x, h / steps + 1), Color(0.06, 0.12, 0.24, a))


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
