extends RefCounted

## Crash and bug report cards (P8-02), in the item-card style of settings_card.gd:
## - crash_prompt: the title screen's "the game closed suddenly last time" question;
## - save_report: writes the zip (BugReport.make_report) and shows where it went, with
##   "Abrir carpeta" and "Abrir página de reportes" (BugReport.ISSUES_URL);
## - newer_save_card: a save from a newer build (doc 14 §5.1): why it doesn't open.
## Each returns its dialog; tests press the named buttons.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")

const WIDTH := 440.0


static func _dialog(host: Node, node_name: String, title: String, ok: String, cancel: String) -> Array:
	var dlg := ConfirmationDialog.new()
	dlg.name = node_name
	dlg.title = title
	dlg.ok_button_text = ok
	dlg.cancel_button_text = cancel
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(WIDTH, 0)
	col.add_theme_constant_override("separation", 8)
	dlg.add_child(col)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	host.add_child(dlg)
	return [dlg, col]


## "La última vez el juego se cerró de golpe…": Guardar reporte / Ahora no. `info` = the slot played last
## (SaveService.slot_info): with an expedition in it, the card says that it is safe (P9-13).
static func crash_prompt(host: Node, info: Dictionary = {}) -> ConfirmationDialog:
	var made: Array = _dialog(host, "CrashCard", I18n.t("El juego se cerró de golpe"), I18n.t("Guardar reporte"), I18n.t("Ahora no"))
	var col: VBoxContainer = made[1]
	col.add_child(CardScript.label(I18n.t("La última vez el juego se cerró de golpe. ¿Quiere guardar un reporte?"), 15, CardScript.TEXT, true, WIDTH))
	if str(info.get("expedition", "")) != "":
		var safe := CardScript.label(I18n.t("La expedición (%s) quedó guardada: con Continuar, la cuadrilla sigue donde estaba.") % GameState.region_name(str(info["expedition"]))
			+ (" " + I18n.t("La pelea empieza de nuevo desde la primera ronda.") if bool(info.get("fighting", false)) else ""), 14, CardScript.GOOD, true, WIDTH)
		safe.name = "SavedExpedition"
		col.add_child(safe)
	col.add_child(CardScript.label(I18n.t("El reporte es un .zip con la partida, el registro del juego y la versión. No se envía nada solo: usted decide si lo adjunta en la página de reportes."), 13, CardScript.MUTED, true, WIDTH))
	made[0].confirmed.connect(func(): save_report(host))
	SettingsCardScript.popup(made[0])
	return made[0]


## Writes the report zip and shows the saved card (or a short failure card).
static func save_report(host: Node) -> AcceptDialog:
	var result: Dictionary = host.get_tree().root.get_node("BugReport").make_report()
	return saved_card(host, result)


## "Reporte guardado": where the zip is, Abrir carpeta, Abrir página de reportes.
static func saved_card(host: Node, result: Dictionary) -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(I18n.t("Reportar problema"), WIDTH)
	var dlg: AcceptDialog = made[0]
	dlg.name = "ReportSavedCard"
	var col: VBoxContainer = made[1]
	host.add_child(dlg)
	if result.is_empty():
		col.add_child(CardScript.label(I18n.t("No se pudo guardar el reporte. Revise que haya espacio en el disco e inténtelo de nuevo."), 14, CardScript.BAD, true, WIDTH))
		SettingsCardScript.popup(dlg)
		return dlg
	var desk: String = str(result.get("desktop", ""))
	var zip_path: String = ProjectSettings.globalize_path(str(result["path"]))
	col.add_child(CardScript.section(I18n.t("Reporte guardado")))
	var where := CardScript.label(desk if desk != "" else zip_path, 13, CardScript.GOLD, true, WIDTH)
	where.name = "ReportPath"
	col.add_child(where)
	if desk != "":
		col.add_child(CardScript.label(I18n.t("En el escritorio. Otra copia queda en la carpeta del juego:\n%s") % zip_path, 12, CardScript.MUTED, true, WIDTH))
	col.add_child(CardScript.label(I18n.t("Abra la página de reportes, cuente qué pasó y adjunte este archivo. Lleva la partida, el registro del juego, la versión y el sistema; nada se envía solo."), 14, CardScript.TEXT, true, WIDTH))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var folder := Button.new()
	folder.name = "OpenFolder"
	folder.text = I18n.t("Abrir carpeta")
	folder.tooltip_text = I18n.t("Abrir carpeta\nMuestra el archivo del reporte.")
	var folder_path: String = desk.get_base_dir() if desk != "" else zip_path.get_base_dir()
	folder.pressed.connect(func(): OS.shell_open(folder_path))
	row.add_child(folder)
	var page := Button.new()
	page.name = "OpenIssues"
	page.text = I18n.t("Abrir página de reportes")
	page.tooltip_text = I18n.t("Página de reportes\nAbre el navegador en el formulario para reportar un problema.")
	page.pressed.connect(func(): OS.shell_open(str(host.get_tree().root.get_node("BugReport").ISSUES_URL)))
	row.add_child(page)
	col.add_child(row)
	SettingsCardScript.popup(dlg)
	return dlg


## A save from a newer build: why it doesn't open and what to do. Salir (`on_quit`) or Entendido
## (back to the slots; the save is left alone). Freeing its slot is the slot card's Borrar.
static func newer_save_card(host: Node, slot: int, save_version: int, on_quit: Callable) -> ConfirmationDialog:
	var made: Array = _dialog(host, "NewerSaveCard", I18n.t("Partida de una versión más nueva"), I18n.t("Entendido"), I18n.t("Salir del juego"))
	var dlg: ConfirmationDialog = made[0]
	var col: VBoxContainer = made[1]
	col.add_child(CardScript.label(I18n.t("La partida %d es de una versión más nueva del juego (partida v%d; esta versión lee hasta la v%d). Si se abriera aquí, se podría dañar.") % [slot, save_version, GameState.SAVE_VERSION], 15, CardScript.TEXT, true, WIDTH))
	col.add_child(CardScript.label(I18n.t("Para seguir con ella, instale la versión más nueva. Mientras tanto no se toca, y puede jugar en otra partida."), 13, CardScript.MUTED, true, WIDTH))
	dlg.get_cancel_button().pressed.connect(on_quit)
	SettingsCardScript.popup(dlg)
	return dlg
