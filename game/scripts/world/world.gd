extends Node2D
## Une zone de l'île : la carte isométrique, le héros, Plume et les interactions.
## Toucher le sol déplace le héros (chemin calculé automatiquement) ;
## les flèches du clavier le déplacent case par case.
## On y ramasse des étincelles, on coupe des buissons, on rallume les cristaux des gardiens.

signal time_exhausted

const PlayerScript := preload("res://scripts/world/player.gd")
const PlumeScript := preload("res://scripts/world/plume.gd")
const PropScript := preload("res://scripts/world/prop.gd")
const GroundScript := preload("res://scripts/world/ground.gd")
const ButterflyScript := preload("res://scripts/world/butterfly.gd")
const Effects := preload("res://scripts/world/effects.gd")
const DialogueBox := preload("res://scripts/ui/dialogue_box.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const BridgePuzzle := preload("res://scripts/puzzles/pont_a_poids.gd")
const Quiz := preload("res://scripts/puzzles/quiz.gd")
const GARDIEN_LETTERS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
const ParentGate := preload("res://scripts/parent/parent_gate.gd")
const ParentDashboard := preload("res://scripts/parent/parent_dashboard.gd")
const Arcade := preload("res://scripts/minigames/arcade.gd")
const TravelMap := preload("res://scripts/ui/travel_map.gd")

const FIRST_WORLD := "pied_des_montagnes"
const FRIEND_SERIES := 2
const FriendScript := preload("res://scripts/world/friend.gd")

## Émis quand l'enfant passe au monde suivant (le coffre ouvert) : main.gd charge la carte.
signal next_world(world_id: String)
## Émis quand le parent veut changer d'enfant (depuis l'espace parents) : main.gd s'en occupe.
signal child_change_requested

@export var map_id := "pied_des_montagnes"

var map: Dictionary = {}
var grid: Array[String] = []
var astar := AStarGrid2D.new()
var player: Node2D
var plume: Node2D
var ground: Node2D
var entities: Node2D
var props: Dictionary = {}          ## case -> nœud du décor
var special: Dictionary = {}        ## lettre -> case (P, L, B, C, M)
var gardiens: Dictionary = {}       ## case -> identifiant de la banque de questions
var gardien_cells: Dictionary = {}  ## chacune des 4 cases d'un pilier -> case du gardien
var bushes: Dictionary = {}         ## case -> true si le buisson cache une étincelle
var sparks: Dictionary = {}         ## case -> étincelle posée par terre
var hud: Control
var ui: CanvasLayer
var dialogue: Control
var overlay: Control                ## énigme ou écran parent ouvert
var friends: Dictionary = {}       ## identifiant -> ami (friend.gd)
var _pending := ""                  ## action à faire en arrivant ("puzzle", "chest", "gardien:x,y"…)
var _input_this_frame := false


const ARROWS := {
	"ui_up": Vector2i(0, -1), "ui_down": Vector2i(0, 1),
	"ui_left": Vector2i(-1, 0), "ui_right": Vector2i(1, 0),
}


func _ready() -> void:
	# Après le héros : quand il atteint une case, le pas suivant part dans la même image
	# (pas d'à-coup quand on garde une flèche enfoncée).
	process_priority = 1
	map = ContentDB.get_map(map_id)
	grid.assign(map.get("lignes", []))
	_build_world()
	_build_ui()
	update_objective()
	Sons.start_music()
	if lit_crystals() == gardiens.size():
		GameState.complete_world(map_id)   # monde déjà terminé (sauvegarde existante)
		hud.update_travel()
	GameState.play_time_exhausted.connect(_on_time_exhausted)
	if not GameState.has_flag(wflag("intro_vue")):
		GameState.set_flag(wflag("intro_vue"))
		talk("accueil")


# ============================ Construction ============================

func _build_world() -> void:
	ground = Node2D.new()
	ground.set_script(GroundScript)
	ground.grid = grid
	ground.theme = map.get("theme", "")
	ground.bridge_repaired = GameState.has_flag(wflag("pont_repare"))
	add_child(ground)

	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)

	astar.region = Rect2i(0, 0, grid[0].length(), grid.size())
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()

	for y in grid.size():
		for x in grid[y].length():
			var cell := Vector2i(x, y)
			var ch := grid[y][x]
			if ch in ["P", "L", "B", "C", "M"]:
				special[ch] = cell
			match ch:
				"T":
					_add_prop(cell, "tree").variant = int(GroundScript.cell_hash(cell, 99) * 4.0)
				"C":
					var chest := _add_prop(cell, "chest")
					chest.opened = GameState.pages.has(map.get("fiche_coffre", ""))
				"B":
					var socle := _add_prop(cell, "socle")
					socle.label_text = "?"
				"M":
					_add_prop(cell, "stone")
				"R":
					_add_prop(cell, "rock").variant = cell.x + cell.y
				"b", "g":
					if not GameState.has_flag(_key("buisson", cell)):
						_add_prop(cell, "bush").variant = 0 if ch == "g" else 1   # les buissons à baies cachent une étincelle
						bushes[cell] = ch == "g"
					elif ch == "g" and not GameState.has_flag(_key("etincelle", cell)):
						_add_spark(cell)
				"*":
					if not GameState.has_flag(_key("etincelle", cell)):
						_add_spark(cell)
			if ch in GARDIEN_LETTERS and map.get("gardiens", {}).has(ch):
				var bank_id: String = map["gardiens"][ch]
				var bank := ContentDB.get_questions(bank_id)
				var g := _add_prop(cell, "gardien")
				g.color = DashboardData.color_for(bank.get("discipline", ""))
				g.label_text = String(bank.get("sigle", String(bank.get("discipline", "?")).substr(0, 1)))
				gardiens[cell] = bank_id
				_refresh_gardien(cell)
			astar.set_point_solid(cell, not is_walkable(cell))
	for cell in gardiens:
		_make_big_gardien(cell)

	player = Node2D.new()
	player.set_script(PlayerScript)
	entities.add_child(player)
	player.place_at(special.get("P", Vector2i(1, 1)))
	player.hat = GameState.hat()
	player.arrived.connect(_on_arrived)
	player.stepped.connect(_on_stepped)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	player.add_child(camera)

	plume = Node2D.new()
	plume.set_script(PlumeScript)
	plume.position = Iso.to_screen(special.get("L", Vector2i(2, 2)))
	plume.target = player
	entities.add_child(plume)
	_add_butterflies()
	_add_friends()


## Le pilier du savoir occupe 2 × 2 cases : celle de son chiffre sur la carte et trois cases
## d'herbe à côté (choisies pour ne couper aucun chemin). Il est dessiné en grand, au milieu.
const GARDIEN_SIZE := 1.8

func _make_big_gardien(cell: Vector2i) -> void:
	for corner in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(0, 0), Vector2i(-1, 0)]:
		var block: Array[Vector2i] = []
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			block.append(cell + corner + d)
		var free := block.all(func(c): return c == cell or (cell_char(c) in [".", "f"] and not gardien_cells.has(c)))
		if not free:
			continue
		var center := Vector2.ZERO
		for c in block:
			center += Iso.to_screen(c) / 4.0
			gardien_cells[c] = cell
			astar.set_point_solid(c, true)
		props[cell].position = center
		props[cell]._base_y = center.y
		props[cell].big = GARDIEN_SIZE
		return
	gardien_cells[cell] = cell   # pas de place : il reste sur une seule case


## Les cases occupées par le pilier de ce gardien.
func gardien_block(cell: Vector2i) -> Array[Vector2i]:
	var block: Array[Vector2i] = []
	for c in gardien_cells:
		if gardien_cells[c] == cell:
			block.append(c)
	return block


## Les amis du monde (« amis » dans la carte : identifiant -> case de leur maison).
func _add_friends() -> void:
	var homes: Dictionary = map.get("amis", {})
	for id in homes:
		var data := ContentDB.get_friend(id)
		if data.is_empty():
			continue
		var f := Node2D.new()
		f.set_script(FriendScript)
		f.id = id
		f.image = data.get("image", "ami_ecureuil")
		f.home = Vector2i(int(homes[id][0]), int(homes[id][1]))
		f.world = self
		f.has_riddles = friend_progress(id).x < friend_progress(id).y
		entities.add_child(f)
		friends[id] = f


## Énigmes d'un ami résolues / à résoudre pour le niveau de l'enfant.
func friend_progress(id: String) -> Vector2i:
	var data := ContentDB.get_friend(id)
	var pool: Array = Quiz.pool_for(data.get("questions", []), GameState.level)
	var solved := pool.filter(func(q): return GameState.is_question_solved(Quiz.key(data.get("id", id), q))).size()
	return Vector2i(solved, pool.size())


## Aller parler à un ami : le héros s'arrête à côté de lui.
func go_to_friend(id: String) -> void:
	var f: Node2D = friends.get(id)
	if f == null:
		return
	_release_friends()
	f.busy = true
	var path := path_to(f.cell)
	if path.size() > 1:
		path.pop_back()
	if path.is_empty():
		f.busy = false
		return
	_pending = "ami:" + id
	player.follow(path)


## Les amis qui attendaient le héros reprennent leur promenade.
func _release_friends() -> void:
	if overlay != null or dialogue.is_open():
		return
	for f in friends.values():
		f.busy = false


func talk_to_friend(id: String) -> void:
	var f: Node2D = friends.get(id)
	if f == null:
		return
	var data := ContentDB.get_friend(id)
	f.busy = true
	f.look_at_cell(player.cell)
	f.hop()
	if absf(f.position.x - player.position.x) > 1.0:
		player.facing = signf(f.position.x - player.position.x)
	Sons.play("clic")
	var p := friend_progress(id)
	var key := "bonjour" if p.x < p.y else "revoir"
	dialogue.show_lines(_friend_lines(data, key), data.get("nom", "Un ami"))
	await dialogue.finished
	open_friend_quiz(id)


## Un ami pose 2 énigmes à la fois (d'abord celles pas encore résolues).
func open_friend_quiz(id: String) -> void:
	var quiz := Control.new()
	quiz.set_script(Quiz)
	ui.add_child(quiz)
	quiz.setup(ContentDB.get_friend(id), GameState.level, null, FRIEND_SERIES)
	quiz.finished.connect(func(_bank): _on_friend_quiz_finished(id))
	quiz.closed.connect(_on_friend_quiz_closed.bind(id))
	overlay = quiz


func _on_friend_quiz_closed(id: String) -> void:
	_close_overlay()
	if friends.has(id):
		friends[id].busy = false


func _on_friend_quiz_finished(id: String) -> void:
	var earned: int = overlay.stars if overlay and overlay.get_script() == Quiz else 0
	_close_overlay()
	var data := ContentDB.get_friend(id)
	var f: Node2D = friends[id]
	var p := friend_progress(id)
	f.has_riddles = p.x < p.y
	f.hop()
	var lines := _friend_lines(data, "merci" if p.x < p.y else "tout_resolu")
	# Les énigmes des amis rapportent double : 2 étincelles par bonne réponse du premier coup.
	if earned > 0:
		award_sparks(earned * 2, lines, data.get("nom", "Un ami"))
	else:
		dialogue.show_lines(lines, data.get("nom", "Un ami"))
	await dialogue.finished
	f.busy = false


func _friend_lines(data: Dictionary, key: String) -> PackedStringArray:
	var lines := PackedStringArray()
	for line in data.get(key, []):
		lines.append(String(line).format({"prenom": GameState.child_name}))
	return lines


## Quelques papillons au-dessus des fleurs (au plus un par massif, six en tout).
func _add_butterflies() -> void:
	var colors := [Color("ee7fac"), Color("f2c75c"), Color("74b9ff"), Color("b18cf0"), Color.WHITE, Color("fd9644")]
	var count := 0
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] != "f" or count >= 6:
				continue
			if x > 0 and grid[y][x - 1] == "f":
				continue
			var b := Node2D.new()
			b.set_script(ButterflyScript)
			b.home = Iso.to_screen(Vector2i(x, y))
			b.color = colors[count % colors.size()]
			b.avoid = player
			entities.add_child(b)
			count += 1


func _add_spark(cell: Vector2i) -> Node2D:
	var spark := _add_prop(cell, "spark")
	props.erase(cell)
	sparks[cell] = spark
	return spark


func _key(prefix: String, cell: Vector2i) -> String:
	return wflag("%s_%d_%d" % [prefix, cell.x, cell.y])


## Nom d'un drapeau propre à ce monde (le premier monde garde les anciens noms,
## pour ne pas perdre les sauvegardes existantes).
func wflag(name: String) -> String:
	return name if map_id == FIRST_WORLD else "%s/%s" % [map_id, name]


## Répliques de Plume : celles de la carte (« textes ») remplacent celles de plume.json.
func _lines(key: String, values: Dictionary = {}) -> PackedStringArray:
	var own: Array = map.get("textes", {}).get(key, [])
	if own.is_empty():
		return ContentDB.get_lines(key, values)
	var lines := PackedStringArray()
	for line in own:
		lines.append(String(line).format(values))
	return lines


func _add_prop(cell: Vector2i, kind: String) -> Node2D:
	var prop := Node2D.new()
	prop.set_script(PropScript)
	prop.kind = kind
	prop.theme = map.get("theme", "")
	prop.position = Iso.to_screen(cell)
	entities.add_child(prop)
	props[cell] = prop
	return prop


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Control.new()
	hud.set_script(Hud)
	hud.parent_requested.connect(_open_parent_gate)
	hud.games_requested.connect(open_arcade)
	hud.travel_requested.connect(open_travel)
	ui.add_child(hud)
	dialogue = Control.new()
	dialogue.set_script(DialogueBox)
	ui.add_child(dialogue)
	# Le portrait et la couleur de chaque ami, pour ses dialogues.
	for id in ContentDB.friend_ids():
		var data := ContentDB.get_friend(id)
		dialogue.add_character(data.get("nom", "Un ami"), data.get("image", "ami_ecureuil"), Color(data.get("couleur", "#2f6fb0")))


# ============================ Carte ============================

func cell_char(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].length():
		return "o"
	return grid[cell.y][cell.x]


func is_walkable(cell: Vector2i) -> bool:
	if gardien_cells.has(cell):
		return false
	var ch := cell_char(cell)
	if ch == "=":
		return GameState.has_flag(wflag("pont_repare"))
	if ch == "b" or ch == "g":
		return not bushes.has(cell)
	return ch in [".", "s", "f", "p", "*", "P", "L", "B"]


## Chemin vers une case ; si elle est bloquée, vers la case libre voisine la plus proche.
func path_to(target: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = player.cell
	if is_walkable(target):
		return astar.get_id_path(start, target)
	var best: Array[Vector2i] = []
	# Un pilier du savoir : on peut s'arrêter à côté de n'importe laquelle de ses cases.
	var targets: Array[Vector2i] = [target]
	if gardien_cells.has(target):
		targets = gardien_block(gardien_cells[target])
	var around: Array[Vector2i] = []
	for t in targets:
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not around.has(t + dir):
				around.append(t + dir)
	for n in around:
		if not astar.region.has_point(n) or not is_walkable(n):
			continue
		var p := astar.get_id_path(start, n)
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	return best


# ============================ Commandes ============================

func _input(event: InputEvent) -> void:
	# Toute action de l'enfant (y compris dans une énigme) compte comme activité.
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenDrag:
		_input_this_frame = true


func _unhandled_input(event: InputEvent) -> void:
	if _ui_busy():
		return
	if event is InputEventScreenTouch and event.pressed:
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		_on_tap(point)


func _process(delta: float) -> void:
	var busy := _ui_busy()
	# Le temps compte pendant le jeu, les énigmes et les mini-jeux, pas dans l'espace parents.
	var in_puzzle: bool = overlay != null and overlay.get_script() in [BridgePuzzle, Quiz]
	var in_arcade: bool = overlay != null and overlay.get_script() == Arcade
	if overlay == null or in_puzzle or in_arcade:
		GameState.tick_play_time(delta, _input_this_frame or player.is_moving(), in_puzzle)
	_input_this_frame = false
	if busy or player.is_moving():
		return
	# Flèches : le héros avance tant que la touche reste enfoncée. Une touche maintenue
	# s'arrête devant un obstacle ; un nouvel appui sert à parler, couper, ouvrir…
	for a in ARROWS:
		if not Input.is_action_pressed(a):
			continue
		var target: Vector2i = player.cell + ARROWS[a]
		if is_walkable(target) or Input.is_action_just_pressed(a):
			_input_this_frame = true
			_on_cell_tapped(target, Input.is_action_just_pressed(a))
		break


func _ui_busy() -> bool:
	return dialogue.is_open() or overlay != null


func _on_tap(point: Vector2) -> void:
	if plume.hit(point):
		talk("aide_apres_pont" if GameState.has_flag(wflag("pont_repare")) else "aide_avant_pont")
		return
	for f in friends.values():
		if f.hit(point):
			go_to_friend(f.id)
			return
	if player.hit(point) and not player.is_moving():
		change_hat()
		return
	# Les piliers du savoir se touchent sur tout leur dessin (colonne et cristal).
	for cell in gardiens:
		if props[cell].hit(point):
			_on_cell_tapped(cell)
			return
	_on_cell_tapped(Iso.to_cell(point))


## Toucher une case : y aller, et agir en arrivant (énigme, coffre, gardien, ami…).
## `interact` est faux quand on garde une flèche enfoncée (on passe sans s'arrêter).
func _on_cell_tapped(cell: Vector2i, interact := true) -> void:
	_release_friends()
	if interact:
		for f in friends.values():
			if f.cell == cell:
				go_to_friend(f.id)
				return
	var ch := cell_char(cell)
	_pending = ""
	match ch:
		"=":
			if not GameState.has_flag(wflag("pont_repare")):
				cell = special["B"]
				_pending = "puzzle"
		"B":
			_pending = "puzzle"
		"C":
			_pending = "chest"
		"M":
			_pending = "stone"
	if gardien_cells.has(cell):
		cell = gardien_cells[cell]
		_pending = "gardien:%d,%d" % [cell.x, cell.y]
	if bushes.has(cell):
		_pending = "buisson:%d,%d" % [cell.x, cell.y]
	var path := path_to(cell)
	if path.is_empty():
		_pending = ""
		return
	player.follow(path)


func _on_arrived(cell: Vector2i) -> void:
	var action := _pending
	_pending = ""
	match action:
		"puzzle":
			if not GameState.has_flag(wflag("pont_repare")):
				open_bridge_puzzle()
		"chest":
			_on_chest()
		"stone":
			_show_fiche(map.get("fiche_pierre", ""))
		_ when action.begins_with("ami:"):
			talk_to_friend(action.get_slice(":", 1))
		_ when action.begins_with("gardien:"):
			open_quiz(_cell_of(action))
		_ when action.begins_with("buisson:"):
			cut_bush(_cell_of(action))
		_:
			if cell == special.get("B") and not GameState.has_flag(wflag("pont_repare")):
				open_bridge_puzzle()


func _cell_of(action: String) -> Vector2i:
	var xy := action.get_slice(":", 1).split(",")
	return Vector2i(int(xy[0]), int(xy[1]))


# ============================ Interactions ============================

## Un coup de bâton : le buisson disparaît (et laisse parfois une étincelle).
func cut_bush(cell: Vector2i) -> void:
	if not bushes.has(cell):
		return
	var has_spark: bool = bushes[cell]
	bushes.erase(cell)
	player.swing(cell)
	Sons.play("coupe", 0.1)
	props[cell].queue_free()
	props.erase(cell)
	Effects.spawn(entities, Iso.to_screen(cell) + Vector2(0, -14), "leaves", 12)
	GameState.set_flag(_key("buisson", cell))
	astar.set_point_solid(cell, false)
	if has_spark:
		var spark := _add_spark(cell)
		spark.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(spark, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_stepped(cell: Vector2i) -> void:
	if sparks.has(cell):
		collect_spark(cell)


func collect_spark(cell: Vector2i) -> void:
	var spark: Node2D = sparks[cell]
	sparks.erase(cell)
	spark.queue_free()
	GameState.set_flag(_key("etincelle", cell))
	Sons.play("etincelle", 0.08)
	Effects.spawn(entities, Iso.to_screen(cell) + Vector2(0, -26), "sparkle", 10, "+1")
	award_sparks(1)


## Ajoute des étincelles ; un nouveau chapeau est annoncé par Plume.
func award_sparks(count: int, extra_lines := PackedStringArray(), speaker := "Plume") -> void:
	var unlocked: Array = GameState.add_sparks(count)
	hud.bump_sparks()
	var lines := extra_lines
	for h in unlocked:
		GameState.set_flag("chapeau", h["id"])
		player.hat = h["id"]
		player.hop()
		lines += _lines("chapeau_nouveau", {"prenom": GameState.child_name, "chapeau": h["nom"]})
	if not unlocked.is_empty():
		Sons.play("recompense")
		Effects.spawn(entities, player.position + Vector2(0, -70), "confetti", 30)
	if not lines.is_empty():
		dialogue.show_lines(lines, speaker)


## Toucher le héros : il change de chapeau (parmi ceux débloqués).
func change_hat() -> void:
	if GameState.unlocked_hats().size() < 2:
		talk("chapeau_aucun")
		return
	player.hat = GameState.next_hat()
	player.hop()
	Sons.play("clic")
	Effects.spawn(entities, player.position + Vector2(0, -70), "sparkle", 8)


## Questions réussies / questions à réussir chez ce gardien (pour le niveau de l'enfant).
func bank_progress(bank_id: String) -> Vector2i:
	var pool: Array = Quiz.pool_for(ContentDB.get_questions(bank_id).get("questions", []), GameState.level)
	var solved := pool.filter(func(q): return GameState.is_question_solved(Quiz.key(bank_id, q))).size()
	return Vector2i(solved, pool.size())


func world_progress() -> Vector2i:
	var total := Vector2i.ZERO
	for id in gardiens.values():
		total += bank_progress(id)
	return total


## Gardiens dont toutes les questions sont réussies (leur cristal brille).
func lit_crystals() -> int:
	return gardiens.values().filter(func(id): return _bank_complete(id)).size()


func _bank_complete(bank_id: String) -> bool:
	var p := bank_progress(bank_id)
	return p.x >= p.y


func _refresh_gardien(cell: Vector2i) -> void:
	var p := bank_progress(gardiens[cell])
	props[cell].progress = float(p.x) / maxf(1.0, p.y)
	props[cell].done = p.x >= p.y


## Le but du moment, affiché sous le compteur de pages.
func update_objective() -> void:
	var text := ""
	var p := world_progress()
	if not GameState.has_flag(wflag("pont_repare")):
		text = "Objectif : réparer le pont"
	elif p.x < p.y:
		text = "Objectif : réveiller les %d gardiens" % gardiens.size()
	elif not GameState.pages.has(map.get("fiche_coffre", "")):
		text = "Tous les cristaux brillent : ouvre le coffre !"
	else:
		text = "Monde terminé ! Le coffre mène au monde suivant."
	hud.set_objective(text)
	# Un cristal par gardien, rempli selon les questions réussies.
	var crystals: Array = []
	for id in gardiens.values():
		var bank := ContentDB.get_questions(id)
		var bp := bank_progress(id)
		var color := Color(bank["couleur"]) if bank.has("couleur") else DashboardData.color_for(bank.get("discipline", ""))
		crystals.append({"id": id, "couleur": color, "part": float(bp.x) / maxf(1.0, bp.y)})
	hud.set_crystals(crystals)
	_refresh_chest()


## Le coffre reste fermé à clé tant que tous les cristaux ne sont pas dorés.
func _refresh_chest() -> void:
	if not special.has("C") or not props.has(special["C"]):
		return
	var chest: Node2D = props[special["C"]]
	chest.locked = lit_crystals() < gardiens.size()
	chest.queue_redraw()


func talk(key: String) -> void:
	talk_with(key, {})


func talk_with(key: String, values: Dictionary) -> void:
	values["prenom"] = GameState.child_name
	dialogue.show_lines(_lines(key, values))


func open_bridge_puzzle() -> void:
	var puzzle := Control.new()
	puzzle.set_script(BridgePuzzle)
	ui.add_child(puzzle)
	puzzle.setup(ContentDB.get_puzzle(map.get("enigme_pont", "pont_a_poids")), GameState.level)
	puzzle.solved.connect(_on_bridge_solved)
	puzzle.closed.connect(_close_overlay)
	overlay = puzzle


## Ouvre la série de questions du gardien posé sur cette case.
func open_quiz(cell: Vector2i) -> void:
	var bank_id: String = gardiens.get(cell, "")
	if bank_id == "":
		return
	var quiz := Control.new()
	quiz.set_script(Quiz)
	ui.add_child(quiz)
	quiz.offer_more = true
	quiz.setup(ContentDB.get_questions(bank_id), GameState.level)
	quiz.finished.connect(_on_quiz_finished.bind(cell))
	quiz.closed.connect(_close_overlay)
	overlay = quiz


## Fin d'une série chez un gardien. Plume ne parle que s'il y a du nouveau (page du Grand
## Livre, monde terminé, chapeau gagné) : la progression du cristal est déjà affichée sur
## l'écran de fin de série. « Encore 3 questions » rouvre aussitôt le même gardien.
func _on_quiz_finished(bank_id: String, cell: Vector2i) -> void:
	var earned: int = overlay.stars if overlay and overlay.get_script() == Quiz else 0
	var again: bool = overlay.again if overlay and overlay.get_script() == Quiz else false
	_close_overlay()
	_series_end(bank_id, cell, earned)
	if again:
		if dialogue.is_open():
			# D'abord la nouvelle (page, chapeau…), puis la série suivante.
			dialogue.finished.connect(open_quiz.bind(cell), CONNECT_ONE_SHOT)
		else:
			open_quiz(cell)


func _series_end(bank_id: String, cell: Vector2i, earned: int) -> void:
	var bank := ContentDB.get_questions(bank_id)
	_refresh_gardien(cell)
	update_objective()
	var p := bank_progress(bank_id)
	var values := {"prenom": GameState.child_name, "gardien": bank.get("gardien", "Le gardien"),
		"reste": p.y - p.x, "faites": p.x, "total": p.y}
	if p.x < p.y or GameState.has_flag("gardien_fini_" + bank_id):
		_reward_series(earned, PackedStringArray())
		return
	# Toutes les questions de ce gardien sont réussies : il confie une page du
	# Grand Livre et son cristal s'illumine en doré.
	GameState.set_flag("gardien_fini_" + bank_id)
	GameState.add_page("page_" + bank_id)
	Sons.play("recompense")
	Effects.spawn(entities, props[cell].position + Vector2(0, -92 * props[cell].big), "sparkle", 24)
	Effects.spawn(entities, props[cell].position + Vector2(0, -92 * props[cell].big), "confetti", 30)
	player.hop()
	update_objective()
	var lines := _lines("gardien_page", values)
	if lit_crystals() == gardiens.size():
		lines += _lines("grand_final", values)
		Effects.spawn(ui, get_viewport_rect().size / 2.0, "confetti", 80)
		var game := GameState.complete_world(map_id)
		hud.update_travel()
		if game != "":
			var info: Dictionary = ContentDB.load_json("minijeux.json").get("minijeux", {}).get(game, {})
			lines += _lines("minijeu_debloque", {"prenom": GameState.child_name, "jeu": info.get("nom", game)})
	_reward_series(earned, lines)


func _reward_series(earned: int, lines: PackedStringArray) -> void:
	if earned > 0:
		award_sparks(earned, lines)
	elif not lines.is_empty():
		dialogue.show_lines(lines)


func _on_bridge_solved(summary: String) -> void:
	_close_overlay()
	GameState.set_flag(wflag("pont_repare"))
	ground.bridge_repaired = true
	Sons.play("pont")
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] == "=":
				Effects.spawn(entities, Iso.to_screen(Vector2i(x, y)), "sparkle", 12)
	update_objective()
	props[special["B"]].label_text = "OK"
	props[special["B"]].queue_redraw()
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] == "=":
				astar.set_point_solid(Vector2i(x, y), false)
	dialogue.show_lines(PackedStringArray([summary]) + _lines("aide_apres_pont"))


func _on_chest() -> void:
	var missing := gardiens.size() - lit_crystals()
	if missing > 0:
		Sons.play("erreur")
		props[special["C"]].shake()
		talk_with("coffre_ferme" if missing > 1 else "coffre_ferme_un", {"reste": missing})
		return
	var page_id: String = map.get("fiche_coffre", "")
	if not GameState.pages.has(page_id):
		await _open_chest()
	await go_to_next_world()


## Après le coffre : Plume annonce le monde suivant, puis la carte change.
func go_to_next_world() -> void:
	var next := next_world_id()
	if next == "":
		talk("monde_suivant_bientot")
		return
	var name := ""
	for w in ContentDB.load_json("minijeux.json").get("mondes", []):
		if w.get("id", "") == next:
			name = w.get("nom", next)
	talk_with("monde_suivant", {"monde": name})
	await dialogue.finished
	GameState.set_current_world(next)
	next_world.emit(next)


## Le monde qui suit celui-ci dans content/minijeux.json, s'il a déjà une carte.
func next_world_id() -> String:
	var ids: Array = ContentDB.load_json("minijeux.json").get("mondes", []).map(func(w): return w.get("id", ""))
	var i := ids.find(map_id)
	if i < 0 or i + 1 >= ids.size() or not ContentDB.has_map(ids[i + 1]):
		return ""
	return ids[i + 1]


func _open_chest() -> void:
	var page_id: String = map.get("fiche_coffre", "")
	var chest: Node2D = props[special["C"]]
	chest.opened = true
	chest.queue_redraw()
	Sons.play("ouvre")
	Effects.spawn(entities, chest.position + Vector2(0, -40), "sparkle", 18)
	player.hop()
	GameState.add_page(page_id)
	GameState.add_to_museum(page_id)
	dialogue.show_lines(_lines("coffre_ouvert", {"prenom": GameState.child_name}))
	await dialogue.finished
	_show_fiche(page_id)
	if dialogue.is_open():
		await dialogue.finished
	update_objective()


func _show_fiche(fiche_id: String) -> void:
	var fiche := ContentDB.get_fiche(fiche_id)
	if fiche.is_empty():
		return
	GameState.add_to_museum(fiche_id)
	dialogue.show_lines(PackedStringArray([fiche.get("texte", "")]), fiche.get("titre", "Découverte"), "stele")


func _open_parent_gate() -> void:
	var gate := Control.new()
	gate.set_script(ParentGate)
	ui.add_child(gate)
	gate.setup("Saisissez le code parent pour ouvrir l'espace parents.")
	gate.cancelled.connect(_close_overlay)
	gate.accepted.connect(func():
		_close_overlay()
		var panel := Control.new()
		panel.set_script(ParentDashboard)
		ui.add_child(panel)
		panel.closed.connect(_close_overlay)
		panel.switch_child.connect(func(): child_change_requested.emit())
		overlay = panel)
	overlay = gate


## L'arcade des mini-jeux (bouton « Mini-jeux » du bandeau).
func open_arcade() -> void:
	if _ui_busy():
		return
	var arcade := Control.new()
	arcade.set_script(Arcade)
	ui.add_child(arcade)
	arcade.closed.connect(_close_overlay)
	overlay = arcade


## La carte des îles (bouton « Îles » du bandeau) : on peut retourner sur une île déjà
## ouverte, par exemple pour revoir ses amis ou jouer dans un monde terminé.
func open_travel() -> void:
	if _ui_busy():
		return
	var travel := Control.new()
	travel.set_script(TravelMap)
	travel.current = map_id
	ui.add_child(travel)
	travel.closed.connect(_close_overlay)
	travel.chosen.connect(travel_to)
	overlay = travel


## Change d'île tout de suite (la partie est sauvegardée, le monde se recharge).
func travel_to(world_id: String) -> void:
	_close_overlay()
	if world_id == map_id or not GameState.world_unlocked(world_id):
		return
	GameState.set_current_world(world_id)
	GameState.save_game()
	next_world.emit(world_id)


## Temps écoulé : un mini-jeu s'arrête tout de suite (une énigme, elle, peut se finir).
func _on_time_exhausted() -> void:
	if overlay != null and overlay.get_script() == Arcade:
		_close_overlay()
	time_exhausted.emit()


func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
