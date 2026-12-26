extends "res://scripts/ui/archive_page.gd"

## Cuentas (P10-05, docs/17): the family's ledger. Who the hacienda owes, region by region: heard, killed
## or settled (scripts/domain/accounts.gd; GameState.records["accounts"]). Nobody met yet: "???".
## Row ids: region/kind/person.

const AccountsScript := preload("res://scripts/domain/accounts.gd")
const PICTURE := Vector2(196, 150)
const UNKNOWN := "???"  # notr
const DIFFICULTY_COUNT := 3


func build() -> void:
	var book: Dictionary = GameState.records["accounts"]
	for r in AccountsScript.data().get("regions", {}):
		var t: Array = AccountsScript.tally(book, r)
		add_section(tr("%s: %d de %d saldadas") % [GameState.region_name(r), t[0], t[1]])
		for k in AccountsScript.region(r):
			for p in AccountsScript.region(r)[k]:
				var row: Dictionary = AccountsScript.row_of(book, r, k, p)
				var done: bool = AccountsScript.is_closed(book, r, k, p)
				add_row("%s/%s/%s" % [r, k, p], ("✔ " if done else "") + (str(p) if _known(row, k, p) else UNKNOWN),
					C.GOLD if done else (C.TEXT if _known(row, k, p) else C.MUTED))
	for id in ids:
		var at: PackedStringArray = str(id).split("/")
		if _known(AccountsScript.row_of(book, at[0], at[1], at[2]), at[1], at[2]):
			selected = id
			break


## Its name is in the book: it was heard, killed or settled, or somebody had written it down.
func _known(row: Dictionary, k: String, p: String) -> bool:
	var met: bool = bool(row["heard"]) or not (row["settled"] as Array).is_empty()
	if bool(AccountsScript.kind(k).get("nameless", false)):
		return (GameState.records["accounts"]["names"] as Array).has(p)
	return met


func fill(id: String) -> void:
	var at: PackedStringArray = id.split("/")
	var book: Dictionary = GameState.records["accounts"]
	var k: Dictionary = AccountsScript.kind(at[1])
	var row: Dictionary = AccountsScript.row_of(book, at[0], at[1], at[2])
	var named: bool = _known(row, at[1], at[2])
	if not named and not bool(row["heard"]) and int(row["kills"]) == 0:
		title(UNKNOWN)
		text(tr("Aquí hay una cuenta, y todavía no saben de quién. Para saberlo hay que topárselo y escucharlo."), 14, C.MUTED)
		return
	var pic: Control = C.banner("res://assets/enemies/%s.png" % at[1], PICTURE)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pic.tooltip_text = str(GameState.enemy_data(at[1]).get("name", ""))
	add(pic)
	title(at[2] if named else str(GameState.enemy_data(at[1]).get("name", "")))
	var paid: Array = row["settled"]
	var state: Control
	if AccountsScript.is_closed(book, at[0], at[1], at[2]):
		state = C.chip(tr("✔ Cuenta saldada"), C.GOLD, 11)
	elif not paid.is_empty():
		state = C.chip(tr("Pagos: %d de %d") % [paid.size(), DIFFICULTY_COUNT], C.GOLD, 11)
	else:
		state = C.chip(tr("Cuenta abierta"), C.MUTED, 11)
	chips([C.chip(str(GameState.enemy_data(at[1]).get("name", "")), C.BORDER, 11), state])
	if bool(row["heard"]):
		add(C.section(tr("Lo que dijo")))
		text("«%s»" % str(k.get("text", "")), 15)
		add(C.section(tr("Lo que quiere")))
		text(str(k.get("hint", "")), 14)
	elif named:
		text(tr("Tienen el nombre anotado. Falta encontrarlo."), 14, C.MUTED)
	else:
		text(tr("Nadie lo ha escuchado todavía."), 14, C.MUTED)
	if not paid.is_empty():
		add(C.section(tr("Al irse")))
		text("«%s»" % str(k.get("after", "")), 15)
	if bool(k.get("per_difficulty", false)) and not AccountsScript.is_closed(book, at[0], at[1], at[2]):
		text(tr("Este cobra una vez en cada dificultad."), 13, C.MUTED)
	if int(row["kills"]) > 0:
		text(I18n.tn("Lo han matado %d vez, y volvió.", "Lo han matado %d veces, y volvió.", int(row["kills"])) % int(row["kills"]), 13, C.MUTED)
		var up: int = AccountsScript.interest(at[1], int(row["kills"]))
		if up > 0 and not AccountsScript.is_closed(book, at[0], at[1], at[2]):
			text(tr("Intereses: +%d%% de PV y de daño la próxima vez.") % up, 13, C.BAD)
