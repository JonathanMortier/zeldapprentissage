class_name Mastery
## Calcul du niveau de maîtrise d'une compétence (0 à 100).
## Version volontairement simple pour le prototype : elle sera remplacée par
## le moteur adaptatif décrit dans le plan (justesse, indices, temps, révision espacée).

const MAX_SCORE := 100
const GAIN_SUCCESS := 12
const COST_PER_HINT := 4
const LOSS_FAILURE := 3


## Nouveau score après une tentative.
static func update(score: int, success: bool, hints_used: int) -> int:
	var delta: int
	if success:
		delta = maxi(2, GAIN_SUCCESS - COST_PER_HINT * hints_used)
	else:
		delta = -LOSS_FAILURE
	return clampi(score + delta, 0, MAX_SCORE)


## Libellé compréhensible par les parents.
static func label(score: int) -> String:
	if score >= 70:
		return "acquis"
	if score >= 30:
		return "en cours"
	return "à découvrir"
