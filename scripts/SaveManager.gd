extends Node
## Autoload singleton (was res://scripts/SaveManager.cs). Reachable globally as
## `SaveManager` and at `/root/SaveManager`.

const CONFIG_SAVE_PATH := "user://settings.cfg"

var PostTitleScreen: bool = false

var Resolutions: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

var Resolution := Vector2i(1920, 1080)

var ResOptions: OptionButton
var MVSlider: Slider
var MusicSlider: Slider
var SFXSlider: Slider


func _window_mode_to_string(m: int) -> String:
	match m:
		Window.MODE_WINDOWED:
			return "Windowed"
		Window.MODE_MINIMIZED:
			return "Minimized"
		Window.MODE_MAXIMIZED:
			return "Maximized"
		Window.MODE_FULLSCREEN:
			return "Fullscreen"
		Window.MODE_EXCLUSIVE_FULLSCREEN:
			return "ExclusiveFullscreen"
	return "Windowed"


func LoadConfig() -> void:
	var config := ConfigFile.new()

	var err: int
	if OS.has_feature("mobile"):
		err = config.load(OS.get_user_data_dir() + "settings.cfg")
	else:
		err = config.load(CONFIG_SAVE_PATH)

	# If the file didn't load, keep the defaults.
	if err != OK:
		ApplyResolution()
		return

	Resolution = config.get_value("Settings", "Resolution", Resolution)
	var WindowMode: String = config.get_value("Settings", "WindowMode", "Windowed")
	var MasterVolume: float = config.get_value("Volume", "Master", 0.0)
	var MusicVolume: float = config.get_value("Volume", "Music", 0.0)
	var SFXVolume: float = config.get_value("Volume", "SFX", 0.0)

	if not OS.has_feature("mobile"):
		if WindowMode == "Windowed":
			get_window().mode = Window.MODE_WINDOWED
		elif WindowMode == "Fullscreen":
			get_window().mode = Window.MODE_FULLSCREEN
	ApplyResolution()

	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), MasterVolume)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), MusicVolume)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), SFXVolume)

	if PostTitleScreen:
		var menu := get_node("../Node3D/UI/Menu/Menu/SettingsMenu/MarginContainer/SettingsMenu")
		ResOptions = menu.get_node("Resolution")
		ResOptions.selected = GetResolutionIndex(Resolutions, Resolution)
		(menu.get_node("WindowMode") as OptionButton).selected = 1 if WindowMode == "Windowed" else 0

		MVSlider = menu.get_node("MVSlider")
		MVSlider.value = MasterVolume
		MusicSlider = menu.get_node("MusicSlider")
		MusicSlider.value = MusicVolume
		SFXSlider = menu.get_node("sfx")
		SFXSlider.value = SFXVolume


## Window size when windowed, 3D sharpness when fullscreen.
func ApplyResolution() -> void:
	var window := get_window()
	if window.mode == Window.MODE_WINDOWED and not OS.has_feature("mobile"):
		var room := Vector2(DisplayServer.screen_get_usable_rect(window.current_screen).size)
		var fit := minf(1.0, minf(room.x / Resolution.x, room.y / Resolution.y))
		var target := Vector2i(Vector2(Resolution) * fit)
		window.scaling_3d_scale = 1.0
		if window.size != target:
			window.size = target
			window.move_to_center()
	else:
		var screen := DisplayServer.screen_get_size(window.current_screen)
		window.scaling_3d_scale = clampf(float(Resolution.y) / maxf(screen.y, 1.0), 0.25, 2.0)


func SaveConfig() -> void:
	var config := ConfigFile.new()

	config.set_value("Settings", "Resolution", Resolution)
	config.set_value("Settings", "WindowMode", _window_mode_to_string(get_window().mode))

	var busIndex := AudioServer.get_bus_index("Master")
	config.set_value("Volume", "Master", AudioServer.get_bus_volume_db(busIndex))

	busIndex = AudioServer.get_bus_index("Music")
	config.set_value("Volume", "Music", AudioServer.get_bus_volume_db(busIndex))

	busIndex = AudioServer.get_bus_index("SFX")
	config.set_value("Volume", "SFX", AudioServer.get_bus_volume_db(busIndex))

	if OS.has_feature("mobile"):
		config.save(OS.get_user_data_dir() + "settings.cfg")
	else:
		config.save(CONFIG_SAVE_PATH)


## The name comes from the server, keep it inside user://.
func _score_path(PlayerName: String) -> String:
	return "user://" + PlayerName.validate_filename() + "playerscore.cfg"


func SaveScore(PlayerName: String, highScore: int, highestCombo: int) -> int:
	var PLAYER_SCORE_SAVE_PATH := _score_path(PlayerName)
	var score := ConfigFile.new()
	score.set_value(PlayerName, "Score", highScore)
	score.set_value(PlayerName, "HighestCombo", highestCombo)
	return score.save(PLAYER_SCORE_SAVE_PATH)


func LoadScore(PlayerName: String) -> Vector2:
	var PLAYER_SCORE_SAVE_PATH := _score_path(PlayerName)
	var score := ConfigFile.new()
	var _err := score.load(PLAYER_SCORE_SAVE_PATH)
	var highScore: int = score.get_value(PlayerName, "Score", 0)
	var highestCombo: int = score.get_value(PlayerName, "HighestCombo", 0)
	return Vector2(highScore, highestCombo)


func GetResolutionIndex(resolutions: Array[Vector2i], targetRes: Vector2i) -> int:
	return resolutions.find(targetRes)
