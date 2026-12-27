extends CanvasLayer
class_name BootSplash

const MAIN_GAME := "res://scenes/MainGame.tscn"

## When the first splash cuts to the second, in the "intro" animation.
@export var first_cut := 1.9

var _game: Node
var _leaving := false

@onready var _anim: AnimationPlayer = $AnimationPlayer
@onready var _loading: Control = $Loading
@onready var _bar: ProgressBar = $Loading/Bar


# the game loads in the background while the splash screens play
func _ready() -> void:
	SaveManager.LoadConfig()
	AudioServer.set_bus_layout(load("res://resources/default_bus_layout.tres"))
	ResourceLoader.load_threaded_request(MAIN_GAME)
	_anim.play("intro")


func _process(_delta: float) -> void:
	if _leaving:
		return
	var intro_done := _anim.current_animation == ""
	if _game:
		if intro_done:
			_leave()
		return
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(MAIN_GAME, progress)
	_loading.visible = intro_done
	_bar.value = progress[0]
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		# wait for the static to clear
		if intro_done or _anim.current_animation_position > 0.4:
			_warm_up()
	elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_leaving = true
		_loading.show()
		$Loading/Label.text = "COULD NOT LOAD THE GAME"
		push_error("MainGame.tscn failed to load")


# any press skips the splash screens
func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and _anim.current_animation == "intro":
		_anim.stop(true)


# load the game behind the splash, on hold
func _warm_up() -> void:
	_leaving = true
	var playing := _anim.is_playing()
	var at := _anim.current_animation_position if playing else 0.0
	var started := Time.get_ticks_msec()
	_anim.pause()
	_game = (ResourceLoader.load_threaded_get(MAIN_GAME) as PackedScene).instantiate()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(_game)
	for i in 4:
		await get_tree().process_frame
	if playing:
		# the wait counts as time on the first splash
		var waited := (Time.get_ticks_msec() - started) / 1000.0
		_anim.seek(maxf(at, minf(at + waited, first_cut)))
		_anim.play()
	_leaving = false


func _leave() -> void:
	_leaving = true
	_anim.play("switch_off")
	await _anim.animation_finished
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().current_scene = _game
	queue_free()
