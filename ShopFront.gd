extends Node3D
class_name ShopFront

signal hat_clicked(index: int)
signal tier_clicked(index: int)

## Drawn over a hat that can't be bought yet.
@export var locked_look: Material
## Up from the counter: every mole, and the picked one.
@export var size := 3.7
@export var picked_size := 4.4
@export var picked_lift := 0.32
@export var sway := 0.6
@export_group("Bulbs")
@export var bulb_off := Color(0.12, 0.05, 0.1)
@export var bulb_owned := Color(1.0, 0.55, 0.05)
@export var bulb_picked := Color(1.0, 0.95, 0.6)

var _picked := 0
var _shown := {} # spot -> [hat, locked], so a hat is only rebuilt when it changes
var _time := 0.0

@onready var name_board: ShopBoard = $Boards/Name
@onready var description: ShopBoard = $Boards/Description
@onready var action: ShopBoard = $Boards/Action
@onready var coins: ShopBoard = $Boards/Coins
@onready var back: ShopBoard = $Boards/Back
@onready var tags: Array = $Tags.get_children()
@onready var _spots: Array = $Spots.get_children()
@onready var _rest: Array = _spots.map(func(s): return s.position)
@onready var _bulbs: Array = $Bulbs.get_children()


func _ready() -> void:
	for i in _spots.size():
		$HatAreas.get_child(i).input_event.connect(_on_area_input.bind(hat_clicked, i))
	for i in _bulbs.size():
		_bulbs[i].input_event.connect(_on_area_input.bind(tier_clicked, i))
		var glass := StandardMaterial3D.new()
		glass.emission_enabled = true
		_bulbs[i].get_node("Mesh").material_override = glass


func _on_area_input(_camera: Node, event: InputEvent, _at: Vector3, _normal: Vector3, _shape: int, clicked: Signal, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(index)


func Select(spot: int) -> void:
	_picked = spot


func Show(spot: int, hat: UnlockableContent, locked: bool) -> void:
	if _shown.get(spot) == [hat, locked]:
		return
	_shown[spot] = [hat, locked]
	var mount: Node3D = _spots[spot].get_node("HatMount")
	for old: Node in mount.get_children():
		old.queue_free()
	var node: Node3D = hat.ContentScene.instantiate()
	mount.add_child(node)
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if locked:
			part.material_override = locked_look
		# flames and such would give a locked hat away
		part.visible = not part.is_in_group("hat_play_only") and not (locked and part.is_in_group("hat_fx"))


# the post lights up as high as the player has got with this hat
func ShowTier(index: int, picked: bool, owned: bool) -> void:
	var bulb: MeshInstance3D = _bulbs[index].get_node("Mesh")
	var color := bulb_picked if picked else (bulb_owned if owned else bulb_off)
	bulb.material_override.albedo_color = color
	bulb.material_override.emission = color
	bulb.material_override.emission_energy_multiplier = 0.8 if picked or owned else 0.0
	bulb.scale = Vector3.ONE * (1.4 if picked else 1.0)


func _process(delta: float) -> void:
	_time += delta
	var ease_in := 1.0 - exp(-delta * 9.0)
	for i in _spots.size():
		var spot: Node3D = _spots[i]
		var on := i == _picked
		spot.position = spot.position.lerp(_rest[i] + Vector3(0, picked_lift if on else 0.0, 0), ease_in)
		spot.scale = spot.scale.lerp(Vector3.ONE * (picked_size if on else size), ease_in)
		spot.rotation.y = lerp_angle(spot.rotation.y, sin(_time * 1.6) * sway if on else 0.0, ease_in)
	$Spotlight.position.x = lerpf($Spotlight.position.x, _rest[_picked].x, ease_in)
