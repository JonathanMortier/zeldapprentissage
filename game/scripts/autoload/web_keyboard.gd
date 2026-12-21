extends Node
## Ouvre le clavier du téléphone pour les champs de texte, dans la version web.
##
## Un navigateur de téléphone n'ouvre le clavier que si un champ de la page reçoit
## le focus pendant le geste de l'utilisateur. Or le jeu traite le toucher une image
## plus tard : trop tard. Ici, quand un champ du jeu est touché, on le signale à la
## page ; à la fin du toucher (encore dans le geste), la page donne le focus à un vrai
## champ invisible, ce qui ouvre le clavier du téléphone. Ce qui y est tapé est recopié
## dans le champ du jeu à chaque image.
##
## Sur ordinateur (souris), rien ne change : on tape au clavier dans le jeu.
## Dans les versions Android et iOS natives, Godot ouvre lui-même le clavier.

const JS := """
(function () {
	if (window.godotKb) return;
	const kb = window.godotKb = { want: null, value: '', submit: false, active: false };
	const el = document.createElement('input');
	el.type = 'text';
	el.autocomplete = 'off';
	el.spellcheck = false;
	el.setAttribute('autocorrect', 'off');
	el.setAttribute('aria-hidden', 'true');
	// Invisible mais présent : iOS n'ouvre pas le clavier pour un champ caché.
	// 16 px évite le zoom automatique d'iOS.
	el.style.cssText = 'position:fixed;left:0;bottom:0;width:1px;height:1px;opacity:0;' +
		'font-size:16px;border:0;padding:0;margin:0;background:transparent;color:transparent;';
	document.body.appendChild(el);
	function apply() {
		const w = kb.want;
		el.inputMode = w.mode === 'digits' ? 'numeric' : 'text';
		el.pattern = w.mode === 'digits' ? '[0-9]*' : '';
		el.autocapitalize = w.mode === 'digits' ? 'off' : 'words';
		el.enterKeyHint = w.hint || 'done';
		el.maxLength = w.max > 0 ? w.max : 524288;
		el.value = w.value;
		kb.value = w.value;
	}
	kb.open = function (w) {
		kb.want = w;
		el.value = w.value;
		kb.value = w.value;   // jamais la valeur du champ précédent
		if (kb.active) apply();
	};
	kb.set = function (v) { el.value = v; kb.value = v; };
	kb.hide = function () {
		kb.want = null;
		if (kb.active) { kb.active = false; el.blur(); }
	};
	kb.takeSubmit = function () { const s = kb.submit; kb.submit = false; return s; };
	// Le moteur redonne sans cesse le focus à sa toile et à sa zone de saisie (IME) :
	// pendant que le clavier du téléphone sert, on l'en empêche.
	function guard(node) {
		if (!node || node.__kbGuard) return;
		const focus = node.focus.bind(node);
		node.focus = function (options) { if (!kb.active) focus(options); };
		node.__kbGuard = true;
	}
	// La fin du toucher fait encore partie du geste : le clavier peut s'ouvrir.
	// (Si l'utilisateur l'avait fermé, toucher le champ le rouvre.)
	document.addEventListener('touchend', function () {
		if (!kb.want) return;
		guard(document.querySelector('canvas'));
		guard(document.querySelector('div.ime'));
		kb.active = false;
		if (document.activeElement === el) el.blur();
		apply();
		kb.active = true;
		el.focus();
	}, true);
	el.addEventListener('input', function () { kb.value = el.value; });
	el.addEventListener('keydown', function (e) {
		if (e.key === 'Enter') { e.preventDefault(); kb.submit = true; }
	});
	el.addEventListener('blur', function () { kb.active = false; });
})();
"""

var enabled := OS.has_feature("web")
var field: LineEdit
var _last := ""


func _ready() -> void:
	if enabled:
		JavaScriptBridge.eval(JS, true)


## Relie un champ au clavier du téléphone. mode : "digits" (pavé numérique) ou "text".
## hint : texte de la touche Entrée du clavier ("next" pour passer au champ suivant, "done").
func watch(f: LineEdit, mode: String, hint := "done") -> void:
	f.virtual_keyboard_enabled = not enabled   # pas de second clavier de Godot sur le web
	f.focus_entered.connect(_on_focus.bind(f, mode, hint))
	f.focus_exited.connect(_on_blur.bind(f))


func _on_focus(f: LineEdit, mode: String, hint: String) -> void:
	field = f
	_last = f.text
	if enabled:
		var w := {"mode": mode, "value": f.text, "max": f.max_length, "hint": hint}
		JavaScriptBridge.eval("window.godotKb.open(%s)" % JSON.stringify(w), true)


func _on_blur(f: LineEdit) -> void:
	if field != f:
		return
	field = null
	# On attend la fin de l'image : si un autre champ prend le relais (code puis
	# confirmation), le clavier du téléphone reste ouvert.
	_hide_if_idle.call_deferred()


func _hide_if_idle() -> void:
	if field == null and enabled:
		JavaScriptBridge.eval("window.godotKb.hide()", true)


func _process(_delta: float) -> void:
	if not enabled or field == null or not is_instance_valid(field):
		return
	if field.text != _last:
		# Le jeu a changé le texte (par exemple : code effacé après une erreur).
		_last = field.text
		JavaScriptBridge.eval("window.godotKb.set(%s)" % JSON.stringify(_last), true)
	# Sur ordinateur, le clavier du téléphone ne sert pas : le jeu reçoit les touches.
	if not JavaScriptBridge.eval("window.godotKb.active", true):
		return
	var value = JavaScriptBridge.eval("window.godotKb.value", true)
	if typeof(value) == TYPE_STRING and value != _last:
		_last = value
		field.text = value
		field.caret_column = value.length()
		field.text_changed.emit(value)
	if field and JavaScriptBridge.eval("window.godotKb.takeSubmit()", true):
		field.text_submitted.emit(field.text)
