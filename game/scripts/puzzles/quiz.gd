extends Control
## Série de questions d'un gardien du savoir (toutes matières).
## Les questions viennent de content/questions/<matière>.json : un enseignant peut
## en ajouter sans programmer. Le jeu choisit celles du niveau de l'enfant, en
## commençant par les compétences les moins maîtrisées.
## Une erreur ne fait jamais perdre : la réponse est barrée, un indice s'affiche,
## et l'enfant réessaie. Chaque bonne réponse du premier coup vaut une étoile,
## et chaque étoile une étincelle.
##
## Les modes de question (champ « type ») :
## - « choix » (par défaut) : une seule bonne réponse parmi « choix » (« reponse ») ;
## - « plusieurs » : cocher toutes les bonnes réponses (« reponses ») puis valider ;
## - « ordre » : toucher les « elements » dans le bon ordre (ils sont écrits dans l'ordre).
## Chaque question peut aussi montrer une « image » (dans assets/images/questions/).

signal finished(bank_id: String)   ## série terminée (toutes les réponses trouvées)
signal closed                      ## l'enfant a quitté avant la fin

const SERIES := 3
const MUTED_TEXT := Color("5f6578")
const Effects := preload("res://scripts/world/effects.gd")
const GOOD := Color("2e9e5b")
const BAD := Color("c0392b")
const TEXT := Color("1b2540")          ## encre de la carte
const SKY := Color("7cc4e8")
const HILL := Color("79b85a")
const GRASS := Color("5d9b45")
const HELP := Color("fff3d6")         ## bandeau de Plume
const HELP_INK := Color("6b4a12")
const LETTERS := "ABCDEFGH"
const SIDE := 330                     ## place du gardien, à gauche de la carte
const SIDE_PHONE := 190               ## sur téléphone : gardien plus petit, carte plus large

static var recent: Array = []   ## questions posées récemment (pour varier)

var bank: Dictionary = {}
var questions: Array = []
var index := 0
var hints_used := 0
var stars := 0                  ## bonnes réponses du premier coup dans cette série
var offer_more := false         ## gardiens : à la fin, proposer « Encore 3 questions »
var again := false              ## l'enfant a choisi « Encore 3 questions »
var _failed := false            ## une erreur a déjà été enregistrée pour cette question
var _solved := false
var _started_ms := 0
var _column: VBoxContainer
var _question: Label
var _progress: Label
var _choices: GridContainer
var _feedback: Label
var _next: Button
var _hint: Button
var _results: Control
var _picture: TextureRect
var _order_row: HFlowContainer   ## mode « ordre » : les éléments déjà rangés
var _placed: Array = []          ## mode « ordre » : éléments rangés jusqu'ici
var _selected: Dictionary = {}   ## mode « plusieurs » : réponses cochées
var _validate: Button            ## « Valider » : modes « choix » et « plusieurs »
var _picked := ""                ## mode « choix » : réponse touchée, pas encore validée
var _picked_button: Button
var _listen: Button              ## « Écouter » : seulement pour les mots en anglais
var _finished_sent := false      ## « Continuer » n'agit qu'une fois
var _color := Color("2f6fb0")    ## couleur de la matière (bandeau, cristal)
var _scene: Control              ## ciel, colline et gardien
var _card: PanelContainer
var _frame: MarginContainer      ## fixe la place de la carte
var _header: Control
var _relayout_queued := false
var _gems: Control               ## un cristal par question de la série
var _help: PanelContainer        ## bandeau de Plume (indices, bravo)
var _footer: Control
var _keeper: Texture2D           ## le gardien (colonne) ou l'ami, dessiné en grand


## Le mode d'une question : "choix", "plusieurs" ou "ordre".
static func type_of(q: Dictionary) -> String:
	return String(q.get("type", "choix"))


## Ce qui ne va pas dans une question ("" si elle est bien formée) : utilisé par les tests.
static func problem(q: Dictionary) -> String:
	if q.has("image") and not ResourceLoader.exists("res://assets/images/%s.svg" % q["image"]):
		return "image introuvable : %s" % q["image"]
	match type_of(q):
		"choix":
			if not q.get("choix", []).has(q.get("reponse", "")):
				return "la bonne réponse n'est pas parmi les choix"
			if q.get("choix", []).size() < 2:
				return "moins de deux choix"
		"plusieurs":
			var good: Array = q.get("reponses", [])
			var all: Array = q.get("choix", [])
			if good.size() < 2:
				return "moins de deux bonnes réponses"
			if good.any(func(r): return not all.has(r)):
				return "une bonne réponse n'est pas parmi les choix"
			if all.size() <= good.size():
				return "il faut au moins un mauvais choix"
		"ordre":
			var items: Array = q.get("elements", [])
			if items.size() < 3:
				return "moins de trois éléments à ranger"
			var seen := {}
			for e in items:
				seen[e] = true
			if seen.size() != items.size():
				return "deux éléments identiques"
		_:
			return "type inconnu : %s" % type_of(q)
	var heard := String(q.get("audio", {}).get("texte", "")).to_lower()
	if heard != "" and answers_of(q).any(func(a): return heard.contains(String(a).to_lower())):
		return "« audio » donne la réponse : la mettre dans « audio_reponse »"
	if String(q.get("indice", "")) == "" or String(q.get("explication", "")) == "":
		return "indice ou explication manquant"
	return ""


## Les questions d'un gardien pour ce niveau (toutes s'il y en a moins de 3 pour ce niveau).
## Ce sont elles qu'il faut toutes réussir pour terminer le monde.
static func pool_for(all: Array, level: String) -> Array:
	var pool: Array = all.filter(func(q): return level in q.get("classes", []))
	return pool if pool.size() >= SERIES else all.duplicate()


## Identifiant d'une question pour la sauvegarde (unique entre les matières).
static func key(bank_id: String, q: Dictionary) -> String:
	return "%s/%s" % [bank_id, q.get("id", "")]


## Choisit les questions d'une série : d'abord celles pas encore réussies, puis les
## compétences les moins maîtrisées, en évitant les questions récentes.
static func pick(all: Array, level: String, mastery: Dictionary, rng: RandomNumberGenerator, count := SERIES, bank_id := "") -> Array:
	var pool: Array = pool_for(all, level)
	var fresh: Array = pool.filter(func(q): return not recent.has(q["id"]))
	if fresh.size() >= count:
		pool = fresh
	var scored: Array = []
	for q in pool:
		var solved := 1000 if bank_id != "" and GameState.is_question_solved(key(bank_id, q)) else 0
		scored.append([solved + int(mastery.get(q["competence"], 0)) + rng.randf() * 25.0, q])
	scored.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for s in scored.slice(0, count):
		out.append(s[1])
	return out


func setup(bank_data: Dictionary, level: String, rng: RandomNumberGenerator = null, count := SERIES) -> void:
	bank = bank_data
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	questions = pick(bank.get("questions", []), level, GameState.mastery, rng, count, bank.get("id", ""))
	for q in questions:
		recent.append(q["id"])
	recent = recent.slice(-12)
	_color = Color(bank["couleur"]) if bank.has("couleur") else DashboardData.color_for(bank.get("discipline", ""))
	_build(level)
	if questions.is_empty():
		_question.text = "Je n'ai pas encore de question pour toi. Reviens bientôt !"
		_hint.visible = false
		return
	_show_question()
	if String(bank.get("accueil", "")) != "":
		_feedback.text = bank.get("accueil", "")


## L'écran : le décor (ciel, colline) avec le gardien à gauche, qui « parle » dans une
## grande carte à droite. La carte a un bandeau à la couleur de la matière, la question,
## les réponses lettrées A, B, C, D, et en bas le bandeau d'aide de Plume.
func _build(level: String) -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keeper = Art.big(String(bank.get("image", "colonne")), 1.45 if UiKit.phone else 2.2)
	_scene = Control.new()
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_STOP   # le monde derrière ne reçoit rien
	_scene.draw.connect(_draw_scene)
	add_child(_scene)
	_card = PanelContainer.new()
	var paper := UiKit._box(UiKit.PAPER, 28)
	paper.set_content_margin_all(0)
	paper.shadow_color = Color(0.06, 0.12, 0.24, 0.35)
	paper.shadow_size = 2
	paper.shadow_offset = Vector2(0, 12)
	_card.add_theme_stylebox_override("panel", paper)
	_frame = MarginContainer.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.add_child(_card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	_card.add_child(layout)
	# Bandeau : le gardien, la matière, les cristaux de la série et « Plus tard ».
	var header := PanelContainer.new()
	var band := UiKit._box(_color, 28)
	band.corner_radius_bottom_left = 0
	band.corner_radius_bottom_right = 0
	band.content_margin_left = 26
	band.content_margin_right = 18
	band.content_margin_top = 14
	band.content_margin_bottom = 14
	header.add_theme_stylebox_override("panel", band)
	layout.add_child(header)
	_header = header
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	header.add_child(top)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	names.add_child(UiKit.label(String(bank.get("gardien", "Gardien")), 25, Color.WHITE))
	_progress = UiKit.label("", 17, Color(1, 1, 1, 0.88))
	names.add_child(_progress)
	_gems = Control.new()
	_gems.custom_minimum_size = Vector2(maxi(questions.size(), 1) * 28, 32)
	_gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gems.draw.connect(_draw_gems)
	top.add_child(_gems)
	var later := Button.new()
	later.name = "plus_tard"
	later.tooltip_text = "Plus tard"
	later.custom_minimum_size = Vector2(52, 52)
	later.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var round_box := UiKit._box(Color(1, 1, 1, 0.2), 26)
	later.add_theme_stylebox_override("normal", round_box)
	later.add_theme_stylebox_override("hover", UiKit._box(Color(1, 1, 1, 0.35), 26))
	later.add_theme_stylebox_override("pressed", UiKit._box(Color(1, 1, 1, 0.45), 26))
	later.draw.connect(func(): _draw_cross(later))
	later.pressed.connect(func(): closed.emit())
	top.add_child(later)
	# Corps : la question (avec son image) et les réponses ; il défile si besoin.
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroller)
	var body := MarginContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		body.add_theme_constant_override("margin_" + side, 30)
	body.add_theme_constant_override("margin_top", 22)
	body.add_theme_constant_override("margin_bottom", 14)
	scroller.add_child(body)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12 if UiKit.phone else 18)
	body.add_child(_column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(150, 112) if UiKit.phone else Vector2(220, 165)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.visible = false
	head.add_child(_picture)
	_question = UiKit.label("", 34 if UiKit.phone else 31, TEXT)
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_question)
	_column.add_child(head)
	_order_row = HFlowContainer.new()
	_order_row.add_theme_constant_override("h_separation", 10)
	_order_row.add_theme_constant_override("v_separation", 8)
	_order_row.visible = false
	_column.add_child(_order_row)
	_choices = GridContainer.new()
	_choices.add_theme_constant_override("h_separation", 14)
	_choices.add_theme_constant_override("v_separation", 12)
	_column.add_child(_choices)
	# Pied : le bandeau de Plume et les boutons.
	var foot := MarginContainer.new()
	for side in ["left", "right"]:
		foot.add_theme_constant_override("margin_" + side, 30)
	foot.add_theme_constant_override("margin_bottom", 22)
	foot.add_theme_constant_override("margin_top", 4)
	layout.add_child(foot)
	_footer = foot
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	foot.add_child(row)
	_help = PanelContainer.new()
	_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_help)
	var help_row := HBoxContainer.new()
	help_row.add_theme_constant_override("separation", 12)
	_help.add_child(help_row)
	var plume := TextureRect.new()
	plume.texture = Art.texture("plume")
	plume.custom_minimum_size = Vector2(46, 46)
	plume.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plume.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_row.add_child(plume)
	_feedback = UiKit.label("", 20, HELP_INK)
	_feedback.custom_minimum_size = Vector2(240, 0)
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_row.add_child(_feedback)
	_set_help("")
	_hint = _action("Un indice", 190, Color("1f2c52"))
	_hint.pressed.connect(_on_hint)
	row.add_child(_hint)
	_listen = _action("Écouter", 150, Color("1f2c52"))
	_listen.pressed.connect(_on_listen)
	_listen.visible = false
	row.add_child(_listen)
	_validate = _action("Valider", 170, Color("2f6fb0"))
	_validate.visible = false
	_validate.pressed.connect(validate)
	row.add_child(_validate)
	_next = _action("Question suivante", 250, GOOD)
	_next.visible = false
	_next.pressed.connect(_on_next)
	row.add_child(_next)
	resized.connect(_layout)
	_column.minimum_size_changed.connect(_relayout)
	_footer.minimum_size_changed.connect(_relayout)
	_layout.call_deferred()


## Place la carte à droite du gardien ; l'ensemble est centré sur les écrans larges.
func _layout() -> void:
	_relayout_queued = false
	if _card == null:
		return
	var w := size.x if size.x > 0 else 1280.0
	var h := size.y if size.y > 0 else 720.0
	var side := _side()
	var card_w := clampf(w - side - 60, 640, 900)
	var x0 := maxf(20.0 if not UiKit.phone else 10.0, (w - side - card_w) / 2.0)
	_frame.add_theme_constant_override("margin_left", int(x0 + side))
	_frame.add_theme_constant_override("margin_right", int(maxf(20.0, w - x0 - side - card_w)))
	# La carte prend la hauteur de son contenu (au plus tout l'écran ; au-delà, le corps défile).
	var need := _header.get_combined_minimum_size().y + _column.get_combined_minimum_size().y + 36
	if _footer.visible:
		need += _footer.get_combined_minimum_size().y
	var card_h := clampf(need, 300, h - 48)
	_frame.add_theme_constant_override("margin_top", 24)
	_frame.add_theme_constant_override("margin_bottom", int(h - 24 - card_h))
	_scene.queue_redraw()


## Après un changement de contenu (question suivante, bravo, étoiles) : la carte s'ajuste.
func _side() -> float:
	return SIDE_PHONE if UiKit.phone else SIDE


func _relayout() -> void:
	if not _relayout_queued:
		_relayout_queued = true
		_layout.call_deferred()


## Ciel, colline, herbe ; le gardien (colonne et cristal à la couleur de la matière)
## ou l'ami ; et la pointe de bulle qui relie la carte au gardien.
func _draw_scene() -> void:
	var w := _scene.size.x
	var h := _scene.size.y
	_scene.draw_rect(Rect2(Vector2.ZERO, _scene.size), SKY)
	for cloud in [Vector3(0.18, 0.16, 1.0), Vector3(0.62, 0.09, 0.8), Vector3(0.9, 0.22, 0.9)]:
		var c := Vector2(w * cloud.x, h * cloud.y)
		for blob in [Vector3(-38, 6, 30), Vector3(0, -6, 40), Vector3(40, 6, 30)]:
			_scene.draw_circle(c + Vector2(blob.x, blob.y) * cloud.z, blob.z * cloud.z, Color(1, 1, 1, 0.55))
	var hill := PackedVector2Array()
	for i in 41:
		var a := PI + PI * i / 40.0
		hill.append(Vector2(w * 0.5 + cos(a) * w * 0.75, h + 40 + sin(a) * 320))
	_scene.draw_colored_polygon(hill, HILL)
	_scene.draw_rect(Rect2(0, h - 210, w, 210), GRASS)
	if _card == null:
		return
	var feet := Vector2(_card.position.x - _side() / 2.0, h - 70)
	_scene.draw_set_transform(feet + Vector2(0, 8), 0.0, Vector2(1, 0.22))
	_scene.draw_circle(Vector2.ZERO, 70.0 if UiKit.phone else 105.0, Color(0.15, 0.3, 0.12, 0.45))
	_scene.draw_set_transform(Vector2.ZERO)
	if _keeper:
		var ks := _keeper.get_size()
		_scene.draw_texture_rect(_keeper, Rect2(feet - Vector2(ks.x / 2.0, ks.y - 22), ks), false)
		if not bank.has("image"):
			_draw_crystal(feet + Vector2(0, -ks.y - 32), 1.3 if UiKit.phone else 1.9)
	# Pointe de la bulle, vers le cristal du gardien (ou la tête de l'ami).
	var head_y := feet.y - (_keeper.get_size().y + 32 if _keeper and not bank.has("image") else (_keeper.get_size().y * 0.7 if _keeper else 200.0))
	var tip_y := clampf(head_y, _card.position.y + 60, _card.position.y + _card.size.y - 40)
	var x := _card.position.x + 2
	_scene.draw_colored_polygon(PackedVector2Array([Vector2(x - 30, tip_y), Vector2(x, tip_y - 24), Vector2(x, tip_y + 24)]), UiKit.PAPER)


func _draw_crystal(center: Vector2, k: float) -> void:
	var top := center + Vector2(0, -19) * k
	var bottom := center + Vector2(0, 19) * k
	var left := center + Vector2(-13, 0) * k
	var right := center + Vector2(13, 0) * k
	_scene.draw_circle(center, 30 * k, Color(_color, 0.22))
	_scene.draw_colored_polygon(PackedVector2Array([top, left, center]), _color.lightened(0.35))
	_scene.draw_colored_polygon(PackedVector2Array([top, right, center]), _color)
	_scene.draw_colored_polygon(PackedVector2Array([bottom, left, center]), _color)
	_scene.draw_colored_polygon(PackedVector2Array([bottom, right, center]), _color.darkened(0.25))
	_scene.draw_polyline(PackedVector2Array([top, right, bottom, left, top]), Color.WHITE, 4.0)


## Un cristal par question : doré quand elle est réussie.
func _draw_gems() -> void:
	var done := index + (1 if _solved else 0)
	for i in questions.size():
		var c := Vector2(14 + i * 28, 16)
		var pts := PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, -3), c + Vector2(0, 13), c + Vector2(-9, -3)])
		if i < done:
			_gems.draw_colored_polygon(pts, UiKit.GOLD)
		pts.append(pts[0])
		_gems.draw_polyline(pts, Color.WHITE, 2.5)


func _draw_cross(b: Button) -> void:
	var c := b.size / 2.0
	b.draw_line(c + Vector2(-9, -9), c + Vector2(9, 9), Color.WHITE, 4.0, true)
	b.draw_line(c + Vector2(9, -9), c + Vector2(-9, 9), Color.WHITE, 4.0, true)


## Bouton d'action (indice, valider, suivant) : une couleur pleine, texte blanc.
func _action(text: String, width: int, color: Color) -> Button:
	var b := UiKit.button(text, width)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", UiKit._box(color, 16))
	b.add_theme_stylebox_override("hover", UiKit._box(color.lightened(0.12), 16))
	b.add_theme_stylebox_override("pressed", UiKit._box(color.darkened(0.15), 16))
	return b


## Le bandeau de Plume : jaune pour l'aide, vert pour « Bravo ».
func _set_help(mood: String) -> void:
	var bg := HELP
	var ink := HELP_INK
	if mood == "bravo":
		bg = Color("dff3e5")
		ink = Color("1d5e37")
	elif mood == "erreur":
		bg = Color("fbeeeb")
		ink = Color("8f3324")
	var box := UiKit._box(bg, 18)
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	_help.add_theme_stylebox_override("panel", box)
	_feedback.add_theme_color_override("font_color", ink)


## Bouton de réponse : la lettre (A, B, C…) dans un carré à gauche, le texte ensuite.
func _answer_button(text: String, letter: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 78 if UiKit.phone else 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 29 if UiKit.phone else 25)
	var badge := Label.new()
	badge.text = letter
	badge.name = "lettre"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 22)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.anchor_top = 0.5
	badge.anchor_bottom = 0.5
	badge.offset_left = 14
	badge.offset_right = 58
	badge.offset_top = -22
	badge.offset_bottom = 22
	b.add_child(badge)
	_style_answer(b, "")
	return b


## Les états d'une réponse : "" (à toucher), "bon" (vert), "faux" (rouge, barré).
## Une réponse cochée (mode « plusieurs ») est bleue ; une réponse éteinte, grise.
func _style_answer(b: Button, state: String) -> void:
	var looks := {
		"": [Color.WHITE, Color("d9d2c0"), TEXT, Color("e3ecf8"), Color("2f6fb0")],
		"bon": [Color("dff3e5"), Color("2e8a52"), Color("1d5e37"), Color("2e8a52"), Color.WHITE],
		"faux": [Color("fbeeeb"), Color("e3b4ab"), Color("8f3324"), Color("f3d3cc"), Color("a3392a")],
		"choisi": [Color("e3ecf8"), Color("2f6fb0"), TEXT, Color("2f6fb0"), Color.WHITE],
	}
	var look: Array = looks[state]
	var normal := _answer_box(look[0], look[1])
	if state == "":
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", _answer_box(Color.WHITE, _color))
		b.add_theme_stylebox_override("pressed", _answer_box(Color("e3ecf8"), Color("2f6fb0")))
		b.add_theme_stylebox_override("hover_pressed", _answer_box(Color("e3ecf8"), Color("2f6fb0")))
		b.add_theme_stylebox_override("disabled", _answer_box(Color("f6f2e8"), Color("e4ddcc")))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, TEXT)
		b.add_theme_color_override("font_disabled_color", Color("5f6578"))
	else:
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(st, normal)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			b.add_theme_color_override(c, look[2])
	var badge: Label = b.get_node("lettre")
	var square := UiKit._box(look[3], 12)
	square.set_content_margin_all(0)
	badge.add_theme_stylebox_override("normal", square)
	badge.add_theme_color_override("font_color", look[4])
	if state == "faux" and not b.has_node("barre"):
		var font := b.get_theme_font("font")
		var line := ColorRect.new()
		line.name = "barre"
		line.color = look[2]
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var width := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		line.anchor_top = 0.5
		line.anchor_bottom = 0.5
		line.offset_left = 72
		line.offset_right = 72 + minf(width, 520)
		line.offset_top = -1.5
		line.offset_bottom = 1.5
		b.add_child(line)


func _answer_box(bg: Color, border: Color) -> StyleBoxFlat:
	var box := UiKit._box(bg, 18, border)
	box.content_margin_left = 74
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	box.shadow_color = Color(0.06, 0.12, 0.24, 0.12)
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, 4)
	return box


func current() -> Dictionary:
	return questions[index] if index < questions.size() else {}


func _show_question() -> void:
	var q := current()
	hints_used = 0
	_failed = false
	_solved = false
	_started_ms = Time.get_ticks_msec()
	_progress.text = "%s · question %d sur %d" % [bank.get("discipline", ""), index + 1, questions.size()]
	_gems.queue_redraw()
	_relayout()
	_question.text = q.get("question", "")
	_feedback.text = "Touche une réponse, puis « Valider ». Si tu bloques, demande un indice !"
	_set_help("")
	_next.visible = false
	_hint.visible = true
	_hint.disabled = false
	_placed = []
	_selected = {}
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for child in _order_row.get_children():
		child.queue_free()
	var tex: Texture2D = load("res://assets/images/%s.svg" % q["image"]) if q.has("image") else null
	_picture.texture = tex
	_picture.visible = tex != null
	_listen.visible = can_listen(q)
	_listen.text = "Écouter"
	_listen.custom_minimum_size.x = 150
	var kind := type_of(q)
	_order_row.visible = kind == "ordre"
	_validate.visible = kind != "ordre"
	_validate.disabled = kind == "choix"   # « choix » : d'abord toucher une réponse
	_picked = ""
	_picked_button = null
	if kind == "ordre":
		_order_row.add_child(_order_hint())
	var choices: Array = (q.get("elements", []) if kind == "ordre" else q.get("choix", [])).duplicate()
	choices.shuffle()
	var longest := 0
	for c in choices:
		longest = maxi(longest, String(c).length())
	# Réponses courtes : deux colonnes ; longues : une seule, sur toute la largeur.
	# Avec une image, les boutons sont un peu plus bas pour que tout tienne à l'écran.
	_choices.columns = 2 if longest <= 22 else 1
	for i in choices.size():
		var c: String = String(choices[i])
		var b := _answer_button(c, LETTERS[i % LETTERS.length()])
		if tex != null or choices.size() > 4:
			b.custom_minimum_size.y = 64 if UiKit.phone else 58
		match kind:
			"ordre":
				b.pressed.connect(place.bind(String(c), b))
			"plusieurs":
				b.toggle_mode = true
				b.toggled.connect(_on_toggled.bind(String(c)))
			_:
				b.pressed.connect(pick_answer.bind(String(c), b))
		_choices.add_child(b)
	if kind == "plusieurs":
		_feedback.text = "Il y a plusieurs bonnes réponses : touche-les toutes, puis « Valider »."
	elif kind == "ordre":
		_feedback.text = "Touche les réponses dans le bon ordre."


func _order_hint() -> Label:
	var l := UiKit.label("Ton ordre :", 20, UiKit.MUTED, false)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## L'enfant choisit une réponse (aussi utilisé par les tests).
func choose(answer: String, button: Button = null) -> bool:
	var q := current()
	if q.is_empty() or _solved:
		return false
	if type_of(q) != "choix":
		return false
	# La réponse choisie (en bleu) est maintenant vérifiée : on oublie le choix.
	if _picked_button and is_instance_valid(_picked_button) and _picked_button.text != answer and not _picked_button.disabled:
		_style_answer(_picked_button, "")
	_picked = ""
	_picked_button = null
	_validate.disabled = true
	if answer == q.get("reponse", ""):
		_mark(answer, true)
		_succeed(button)
		return true
	# Erreur : on barre la réponse et on aide.
	_mark(answer, false)
	_fail(button, "")
	return false


## Mode « ordre » : l'enfant touche l'élément suivant (aussi utilisé par les tests).
func place(item: String, button: Button = null) -> bool:
	var q := current()
	if q.is_empty() or _solved or type_of(q) != "ordre":
		return false
	var items: Array = q.get("elements", [])
	if _placed.size() >= items.size() or item != String(items[_placed.size()]):
		_fail(button, "Ce n'est pas le suivant. ")
		return false
	_placed.append(item)
	var chip := UiKit.label("%d. %s" % [_placed.size(), item], 21, Color.WHITE, false)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit._box(GOOD, 10))
	box.add_child(chip)
	_order_row.add_child(box)
	for b in _choices.get_children():
		if b.text == item:
			b.disabled = true
			_style_answer(b, "bon")
	if _placed.size() == items.size():
		_succeed(button)
	else:
		Sons.play("clic")
	return true


## Mode « plusieurs » : coche ou décoche une réponse (aussi utilisé par les tests).
func toggle(answer: String) -> void:
	for b in _choices.get_children():
		if b.text == answer and not b.disabled:
			b.button_pressed = not b.button_pressed   # appelle _on_toggled


func _on_toggled(on: bool, answer: String) -> void:
	if on:
		_selected[answer] = true
	else:
		_selected.erase(answer)


## Mode « choix » : l'enfant touche une réponse (elle devient bleue) ; « Valider » la vérifie.
## Toucher une autre réponse change le choix. Évite les erreurs d'un doigt qui glisse.
func pick_answer(answer: String, button: Button = null) -> void:
	if _solved or type_of(current()) != "choix":
		return
	for b in _choices.get_children():
		if b.text == answer:
			button = b
	if _picked_button and is_instance_valid(_picked_button) and not _picked_button.disabled:
		_style_answer(_picked_button, "")
	_picked = answer
	_picked_button = button
	if button:
		_style_answer(button, "choisi")
	_validate.disabled = false
	Sons.play("clic")


## Choisit une réponse au clavier : touches A, B, C, D… (comme les lettres des réponses).
func pick_letter(letter: String) -> void:
	var i := LETTERS.find(letter.to_upper())
	if i < 0 or i >= _choices.get_child_count():
		return
	var b: Button = _choices.get_child(i)
	if b.disabled:
		return
	if type_of(current()) == "plusieurs":
		toggle(b.text)
	elif type_of(current()) == "ordre":
		place(b.text, b)
	else:
		pick_answer(b.text, b)


## « Valider » : vérifie la réponse choisie (mode « choix ») ou les réponses cochées
## (mode « plusieurs »).
func validate() -> bool:
	var q := current()
	if q.is_empty() or _solved:
		return false
	if type_of(q) == "choix":
		if _picked == "":
			return false
		return choose(_picked, _picked_button)
	if type_of(q) != "plusieurs":
		return false
	var good: Array = q.get("reponses", [])
	var wrong: Array = _selected.keys().filter(func(a): return not good.has(a))
	var missing: Array = good.filter(func(a): return not _selected.has(a))
	if wrong.is_empty() and missing.is_empty():
		for a in good:
			_mark(a, true)
		_validate.disabled = true
		_succeed(_validate)
		return true
	# Les mauvaises réponses cochées sont barrées ; les bonnes restent cochées.
	for a in wrong:
		_selected.erase(a)
		_mark(a, false)
	var why := ""
	if not wrong.is_empty():
		why = "Une réponse cochée n'est pas bonne. " if wrong.size() == 1 else "%d réponses cochées ne sont pas bonnes. " % wrong.size()
	if not missing.is_empty():
		why += "Il manque une bonne réponse. " if missing.size() == 1 else "Il manque %d bonnes réponses. " % missing.size()
	_fail(_validate, why)
	return false


## Joue la bonne réponse de la question affichée, quel que soit son mode (tests, captures).
func solve_current() -> bool:
	var q := current()
	match type_of(q):
		"ordre":
			for e in q.get("elements", []).slice(_placed.size()):
				place(String(e))
		"plusieurs":
			for a in _selected.keys():
				if not q.get("reponses", []).has(a):
					toggle(a)
			for a in q.get("reponses", []):
				if not _selected.has(a):
					toggle(a)
			validate()
		_:
			choose(String(q.get("reponse", "")))
	return _solved


## Fait une erreur sur la question affichée (tests, captures).
func answer_wrong() -> bool:
	var q := current()
	match type_of(q):
		"ordre":
			var items: Array = q.get("elements", [])
			return place(String(items[items.size() - 1]))
		"plusieurs":
			toggle(String(q.get("choix", []).filter(func(c): return not q.get("reponses", []).has(c))[0]))
			return validate()
		_:
			return choose(String(q.get("choix", []).filter(func(c): return c != q.get("reponse", ""))[0]))


func _succeed(button: Button) -> void:
	var q := current()
	var duration := (Time.get_ticks_msec() - _started_ms) / 1000.0
	_solved = true
	GameState.mark_question_solved(key(bank.get("id", ""), q))
	if not _failed:
		stars += 1
		GameState.record_attempt(q["competence"], true, hints_used, duration)
	Sons.play("bonne")
	if button:
		Effects.spawn(self, button.global_position + button.size / 2.0 - global_position, "sparkle", 16)
	_set_help("bravo")
	_feedback.text = ("Bravo, du premier coup ! " if not _failed else "Bravo ! ") + String(q.get("explication", ""))
	for b in _choices.get_children():
		b.disabled = true
	_hint.disabled = true
	_hint.visible = false
	# Une réponse en anglais peut maintenant s'écouter.
	_listen.visible = can_listen(q, true)
	_listen.text = "Écouter la réponse"
	_listen.custom_minimum_size.x = 250
	_gems.queue_redraw()
	_relayout()
	_validate.visible = false
	_next.text = "Question suivante" if index + 1 < questions.size() else "Terminer"
	_next.visible = true


## Une erreur : enregistrée une seule fois par question, puis un indice.
func _fail(button: Button, why: String) -> void:
	var q := current()
	if not _failed:
		_failed = true
		GameState.record_attempt(q["competence"], false, hints_used, (Time.get_ticks_msec() - _started_ms) / 1000.0)
	Sons.play("erreur")
	if button:
		_shake(button)
	_relayout()
	_set_help("")
	_feedback.text = "Pas encore ! " + why + "Indice : " + String(q.get("indice", "relis bien la question."))


func _mark(answer: String, good: bool) -> void:
	for b in _choices.get_children():
		if b.text == answer:
			_style_answer(b, "bon" if good else "faux")
			if not good:
				b.set_pressed_no_signal(false)
				b.disabled = true


func _on_hint() -> void:
	_relayout()
	hints_used += 1
	_set_help("")
	_feedback.text = "Indice : " + String(current().get("indice", ""))


## Clavier : A, B, C, D… choisit une réponse ; Entrée = « Valider », puis « Question
## suivante », « Terminer », et « Continuer » à la fin de la série.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and _results == null and not _solved:
		var letter := OS.get_keycode_string(event.keycode)
		if letter.length() == 1 and LETTERS.contains(letter.to_upper()):
			get_viewport().set_input_as_handled()
			pick_letter(letter)
			return
	if not UiKit.is_enter(event, get_viewport()):
		return
	if _results != null:
		get_viewport().set_input_as_handled()
		_finish()
	elif _next != null and _next.visible:
		get_viewport().set_input_as_handled()
		_on_next()
	elif _validate != null and _validate.visible and not _validate.disabled:
		get_viewport().set_input_as_handled()
		validate()


func _on_next() -> void:
	if index >= questions.size():
		return
	index += 1
	if index >= questions.size():
		_show_results()
		return
	Sons.play("clic")
	_show_question()


## Fin de série : les étoiles gagnées apparaissent une à une.
func _show_results() -> void:
	for child in _column.get_children():
		child.visible = false
	_footer.visible = false
	_gems.queue_redraw()
	_relayout()
	_results = Control.new()
	_results.set_script(load("res://scripts/puzzles/quiz_stars.gd"))
	_results.custom_minimum_size = Vector2(0, 150)
	_results.earned = stars
	_results.total = questions.size()
	_column.add_child(_results)
	var text := "Série terminée ! "
	if stars == questions.size():
		text += "Tout juste du premier coup, bravo !"
	elif stars > 0:
		text += "Chaque bonne réponse du premier coup donne une étoile."
	else:
		text += "Tu as trouvé toutes les réponses. La prochaine fois, vise une étoile !"
	var line := UiKit.label(text, 22, UiKit.INK)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(line)
	if stars > 0:
		var reward := UiKit.label("+%d étincelle%s" % [stars, "s" if stars > 1 else ""], 26, Color("b8860b"))
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(reward)
	# Où en est le cristal du gardien (ce que Plume disait avant, ici sans dialogue).
	if offer_more:
		var p := crystal_progress()
		var info := UiKit.label("", 21, MUTED_TEXT)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if p.x >= p.y:
			info.text = "Cristal : toutes les questions sont réussies !"
		else:
			info.text = "Cristal : %d question%s réussie%s sur %d" % [p.x, "s" if p.x > 1 else "", "s" if p.x > 1 else "", p.y]
		_column.add_child(info)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	_column.add_child(buttons)
	if offer_more:
		var more := _action("Encore 3 questions", 280, GOOD)
		more.name = "encore"
		more.pressed.connect(continue_series)
		buttons.add_child(more)
		var back := _action("Retour sur l'île", 250, Color("1f2c52"))
		back.name = "retour"
		back.pressed.connect(_finish)
		buttons.add_child(back)
	else:
		var go := _action("Continuer", 240, GOOD)
		go.pressed.connect(_finish)
		buttons.add_child(go)
	Sons.play("recompense" if stars == questions.size() else "bonne")


## « Encore 3 questions » : la série compte (étoiles, cristal), puis une nouvelle série
## du même gardien s'ouvre.
func continue_series() -> void:
	again = true
	_finish()


## Questions réussies / questions à réussir dans cette banque, au niveau de l'enfant.
func crystal_progress() -> Vector2i:
	var pool := pool_for(bank.get("questions", []), GameState.level)
	var done := pool.filter(func(q): return GameState.is_question_solved(key(bank.get("id", ""), q))).size()
	return Vector2i(done, pool.size())


func _finish() -> void:
	if _finished_sent:
		return
	_finished_sent = true
	finished.emit(bank.get("id", ""))


func is_showing_results() -> bool:
	return _results != null


func _shake(control: Control) -> void:
	var x := control.position.x
	var tween := create_tween()
	for dx in [-10.0, 10.0, -6.0, 6.0, 0.0]:
		tween.tween_property(control, "position:x", x + dx, 0.05)


## « Écouter » ne lit que de l'anglais, et seulement si l'appareil a une voix anglaise :
## - avant la bonne réponse, le champ « audio » (le mot à traduire, la question en anglais),
##   qui ne doit jamais contenir la réponse ;
## - une fois la bonne réponse trouvée, le champ « audio_reponse » (la réponse en anglais).
## Les questions en français ne sont jamais lues : les voix de synthèse des navigateurs sont
## peu agréables.
func listen_text(q: Dictionary, solved := false) -> String:
	var audio: Dictionary = q.get("audio_reponse" if solved else "audio", {})
	if String(audio.get("langue", "")) != "en":
		return ""
	return String(audio.get("texte", ""))


func can_listen(q: Dictionary, solved := false) -> bool:
	return listen_text(q, solved) != "" and _voice_for("en") != ""


## Lit le mot ou la phrase en anglais avec la voix anglaise de l'appareil.
func _on_listen() -> void:
	var text := listen_text(current(), _solved)
	if text == "" or _voice_for("en") == "":
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, _voice_for("en"))


## Ce qu'une question donne comme bonne(s) réponse(s) (pour vérifier qu'« audio » ne la lit pas).
static func answers_of(q: Dictionary) -> Array:
	match type_of(q):
		"ordre":
			return q.get("elements", [])
		"plusieurs":
			return q.get("reponses", [])
	return [q.get("reponse", "")]


func _voice_for(language: String) -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices_for_language(language)
	return voices[0] if not voices.is_empty() else ""
