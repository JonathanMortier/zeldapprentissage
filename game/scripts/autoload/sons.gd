extends Node
## Bruitages et musique. Les sons sont fabriqués par tools/generer_sons.py.
## Le son peut être coupé (bouton du HUD) ; le choix est gardé dans la sauvegarde.

const DIR := "res://assets/sons/"
const NAMES := ["etincelle", "coupe", "bonne", "erreur", "clic", "recompense", "pont", "ouvre"]
const VOICES := 4

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path: String = DIR + n + ".wav"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12.0
	add_child(_music)
	if ResourceLoader.exists(DIR + "musique.ogg"):
		var music: AudioStream = load(DIR + "musique.ogg")
		if music is AudioStreamOggVorbis:
			music.loop = true
		_music.stream = music


func is_muted() -> bool:
	return GameState.has_flag("son_coupe")


func set_muted(muted: bool) -> void:
	if muted:
		GameState.set_flag("son_coupe")
		_music.stop()
	else:
		GameState.flags.erase("son_coupe")
		GameState.save_game()
		start_music()


## Joue un bruitage ; pitch légèrement varié pour que ça ne soit pas répétitif.
func play(name: String, pitch_jitter := 0.0) -> void:
	if is_muted() or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func start_music() -> void:
	if is_muted() or _music.stream == null or _music.playing:
		return
	_music.play()


func stop_music() -> void:
	_music.stop()


func _exit_tree() -> void:
	# Libère proprement les sons à la fermeture du jeu.
	for p in _players + [_music]:
		p.stop()
		p.stream = null
	_streams.clear()
