extends RefCounted

## Cuentas pendientes (P10-03, docs/17-cuentas-pendientes.md): ghosts that can be settled instead of
## killed. Pure rules, no nodes; the combat controller and GameState call them.
## Data: data/accounts.json. Numbers for all ghosts: balance.json accounts.*
## On the enemy dictionary while a fight lasts:
##   account   its kind (the enemy id); missing on whoever has no account here
##   person    who it is ("" for a servant a boss calls)
##   interest  % of extra PV and damage, for having been killed before
##   _listener uid of the hero hearing it out; gone as soon as anything hurts the ghost
##   _heard    it has said its piece in this fight
##   settled   it left with its account closed (with dead and fled: it is out of the fight)
## `ctx` is what the rules need to know from outside: {ledger, light, colones, names}
## (GameState.account_ctx). `book` is GameState.records["accounts"]:
##   {names: [names found], people: {region: {kind: {person: {heard, kills, settled: [difficulties]}}}}}

const BalanceScript := preload("res://scripts/domain/balance.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const DATA_PATH := "res://data/accounts.json"
const DIFFICULTIES := ["aprendiz", "veterano", "campeon"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = I18n.keep(parsed if parsed is Dictionary else {}, DATA_PATH, "accounts")
	return _data


## {} for an enemy that can only be fought.
static func kind(id: String) -> Dictionary:
	return data().get("kinds", {}).get(id, {})


## {kind: [people]} of a region ({} where nobody has an account).
static func region(region_id: String) -> Dictionary:
	return data().get("regions", {}).get(region_id, {})


static func has_account(enemy: Dictionary) -> bool:
	return str(enemy.get("account", "")) != "" and not bool(enemy.get("dead", false))


# --- In a fight ---------------------------------------------------------------------------

## The hero hearing `enemy` out, {} if nobody (or if they died or fell Al Borde).
static func listener(enemy: Dictionary, party: Array) -> Dictionary:
	if not enemy.has("_listener"):
		return {}
	for h in FormationScript.living(party):
		if int(h.get("uid", -1)) == int(enemy["_listener"]):
			return {} if bool(h.get("al_borde", false)) else h
	return {}


## Anything that hurts the ghost ends the talk. Whether somebody was listening.
static func hurt(enemy: Dictionary) -> bool:
	return enemy.erase("_listener")


## Whether the ghost leaves without being heard first (the ledger, or another of its kind heard).
## `except`: the difficulties without it. At Campeón the Mayordomo calls more servants, and one turn for each
## let parties that could not beat him pay their way through (P10-06).
static func has_shortcut(enemy: Dictionary, enemies: Array, ctx: Dictionary) -> bool:
	var way: Dictionary = kind(str(enemy.get("account", ""))).get("shortcut", {})
	if (way.get("except", []) as Array).has(str(ctx.get("difficulty", ""))):
		return false
	match str(way.get("when", "")):
		"ledger":
			return bool(ctx.get("ledger", false))
		"heard_kind":
			return enemies.any(func(e): return str(e.get("account", "")) == str(enemy["account"]) and bool(e.get("_heard", false)))
	return false


## What the acting hero can do for this ghost now:
##   {action: "" | "listen" | "settle", ok, missing: [why not], price: [what it costs]}
static func option(hero: Dictionary, enemy: Dictionary, party: Array, enemies: Array, ctx: Dictionary) -> Dictionary:
	if not has_account(enemy) or hero.is_empty():
		return {"action": "", "ok": false, "missing": [], "price": []}
	var who: Dictionary = listener(enemy, party)
	var quick: bool = has_shortcut(enemy, enemies, ctx)
	var settling: bool = quick or is_same(who, hero)
	var out: Dictionary = {"action": "settle" if settling else "listen", "missing": [], "price": []}
	if bool(hero.get("al_borde", false)):
		out["missing"].append(I18n.t("Al Borde nadie está para escuchar a nadie."))
	if settling:
		out["missing"].append_array(missing(hero, enemy, party, enemies, ctx))
		out["price"] = price_lines(price(enemy, quick))
	else:
		if not who.is_empty():
			out["missing"].append(I18n.t("%s ya está escuchando.") % who.get("name", "?"))
		var pos: String = _position_missing(hero, enemy, party)
		if pos != "":
			out["missing"].append(pos)
		out["price"] = [I18n.t("+%d de estrés") % listen_stress()]
	out["ok"] = out["missing"].is_empty()
	return out


static func listen_stress() -> int:
	return BalanceScript.int_of("accounts.listen_stress")


static func _needs(enemy: Dictionary) -> Dictionary:
	return kind(str(enemy.get("account", ""))).get("needs", {})


static func _position_missing(hero: Dictionary, enemy: Dictionary, party: Array) -> String:
	var pos: int = int(_needs(enemy).get("position", 0))
	return "" if pos == 0 or FormationScript.position_of(hero, party) == pos else I18n.t("Hay que estar en la posición %d.") % pos


## Why the account can't be closed yet, one line each.
static func missing(hero: Dictionary, enemy: Dictionary, party: Array, enemies: Array, ctx: Dictionary) -> Array:
	var out: Array = []
	var k: Dictionary = kind(str(enemy.get("account", "")))
	var n: Dictionary = _needs(enemy)
	if bool(n.get("name", false)) and not (ctx.get("names", []) as Array).has(str(enemy.get("person", ""))):
		out.append(str(k.get("missing_text", "")))
	var pos: String = _position_missing(hero, enemy, party)
	if pos != "":
		out.append(pos)
	if int(ctx.get("light", 0)) < int(n.get("light_min", 0)):
		out.append(I18n.t("Hace falta Luz %d o más.") % int(n["light_min"]))
	if n.has("hp_max_pct") and int(enemy.get("hp", 0)) * 100 > int(enemy.get("hp_max", 1)) * int(n["hp_max_pct"]):  # structural: percent
		out.append(I18n.t("Todavía está muy entero: tiene que quedarle un %d%% de PV o menos.") % int(n["hp_max_pct"]))
	var servant: String = str(n.get("none_alive", ""))
	if servant != "" and enemies.any(func(e): return str(e.get("id", "")) == servant and not bool(e.get("dead", false))):
		out.append(I18n.t("Todavía tiene a quién mandar."))
	servant = str(n.get("none_killed", ""))
	if servant != "" and enemies.any(func(e): return str(e.get("id", "")) == servant and bool(e.get("dead", false)) and not bool(e.get("settled", false))):
		out.append(I18n.t("Le mataron a uno de los suyos: en esta pelea ya no se deja despedir."))
	var cost: int = int(price(enemy, has_shortcut(enemy, enemies, ctx)).get("colones", 0))
	if cost > int(ctx.get("colones", 0)):
		out.append(I18n.t("No alcanzan los colones: son %d.") % cost)
	return out


## What closing it costs now ({} = nothing): free with some shortcuts, and for a boss already paid
## on this difficulty.
static func price(enemy: Dictionary, quick: bool) -> Dictionary:
	var k: Dictionary = kind(str(enemy.get("account", "")))
	if (quick and bool(k.get("shortcut", {}).get("free", false))) or bool(enemy.get("paid_before", false)):
		return {}
	return k.get("price", {})


static func price_lines(p: Dictionary) -> Array:
	var out: Array = []
	if int(p.get("colones", 0)) > 0:
		out.append(I18n.t("-%d colones") % int(p["colones"]))
	if int(p.get("stress", 0)) > 0:
		out.append(I18n.t("+%d de estrés") % int(p["stress"]))
	if int(p.get("light", 0)) > 0:
		out.append(I18n.t("-%d de Luz") % int(p["light"]))
	var ap = p.get("applies", null)
	if ap is Dictionary:
		out.append(I18n.t("Queda %s: %d PV por turno, %d turnos") % [StatusEffectsScript.display_name(str(ap["status"])), int(ap["value"]), int(ap["turns"])])
	if out.is_empty():
		out.append(I18n.t("No cuesta nada"))
	return out


## Everyone who leaves when `enemy`'s account is closed.
static func leaving(enemy: Dictionary, enemies: Array, ctx: Dictionary) -> Array:
	if has_shortcut(enemy, enemies, ctx) and bool(kind(str(enemy["account"])).get("shortcut", {}).get("all_of_kind", false)):
		return enemies.filter(func(e): return has_account(e) and str(e["account"]) == str(enemy["account"]))
	return [enemy]


## Tooltip of the ledger badge and the enemy panel: title + body lines. `known`: its kind was heard
## before in this campaign.
static func title(enemy: Dictionary, party: Array) -> String:
	var who: Dictionary = listener(enemy, party)
	return I18n.t("%s lo está escuchando") % who.get("name", "?") if not who.is_empty() else I18n.t("Tiene una cuenta pendiente")


static func lines(enemy: Dictionary, party: Array, known: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if not listener(enemy, party).is_empty():
		out.append(I18n.t("Si algo lo hiere, deja de hablar."))
	out.append(I18n.t("Quiere: %s") % kind(str(enemy.get("account", ""))).get("hint", "") if known
		else I18n.t("Se puede matar, o escuchar qué quiere."))
	var up: int = int(enemy.get("interest", 0))
	if up > 0:
		out.append(I18n.t("Ya lo mataron antes: vuelve con intereses, +%d%% de PV y de daño.") % up)
	return out


# --- The ledger of the campaign (GameState.records["accounts"]) -----------------------------

static func fresh() -> Dictionary:
	return {"names": [], "people": {}}


static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = fresh()
	if not raw is Dictionary:
		return out
	if raw.get("names", null) is Array:
		out["names"] = (raw["names"] as Array).map(func(n): return str(n))
	var people = raw.get("people", {})
	for r in (people if people is Dictionary else {}):
		for k in (people[r] if people[r] is Dictionary else {}):
			for p in (people[r][k] if people[r][k] is Dictionary else {}):
				var row = people[r][k][p]
				if not row is Dictionary:
					continue
				var clean: Dictionary = row_of(out, str(r), str(k), str(p), true)
				clean["heard"] = bool(row.get("heard", false))
				clean["kills"] = maxi(int(row.get("kills", 0)), 0)
				if row.get("settled", null) is Array:
					clean["settled"] = (row["settled"] as Array).map(func(d): return str(d))
	return out


## A person's row; `make`: write an empty one if there is none (else a loose empty one comes back).
static func row_of(book: Dictionary, region_id: String, kind_id: String, person: String, make: bool = false) -> Dictionary:
	var at: Dictionary = book["people"]
	for step in [region_id, kind_id]:
		if not at.has(step):
			if not make:
				return {"heard": false, "kills": 0, "settled": []}
			at[step] = {}
		at = at[step]
	if not at.has(person):
		var fresh_row: Dictionary = {"heard": false, "kills": 0, "settled": []}
		if not make:
			return fresh_row
		at[person] = fresh_row
	return at[person]


static func is_closed(book: Dictionary, region_id: String, kind_id: String, person: String) -> bool:
	var paid: Array = row_of(book, region_id, kind_id, person)["settled"]
	if bool(kind(kind_id).get("per_difficulty", false)):
		return DIFFICULTIES.all(func(d): return paid.has(d))
	return not paid.is_empty()


## People of a kind who can still turn up in the region.
static func open_people(book: Dictionary, region_id: String, kind_id: String) -> Array:
	return (region(region_id).get(kind_id, []) as Array).filter(func(p): return not is_closed(book, region_id, kind_id, str(p)))


## Whether any of this kind was heard, anywhere.
static func kind_heard(book: Dictionary, kind_id: String) -> bool:
	for r in book["people"]:
		if (book["people"][r].get(kind_id, {}) as Dictionary).values().any(func(row): return bool(row["heard"])):
			return true
	return false


## % of extra PV and damage of somebody already killed `kills` times. A boss earns none: he comes back
## harder on each difficulty as it is (at Campeón +20% cost 10 points of cleared chains, all in his fight).
static func interest(kind_id: String, kills: int) -> int:
	return 0 if bool(kind(kind_id).get("per_difficulty", false)) else mini(kills * BalanceScript.int_of("accounts.interest_pct"), BalanceScript.int_of("accounts.interest_max"))


## [accounts closed, accounts there are] in a region, the servants left out.
static func tally(book: Dictionary, region_id: String) -> Array:
	var all: int = 0
	var closed: int = 0
	for k in region(region_id):
		for p in region(region_id)[k]:
			all += 1
			closed += 1 if is_closed(book, region_id, str(k), str(p)) else 0
	return [closed, all]
