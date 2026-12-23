extends Node

## Player settings (P7-01): screen, combat speed, text size, screen shake, reduced motion
## (P7-10), hints and language (P7-05a), kept in
## user://settings.cfg (section "settings"). The same file holds the "Efectos" volume, which
## the Sfx autoload owns (section "audio"); each side loads the file before writing, so
## neither wipes the other. Not in the save: settings belong to the machine, not the campaign.
##   Settings.combat_speed()   # multiplier for fight pauses and tweens (1 = normal)
##   Settings.set_value("text_scale", 1.15)
## A `-s` script run (tests, sims, screenshot tools) never reads or writes the file and starts
## from the defaults, like SaveService.

const TooltipCardScript := preload("res://scripts/ui/tooltip_card.gd")
const UiThemeScript := preload("res://scripts/ui/ui_theme.gd")

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "settings"
## P7-05a: the game's own language (the text in the code and the catalog keys).
const SOURCE_LOCALE := "es_CR"
## Languages offered in Ajustes, each in its own name: [locale, name]. Only those with a loaded
## catalog (project.godot internationalization/locale/translations) are listed.
const LANGUAGES := [["es_CR", "Español"], ["en", "English"]]

const DEFAULTS := {
	"fullscreen": false,
	"combat_speed": 1.0,
	"text_scale": 1.0,
	"screen_shake": true,
	"reduced_motion": false,
	"show_hints": true,
	"hero_barks": true,
	"language": SOURCE_LOCALE,
}

## The choices offered in Ajustes: [value, label]. Values outside them are clamped on load.
## The labels are translated where shown (I18n.t).
const COMBAT_SPEEDS := [[1.0, "Normal"], [1.5, "Rápida (×1.5)"], [2.0, "Muy rápida (×2)"], [3.0, "Relámpago (×3)"]]  # i18n
const TEXT_SCALES := [[0.9, "Pequeño"], [1.0, "Normal"], [1.15, "Grande"], [1.3, "Muy grande"]]  # i18n

## "Muy grande": the smallest texts keep capitals of 9 px on the Deck's 1280×800 (P9-91).
const DECK_TEXT_SCALE := 1.3

## "Reducir movimiento" (P7-10) runs the combat motions and flashes this many times faster.
const REDUCED_MOTION_SPEED := 2.0
## Emitted after a value changes (key, new value).
signal changed(key: String, value: Variant)

var _values: Dictionary = DEFAULTS.duplicate()
## False while a `-s` script runs: load() and save() do nothing.
var persist: bool = true
## The file (tests point it at a scratch folder).
var settings_path: String = SETTINGS_PATH
## P7-02: tutorial hints never show in a `-s` run (tests, sims, the campaign bot) unless a
## test or a screenshot tool turns this on; the player's own switch is "show_hints".
var hints_in_script_runs: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	persist = not _is_script_run()
	load_settings()
	apply_all()


static func _is_script_run() -> bool:
	var args: PackedStringArray = OS.get_cmdline_args()
	if args.has("-s") or args.has("--script"):
		return true
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.get_script() != null


# --- Reading ------------------------------------------------------------------------------

func get_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key, null))


func combat_speed() -> float:
	return maxf(0.25, float(get_value("combat_speed")))


func text_scale() -> float:
	return float(get_value("text_scale"))


## The hurt shake: "Sacudir al recibir golpes" and not "Reducir movimiento" (P7-10).
func shake_on() -> bool:
	return bool(get_value("screen_shake")) and not reduced_motion()


## P7-10 "Reducir movimiento": no shake, no idle breathing, shorter flashes and motions.
func reduced_motion() -> bool:
	return bool(get_value("reduced_motion"))


## How much faster motions and flashes run: 1, or REDUCED_MOTION_SPEED with reduced motion.
func motion_speed() -> float:
	return REDUCED_MOTION_SPEED if reduced_motion() else 1.0


## Idle motion (the fighters' breathing) is on.
func idle_motion() -> bool:
	return not reduced_motion()


func show_hints() -> bool:
	return bool(get_value("show_hints"))


## Whether hint cards may show now (P7-02): the player's "Mostrar consejos", and never in a
## `-s` run unless `hints_in_script_runs` is set.
func hints_active() -> bool:
	return show_hints() and (persist or hints_in_script_runs)


func fullscreen() -> bool:
	return bool(get_value("fullscreen"))


func language() -> String:
	return str(get_value("language"))


## The LANGUAGES with a catalog loaded ([locale, name]); Spanish always.
static func available_languages() -> Array:
	var loaded: PackedStringArray = TranslationServer.get_loaded_locales()
	return LANGUAGES.filter(func(l): return str(l[0]) == SOURCE_LOCALE or loaded.has(str(l[0])))


# --- Writing ------------------------------------------------------------------------------

## Sets one value (unknown keys are ignored), applies it and saves. Returns whether it changed.
func set_value(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key):
		push_warning("Settings: unknown key %s" % key)
		return false
	var v: Variant = _sanitize(key, value)
	if _values.get(key) == v:
		return false
	_values[key] = v
	_apply(key)
	save_settings()
	changed.emit(key, v)
	return true


## Back to the defaults (tests; a future "Restablecer" button).
func reset_to_defaults() -> void:
	_values = DEFAULTS.duplicate()
	apply_all()
	save_settings()


## A value of the right type; numbers snap to the nearest offered choice.
static func _sanitize(key: String, value: Variant) -> Variant:
	match key:
		"combat_speed":
			return _nearest(COMBAT_SPEEDS, float(value))
		"text_scale":
			return _nearest(TEXT_SCALES, float(value))
		"language":
			var want := str(value)
			return want if available_languages().any(func(l): return str(l[0]) == want) else SOURCE_LOCALE
		_:
			return bool(value)


static func _nearest(choices: Array, v: float) -> float:
	var best: float = float(choices[0][0])
	for c in choices:
		if absf(float(c[0]) - v) < absf(best - v):
			best = float(c[0])
	return best


## Index of the current value in COMBAT_SPEEDS / TEXT_SCALES / available_languages() (for the
## Ajustes dropdowns).
func choice_index(key: String) -> int:
	if key == "language":
		var langs: Array = available_languages()
		for i in langs.size():
			if str(langs[i][0]) == language():
				return i
		return 0
	var choices: Array = COMBAT_SPEEDS if key == "combat_speed" else TEXT_SCALES
	for i in choices.size():
		if is_equal_approx(float(choices[i][0]), float(get_value(key))):
			return i
	return 0


# --- Applying -----------------------------------------------------------------------------

func apply_all() -> void:
	for k in DEFAULTS:
		_apply(k)


func _apply(key: String) -> void:
	match key:
		"fullscreen":
			_apply_window_mode()
		"language":
			# Text built by code follows on the next screen or card; Godot redraws its own.
			TranslationServer.set_locale(language())
			# P7-05b: the cached data texts (item, skill, enemy names...) follow at once.
			I18n.relocalize()
			var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
			if gs != null and gs.has_method("refresh_class_names"):
				gs.refresh_class_names()
		"text_scale":
			TooltipCardScript.text_scale = text_scale()
			if is_inside_tree():
				get_tree().root.theme = UiThemeScript.build(text_scale())
				# P7-04: every font size override on screen (cards already open included)
				# follows at once; see TooltipCard.set_font_size.
				TooltipCardScript.rescale_fonts(get_tree().root)


func _apply_window_mode() -> void:
	# Headless runs and the editor's embedded game window have no real window to change.
	if DisplayServer.get_name() == "headless" or not persist:
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## Steam sets this for every game it starts on a Deck.
static func on_steam_deck() -> bool:
	return OS.get_environment("SteamDeck") == "1"


# --- File ---------------------------------------------------------------------------------

func load_settings() -> void:
	if not persist:
		return
	# P9-91: until the player picks a size, a Steam Deck starts with the text that meets Valve's
	# minimum on its 7-inch screen.
	if on_steam_deck():
		_values["text_scale"] = DECK_TEXT_SCALE
	var c := ConfigFile.new()
	if c.load(settings_path) != OK:
		return
	for k in DEFAULTS:
		if c.has_section_key(SECTION, k):
			_values[k] = _sanitize(k, c.get_value(SECTION, k))


func save_settings() -> void:
	if not persist:
		return
	var c := ConfigFile.new()
	c.load(settings_path)  # keeps the Sfx "audio" section
	for k in DEFAULTS:
		c.set_value(SECTION, k, _values[k])
	c.save(settings_path)
