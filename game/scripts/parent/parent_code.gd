class_name ParentCode
## Code parent à 6 chiffres : vérification des codes trop simples et stockage
## sous forme d'empreinte (le code n'est jamais enregistré en clair).

const LENGTH := 6
const HASH_ROUNDS := 2000


## Renvoie un message d'erreur, ou "" si le code est acceptable.
static func validate(code: String) -> String:
	if code.length() != LENGTH or not code.is_valid_int():
		return "Le code doit contenir exactement %d chiffres." % LENGTH
	if code == code[0].repeat(LENGTH):
		return "Ce code est trop simple (tous les chiffres sont identiques)."
	var ascending := true
	var descending := true
	for i in range(1, LENGTH):
		var diff := int(code[i]) - int(code[i - 1])
		if diff != 1:
			ascending = false
		if diff != -1:
			descending = false
	if ascending or descending:
		return "Ce code est trop simple (chiffres qui se suivent)."
	if code.begins_with("19") or code.begins_with("20"):
		var year := int(code.substr(0, 4))
		if year >= 1900 and year <= 2099:
			return "Évitez une année (de naissance par exemple) : un enfant pourrait la deviner."
	return ""


static func new_salt() -> String:
	var crypto := Crypto.new()
	return crypto.generate_random_bytes(16).hex_encode()


static func hash_code(code: String, salt: String) -> String:
	var digest := (salt + code).to_utf8_buffer()
	for i in HASH_ROUNDS:
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(digest)
		ctx.update(salt.to_utf8_buffer())
		digest = ctx.finish()
	return digest.hex_encode()
