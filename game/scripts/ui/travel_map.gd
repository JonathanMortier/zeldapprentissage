extends Control
## La carte des îles : la liste des mondes ouverts, pour y retourner.
## Une île est ouverte si c'est la première, ou si l'île d'avant est terminée.

signal chosen(world_id: String)
signal closed

var current := ""   ## l'île où l'enfant se trouve


func _ready() -> void:
	var col := UiKit.centered_card(self, Color(0.05, 0.08, 0.15, 0.75), 700)
	col.add_child(UiKit.label("Les îles", 34, UiKit.INK))
	col.add_child(UiKit.label("Où veux-tu aller ?", 22, UiKit.INK))
	for w in GameState.open_worlds():
		var id: String = w.get("id", "")
		var name: String = w.get("nom", id)
		var text := name.substr(0, 1).to_upper() + name.substr(1)
		if id == current:
			text += " · tu es ici"
		elif GameState.world_done(id):
			text += " · terminée ★"
		else:
			text += " · à explorer"
		var b := UiKit.button(text)
		b.name = "ile_" + id
		b.disabled = id == current
		b.pressed.connect(func(): chosen.emit(id))
		col.add_child(b)
	var back := UiKit.button("Retour", 200)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): closed.emit())
	col.add_child(back)
