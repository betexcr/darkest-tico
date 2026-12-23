extends RefCounted
class_name I18n

## Translation helper for code with no `tr()` of its own (P7-05a): static functions and the
## pure rules in scripts/domain/. Spanish (es_CR) is the source text and the key, gettext
## style, so a string with no translation comes back as it is.
##   I18n.t("Necesita resolución %d.") % need     # never I18n.t("Necesita " + str(need))
##   I18n.tn("%d pelea", "%d peleas", n) % n      # plurals: one whole sentence per form
## Nodes and other instance code use Object.tr() / tr_n() instead; all are picked up by
## tools/extract_strings.py (locale/messages.pot). A const can't call either: mark its line
## with `# i18n` (so the extractor takes its strings) and translate where it is shown.
##
## Data texts (P7-05b): names, descriptions and flavor in data/*.json are translated where
## they are loaded, in place, so every screen that reads `item.name` shows the current
## language. msgid = the Spanish text, msgctxt = a stable id
##   data:<file>:<path>:<field>     e.g. data:items:items.agua_bendita:name
## (<file> is the path under data/ without .json, <path> the keys and list ids down to the
## entry, `.`-joined; a list entry with no `id` is its index). The loaders call keep() for
## the data they cache (re-translated live when the language changes, relocalize()) and
## localize() for a one-off read. Code never compares data text: it is the shown language.


static func t(s: String) -> String:
	return String(TranslationServer.translate(s))


## A plural: `one` for n == 1, else `many` (or what the language's catalog says for n). The
## result still has its placeholders: I18n.tn("%d pelea", "%d peleas", n) % n.
static func tn(one: String, many: String, n: int) -> String:
	return String(TranslationServer.translate_plural(one, many, n))


## A string with a context (the same Spanish meaning two things, or a rule a translator
## sets, e.g. the article list of mid_sentence()).
static func tc(s: String, ctx: String) -> String:
	return String(TranslationServer.translate(s, ctx))


## Translates every element (labels kept in a const array, e.g. Settings.TEXT_SCALES).
static func all(list: Array) -> Array:
	return list.map(func(s): return t(str(s)))


# --- Articles (P7-05b) ------------------------------------------------------------------

## A name in the middle of a sentence: "El Herrero del Cráter" -> "el Herrero del Cráter".
## The leading articles are a translatable rule ("|"-separated; English: "The ").
static func mid_sentence(name: String) -> String:
	for art in I18n.tc("El |La |Los |Las ", "i18n:articles").split("|", false):
		if name.begins_with(art):
			return art.to_lower() + name.substr(art.length())
	return name


## "a" + a name, with the language's contractions: "a El Mayordomo" -> "al Mayordomo".
## The contractions are a translatable rule: "from=to" pairs, "|"-separated.
static func to_name(name: String) -> String:
	var s: String = I18n.t("a %s") % [name]
	for pair in I18n.tc("a El =al ", "i18n:contractions").split("|", false):
		var kv: PackedStringArray = pair.split("=")
		if kv.size() == 2 and s.begins_with(kv[0]):  # structural: from=to
			return kv[1] + s.substr(kv[0].length())
	return s


## "+5 % daño" -> "+5% damage": Spanish sets a space before the percent sign and other
## languages don't. The sign as written after a number is a translatable rule (P9-90a).
static func percents(s: String) -> String:
	return s.replace(" %", I18n.tc(" %", "i18n:percent"))


# --- Data texts (P7-05b) ----------------------------------------------------------------

## Fields whose string value is player text (tools/extract_strings.py has the same lists).
const DATA_FIELDS := ["name", "description", "desc", "text", "title", "label", "fail_text",
	"key_text", "missing_text", "boss_name", "boss_label", "intro", "after", "choice", "hint",
	"ready_text", "key_name", "encounter_text", "date", "epilogue_title", "sealed_text",
	"objective", "tracker", "tracker_back", "done_text", "tally", "carry_note", "tax_note", "again", "lost_text", "walk_label"]
## Keys whose value is a map or a list of texts ({m, f}, {family: name}, room labels, bullets).
const DATA_MAPS := ["class_names", "note_by", "families", "element_text", "family_text", "labels",
	"bullets", "level_names", "landings"]

## "path|tag" -> [[container, key, spanish, ctx], ...] of every cached tree (keep()).
static var _kept: Dictionary = {}


## The translation of one data text: `spanish` is the source (and the fallback).
##   I18n.data("items", "items.agua_bendita", "name", it.name)
static func data(file: String, id: String, field: String, spanish: String) -> String:
	if spanish == "":
		return spanish
	return String(TranslationServer.translate(spanish, ctx_of(file, id, field)))


static func ctx_of(file: String, id: String, field: String) -> String:
	return "data:%s:%s:%s" % [file, id, field]


## "res://data/regions/bosque.json" -> "regions/bosque".
static func data_file(path: String) -> String:
	return path.trim_prefix("res://").trim_prefix("data/").trim_suffix(".json")


## Translates a freshly parsed data tree in place (a one-off read: a card that reloads its
## file when it opens). Returns the tree. Nothing to do while the language is the source.
static func localize(tree: Variant, path: String) -> Variant:
	if is_source_locale() or not (tree is Dictionary or tree is Array):
		return tree
	_apply(_records(tree, data_file(path)))
	return tree


## Like localize(), for a tree a module caches: it is translated again, in place, whenever the
## language changes (relocalize). `tag` tells apart two modules that cache the same file; a
## new tree for the same path and tag replaces the old one.
static func keep(tree: Variant, path: String, tag: String = "") -> Variant:
	if not (tree is Dictionary or tree is Array):
		return tree
	var recs: Array = _records(tree, data_file(path))
	_kept[path + "|" + tag] = recs
	if not is_source_locale():
		_apply(recs)
	return tree


## After a language change (Settings): every kept tree in the new language. Copies made
## before (a fight's enemies, a running expedition's map, a hero's saved class name until the
## save loads again) keep the language they were made in.
static func relocalize() -> void:
	for k in _kept:
		_apply(_kept[k])


static func is_source_locale() -> bool:
	return TranslationServer.get_locale() == SOURCE_LOCALE


## The language of the text in the code and data (Settings.SOURCE_LOCALE).
const SOURCE_LOCALE := "es_CR"


static func _apply(recs: Array) -> void:
	for r in recs:
		r[0][r[1]] = String(TranslationServer.translate(r[2], r[3]))


static func _records(tree: Variant, file: String) -> Array:
	var out: Array = []
	_walk(tree, PackedStringArray(), file, out)
	return out


static func _walk(node: Variant, segs: PackedStringArray, file: String, out: Array) -> void:
	if node is Dictionary:
		for k in node:
			var key: String = str(k)
			if key.begins_with("_"):
				continue
			var v: Variant = node[k]
			if v is String:
				if DATA_FIELDS.has(key) and v != "":
					out.append([node, k, v, ctx_of(file, ".".join(segs), key)])
				continue
			if DATA_MAPS.has(key):
				_walk_map(v, segs, file, key, out)
			if v is Dictionary or v is Array:
				var sub: PackedStringArray = segs.duplicate()
				sub.append(key)
				_walk(v, sub, file, out)
	elif node is Array:
		for i in node.size():
			var v: Variant = node[i]
			if not (v is Dictionary or v is Array):
				continue
			var sub: PackedStringArray = segs.duplicate()
			sub.append(str(v["id"]) if v is Dictionary and v.get("id") is String else str(i))
			_walk(v, sub, file, out)


static func _walk_map(v: Variant, segs: PackedStringArray, file: String, key: String, out: Array) -> void:
	var id: String = ".".join(segs)
	if v is Array:
		for j in v.size():
			if v[j] is String and v[j] != "":
				out.append([v, j, v[j], ctx_of(file, id, "%s.%d" % [key, j])])
	elif v is Dictionary:
		for sk in v:
			var sv: Variant = v[sk]
			if sv is String and sv != "":
				out.append([v, sk, sv, ctx_of(file, id, "%s.%s" % [key, str(sk)])])
			elif sv is Array:
				for j in sv.size():
					if sv[j] is String and sv[j] != "":
						out.append([sv, j, sv[j], ctx_of(file, id, "%s.%s.%d" % [key, str(sk), j])])
