extends Control
## Écran affiché quand le temps de jeu autorisé est écoulé.

signal parent_requested
signal child_requested   ## un autre enfant veut jouer (il a son propre temps)


func setup(lines: PackedStringArray) -> void:
	var column := UiKit.centered_card(self, Color("1b2a4a"), 720)
	column.add_child(UiKit.label("Plume se repose", 40, UiKit.NIGHT))
	for line in lines:
		column.add_child(UiKit.label(line, 24))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if GameState.children().size() > 1:
		var other := UiKit.button("Changer d'enfant", 260)
		other.name = "changer"
		other.pressed.connect(func(): child_requested.emit())
		row.add_child(other)
	var parent := UiKit.button("Espace parents", 260)
	parent.pressed.connect(func(): parent_requested.emit())
	row.add_child(parent)
	column.add_child(row)
