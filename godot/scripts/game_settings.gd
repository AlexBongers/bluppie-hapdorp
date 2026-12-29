extends Node
class_name GameSettings

signal settings_changed()

const CFG_PATH := "user://bluppie_settings.cfg"

# Selectable cute Bluppie colors for the kids!
const BLUPPIE_COLORS := [
	Color(0.21, 0.72, 1.0),   # 0: Hemelsblauw (Klassiek Bluppie)
	Color(1.0, 0.47, 0.72),   # 1: Kirby Roze
	Color(1.0, 0.83, 0.23),   # 2: Zonnegeel
	Color(0.22, 0.85, 0.59),  # 3: Mintgroen
]

var music_volume: float = 0.78
var sfx_volume: float = 0.90
var camera_sensitivity: float = 1.0
var invert_y: bool = false
var rumble_enabled: bool = true
var fullscreen: bool = false
var high_quality: bool = true
var free_eat_mode: bool = true
var party_time_mode: bool = false       # 2-minute party high-score mode!
var bluppie_color_idx: int = 0

# Persisted per-world highscores & earned star ratings (0..3)!
var world_best_scores: Array[int] = [0, 0, 0]
var world_best_stars: Array[int] = [0, 0, 0]


func _ready() -> void:
	load_settings()


func get_bluppie_color() -> Color:
	return BLUPPIE_COLORS[clampi(bluppie_color_idx, 0, BLUPPIE_COLORS.size() - 1)]


static func is_mobile_device() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or ("--simulate-mobile" in OS.get_cmdline_user_args())


func record_world_result(world_id: int, new_score: int, stars_earned: int) -> bool:
	var wid := clampi(world_id, 0, 2)
	var is_new_record := false
	if new_score > world_best_scores[wid]:
		world_best_scores[wid] = new_score
		is_new_record = true
	if stars_earned > world_best_stars[wid]:
		world_best_stars[wid] = clampi(stars_earned, 0, 3)
	save_settings()
	return is_new_record


func load_settings() -> void:
	var is_mobile := is_mobile_device()
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.78)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.90)), 0.0, 1.0)
		camera_sensitivity = clampf(float(cfg.get_value("controls", "camera_sensitivity", 1.0)), 0.4, 2.2)
		invert_y = bool(cfg.get_value("controls", "invert_y", false))
		rumble_enabled = bool(cfg.get_value("controls", "rumble_enabled", true))
		fullscreen = bool(cfg.get_value("display", "fullscreen", is_mobile))
		high_quality = bool(cfg.get_value("display", "high_quality", not is_mobile))
		free_eat_mode = bool(cfg.get_value("gameplay", "free_eat_mode", true))
		party_time_mode = bool(cfg.get_value("gameplay", "party_time_mode", false))
		bluppie_color_idx = clampi(int(cfg.get_value("gameplay", "bluppie_color_idx", 0)), 0, BLUPPIE_COLORS.size() - 1)
		for i in range(3):
			world_best_scores[i] = int(cfg.get_value("records", "score_%d" % i, 0))
			world_best_stars[i] = clampi(int(cfg.get_value("records", "stars_%d" % i, 0)), 0, 3)
	else:
		high_quality = not is_mobile
		fullscreen = is_mobile
	apply_display()
	settings_changed.emit()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("controls", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "rumble_enabled", rumble_enabled)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "high_quality", high_quality)
	cfg.set_value("gameplay", "free_eat_mode", free_eat_mode)
	cfg.set_value("gameplay", "party_time_mode", party_time_mode)
	cfg.set_value("gameplay", "bluppie_color_idx", bluppie_color_idx)
	for i in range(3):
		cfg.set_value("records", "score_%d" % i, world_best_scores[i])
		cfg.set_value("records", "stars_%d" % i, world_best_stars[i])
	cfg.save(CFG_PATH)
	apply_display()
	settings_changed.emit()


func reset_defaults() -> void:
	music_volume = 0.78
	sfx_volume = 0.90
	camera_sensitivity = 1.0
	invert_y = false
	rumble_enabled = true
	fullscreen = false
	high_quality = not is_mobile_device()
	free_eat_mode = true
	party_time_mode = false
	save_settings()


func apply_display() -> void:
	if is_mobile_device():
		return
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)
