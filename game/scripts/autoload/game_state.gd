extends Node
## État du jeu et réglages des parents, sauvegardés sur l'appareil.
## Sur le web, la sauvegarde est stockée par le navigateur (voir le plan, §9 bis).
##
## Plusieurs enfants : le code parent est commun, et chaque enfant a son profil
## (prénom, niveau, mode de lancement, limites de temps, progression, temps joué).
## Les variables ci-dessous sont celles de l'enfant choisi ; les autres profils
## attendent dans `profiles` (voir select_child).

signal play_time_exhausted

const SAVE_VERSION := 2
## Les champs propres à chaque enfant (nom dans la sauvegarde -> variable).
const CHILD_FIELDS := {
	"prenom": "child_name", "niveau": "level", "lancement": "launch_mode",
	"minutes_jour": "daily_minutes", "minutes_semaine": "weekly_minutes", "bonus": "bonus_today",
	"maitrise": "mastery", "essais": "attempts", "etats": "flags", "pages": "pages",
	"musee": "museum", "temps": "usage", "temps_enigmes": "usage_puzzle",
}
const MAX_FAILED_ATTEMPTS := 5
const IDLE_LIMIT_SEC := 120.0

var save_path := "user://sauvegarde.json"
## Version bêta (en ligne sous /beta/) : elle a sa propre sauvegarde, pour ne jamais
## toucher à la partie de la version normale (même site, donc même stockage).
var is_beta := false

# --- Réglages parents -------------------------------------------------------
var parent_salt := ""
var parent_hash := ""
var failed_attempts := 0
var locked_until := 0
var child_name := "Lina"
var level := "CM1"
var launch_mode := "libre"   ## "libre" : l'enfant lance seul ; "code" : code parent requis
var daily_minutes := 45      ## 0 = pas de limite
var weekly_minutes := 240    ## 0 = pas de limite
var bonus_today := {"date": "", "minutes": 0}

# --- Progression ---------------------------------------------------------------
var mastery: Dictionary = {}       ## identifiant de compétence -> score 0..100
var attempts: Array = []           ## historique des énigmes (pour le tableau de bord)
var flags: Dictionary = {}         ## états du monde (ex. "pont_repare")
var pages: Array = []              ## pages du Grand Livre retrouvées
var museum: Array = []             ## fiches culturelles découvertes

# --- Temps de jeu ---------------------------------------------------------------
var usage: Dictionary = {}         ## "AAAA-MM-JJ" -> secondes de jeu actif
var usage_puzzle: Dictionary = {}  ## "AAAA-MM-JJ" -> dont secondes passées sur des énigmes
var last_seen_unix := 0
var _idle_time := 0.0

# --- Profils des enfants ----------------------------------------------------------
var profiles: Dictionary = {}      ## identifiant -> profil enregistré (voir CHILD_FIELDS)
var profile_order: Array = []      ## ordre d'affichage des enfants
var current_child := ""            ## identifiant de l'enfant qui joue ("" : aucun encore)


func _ready() -> void:
	if OS.has_feature("web") and JavaScriptBridge.eval("location.pathname", true) is String:
		is_beta = String(JavaScriptBridge.eval("location.pathname", true)).contains("/beta/")
	if is_beta:
		save_path = "user://sauvegarde_beta.json"
		DisplayServer.window_set_title("%s (bêta)" % ProjectSettings.get_setting("application/config/name"))
	load_game()


# ============================ Sauvegarde ============================

func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Sauvegarde illisible : on repart de zéro.")
		return
	var p: Dictionary = data.get("parent", {})
	parent_salt = p.get("salt", "")
	parent_hash = p.get("hash", "")
	failed_attempts = int(p.get("failed_attempts", 0))
	locked_until = int(p.get("locked_until", 0))
	last_seen_unix = int(data.get("last_seen_unix", p.get("last_seen_unix", 0)))
	if int(data.get("version", 1)) < 2:
		data = _from_version_1(data)
	profiles = data.get("enfants", {})
	profile_order = data.get("ordre", profiles.keys())
	profile_order = profile_order.filter(func(id): return profiles.has(id))
	current_child = ""
	var chosen: String = data.get("enfant_actuel", "")
	if profiles.has(chosen):
		select_child(chosen)
	elif not profile_order.is_empty():
		select_child(profile_order[0])


## Ancienne sauvegarde (un seul enfant) : elle devient le profil du premier enfant.
func _from_version_1(data: Dictionary) -> Dictionary:
	var p: Dictionary = data.get("parent", {})
	var c: Dictionary = data.get("child", {})
	var child := {
		"prenom": c.get("name", child_name), "niveau": c.get("level", level),
		"lancement": p.get("launch_mode", "libre"),
		"minutes_jour": int(p.get("daily_minutes", 45)), "minutes_semaine": int(p.get("weekly_minutes", 240)),
		"bonus": p.get("bonus_today", {"date": "", "minutes": 0}),
		"maitrise": data.get("mastery", {}), "essais": data.get("attempts", []),
		"etats": data.get("flags", {}), "pages": data.get("pages", []), "musee": data.get("museum", []),
		"temps": data.get("usage", {}), "temps_enigmes": data.get("usage_puzzle", {}),
	}
	return {"enfants": {"enfant_1": child}, "ordre": ["enfant_1"], "enfant_actuel": "enfant_1"}


func save_game() -> void:
	if current_child == "" and has_parent_code():
		current_child = _new_child_id()
		profile_order.append(current_child)
	if current_child != "":
		profiles[current_child] = _child_data()
	var data := {
		"version": SAVE_VERSION,
		"parent": {
			"salt": parent_salt, "hash": parent_hash,
			"failed_attempts": failed_attempts, "locked_until": locked_until,
		},
		"last_seen_unix": last_seen_unix,
		"enfants": profiles, "ordre": profile_order, "enfant_actuel": current_child,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Impossible d'enregistrer la sauvegarde.")
		return
	file.store_string(JSON.stringify(data, "\t"))


# ============================ Profils des enfants ============================

## Le profil de l'enfant qui joue, tel qu'il est enregistré.
func _child_data() -> Dictionary:
	var d := {}
	for field in CHILD_FIELDS:
		var v: Variant = get(CHILD_FIELDS[field])
		d[field] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


func _new_child_id() -> String:
	var n := profiles.size() + 1
	while profiles.has("enfant_%d" % n) or profile_order.has("enfant_%d" % n):
		n += 1
	return "enfant_%d" % n


## Les enfants, dans l'ordre : [{id, prenom, niveau, pages, etincelles}, …].
func children() -> Array:
	if current_child != "":
		profiles[current_child] = _child_data()
	var out := []
	for id in profile_order:
		var d: Dictionary = profiles[id]
		var sparks := int(Dictionary(d.get("etats", {})).get("etincelles", 0))
		out.append({"id": id, "prenom": d.get("prenom", "?"), "niveau": d.get("niveau", "CM1"),
			"pages": Array(d.get("pages", [])).size(), "etincelles": sparks})
	return out


## Passe à un autre enfant : ses réglages et sa progression deviennent ceux du jeu.
func select_child(id: String) -> bool:
	if not profiles.has(id):
		return false
	if current_child != "" and current_child != id:
		profiles[current_child] = _child_data()
	var d: Dictionary = profiles[id]
	var fresh := _blank_child("")
	for field in CHILD_FIELDS:
		var v: Variant = d.get(field, fresh[field])
		set(CHILD_FIELDS[field], v.duplicate(true) if v is Dictionary or v is Array else v)
	current_child = id
	_idle_time = 0.0
	return true


## Un profil vide, avec les réglages par défaut.
func _blank_child(name: String) -> Dictionary:
	return {"prenom": name, "niveau": "CM1", "lancement": "libre", "minutes_jour": 45,
		"minutes_semaine": 240, "bonus": {"date": "", "minutes": 0}, "maitrise": {}, "essais": [],
		"etats": {}, "pages": [], "musee": [], "temps": {}, "temps_enigmes": {}}


## Ajoute un enfant (réglages par défaut, partie neuve) et le choisit ; renvoie son identifiant.
func add_child_profile(name: String) -> String:
	if current_child != "":
		profiles[current_child] = _child_data()
	var id := _new_child_id()
	profiles[id] = _blank_child(name)
	profile_order.append(id)
	current_child = ""
	select_child(id)
	save_game()
	return id


## Supprime un enfant et toute sa progression (il en reste toujours au moins un).
func remove_child_profile(id: String) -> bool:
	if not profiles.has(id) or profile_order.size() <= 1:
		return false
	profiles.erase(id)
	profile_order.erase(id)
	if current_child == id:
		current_child = ""
		select_child(profile_order[0])
	save_game()
	return true


# ============================ Code parent ============================

func has_parent_code() -> bool:
	return parent_hash != ""


## Renvoie "" si le code est accepté, sinon le message d'erreur.
func set_parent_code(code: String) -> String:
	var error := ParentCode.validate(code)
	if error != "":
		return error
	parent_salt = ParentCode.new_salt()
	parent_hash = ParentCode.hash_code(code, parent_salt)
	failed_attempts = 0
	locked_until = 0
	save_game()
	return ""


## Secondes d'attente avant de pouvoir réessayer (anti-essais).
func parent_lock_remaining() -> int:
	return maxi(0, locked_until - int(Time.get_unix_time_from_system()))


func check_parent_code(code: String) -> bool:
	if parent_lock_remaining() > 0:
		return false
	if ParentCode.hash_code(code, parent_salt) == parent_hash:
		failed_attempts = 0
		save_game()
		return true
	failed_attempts += 1
	if failed_attempts >= MAX_FAILED_ATTEMPTS:
		# 1 min, puis 2, 4, 8… à chaque nouvelle erreur.
		var wait := 60 * int(pow(2, failed_attempts - MAX_FAILED_ATTEMPTS))
		locked_until = int(Time.get_unix_time_from_system()) + mini(wait, 3600)
	save_game()
	return false


# ============================ Progression ============================

## Enregistre une énigme jouée et met à jour la maîtrise de la compétence.
func record_attempt(competence: String, success: bool, hints_used: int, duration_sec: float) -> void:
	var before: int = int(mastery.get(competence, 0))
	mastery[competence] = Mastery.update(before, success, hints_used)
	attempts.append({
		"competence": competence, "reussi": success, "indices": hints_used,
		"duree": snappedf(duration_sec, 0.1), "date": _today_key(),
	})
	save_game()


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	save_game()


func has_flag(key: String) -> bool:
	return bool(flags.get(key, false))


func add_page(page_id: String) -> void:
	if not pages.has(page_id):
		pages.append(page_id)
		save_game()


func add_to_museum(fiche_id: String) -> void:
	if not museum.has(fiche_id):
		museum.append(fiche_id)
		save_game()


# ============================ Questions réussies ============================
# Une question compte quand l'enfant a fini par trouver la bonne réponse.
# Un monde est terminé quand toutes les questions de ses gardiens sont réussies.

func mark_question_solved(key: String) -> void:
	var solved: Dictionary = flags.get("questions_reussies", {})
	if solved.has(key):
		return
	solved[key] = true
	flags["questions_reussies"] = solved
	save_game()


func is_question_solved(key: String) -> bool:
	return Dictionary(flags.get("questions_reussies", {})).has(key)


# ============================ Mondes et mini-jeux ============================
# Chaque monde terminé débloque un mini-jeu (voir content/minijeux.json).

## Marque un monde comme terminé ; renvoie le mini-jeu débloqué ("" s'il l'était déjà).
func complete_world(world_id: String) -> String:
	var game := ""
	for w in ContentDB.load_json("minijeux.json").get("mondes", []):
		if w.get("id", "") == world_id:
			game = w.get("minijeu", "")
	var already := has_flag("monde_fini_" + world_id)
	flags["monde_fini_" + world_id] = true
	if game != "":
		flags["minijeu_" + game] = true
	save_game()
	return "" if already else game


## Le monde où l'enfant joue (le premier tant qu'il n'a pas ouvert de coffre).
func current_world() -> String:
	return String(flags.get("monde_actuel", "pied_des_montagnes"))


func set_current_world(world_id: String) -> void:
	set_flag("monde_actuel", world_id)


## Un monde est ouvert si c'est le premier, ou si le monde d'avant est terminé.
func world_unlocked(world_id: String) -> bool:
	var ids: Array = ContentDB.load_json("minijeux.json").get("mondes", []).map(func(w): return w.get("id", ""))
	var i := ids.find(world_id)
	if i < 0 or not ContentDB.has_map(world_id):
		return false
	return i == 0 or has_flag("monde_fini_" + String(ids[i - 1]))


func world_done(world_id: String) -> bool:
	return has_flag("monde_fini_" + world_id)


## Les mondes où l'on peut aller (dans l'ordre) : [{id, nom}, …].
func open_worlds() -> Array:
	var out := []
	for w in ContentDB.load_json("minijeux.json").get("mondes", []):
		if world_unlocked(w.get("id", "")):
			out.append(w)
	return out


func minigame_unlocked(game_id: String) -> bool:
	return has_flag("minijeu_" + game_id)


# ============================ Étincelles et chapeaux ============================
# Les étincelles se ramassent sur l'île, dans les buissons, et se gagnent en répondant
# du premier coup aux gardiens. Elles débloquent des chapeaux pour le héros.

const HATS := [
	{"id": "pointu", "nom": "le chapeau pointu", "seuil": 0},
	{"id": "casquette", "nom": "la casquette rouge", "seuil": 5},
	{"id": "fleurs", "nom": "la couronne de fleurs", "seuil": 12},
	{"id": "magicien", "nom": "le chapeau de magicien", "seuil": 20},
	{"id": "couronne", "nom": "la couronne d'or", "seuil": 30},
]


func sparks() -> int:
	return int(flags.get("etincelles", 0))


## Ajoute des étincelles ; renvoie les chapeaux débloqués par cet ajout.
func add_sparks(count: int) -> Array:
	var before := sparks()
	flags["etincelles"] = before + count
	save_game()
	return HATS.filter(func(h): return h["seuil"] > before and h["seuil"] <= before + count)


func unlocked_hats() -> Array:
	return HATS.filter(func(h): return h["seuil"] <= sparks())


func hat() -> String:
	return String(flags.get("chapeau", "pointu"))


## Passe au chapeau débloqué suivant ; renvoie son identifiant.
func next_hat() -> String:
	var ids: Array = unlocked_hats().map(func(h): return h["id"])
	var i := ids.find(hat())
	set_flag("chapeau", ids[(i + 1) % ids.size()])
	return hat()


# ============================ Temps de jeu ============================

## À appeler chaque image pendant que l'enfant joue (le jeu en pause ne compte pas).
## in_puzzle = true : ce temps est aussi compté comme « énigmes » pour le tableau de bord.
func tick_play_time(delta: float, active_input: bool, in_puzzle := false) -> void:
	if active_input:
		_idle_time = 0.0
	else:
		_idle_time += delta
	if _idle_time > IDLE_LIMIT_SEC:
		return   # inactivité : le temps ne compte plus
	var key := _today_key()
	usage[key] = float(usage.get(key, 0.0)) + delta
	if in_puzzle:
		usage_puzzle[key] = float(usage_puzzle.get(key, 0.0)) + delta
	if remaining_play_seconds() == 0:
		play_time_exhausted.emit()


func played_today_seconds() -> int:
	return int(usage.get(_today_key(), 0.0))


func played_week_seconds() -> int:
	var total := 0.0
	for key in _week_keys():
		total += float(usage.get(key, 0.0))
	return int(total)


## Temps restant aujourd'hui en secondes, ou -1 s'il n'y a aucune limite.
func remaining_play_seconds() -> int:
	if daily_minutes <= 0 and weekly_minutes <= 0:
		return -1
	var bonus := 0
	if bonus_today.get("date", "") == _today_key():
		bonus = int(bonus_today.get("minutes", 0))
	var limits: Array[int] = []
	if daily_minutes > 0:
		limits.append((daily_minutes + bonus) * 60 - played_today_seconds())
	if weekly_minutes > 0:
		limits.append((weekly_minutes + bonus) * 60 - played_week_seconds())
	return maxi(0, limits.min())


## Temps bonus accordé par le parent (avec le code), non reporté au lendemain.
func grant_bonus(minutes: int) -> void:
	var key := _today_key()
	if bonus_today.get("date", "") != key:
		bonus_today = {"date": key, "minutes": 0}
	bonus_today["minutes"] = int(bonus_today["minutes"]) + minutes
	save_game()


## Heure locale « prudente » : si l'horloge de l'appareil recule (pour gagner
## du temps de jeu), on garde la dernière heure connue.
func _now_local_unix() -> int:
	var now := int(Time.get_unix_time_from_system())
	if now < last_seen_unix:
		now = last_seen_unix
	last_seen_unix = now
	return now + int(Time.get_time_zone_from_system().get("bias", 0)) * 60


func today_key() -> String:
	return _today_key()


func _today_key() -> String:
	return Time.get_date_string_from_unix_time(_now_local_unix())


## Jours de la semaine en cours, du lundi à aujourd'hui.
func _week_keys() -> PackedStringArray:
	var now := _now_local_unix()
	var weekday: int = Time.get_datetime_dict_from_unix_time(now)["weekday"]  # 0 = dimanche
	var days_since_monday := (weekday + 6) % 7
	var keys := PackedStringArray()
	for i in range(days_since_monday + 1):
		keys.append(Time.get_date_string_from_unix_time(now - i * 86400))
	return keys


# ============================ Données de démonstration ============================

## Remplit quatre mois d'historique fictif (temps de jeu et énigmes) pour essayer
## le tableau de bord. Réservé aux versions de développement et aux tests :
## les réglages parents (code, limites) ne sont pas touchés.
func seed_demo_data(seed_value := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var comps: Array = []
	for id in ContentDB.competences.keys():
		var info = ContentDB.competences[id]
		if typeof(info) == TYPE_DICTIONARY and info.get("classe", "") == level:
			comps.append(id)
	comps.sort()
	usage = {}
	usage_puzzle = {}
	attempts = []
	mastery = {}
	var now := _now_local_unix()
	var days := 120
	for back in range(days, 0, -1):   # aujourd'hui reste libre
		var key := Time.get_date_string_from_unix_time(now - back * 86400)
		var weekday: int = Time.get_datetime_dict_from_unix_time(now - back * 86400)["weekday"]
		if rng.randf() < (0.15 if weekday in [1, 2, 4, 5] else 0.35):
			continue   # jour sans jeu
		var minutes := rng.randi_range(12, 44 if weekday in [0, 3, 6] else 30)
		usage[key] = minutes * 60.0
		var puzzle_part := rng.randf_range(0.3, 0.55)
		usage_puzzle[key] = snappedf(minutes * 60.0 * puzzle_part, 1.0)
		var progress := 1.0 - float(back) / days   # l'enfant progresse avec le temps
		for i in rng.randi_range(2, 5):
			var comp: String = comps[rng.randi_range(0, comps.size() - 1)]
			# Certaines compétences sont plus difficiles (pour avoir des « à renforcer »).
			var difficulty := 0.25 if comp.contains("FRAC") or comp.contains("ACC") else 0.0
			var success := rng.randf() < clampf(0.35 + 0.5 * progress - difficulty, 0.1, 0.95)
			var hints := 0 if rng.randf() < 0.5 + 0.3 * progress else rng.randi_range(1, 3)
			mastery[comp] = Mastery.update(int(mastery.get(comp, 0)), success, hints)
			attempts.append({
				"competence": comp, "reussi": success, "indices": hints,
				"duree": snappedf(rng.randf_range(20, 140), 0.1), "date": key,
			})
	save_game()
