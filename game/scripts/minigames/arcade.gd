extends Control
## L'arcade de Plume : la liste des mini-jeux. Ceux qui ne sont pas encore débloqués
## indiquent quel monde terminer. En mode parent (depuis l'espace parents), tout est ouvert
## pour essayer.

signal closed

const Effects := preload("res://scripts/world/effects.gd")
const GAMES := {
	"serpent": "res://scripts/minigames/snake.gd",
	"briques": "res://scripts/minigames/breakout.gd",
	"blocs": "res://scripts/minigames/blocks.gd",
}

var parent_mode := false
var game: Control                 ## mini-jeu ouvert
var _screen: Control
var _tiles: HBoxContainer
var _data: Dictionary = {}


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_data = ContentDB.load_json("minijeux.json")
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	# Sur téléphone (écran de 1067 points de large), les tuiles sont un peu plus petites.
	var col := UiKit.centered_card(_screen, Color(0.05, 0.08, 0.15, 0.88), 1000 if UiKit.phone else 1080)
	col.add_child(UiKit.label("Les mini-jeux de Plume", 32, UiKit.NIGHT))
	var sub := "Mode essai parent : tous les jeux sont ouverts, le temps ne compte pas." if parent_mode \
		else "Chaque monde terminé débloque un nouveau jeu."
	col.add_child(UiKit.label(sub, 20, UiKit.MUTED))
	_tiles = HBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 18)
	col.add_child(_tiles)
	var back := UiKit.button("Retour", 240)
	back.name = "retour"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): closed.emit())
	col.add_child(back)
	_fill_tiles()


func is_open(game_id: String) -> bool:
	return parent_mode or GameState.minigame_unlocked(game_id)


func _world_for(game_id: String) -> String:
	for w in _data.get("mondes", []):
		if w.get("minijeu", "") == game_id:
			return w.get("nom", "")
	return ""


func _fill_tiles() -> void:
	for child in _tiles.get_children():
		child.queue_free()
	for w in _data.get("mondes", []):
		var id: String = w.get("minijeu", "")
		if not GAMES.has(id):
			continue
		var info: Dictionary = _data.get("minijeux", {}).get(id, {})
		var open := is_open(id)
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(300, 290) if UiKit.phone else Vector2(330, 330)
		tile.focus_mode = Control.FOCUS_NONE
		tile.disabled = not open
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 14
		box.offset_right = -14
		box.offset_top = 14
		box.offset_bottom = -14
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(box)
		var preview := Control.new()
		preview.custom_minimum_size = Vector2(0, 150 if UiKit.phone else 170)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.draw.connect(_draw_preview.bind(preview, id, open))
		box.add_child(preview)
		var name := UiKit.label(info.get("nom", id), 24, Color.WHITE)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		var record := int(GameState.flags.get("record_" + id, 0))
		var line := ("Record : %d" % record) if open else "Termine %s pour le débloquer" % _world_for(id)
		var detail := UiKit.label(line, 18, Color("e6ecf7"))
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(detail)
		tile.pressed.connect(open_game.bind(id))
		_tiles.add_child(tile)


func open_game(game_id: String) -> void:
	if not is_open(game_id) or game != null:
		return
	Sons.play("ouvre")
	game = Control.new()
	game.set_script(load(GAMES[game_id]))
	add_child(game)
	_screen.visible = false
	game.closed.connect(close_game)


func close_game() -> void:
	if game:
		game.queue_free()
		game = null
	_screen.visible = true
	_fill_tiles()


func _draw_preview(c: Control, id: String, open: bool) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(r, Color("0f3460") if open else Color("4a5568"))
	var m := r.get_center()
	match id:
		"serpent":
			for i in 6:
				c.draw_circle(m + Vector2(-90 + i * 26, sin(i * 0.9) * 14), 14, Color("2e8b57") if i % 2 == 0 else Color("3aa76d"))
			c.draw_circle(m + Vector2(66, 0), 16, Color("2e8b57"))
			c.draw_colored_polygon(Effects.star(m + Vector2(110, -30), 16, 6, 4), Color("f2c75c"))
		"briques":
			var colors := [Color("257de0"), Color("f47230"), Color("00b894"), Color("f2a600")]
			for row in 3:
				for col in 6:
					c.draw_rect(Rect2(m.x - 135 + col * 46, 18 + row * 22, 42, 18), colors[(row + col) % 4])
			c.draw_circle(m + Vector2(20, 30), 9, Color.WHITE)
			c.draw_rect(Rect2(m.x - 40, r.end.y - 28, 90, 12), Color("f2c75c"))
		"blocs":
			var cells := [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(0, 2), Vector2i(4, 2), Vector2i(5, 2)]
			var colors2 := [Color("ee7fac"), Color("f2a600"), Color("257de0"), Color("00b894"), Color("6a4ce2")]
			for i in cells.size():
				c.draw_rect(Rect2(m.x - 90 + cells[i].x * 30, 30 + cells[i].y * 30, 28, 28), colors2[i % colors2.size()])
			for cell in [Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2)]:
				c.draw_rect(Rect2(m.x - 90 + cell.x * 30, 0 + cell.y * 30, 28, 28), Color("f47230"))
	if not open:
		c.draw_rect(r, Color(0, 0, 0, 0.35))
		# Cadenas
		c.draw_arc(m + Vector2(0, -14), 20, PI, TAU, 16, Color.WHITE, 7.0)
		c.draw_rect(Rect2(m.x - 30, m.y - 14, 60, 46), Color.WHITE)
		c.draw_circle(m + Vector2(0, 6), 6, Color("4a5568"))
