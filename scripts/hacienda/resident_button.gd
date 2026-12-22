extends Button

## The person who runs the open building (P9-41, doc 02 §12.3): their portrait and name in the head of
## the building's window. A click opens the conversation (resident_card.gd). When there is something
## new it says so in words and with the same "!" as the bubble over the building.

const C := preload("res://scripts/ui/tooltip_card.gd")
const ResidentCardScript := preload("res://scripts/hacienda/resident_card.gd")

const FACE := 36

## scripts/hacienda/hacienda_hub.gd.
var hub
var resident: Dictionary = {}


func _init() -> void:
	name = "Resident"
	visible = false
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("icon_max_width", FACE)
	C.set_font_size(self, 13)
	C.small_picture(self)
	pressed.connect(func(): ResidentCardScript.open(hub, str(resident["id"])))


func show_for(building_id: String) -> void:
	resident = GameState.ResidentsScript.at_building(building_id)
	visible = not resident.is_empty() and not GameState.resident_away(resident)
	if not visible:
		return
	var is_new: bool = GameState.resident_offers().has(resident["id"])
	icon = GameState.load_texture(ResidentCardScript.portrait_path(resident))
	text = (tr("! %s\nTiene algo que contar") if is_new else tr("%s\nConversar")) % resident["name"]
	tooltip_text = "%s\n%s" % [resident["name"], news_text(resident) if is_new else str(resident["label"])]


static func news_text(r: Dictionary) -> String:
	return I18n.t("%s tiene algo que contarle.") % r["name"]


## What the bubble over a building says ("" = nothing new there).
static func news_at(building_id: String) -> String:
	var r: Dictionary = GameState.ResidentsScript.at_building(building_id)
	return news_text(r) if not r.is_empty() and GameState.resident_offers().has(r["id"]) and not GameState.resident_away(r) else ""
