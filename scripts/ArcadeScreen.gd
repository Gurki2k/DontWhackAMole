extends MeshInstance3D
class_name ArcadeScreen

## The menu viewport shown on this screen.
@export var screen: SubViewport
## Ignores presses this long after a page change (double clicks).
@export var page_change_guard := 0.3

var _on := true
var _pressed := false
var _ignoreUntil := 0
var _powerTween: Tween
var _staticTween: Tween

@onready var _mat: ShaderMaterial = material_override


func _ready() -> void:
	_mat.set_shader_parameter("screen_tex", screen.get_texture())
	_mat.set_shader_parameter("screen_size", Vector2(screen.size))


# off = ignores input and freezes on its last picture
func SetOn(on: bool) -> void:
	_on = on
	_pressed = false
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func PowerOn(delay := 0.0) -> void:
	if _powerTween:
		_powerTween.kill()
	_setParam(0.0, "power")
	_powerTween = create_tween()
	_powerTween.tween_interval(delay)
	_powerTween.tween_callback($PowerOn.play)
	_powerTween.tween_method(_setParam.bind("power"), 0.0, 1.0, 0.7)


# burst of static and a jump of the picture when the page changes
func ChangeChannel() -> void:
	_ignoreUntil = Time.get_ticks_msec() + int(page_change_guard * 1000)
	if _staticTween:
		_staticTween.kill()
	_staticTween = create_tween().set_parallel()
	_staticTween.tween_method(_setParam.bind("static_amt"), 0.75, 0.0, 0.22)
	_staticTween.tween_method(_setParam.bind("roll"), 0.12, 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _setParam(value: float, param: String) -> void:
	_mat.set_shader_parameter(param, value)


# pass input on to the menu, as if it was a normal window
func _unhandled_input(event: InputEvent) -> void:
	if not _on or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	if event.is_pressed() and Time.get_ticks_msec() < _ignoreUntil:
		return
	if event is InputEventMouse:
		var uv := _pointerUV(event.position)
		var inside := Rect2(0, 0, 1, 1).has_point(uv)
		if event is InputEventMouseButton:
			if event.pressed and not inside:
				return
			_pressed = event.pressed
		elif not inside and not _pressed:
			uv = Vector2(-1, -1)
		event = event.duplicate()
		event.position = uv * Vector2(screen.size)
		event.global_position = event.position
	screen.push_input(event, true)
	if screen.is_input_handled():
		get_viewport().set_input_as_handled()


# where the pointer hits the curved glass, 0..1
func _pointerUV(at: Vector2) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), global_position)
	var hit: Variant = plane.intersects_ray(cam.project_ray_origin(at), cam.project_ray_normal(at))
	if hit == null:
		return Vector2(-1, -1)
	var local := to_local(hit)
	var quad := (mesh as QuadMesh).size
	var c := Vector2(local.x / quad.x, -local.y / quad.y) * 2.0
	var curve: float = _mat.get_shader_parameter("curvature")
	c *= Vector2(1.0 + c.y * c.y * curve, 1.0 + c.x * c.x * curve)
	return c * 0.5 + Vector2(0.5, 0.5)
