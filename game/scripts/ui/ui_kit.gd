class_name UiKit
## Petits outils pour construire une interface lisible au doigt :
## gros textes, gros boutons (au moins 64 px de haut), couleurs du jeu.

const INK := Color("191919")
const NIGHT := Color("22335b")
const GOLD := Color("f2c75c")
const PAPER := Color("fbf8f0")
const MUTED := Color("5f5f5f")

## Vrai sur un téléphone (écran tactile dont le petit côté fait moins de 560 points) :
## l'affichage y est agrandi et les réponses sont de plus gros boutons.
static var phone := false

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 26
	_theme.set_color("font_color", "Label", INK)
	_theme.set_stylebox("normal", "Button", _box(NIGHT, 14))
	_theme.set_stylebox("hover", "Button", _box(NIGHT.lightened(0.12), 14))
	_theme.set_stylebox("pressed", "Button", _box(NIGHT.darkened(0.2), 14))
	_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), 14, GOLD))
	_theme.set_stylebox("disabled", "Button", _box(Color("9aa3b5"), 14))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_theme.set_color(state, "Button", Color.WHITE)
	_theme.set_stylebox("panel", "PanelContainer", _box(PAPER, 20))
	_theme.set_stylebox("normal", "LineEdit", _box(Color.WHITE, 10, Color("c2c2c2")))
	_theme.set_stylebox("read_only", "LineEdit", _box(Color.WHITE, 10, Color("c2c2c2")))
	_theme.set_color("font_color", "LineEdit", INK)
	_theme.set_color("font_uneditable_color", "LineEdit", INK)
	_theme.set_color("font_placeholder_color", "LineEdit", Color("8a8a8a"))
	_theme.set_color("font_color", "CheckButton", INK)
	_theme.set_color("font_color", "OptionButton", Color.WHITE)
	return _theme


static func _box(color: Color, radius: int, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(16)
	if border.a > 0:
		box.set_border_width_all(3)
		box.border_color = border
	return box


## wrap = true : le texte passe à la ligne (à utiliser dans une colonne).
## Dans une rangée (HBoxContainer), passer wrap = false.
static func label(text: String, size := 26, color := INK, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Touche Entrée (ou Entrée du pavé numérique) qui vient d'être enfoncée, en dehors
## d'un champ de saisie (là, Entrée sert à valider le texte) : raccourci de « Suivant ».
static func is_enter(event: InputEvent, viewport: Viewport) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	if event.keycode != KEY_ENTER and event.keycode != KEY_KP_ENTER:
		return false
	return not (viewport.gui_get_focus_owner() is LineEdit)


static func button(text: String, min_width := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 64)
	return b


## Écran plein avec un fond et une carte centrée ; renvoie la colonne où ajouter le contenu.
static func centered_card(root: Control, background: Color, width := 760, scroll := false) -> VBoxContainer:
	root.theme = theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = background
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(width, 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	if scroll:
		# Formulaire long : il défile sur les petits écrans (téléphone en paysage).
		var scroller := ScrollContainer.new()
		scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroller.custom_minimum_size = Vector2(width - 32, 600)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroller.add_child(column)
		card.add_child(scroller)
	else:
		card.add_child(column)
	return column


## Téléphone ou tablette (navigateur mobile ou application).
static func is_touch_device() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Adapte la taille de l'affichage à l'écran. Le jeu est dessiné pour 1280 × 720 ; sur un
## téléphone tenu en largeur, on le dessine pour 600 points de haut au lieu de 720 : tout est
## environ 20 % plus grand (texte, boutons). Renvoie vrai si l'écran est en hauteur sur un
## appareil tactile (il faut alors tourner le téléphone).
static func fit_screen(window: Window) -> bool:
	var size := Vector2(DisplayServer.window_get_size())
	if size.x <= 0 or size.y <= 0:
		return false
	var dpr := DisplayServer.screen_get_scale()
	if dpr <= 0.0:
		dpr = 1.0
	var touch := is_touch_device()
	phone = touch and minf(size.x, size.y) / dpr < 560.0
	var short := 600 if phone else 720
	window.content_scale_size = Vector2i(roundi(short * 16.0 / 9.0), short)
	return touch and size.y > size.x
