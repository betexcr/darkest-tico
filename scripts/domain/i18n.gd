extends RefCounted
class_name I18n

## Translation helper for code with no `tr()` of its own (P7-05a): static functions and the
## pure rules in scripts/domain/. Spanish (es_CR) is the source text and the key, gettext
## style, so a string with no translation comes back as it is.
##   I18n.t("Necesita resolución %d.") % need     # never I18n.t("Necesita " + str(need))
## Nodes and other instance code use Object.tr() instead; both are picked up by
## tools/extract_strings.py (locale/messages.pot). A const can't call either: mark its line
## with `# i18n` (so the extractor takes its strings) and translate where it is shown.


static func t(s: String) -> String:
	return String(TranslationServer.translate(s))


## Translates every element (labels kept in a const array, e.g. Settings.TEXT_SCALES).
static func all(list: Array) -> Array:
	return list.map(func(s): return t(str(s)))
