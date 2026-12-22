extends RefCounted

## Renaming a hero (P9-32): what a name may hold and why a new one is refused. Pure rules;
## GameState.rename_hero applies them. The name lives only in the hero's dictionary, so every
## screen, log line and booking that reads it shows the new one.

const BalanceScript := preload("res://scripts/domain/balance.gd")

## Letters (any alphabet), digits, spaces and what real names carry: ' ’ . -
static var _bad: RegEx = null


static func max_length() -> int:
	return BalanceScript.int_of("limits.hero_name_max")


## The name as it is kept: no other symbols, single spaces, none at the ends.
static func clean(raw: String) -> String:
	if _bad == null:
		_bad = RegEx.create_from_string("[^\\p{L}\\p{M}\\p{N} '’.\\-]")
	return " ".join(_bad.sub(raw, " ", true).split(" ", false))


## "" when `name` (already clean) can be used; otherwise why not (Spanish, for the UI).
## `others`: the other heroes in the hacienda and at the terminal.
static func block_reason(name: String, others: Array) -> String:
	if _letters(name) == 0:
		return I18n.t("El nombre no puede quedar vacío.")
	if name.length() > max_length():
		return I18n.t("Muy largo: máximo %d letras.") % max_length()
	for h in others:
		if h is Dictionary and str(h.get("name", "")).to_lower() == name.to_lower():
			return I18n.t("Ya hay alguien que se llama %s.") % str(h["name"])
	return ""


## `text` with the whole word(s) `old` changed to `fresh` (reports already written).
static func replaced(text: String, old: String, fresh: String) -> String:
	if old == "" or not text.contains(old):
		return text
	var out: String = ""
	var from: int = 0
	var at: int = text.find(old)
	while at >= 0:
		var end: int = at + old.length()
		var whole: bool = (at == 0 or not _is_letter(text[at - 1])) and (end >= text.length() or not _is_letter(text[end]))
		out += text.substr(from, at - from) + (fresh if whole else old)
		from = end
		at = text.find(old, from)
	return out + text.substr(from)


static func _letters(s: String) -> int:
	var n: int = 0
	for c in s:
		n += 1 if _is_letter(c) else 0
	return n


## A letter changes with the case (no digits, no marks).
static func _is_letter(c: String) -> bool:
	return c.to_lower() != c.to_upper()
