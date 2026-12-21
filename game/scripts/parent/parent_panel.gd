extends Control
## Mini espace parents du prototype : temps de jeu, maîtrise des compétences,
## temps bonus. Le vrai tableau de bord suivra la maquette (graphiques).

signal closed


func _ready() -> void:
	var column := UiKit.centered_card(self, Color(0.05, 0.08, 0.15, 0.85), 820)
	column.add_child(UiKit.label("Espace parents — %s (%s)" % [GameState.child_name, GameState.level], 30, UiKit.NIGHT))
	var left := GameState.remaining_play_seconds()
	var time_text := "Aujourd'hui : %d min jouées · cette semaine : %d min" % [GameState.played_today_seconds() / 60, GameState.played_week_seconds() / 60]
	if left >= 0:
		time_text += " · il reste %d min aujourd'hui" % ceili(left / 60.0)
	column.add_child(UiKit.label(time_text, 22))
	column.add_child(UiKit.label("Compétences travaillées", 24, UiKit.NIGHT))
	if GameState.mastery.is_empty():
		column.add_child(UiKit.label("Pas encore d'énigme jouée.", 20, UiKit.MUTED))
	for comp in GameState.mastery.keys():
		var info: Dictionary = ContentDB.competences.get(comp, {})
		var score: int = int(GameState.mastery[comp])
		column.add_child(UiKit.label("• %s : %s (%d/100)" % [info.get("intitule", comp), Mastery.label(score), score], 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var bonus := UiKit.button("+15 min aujourd'hui", 280)
	bonus.pressed.connect(func(): GameState.grant_bonus(15); closed.emit())
	row.add_child(bonus)
	var back := UiKit.button("Verrouiller et revenir au jeu", 380)
	back.pressed.connect(func(): closed.emit())
	row.add_child(back)
	column.add_child(row)
