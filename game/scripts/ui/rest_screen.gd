extends Control
## Écran affiché quand le temps de jeu autorisé est écoulé.

signal parent_requested


func setup(lines: PackedStringArray) -> void:
	var column := UiKit.centered_card(self, Color("1b2a4a"), 720)
	column.add_child(UiKit.label("Plume se repose", 40, UiKit.NIGHT))
	for line in lines:
		column.add_child(UiKit.label(line, 24))
	var parent := UiKit.button("Espace parents", 260)
	parent.pressed.connect(func(): parent_requested.emit())
	column.add_child(parent)
