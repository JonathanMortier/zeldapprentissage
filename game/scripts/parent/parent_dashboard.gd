extends Control
## Tableau de bord parents (plan, §7.7, d'après la maquette) : temps de jeu,
## progrès par matière par rapport au rythme de l'année, évolution, points forts
## et compétences à renforcer, puis les réglages. Ouvert seulement après le code parent.

signal closed
signal switch_child   ## revenir à l'écran « Qui joue aujourd'hui ? »

const ParentSetup := preload("res://scripts/parent/parent_setup.gd")
const BG := Color("f4f1ea")
const CARD := Color.WHITE
const PERIODS := [["semaine", "7 jours"], ["mois", "4 semaines"], ["annee", "Année"]]

var period := "semaine"
var _content: VBoxContainer
var _scroll: ScrollContainer
var _period_buttons: Dictionary = {}
var _title: Label
var _open_disciplines: Dictionary = {}   ## matières dépliées (détail par domaine)


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	add_child(page)
	page.add_child(_header())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_scroll.add_child(margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 20)
	margin.add_child(_content)
	refresh()


func _header() -> Control:
	var bar := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.NIGHT
	box.set_content_margin_all(14)
	box.content_margin_left = 24
	box.content_margin_right = 24
	bar.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	_title = UiKit.label("", 26, Color.WHITE, false)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	row.add_child(_title)
	var group := ButtonGroup.new()
	for p in PERIODS:
		var b := UiKit.button(p[1], 140)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = p[0] == period
		b.add_theme_stylebox_override("normal", UiKit._box(UiKit.NIGHT.lightened(0.15), 12))
		b.add_theme_stylebox_override("pressed", UiKit._box(UiKit.GOLD, 12))
		b.add_theme_color_override("font_pressed_color", UiKit.INK)
		b.pressed.connect(set_period.bind(p[0]))
		row.add_child(b)
		_period_buttons[p[0]] = b
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(16, 0)
	row.add_child(spacer)
	var lock := UiKit.button("Verrouiller", 170)
	lock.add_theme_stylebox_override("normal", UiKit._box(Color("a52a1f"), 12))
	lock.tooltip_text = "Verrouiller l'espace parents et revenir au jeu"
	lock.pressed.connect(func(): closed.emit())
	row.add_child(lock)
	return bar


func set_period(p: String) -> void:
	period = p
	for key in _period_buttons:
		_period_buttons[key].set_pressed_no_signal(key == p)
	refresh()


## Reconstruit tout le contenu (après un changement de période ou de réglages).
func refresh() -> void:
	_title.text = "Espace parents · %s (%s)" % [GameState.child_name, GameState.level]
	for child in _content.get_children():
		child.queue_free()
	var today := GameState.today_key()
	var comps: Dictionary = ContentDB.competences
	var s := DashboardData.summary(GameState, comps, period, today)
	var pace := DashboardData.expected_pace(today)

	_content.add_child(UiKit.label(DashboardData.sentence(GameState.child_name, s, period), 24, UiKit.INK))
	_content.add_child(_tiles(s))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var time_card := _time_card(today)
	time_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_card.size_flags_stretch_ratio = 1.15
	row.add_child(time_card)
	var subj := _subjects_card(pace)
	subj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(subj)
	_content.add_child(row)

	_content.add_child(_evolution_card(today))
	_content.add_child(_advice_row())
	_content.add_child(_settings_card())


# ============================ Briques ============================

func _card(title: String, subtitle := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	var box := UiKit._box(CARD, 16, Color("e2ddd0"))
	box.set_border_width_all(1)
	box.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(UiKit.label(title, 24, UiKit.NIGHT))
	if subtitle != "":
		column.add_child(UiKit.label(subtitle, 17, UiKit.MUTED))
	column.set_meta("panel", panel)
	return column


func _panel(column: VBoxContainer) -> PanelContainer:
	return column.get_meta("panel")


func _legend(items: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	for item in items:
		var swatch := ColorRect.new()
		swatch.color = item[1]
		swatch.custom_minimum_size = item[2] if item.size() > 2 else Vector2(16, 16)   # carré, trait ou repère
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		row.add_child(UiKit.label(item[0], 17, UiKit.MUTED, false))
	return row


func _tiles(s: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var share: float = s["puzzle_minutes"] / s["minutes"] if s["minutes"] > 0 else 0.0
	var success: String = "—" if s["success"] < 0 else "%d %%" % roundi(s["success"] * 100)
	var tiles := [
		[DashboardData.format_minutes(s["minutes"]), "de jeu · %d jour%s" % [s["days"], "s" if s["days"] > 1 else ""]],
		[DashboardData.format_minutes(s["puzzle_minutes"]), "d'énigmes · %d %% du temps" % roundi(share * 100)],
		[success, "d'énigmes réussies · %d essai%s" % [s["attempts"], "s" if s["attempts"] > 1 else ""]],
		["%d / %d" % [s["acquired"], s["competences"]], "compétences acquises (%s)" % GameState.level],
	]
	for t in tiles:
		var col := _card(t[0])
		var big: Label = col.get_child(0)
		big.add_theme_font_size_override("font_size", 34)
		col.add_child(UiKit.label(t[1], 17, UiKit.MUTED))
		var panel := _panel(col)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(panel)
	return row


func _time_card(today: String) -> PanelContainer:
	var unit: String = {"semaine": "par jour", "mois": "par semaine"}.get(period, "par mois")
	var col := _card("Temps de jeu %s" % unit, "Touchez une colonne pour le détail.")
	var bars := DashboardData.time_bars(GameState.usage, GameState.usage_puzzle, period, today)
	var limit := 0.0
	var limit_text := ""
	if period == "semaine" and GameState.daily_minutes > 0:
		limit = GameState.daily_minutes
		limit_text = "limite : %d min / jour" % GameState.daily_minutes
	elif period == "mois" and GameState.weekly_minutes > 0:
		limit = GameState.weekly_minutes
		limit_text = "limite : %s / semaine" % DashboardData.format_minutes(GameState.weekly_minutes)
	var chart := Charts.TimeBars.new()
	chart.set_data(bars, limit, limit_text)
	col.add_child(chart)
	var legend := [["Énigmes", DashboardData.PUZZLE_COLOR], ["Aventure", DashboardData.ADVENTURE_COLOR]]
	if limit > 0:
		legend.append([limit_text, DashboardData.LIMIT_COLOR, Vector2(24, 3)])
	col.add_child(_legend(legend))
	var detail := UiKit.label("", 19, UiKit.INK)
	col.add_child(detail)
	var show := func(i: int):
		if i < 0:
			detail.text = ""
			return
		var b: Dictionary = bars[i]
		if b["future"]:
			detail.text = "%s : à venir." % b["detail"].capitalize()
		elif b["total"] < 0.5:
			detail.text = "%s : pas de jeu." % b["detail"]
		else:
			detail.text = "%s : %s, dont %s d'énigmes." % [b["detail"], DashboardData.format_minutes(b["total"]), DashboardData.format_minutes(b["puzzle"])]
	chart.bar_selected.connect(show)
	show.call(chart.selected)
	return _panel(col)


func _subjects_card(pace: float) -> PanelContainer:
	var col := _card("Progrès par matière", "Part des compétences de %s acquises. Le trait noir montre où en est l'année scolaire (%d %%)." % [GameState.level, roundi(pace * 100)])
	var rows := DashboardData.discipline_progress(ContentDB.competences, GameState.level, GameState.mastery, GameState.attempts)
	if rows.is_empty():
		col.add_child(UiKit.label("Pas encore de compétences pour ce niveau dans cette version.", 19, UiKit.MUTED))
	for r in rows:
		var disc: String = r["discipline"]
		var head := Button.new()
		head.flat = true
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.custom_minimum_size = Vector2(0, 44)
		var arrow: String = "–" if _open_disciplines.get(disc, false) else "+"
		var status := "%d / %d acquises" % [r["acquired"], r["total"]]
		if not r["enough"]:
			status = "pas encore assez d'informations"
		head.text = "%s  %s · %s" % [arrow, disc, status]
		head.add_theme_font_size_override("font_size", 19)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			head.add_theme_color_override(state, UiKit.INK)
		head.pressed.connect(func():
			_open_disciplines[disc] = not _open_disciplines.get(disc, false)
			refresh())
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 0)
		block.add_child(head)
		col.add_child(block)
		var meter := Charts.Meter.new()
		meter.ratio = r["ratio"]
		meter.pace = pace
		meter.color = DashboardData.color_for(disc)
		meter.muted = not r["enough"]
		block.add_child(meter)
		if _open_disciplines.get(disc, false):
			for d in r["domains"]:
				col.add_child(UiKit.label("      %s : %d / %d" % [d["name"], d["acquired"], d["total"]], 17, UiKit.MUTED))
	col.add_child(_legend([["Rythme attendu", Charts.PACE, Vector2(3, 18)]]))
	return _panel(col)


func _evolution_card(today: String) -> PanelContainer:
	var col := _card("Évolution", "Part des compétences acquises au fil du temps, par matière.")
	if GameState.attempts.size() < DashboardData.MIN_ATTEMPTS:
		col.add_child(UiKit.label("Pas encore assez d'informations : la courbe apparaîtra après quelques énigmes.", 19, UiKit.MUTED))
		return _panel(col)
	var chart := Charts.ProgressLines.new()
	chart.set_data(DashboardData.progress_series(ContentDB.competences, GameState.level, GameState.attempts, period, today))
	col.add_child(chart)
	return _panel(col)


func _advice_row() -> HBoxContainer:
	var data := DashboardData.strengths_and_gaps(ContentDB.competences, GameState.level, GameState.mastery, GameState.attempts)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var strong := _card("Points forts")
	if data["strong"].is_empty():
		strong.add_child(UiKit.label("Ils apparaîtront quand des compétences seront acquises.", 18, UiKit.MUTED))
	for item in data["strong"]:
		strong.add_child(UiKit.label("• %s  (%s)" % [item["intitule"], item["discipline"]], 19, UiKit.INK))
	var weak := _card("À renforcer, avec une idée hors écran")
	if data["weak"].is_empty():
		weak.add_child(UiKit.label("Rien à signaler pour l'instant.", 18, UiKit.MUTED))
	for item in data["weak"]:
		weak.add_child(UiKit.label("• %s  (%s)" % [item["intitule"], item["discipline"]], 19, UiKit.INK))
		if item["idee"] != "":
			weak.add_child(UiKit.label("    Idée : %s" % item["idee"], 17, UiKit.MUTED))
	for c in [strong, weak]:
		var p := _panel(c)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
	return row


func _settings_card() -> PanelContainer:
	var col := _card("Temps et réglages")
	var left := GameState.remaining_play_seconds()
	var text := "Aujourd'hui : %s joué · cette semaine : %s." % [
		DashboardData.format_minutes(GameState.played_today_seconds() / 60.0),
		DashboardData.format_minutes(GameState.played_week_seconds() / 60.0)]
	if left >= 0:
		text += " Il reste %s aujourd'hui." % DashboardData.format_minutes(ceilf(left / 60.0))
	else:
		text += " Aucune limite de temps."
	text += " Lancement : %s." % ("libre" if GameState.launch_mode == "libre" else "avec le code parent")
	col.add_child(UiKit.label(text, 19, UiKit.INK))
	var row := HFlowContainer.new()   # les boutons passent à la ligne sur les petits écrans
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	var bonus := UiKit.button("+15 min aujourd'hui", 280)
	bonus.pressed.connect(func():
		GameState.grant_bonus(15)
		refresh())
	row.add_child(bonus)
	var settings := UiKit.button("Réglages de %s" % GameState.child_name, 280)
	settings.pressed.connect(open_settings)
	row.add_child(settings)
	var other := UiKit.button("Changer d'enfant", 280)
	other.name = "changer_enfant"
	other.pressed.connect(func(): switch_child.emit())
	row.add_child(other)
	var games := UiKit.button("Essayer les mini-jeux", 280)
	games.pressed.connect(open_minigames)
	row.add_child(games)
	if OS.is_debug_build():
		# Uniquement en développement : remplit un historique fictif pour essayer les graphiques.
		var demo := UiKit.button("Données de démo", 240)
		demo.add_theme_stylebox_override("normal", UiKit._box(Color("7a7a7a"), 14))
		demo.pressed.connect(func():
			GameState.seed_demo_data()
			refresh())
		row.add_child(demo)
	col.add_child(row)
	return _panel(col)


## Les parents peuvent essayer tous les mini-jeux, même ceux pas encore débloqués.
func open_minigames() -> void:
	var arcade := Control.new()
	arcade.set_script(load("res://scripts/minigames/arcade.gd"))
	arcade.parent_mode = true
	add_child(arcade)
	arcade.closed.connect(arcade.queue_free)


func open_settings() -> void:
	var setup := Control.new()
	setup.set_script(ParentSetup)
	setup.edit_mode = true
	add_child(setup)
	var close := func():
		setup.queue_free()
		refresh()
	setup.done.connect(close)
	setup.cancelled.connect(close)
	# Profil supprimé : on revient au choix de l'enfant.
	setup.removed.connect(func(): switch_child.emit())
