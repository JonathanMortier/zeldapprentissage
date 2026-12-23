extends Control
## Écran titre « Touche pour commencer ».
## Indispensable sur le web : les navigateurs bloquent le son tant que
## l'utilisateur n'a pas touché l'écran (voir le plan, §9 bis).

signal started

var _started := false


func _ready() -> void:
	var column := UiKit.centered_card(self, UiKit.NIGHT, 720)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.label("Les Gardiens du Savoir", 48, UiKit.NIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var sub := UiKit.label("Retrouve les pages du Grand Livre avec Plume !", 24, UiKit.MUTED)
	if GameState.is_beta:
		sub.text = "Version bêta : pour essayer les nouveautés. Elle a sa propre partie."
		sub.add_theme_color_override("font_color", Color("c0562f"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var start := UiKit.button("Touche pour commencer", 420)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func(): started.emit())
	column.add_child(start)


## Entrée = « Touche pour commencer » (une seule fois).
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _started and UiKit.is_enter(event, get_viewport()):
		get_viewport().set_input_as_handled()
		_started = true
		started.emit()
