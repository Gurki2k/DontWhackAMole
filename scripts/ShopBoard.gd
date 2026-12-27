@tool
extends Area3D
class_name ShopBoard

signal pressed

@export var size := Vector2(2, 0.6): set = _setSize
@export var text := "": set = _setText
@export var text_height := 0.3: set = _setTextHeight
@export var text_color := Color(0.16, 0.07, 0.0): set = _setTextColor
## Only clickable boards react to the pointer.
@export var clickable := false

var disabled := false: set = _setDisabled


func _ready() -> void:
	_build()


func _setSize(v: Vector2) -> void:
	size = v
	_build()


func _setText(v: String) -> void:
	if v != text:
		text = v
		_build()


func _setTextHeight(v: float) -> void:
	text_height = v
	_build()


func _setTextColor(v: Color) -> void:
	text_color = v
	_build()


func _setDisabled(v: bool) -> void:
	if v != disabled:
		disabled = v
		_build()


# the plank model is 6.46 x 1.975, lying flat
func _build() -> void:
	if not is_node_ready():
		return
	$Plank.transform.basis = Basis(Vector3(size.x / 6.46, 0, 0), Vector3(0, 0, 0.3), Vector3(0, -size.y / 1.975, 0))
	($Shape.shape as BoxShape3D).size = Vector3(size.x, size.y, 0.2)
	var mesh := $Text.mesh as TextMesh
	mesh.text = text
	mesh.pixel_size = text_height / mesh.font_size
	# long text shrinks to fit
	var wide := mesh.get_aabb().size.x
	if wide > size.x * 0.86:
		mesh.pixel_size *= size.x * 0.86 / wide
	(mesh.material as StandardMaterial3D).albedo_color = Color(0.16, 0.07, 0.0, 0.7) if disabled else text_color


func _on_input_event(_camera: Node, event: InputEvent, _at: Vector3, _normal: Vector3, _shape: int) -> void:
	if clickable and not disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _on_mouse_entered() -> void:
	if clickable and not disabled:
		create_tween().tween_property(self, "scale", Vector3.ONE * 1.05, 0.08)


func _on_mouse_exited() -> void:
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.08)
