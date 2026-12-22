extends "res://scripts/ui/archive_page.gd"

## Logros (P9-82): unlocked ones first, then the ones to go. A secret one shows neither name nor
## text until it is unlocked. They belong to the player, not to this campaign.

const AchievementsScript := preload("res://scripts/domain/achievements.gd")


func build() -> void:
	var done: Dictionary = Achievements.done()
	var all: Array = AchievementsScript.all()
	var got: Array = all.filter(func(a): return done.has(str(a["id"])))
	var rest: Array = all.filter(func(a): return not done.has(str(a["id"])))
	add_head(C.label(tr("Conseguidos: %d de %d") % [got.size(), all.size()], 13, C.GOLD, false))
	if not got.is_empty():
		add_section(tr("Conseguidos"))
		for a in got:
			add_row(str(a["id"]), "★ " + str(a["name"]), C.TEXT)
	if not rest.is_empty():
		add_section(tr("Por conseguir"))
		for a in rest:
			add_row(str(a["id"]), tr("Logro secreto") if bool(a.get("secret", false)) else str(a["name"]), C.MUTED)


func fill(id: String) -> void:
	var a: Dictionary = AchievementsScript.by_id(id)
	var row: Variant = Achievements.done().get(id, null)
	var secret: bool = bool(a.get("secret", false))
	if not row is Dictionary:
		title(tr("Logro secreto") if secret else str(a.get("name", "")))
		chips([C.chip(tr("Por conseguir"), C.MUTED, 11)])
		text(tr("Este no se cuenta. Se sabrá cuando pase.") if secret else str(a.get("text", "")), 14)
		return
	title("★ " + str(a.get("name", "")))
	chips([C.chip(tr("Conseguido"), C.GOLD, 11)] + ([C.chip(tr("Secreto"), C.MUTED, 11)] if secret else []))
	text(str(a.get("text", "")), 14)
	text(tr("Conseguido el %s, en la semana %d de una campaña.") % [str(row.get("date", "?")), int(row.get("week", 1))], 13, C.MUTED)
	text(tr("Los logros quedan guardados aparte: valen para todas las campañas."), 13, C.MUTED)
