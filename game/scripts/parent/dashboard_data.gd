class_name DashboardData
## Calculs du tableau de bord parents (plan, §7.7), séparés de l'affichage
## pour pouvoir être testés. Tout est calculé sur l'appareil, rien n'est envoyé.

const DISCIPLINE_COLORS := {
	"Français": Color("257de0"),
	"Mathématiques": Color("f47230"),
	"Sciences": Color("00b894"),
	"Histoire-géographie": Color("f2a600"),
	"Anglais": Color("ee7fac"),
}
const PUZZLE_COLOR := Color("6a4ce2")
const ADVENTURE_COLOR := Color("b3b3b3")
const LIMIT_COLOR := Color("c0392b")
const ACQUIRED := 70          ## score de maîtrise à partir duquel une compétence est « acquise »
const MIN_ATTEMPTS := 5       ## en dessous, on n'affiche pas de tendance
const MONTHS := ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
const DAYS := ["dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam."]


static func color_for(discipline: String) -> Color:
	return DISCIPLINE_COLORS.get(discipline, Color("7f8c8d"))


# ============================ Dates ============================

static func _unix(key: String) -> int:
	return Time.get_unix_time_from_datetime_string(key + "T12:00:00")


static func _key(unix: int) -> String:
	return Time.get_date_string_from_unix_time(unix)


static func _add_days(key: String, n: int) -> String:
	return _key(_unix(key) + n * 86400)


static func _monday(key: String) -> String:
	var weekday: int = Time.get_datetime_dict_from_unix_time(_unix(key))["weekday"]
	return _add_days(key, -((weekday + 6) % 7))


## Début (1er septembre) de l'année scolaire qui contient cette date.
static func school_year_start(today: String) -> String:
	var year := int(today.substr(0, 4))
	var month := int(today.substr(5, 2))
	if month < 9:
		year -= 1
	return "%04d-09-01" % year


## Part de l'année scolaire écoulée (1er sept. → 30 juin), de 0 à 1 :
## c'est le « rythme attendu » des graphiques.
static func expected_pace(today: String) -> float:
	var start := _unix(school_year_start(today))
	var end := _unix("%04d-06-30" % (int(school_year_start(today).substr(0, 4)) + 1))
	return clampf(float(_unix(today) - start) / float(end - start), 0.0, 1.0)


## Mois de l'année scolaire (septembre → juin) : [libellé, premier jour, dernier jour].
static func school_months(today: String) -> Array:
	var year := int(school_year_start(today).substr(0, 4))
	var out: Array = []
	for i in range(10):
		var m := ((8 + i) % 12) + 1
		var y := year + (1 if i >= 4 else 0)
		var first := "%04d-%02d-01" % [y, m]
		var next := "%04d-%02d-01" % [y + (1 if m == 12 else 0), (m % 12) + 1]
		out.append([MONTHS[m - 1], first, _add_days(next, -1)])
	return out


static func _short_date(key: String) -> String:
	return "%d %s" % [int(key.substr(8, 2)), MONTHS[int(key.substr(5, 2)) - 1]]


# ============================ Temps de jeu ============================

## Colonnes du graphique de temps : une par jour (« semaine »), par semaine (« mois »)
## ou par mois de l'année scolaire (« annee »). Minutes d'énigmes et d'aventure.
static func time_bars(usage: Dictionary, usage_puzzle: Dictionary, period: String, today: String) -> Array:
	var buckets: Array = []   # [libellé, détail, première date, dernière date]
	match period:
		"semaine":
			for i in range(6, -1, -1):
				var d := _add_days(today, -i)
				var wd: int = Time.get_datetime_dict_from_unix_time(_unix(d))["weekday"]
				buckets.append([DAYS[wd], _short_date(d), d, d])
		"mois":
			var monday := _monday(today)
			for i in range(3, -1, -1):
				var first := _add_days(monday, -7 * i)
				var last := _add_days(first, 6)
				buckets.append(["sem. %s" % _short_date(first), "semaine du %s" % _short_date(first), first, last])
		_:
			for month in school_months(today):
				buckets.append([month[0], month[0], month[1], month[2]])
	var bars: Array = []
	for b in buckets:
		var total := 0.0
		var puzzle := 0.0
		for key in usage.keys():
			if key >= b[2] and key <= b[3]:
				total += float(usage[key])
				puzzle += float(usage_puzzle.get(key, 0.0))
		puzzle = minf(puzzle, total)
		bars.append({
			"label": b[0], "detail": b[1], "future": b[2] > today,
			"puzzle": puzzle / 60.0, "adventure": (total - puzzle) / 60.0, "total": total / 60.0,
		})
	return bars


static func period_range(period: String, today: String) -> Array:
	match period:
		"semaine":
			return [_add_days(today, -6), today]
		"mois":
			return [_add_days(_monday(today), -21), today]
	return [school_year_start(today), today]


# ============================ Compétences ============================

## Compétences du niveau choisi, regroupées : discipline -> [identifiants].
static func level_competences(competences: Dictionary, level: String) -> Dictionary:
	var out := {}
	for id in competences.keys():
		var info = competences[id]
		if typeof(info) != TYPE_DICTIONARY or info.get("classe", "") != level:
			continue
		var disc: String = info.get("discipline", "Autre")
		if not out.has(disc):
			out[disc] = []
		out[disc].append(id)
	for disc in out:
		out[disc].sort()
	return out


## Rejoue l'historique jusqu'à une date (incluse) pour retrouver la maîtrise d'alors.
static func mastery_at(attempts: Array, until: String) -> Dictionary:
	var m := {}
	for a in attempts:
		if String(a.get("date", "")) > until:
			continue
		var c: String = a.get("competence", "")
		m[c] = Mastery.update(int(m.get(c, 0)), bool(a.get("reussi", false)), int(a.get("indices", 0)))
	return m


## Une ligne par discipline du niveau : part des compétences acquises, essais, domaines.
static func discipline_progress(competences: Dictionary, level: String, mastery: Dictionary, attempts: Array) -> Array:
	var groups := level_competences(competences, level)
	var rows: Array = []
	var order := DISCIPLINE_COLORS.keys()
	var names: Array = groups.keys()
	names.sort_custom(func(a, b): return order.find(a) < order.find(b))
	for disc in names:
		var ids: Array = groups[disc]
		var acquired := 0
		var tries := 0
		var domains := {}
		for id in ids:
			var score := int(mastery.get(id, 0))
			if score >= ACQUIRED:
				acquired += 1
			var dom: String = competences[id].get("domaine", "")
			if not domains.has(dom):
				domains[dom] = {"name": dom, "acquired": 0, "total": 0}
			domains[dom]["total"] += 1
			if score >= ACQUIRED:
				domains[dom]["acquired"] += 1
		for a in attempts:
			if ids.has(a.get("competence", "")):
				tries += 1
		rows.append({
			"discipline": disc, "acquired": acquired, "total": ids.size(),
			"ratio": float(acquired) / maxf(1.0, ids.size()), "attempts": tries,
			"enough": tries >= MIN_ATTEMPTS, "domains": domains.values(),
		})
	return rows


## Courbes d'évolution : pour chaque discipline, la part acquise à la fin de chaque colonne.
static func progress_series(competences: Dictionary, level: String, attempts: Array, period: String, today: String) -> Dictionary:
	var groups := level_competences(competences, level)
	var points: Array = []   # [libellé, date de fin]
	match period:
		"semaine":
			for i in range(6, -1, -1):
				var d := _add_days(today, -i)
				var wd: int = Time.get_datetime_dict_from_unix_time(_unix(d))["weekday"]
				points.append([DAYS[wd], d])
		"mois":
			var monday := _monday(today)
			for i in range(3, -1, -1):
				var first := _add_days(monday, -7 * i)
				points.append([_short_date(first), mini_key(_add_days(first, 6), today)])
		_:
			for month in school_months(today):
				if month[1] > today:
					break
				points.append([month[0], mini_key(month[2], today)])
	var labels: Array = []
	var pace: Array = []
	var series := {}
	for disc in groups:
		series[disc] = []
	for p in points:
		labels.append(p[0])
		pace.append(expected_pace(p[1]))
		var m := mastery_at(attempts, p[1])
		for disc in groups:
			var ids: Array = groups[disc]
			var acquired := 0
			for id in ids:
				if int(m.get(id, 0)) >= ACQUIRED:
					acquired += 1
			series[disc].append(float(acquired) / maxf(1.0, ids.size()))
	return {"labels": labels, "pace": pace, "series": series}


static func mini_key(a: String, b: String) -> String:
	return a if a < b else b


# ============================ Résumé ============================

## Chiffres clés de la période : temps, temps d'énigmes, réussite, compétences acquises.
static func summary(state: Node, competences: Dictionary, period: String, today: String) -> Dictionary:
	var r := period_range(period, today)
	var total := 0.0
	var puzzle := 0.0
	var days := 0
	for key in state.usage.keys():
		if key >= r[0] and key <= r[1]:
			total += float(state.usage[key])
			puzzle += float(state.usage_puzzle.get(key, 0.0))
			days += 1
	var tries := 0
	var wins := 0
	var hints := 0
	for a in state.attempts:
		var d: String = a.get("date", "")
		if d >= r[0] and d <= r[1]:
			tries += 1
			hints += int(a.get("indices", 0))
			if a.get("reussi", false):
				wins += 1
	var groups := level_competences(competences, state.level)
	var acquired := 0
	var count := 0
	for disc in groups:
		for id in groups[disc]:
			count += 1
			if int(state.mastery.get(id, 0)) >= ACQUIRED:
				acquired += 1
	return {
		"minutes": total / 60.0, "puzzle_minutes": minf(puzzle, total) / 60.0, "days": days,
		"attempts": tries, "wins": wins, "hints": hints,
		"success": float(wins) / tries if tries > 0 else -1.0,
		"acquired": acquired, "competences": count,
	}


## Points forts et compétences à renforcer, avec une idée d'activité hors écran.
static func strengths_and_gaps(competences: Dictionary, level: String, mastery: Dictionary, attempts: Array) -> Dictionary:
	var stats := {}
	for a in attempts:
		var c: String = a.get("competence", "")
		if not stats.has(c):
			stats[c] = {"tries": 0, "fails": 0}
		stats[c]["tries"] += 1
		if not a.get("reussi", false):
			stats[c]["fails"] += 1
	var strong: Array = []
	var weak: Array = []
	for disc_ids in level_competences(competences, level).values():
		for id in disc_ids:
			if not stats.has(id) or stats[id]["tries"] < 3:
				continue
			var score := int(mastery.get(id, 0))
			var item := {
				"id": id, "score": score, "intitule": competences[id].get("intitule", id),
				"discipline": competences[id].get("discipline", ""),
				"idee": competences[id].get("idee_hors_ecran", ""),
				"fail_rate": float(stats[id]["fails"]) / stats[id]["tries"],
			}
			if score >= ACQUIRED:
				strong.append(item)
			elif score < 50:
				weak.append(item)
	strong.sort_custom(func(a, b): return a["score"] > b["score"])
	weak.sort_custom(func(a, b): return a["score"] < b["score"])
	return {"strong": strong.slice(0, 3), "weak": weak.slice(0, 3)}


static func format_minutes(minutes: float) -> String:
	var m := roundi(minutes)
	if m < 60:
		return "%d min" % m
	return "%d h %02d" % [m / 60, m % 60]


## Phrase de synthèse en tête du tableau de bord.
static func sentence(name: String, s: Dictionary, period: String) -> String:
	var when: String = {"semaine": "ces 7 derniers jours", "mois": "ces 4 dernières semaines"}.get(period, "depuis la rentrée")
	if s["minutes"] < 1.0:
		return "%s n'a pas encore joué %s." % [name, when]
	var text := "%s a joué %s %s, dont %s d'énigmes" % [name, format_minutes(s["minutes"]), when, format_minutes(s["puzzle_minutes"])]
	if s["attempts"] > 0:
		text += " : %d énigmes réussies sur %d" % [s["wins"], s["attempts"]]
	return text + "."
