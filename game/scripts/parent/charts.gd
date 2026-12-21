class_name Charts
## Graphiques du tableau de bord parents, dessinés en code (aucune image) :
## barres empilées du temps de jeu, jauges par matière, courbes d'évolution.
## Couleurs reprises de la maquette (voir DashboardData).

const AXIS := Color("8c8c8c")
const GRID := Color("e4e0d6")
const TEXT := Color("3a3a3a")
const PACE := Color("4d4d4d")


static func _font(c: Control) -> Font:
	return c.get_theme_default_font()


## Arrondit vers le haut à une graduation lisible (5, 10, 15, 30, 60…).
static func nice_step(max_value: float, ticks := 4) -> float:
	var raw := maxf(max_value, 1.0) / ticks
	for s in [5.0, 10.0, 15.0, 20.0, 30.0, 60.0, 120.0, 180.0, 300.0, 600.0, 1200.0]:
		if raw <= s:
			return s
	return ceilf(raw / 600.0) * 600.0


## Temps de jeu : une colonne par jour, semaine ou mois ; en bas les énigmes,
## au-dessus l'aventure ; ligne pointillée rouge = limite fixée par le parent.
## Toucher une colonne la sélectionne (le détail s'affiche sous le graphique).
class TimeBars extends Control:
	signal bar_selected(index: int)

	var bars: Array = []
	var limit_minutes := 0.0
	var limit_label := ""
	var selected := -1

	func _init() -> void:
		custom_minimum_size = Vector2(0, 280)
		mouse_filter = Control.MOUSE_FILTER_PASS   # laisse défiler la page au doigt

	func set_data(new_bars: Array, limit: float, label: String) -> void:
		bars = new_bars
		limit_minutes = limit
		limit_label = label
		selected = -1
		for i in range(bars.size() - 1, -1, -1):
			if not bars[i]["future"]:
				selected = i
				break
		queue_redraw()

	func _plot() -> Rect2:
		return Rect2(58, 26, size.x - 58 - 16, size.y - 26 - 40)

	func _scale_max() -> float:
		var top := limit_minutes
		for b in bars:
			top = maxf(top, b["total"])
		var step := Charts.nice_step(top * 1.1)
		return maxf(step, ceilf(top * 1.1 / step) * step)

	func _draw() -> void:
		if bars.is_empty():
			return
		var font := Charts._font(self)
		var plot := _plot()
		var top := _scale_max()
		var step := Charts.nice_step(top)
		var v := 0.0
		while v <= top + 0.01:
			var y := plot.end.y - v / top * plot.size.y
			draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Charts.GRID, 1.0)
			var txt := "%d h" % int(v / 60) if v >= 60 and fmod(v, 60) == 0 else "%d" % int(v)
			draw_string(font, Vector2(0, y + 6), txt, HORIZONTAL_ALIGNMENT_RIGHT, plot.position.x - 10, 16, Charts.AXIS)
			v += step
		draw_string(font, Vector2(0, 14), "minutes", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Charts.AXIS)
		var slot := plot.size.x / bars.size()
		var width := minf(slot * 0.62, 70.0)
		for i in bars.size():
			var b: Dictionary = bars[i]
			var x := plot.position.x + slot * i + (slot - width) / 2.0
			var h_p: float = b["puzzle"] / top * plot.size.y
			var h_a: float = b["adventure"] / top * plot.size.y
			# Énigmes en bas, aventure au-dessus, séparées d'un fin liseré clair.
			if h_p > 0:
				draw_rect(Rect2(x, plot.end.y - h_p, width, h_p), DashboardData.PUZZLE_COLOR)
			if h_a > 0:
				draw_rect(Rect2(x, plot.end.y - h_p - h_a, width, h_a), DashboardData.ADVENTURE_COLOR)
				if h_p > 0:
					draw_line(Vector2(x, plot.end.y - h_p), Vector2(x + width, plot.end.y - h_p), Color.WHITE, 2.0)
			if b["total"] >= 0.5:
				draw_string(font, Vector2(x - 20, plot.end.y - h_p - h_a - 8), DashboardData.format_minutes(b["total"]),
					HORIZONTAL_ALIGNMENT_CENTER, width + 40, 15, Charts.TEXT if selected == i else Charts.AXIS)
			var lc := Charts.TEXT if selected == i else Charts.AXIS
			draw_string(font, Vector2(plot.position.x + slot * i, plot.end.y + 26), b["label"],
				HORIZONTAL_ALIGNMENT_CENTER, slot, 16, lc)
			if selected == i:
				draw_line(Vector2(x, plot.end.y + 34), Vector2(x + width, plot.end.y + 34), UiKit.NIGHT, 3.0)
		draw_line(Vector2(plot.position.x, plot.end.y), plot.end, Charts.AXIS, 1.5)
		if limit_minutes > 0:
			var y := plot.end.y - limit_minutes / top * plot.size.y
			# Le texte de la limite est dans la légende, pour ne pas masquer les valeurs.
			draw_dashed_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), DashboardData.LIMIT_COLOR, 2.0, 8.0)

	func _gui_input(event: InputEvent) -> void:
		var pos := Vector2.INF
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pos = event.position
		elif event is InputEventScreenTouch and event.pressed:
			pos = event.position
		if pos == Vector2.INF or bars.is_empty():
			return
		var plot := _plot()
		var i := int((pos.x - plot.position.x) / (plot.size.x / bars.size()))
		if i >= 0 and i < bars.size():
			selected = i
			queue_redraw()
			bar_selected.emit(i)


## Jauge d'une matière : part des compétences du niveau acquises,
## avec un repère « rythme attendu » (part de l'année scolaire écoulée).
class Meter extends Control:
	var ratio := 0.0
	var pace := 0.0
	var color := Color.GRAY
	var muted := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(0, 6, size.x, 14)
		draw_rect(r, Color("ebe7dd"))
		var fill := Color(color, 0.35) if muted else color
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0, 1), r.size.y)), fill)
		var px := r.size.x * pace
		draw_line(Vector2(px, 0), Vector2(px, size.y), Charts.PACE, 2.5)


## Évolution de la part des compétences acquises, une courbe par matière,
## et le rythme attendu en pointillé. Libellés directement en bout de courbe.
class ProgressLines extends Control:
	var labels: Array = []
	var series: Dictionary = {}
	var pace: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 300)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_data(data: Dictionary) -> void:
		labels = data["labels"]
		series = data["series"]
		pace = data["pace"]
		queue_redraw()

	func _draw() -> void:
		var font := Charts._font(self)
		var plot := Rect2(56, 16, size.x - 56 - 170, size.y - 16 - 40)
		for pct: int in [0, 25, 50, 75, 100]:
			var y := plot.end.y - pct / 100.0 * plot.size.y
			draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Charts.GRID, 1.0)
			draw_string(font, Vector2(0, y + 6), "%d %%" % pct, HORIZONTAL_ALIGNMENT_RIGHT, plot.position.x - 10, 16, Charts.AXIS)
		var n := labels.size()
		if n == 0:
			return
		var xs: Array = []
		for i in n:
			xs.append(plot.position.x + (plot.size.x * (0.5 if n == 1 else float(i) / (n - 1))))
			draw_string(font, Vector2(xs[i] - 50, plot.end.y + 28), labels[i], HORIZONTAL_ALIGNMENT_CENTER, 100, 16, Charts.AXIS)
		var ends: Array = []   # [y, texte, couleur]
		for i in range(n - 1):
			draw_dashed_line(Vector2(xs[i], _y(plot, pace[i])), Vector2(xs[i + 1], _y(plot, pace[i + 1])), Charts.PACE, 2.0, 7.0)
		ends.append([_y(plot, pace[n - 1]), "rythme attendu", Charts.PACE])
		for disc in series:
			var values: Array = series[disc]
			var c := DashboardData.color_for(disc)
			var pts := PackedVector2Array()
			for i in n:
				pts.append(Vector2(xs[i], _y(plot, values[i])))
			if n > 1:
				draw_polyline(pts, c, 3.0, true)
			for p in pts:
				draw_circle(p, 4.5, c)
			ends.append([pts[n - 1].y, disc, c])
		# Libellés en bout de courbe, écartés pour ne pas se chevaucher.
		ends.sort_custom(func(a, b): return a[0] < b[0])
		var last_y := -INF
		for e in ends:
			var y: float = maxf(e[0], last_y + 20)
			last_y = y
			draw_string(font, Vector2(plot.end.x + 12, y + 6), e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, e[2])
		draw_line(Vector2(plot.position.x, plot.end.y), plot.end, Charts.AXIS, 1.5)

	func _y(plot: Rect2, v: float) -> float:
		return plot.end.y - clampf(v, 0, 1) * plot.size.y
