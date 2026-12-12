extends RefCounted
class_name GameSettings

const PATH := "user://settings.cfg"
const SETTINGS_VERSION := 1
const FORMATS: PackedStringArray = ["short", "letters", "scientific", "engineering"]
const TEXT_SIZES: PackedStringArray = ["small", "medium", "large"]
const WINDOW_MODES: PackedStringArray = ["windowed", "borderless", "fullscreen"]
const FPS_CAPS: Array[int] = [30, 60, 120, 144]


static func number_format_label(fmt: String) -> String:
	match fmt:
		"short":
			return "Short (K, M, B)"
		"letters":
			return "Letters (aa, ab)"
		"scientific":
			return "Scientific"
		"engineering":
			return "Engineering"
		_:
			return fmt


static func window_mode_label(mode: String) -> String:
	match mode:
		"borderless":
			return "Borderless fullscreen"
		"fullscreen":
			return "Exclusive fullscreen"
		_:
			return "Windowed"

const DEFAULT_BINDS := {
	"collect_all": KEY_C,
	"open_upgrades": KEY_U,
	"open_mutation_lab": KEY_M,
	"open_workers": KEY_W,
	"toggle_pause": KEY_P,
	"toggle_speed": KEY_T,
	"cycle_tabs": KEY_Q,
	"screenshot": KEY_F12,
	"settings_back": KEY_ESCAPE,
}

var master := 0.8
var music := 0.25118864315
var sfx := 0.8
var ui_volume := 0.8
var ambience := 0.6
var muted := false
var mute_unfocused := true

var window_mode := "windowed"
var resolution := Vector2i(1280, 720)
var vsync := true
var fps_cap := 60
var ui_scale := 1.0
var screen_shake := true
var reduced_flashing := false

var binds: Dictionary = {}

var number_format := "short"
var autosave_seconds := 15.0
var confirm_large_spend := true
var large_spend_threshold := 1000.0
var shop_batch_index := 4
var show_offline_popup := true
var tooltips := true

var text_size := "medium"
var colorblind := false
var hold_to_confirm := false


static func defaults() -> GameSettings:
	var settings := GameSettings.new()
	settings.binds = DEFAULT_BINDS.duplicate()
	_sanitize_binds(settings)
	return settings


static func _sanitize_binds(settings: GameSettings) -> void:
	for key in settings.binds.keys():
		if not DEFAULT_BINDS.has(str(key)):
			settings.binds.erase(key)
	for action in DEFAULT_BINDS.keys():
		if not settings.binds.has(action):
			settings.binds[action] = DEFAULT_BINDS[action]


static func needs_confirm(settings: GameSettings, cost: float) -> bool:
	return settings.confirm_large_spend and cost >= settings.large_spend_threshold


static func allows_motion(settings: GameSettings) -> bool:
	return settings != null and not settings.reduced_flashing


static func allows_shake(settings: GameSettings) -> bool:
	return allows_motion(settings) and settings.screen_shake


static func effective_mute(settings: GameSettings, focused: bool) -> bool:
	if settings.muted:
		return true
	return settings.mute_unfocused and not focused


static func conflicts(binds_in: Dictionary) -> PackedStringArray:
	var owner := {}
	var hits: PackedStringArray = PackedStringArray()
	for action in DEFAULT_BINDS.keys():
		if not binds_in.has(action):
			continue
		var key := int(binds_in[action])
		if owner.has(key):
			hits.append(str(owner[key]) + " and " + str(action))
		else:
			owner[key] = action
	return hits


static func save_to(settings: GameSettings, path: String = PATH) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	cfg.set_value("audio", "master", settings.master)
	cfg.set_value("audio", "music", settings.music)
	cfg.set_value("audio", "sfx", settings.sfx)
	cfg.set_value("audio", "ui", settings.ui_volume)
	cfg.set_value("audio", "ambience", settings.ambience)
	cfg.set_value("audio", "muted", settings.muted)
	cfg.set_value("audio", "mute_unfocused", settings.mute_unfocused)
	cfg.set_value("video", "window_mode", settings.window_mode)
	cfg.set_value("video", "resolution", _size_text(settings.resolution))
	cfg.set_value("video", "vsync", settings.vsync)
	cfg.set_value("video", "fps_cap", settings.fps_cap)
	cfg.set_value("video", "ui_scale", settings.ui_scale)
	cfg.set_value("video", "screen_shake", settings.screen_shake)
	cfg.set_value("video", "reduced_flashing", settings.reduced_flashing)
	for action in DEFAULT_BINDS.keys():
		cfg.set_value("controls", action, int(settings.binds.get(action, DEFAULT_BINDS[action])))
	cfg.set_value("gameplay", "number_format", settings.number_format)
	cfg.set_value("gameplay", "autosave_seconds", settings.autosave_seconds)
	cfg.set_value("gameplay", "confirm_large_spend", settings.confirm_large_spend)
	cfg.set_value("gameplay", "large_spend_threshold", settings.large_spend_threshold)
	cfg.set_value("gameplay", "shop_batch_index", settings.shop_batch_index)
	cfg.set_value("gameplay", "show_offline_popup", settings.show_offline_popup)
	cfg.set_value("gameplay", "tooltips", settings.tooltips)
	cfg.set_value("accessibility", "text_size", settings.text_size)
	cfg.set_value("accessibility", "colorblind", settings.colorblind)
	cfg.set_value("accessibility", "hold_to_confirm", settings.hold_to_confirm)
	return cfg.save(path) == OK


static func load_from(path: String = PATH) -> GameSettings:
	var settings := defaults()
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return settings
	var file_version := int(cfg.get_value("meta", "version", 0))
	settings.master = _unit(cfg, "audio", "master", settings.master)
	settings.music = _unit(cfg, "audio", "music", settings.music)
	settings.sfx = _unit(cfg, "audio", "sfx", settings.sfx)
	settings.ui_volume = _unit(cfg, "audio", "ui", settings.ui_volume)
	settings.ambience = _unit(cfg, "audio", "ambience", settings.ambience)
	settings.muted = bool(cfg.get_value("audio", "muted", settings.muted))
	settings.mute_unfocused = bool(cfg.get_value("audio", "mute_unfocused", settings.mute_unfocused))
	var mode := str(cfg.get_value("video", "window_mode", settings.window_mode))
	if WINDOW_MODES.has(mode):
		settings.window_mode = mode
	settings.resolution = _parse_size(str(cfg.get_value("video", "resolution", _size_text(settings.resolution))))
	settings.vsync = bool(cfg.get_value("video", "vsync", settings.vsync))
	settings.fps_cap = _fps(int(cfg.get_value("video", "fps_cap", settings.fps_cap)))
	settings.ui_scale = _load_ui_scale(cfg, file_version, settings.ui_scale)
	settings.screen_shake = bool(cfg.get_value("video", "screen_shake", settings.screen_shake))
	settings.reduced_flashing = bool(cfg.get_value("video", "reduced_flashing", settings.reduced_flashing))
	settings.binds = DEFAULT_BINDS.duplicate()
	for action in DEFAULT_BINDS.keys():
		settings.binds[action] = int(cfg.get_value("controls", action, DEFAULT_BINDS[action]))
	_sanitize_binds(settings)
	var fmt := str(cfg.get_value("gameplay", "number_format", settings.number_format))
	if FORMATS.has(fmt):
		settings.number_format = fmt
	else:
		settings.number_format = "short"
	settings.autosave_seconds = clampf(float(cfg.get_value("gameplay", "autosave_seconds", settings.autosave_seconds)), 5.0, 300.0)
	settings.confirm_large_spend = bool(cfg.get_value("gameplay", "confirm_large_spend", settings.confirm_large_spend))
	settings.large_spend_threshold = maxf(0.0, float(cfg.get_value("gameplay", "large_spend_threshold", settings.large_spend_threshold)))
	settings.shop_batch_index = clampi(int(cfg.get_value("gameplay", "shop_batch_index", settings.shop_batch_index)), 0, 4)
	settings.show_offline_popup = bool(cfg.get_value("gameplay", "show_offline_popup", settings.show_offline_popup))
	settings.tooltips = bool(cfg.get_value("gameplay", "tooltips", settings.tooltips))
	var text := str(cfg.get_value("accessibility", "text_size", settings.text_size))
	if TEXT_SIZES.has(text):
		settings.text_size = text
	settings.colorblind = bool(cfg.get_value("accessibility", "colorblind", settings.colorblind))
	settings.hold_to_confirm = bool(cfg.get_value("accessibility", "hold_to_confirm", settings.hold_to_confirm))
	return settings


static func reset_audio(settings: GameSettings) -> void:
	var fresh := defaults()
	settings.master = fresh.master
	settings.music = fresh.music
	settings.sfx = fresh.sfx
	settings.ui_volume = fresh.ui_volume
	settings.ambience = fresh.ambience
	settings.muted = fresh.muted
	settings.mute_unfocused = fresh.mute_unfocused


static func reset_video(settings: GameSettings) -> void:
	var fresh := defaults()
	settings.window_mode = fresh.window_mode
	settings.resolution = fresh.resolution
	settings.vsync = fresh.vsync
	settings.fps_cap = fresh.fps_cap
	settings.ui_scale = fresh.ui_scale
	settings.screen_shake = fresh.screen_shake
	settings.reduced_flashing = fresh.reduced_flashing


static func reset_controls(settings: GameSettings) -> void:
	settings.binds = DEFAULT_BINDS.duplicate()


static func reset_gameplay(settings: GameSettings) -> void:
	var fresh := defaults()
	settings.number_format = fresh.number_format
	settings.autosave_seconds = fresh.autosave_seconds
	settings.confirm_large_spend = fresh.confirm_large_spend
	settings.large_spend_threshold = fresh.large_spend_threshold
	settings.shop_batch_index = fresh.shop_batch_index
	settings.show_offline_popup = fresh.show_offline_popup
	settings.tooltips = fresh.tooltips


static func reset_accessibility(settings: GameSettings) -> void:
	var fresh := defaults()
	settings.text_size = fresh.text_size
	settings.colorblind = fresh.colorblind
	settings.hold_to_confirm = fresh.hold_to_confirm


static func duplicate_of(settings: GameSettings) -> GameSettings:
	var copy := defaults()
	copy.master = settings.master
	copy.music = settings.music
	copy.sfx = settings.sfx
	copy.ui_volume = settings.ui_volume
	copy.ambience = settings.ambience
	copy.muted = settings.muted
	copy.mute_unfocused = settings.mute_unfocused
	copy.window_mode = settings.window_mode
	copy.resolution = settings.resolution
	copy.vsync = settings.vsync
	copy.fps_cap = settings.fps_cap
	copy.ui_scale = settings.ui_scale
	copy.screen_shake = settings.screen_shake
	copy.reduced_flashing = settings.reduced_flashing
	copy.binds = settings.binds.duplicate()
	_sanitize_binds(copy)
	copy.number_format = settings.number_format
	copy.autosave_seconds = settings.autosave_seconds
	copy.confirm_large_spend = settings.confirm_large_spend
	copy.large_spend_threshold = settings.large_spend_threshold
	copy.shop_batch_index = settings.shop_batch_index
	copy.show_offline_popup = settings.show_offline_popup
	copy.tooltips = settings.tooltips
	copy.text_size = settings.text_size
	copy.colorblind = settings.colorblind
	copy.hold_to_confirm = settings.hold_to_confirm
	return copy


static func snap_ui_scale(value: float) -> float:
	var clamped := clampf(value, 0.75, 1.5)
	return snappedf(clamped, 0.05)


static func _load_ui_scale(cfg: ConfigFile, file_version: int, fallback: float) -> float:
	var raw := float(cfg.get_value("video", "ui_scale", fallback))
	if file_version < SETTINGS_VERSION:
		raw = minf(raw, 1.5)
	return snap_ui_scale(raw)


static func _unit(cfg: ConfigFile, section: String, key: String, fallback: float) -> float:
	return clampf(float(cfg.get_value(section, key, fallback)), 0.0, 1.0)


static func normalize_fps_cap(value: int) -> int:
	# Legacy "Unlimited" stored as 0 — normalize to the default cap (PT7-7).
	if value == 0:
		return 60
	if FPS_CAPS.has(value):
		return value
	return 60


static func _fps(value: int) -> int:
	return normalize_fps_cap(value)


static func _size_text(size: Vector2i) -> String:
	return str(size.x) + "x" + str(size.y)


static func _parse_size(text: String) -> Vector2i:
	var parts := text.split("x")
	if parts.size() != 2:
		return Vector2i(1280, 720)
	var w := int(parts[0])
	var h := int(parts[1])
	if w < 1280 or h < 720:
		return Vector2i(1280, 720)
	return Vector2i(w, h)
