extends Control
## « Qui joue aujourd'hui ? » : à chaque lancement, on choisit l'enfant qui va jouer.
## Chaque enfant a sa partie, son niveau et ses limites de temps. Ajouter un enfant
## demande le code parent (voir main.gd).

signal chosen(child_id: String)
signal add_requested

const COLORS := ["2f6fb0", "c0562f", "2e9e5b", "8e44ad", "b8860b", "16a085"]


func _ready() -> void:
	# Au-delà de 6 enfants, la liste défile (petits écrans).
	var column := UiKit.centered_card(self, UiKit.NIGHT, 820, GameState.children().size() > 6)
	var title := UiKit.label("Qui joue aujourd'hui ?", 40, UiKit.NIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)
	var i := 0
	for child in GameState.children():
		var b := UiKit.button("", 370)
		b.name = "enfant_" + String(child["id"])
		b.custom_minimum_size.y = 110
		b.add_theme_stylebox_override("normal", UiKit._box(Color(COLORS[i % COLORS.size()]), 18))
		b.add_theme_stylebox_override("hover", UiKit._box(Color(COLORS[i % COLORS.size()]).lightened(0.12), 18))
		var pages: int = child["pages"]
		b.text = "%s\n%s · %d page%s · %d étincelle%s" % [child["prenom"], child["niveau"],
			pages, "s" if pages > 1 else "", child["etincelles"], "s" if child["etincelles"] > 1 else ""]
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func(): chosen.emit(child["id"]))
		grid.add_child(b)
		i += 1
	var add := UiKit.button("+ Ajouter un enfant", 320)
	add.name = "ajouter"
	add.add_theme_font_size_override("font_size", 22)
	add.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add.pressed.connect(func(): add_requested.emit())
	column.add_child(add)
	var note := UiKit.label("Ajouter un enfant demande le code parent.", 18, UiKit.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
