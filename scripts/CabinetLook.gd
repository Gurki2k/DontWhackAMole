extends Node
class_name CabinetLook

## The material the main cabinet wears. Empty = the original one.
@export var look: Material: set = _setLook
@export var crt_screen := true: set = _setCrt
@export var mole: Mole
@export var cabinet: MeshInstance3D
@export var screen: MeshInstance3D
@export var glass: MeshInstance3D
@export var screen_look: Material
@export_group("Reactive lights")
@export var calm_speed := 0.6
@export var combo_speed := 3.0
@export var full_combo := 15.0
## Debug builds only: F6 = next look, F7 = CRT screen on or off.
@export var try_looks: Array[Material]

var _phase := 0.0
var _combo := 0.0
var _fire := 0.0
var _hit := 0.0
var _lives := 0


func _ready() -> void:
	_setLook(look)
	_setCrt(crt_screen)


func _setLook(v: Material) -> void:
	look = v
	if is_node_ready():
		cabinet.material_override = v


func _setCrt(v: bool) -> void:
	crt_screen = v
	if is_node_ready():
		screen.material_override = screen_look if v else null
		glass.visible = v


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_F6:
		look = try_looks[(try_looks.find(look) + 1) % try_looks.size()]
	elif event.keycode == KEY_F7:
		crt_screen = not crt_screen


func _process(delta: float) -> void:
	var playing := mole.CurrentGameState == Mole.GameState.Playing
	if mole.Lives < _lives:
		_hit = 1.0
	_lives = mole.Lives
	_hit = move_toward(_hit, 0.0, delta * 1.6)
	_combo = lerpf(_combo, clampf((mole.ComboBonus - 1) / full_combo, 0.0, 1.0) if playing else 0.0, 1.0 - exp(-delta * 4.0))
	_fire = move_toward(_fire, 1.0 if mole.OnFire else 0.0, delta * 2.5)
	_phase += delta * (calm_speed + combo_speed * maxf(_combo, _fire))
	var m := look as ShaderMaterial
	if m:
		m.set_shader_parameter("phase", _phase)
		m.set_shader_parameter("combo", _combo)
		m.set_shader_parameter("fire", _fire)
		m.set_shader_parameter("hit", _hit)
