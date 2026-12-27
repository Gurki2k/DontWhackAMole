extends Control
class_name MainMenu

signal chosen(item: String)

@export var mole: Mole
## Seconds without input before the high scores show.
@export var attract_delay := 15.0

var _idle := 0.0
var _paused := false
var _selected: Button

@onready var _items: Array = $Items.get_children()


func _ready() -> void:
	for b: Button in _items:
		b.focus_entered.connect(_on_item_focused.bind(b))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(_on_item_pressed.bind(b))
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func SetPaused(paused: bool) -> void:
	_paused = paused
	($Items/Play as Button).text = "CONTINUE" if paused else "PLAY"
	($PressStart as Label).text = "PAUSED" if paused else "PRESS START"


# keep the top row up to date and count towards the high scores
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	$TopRow/Player/Value.text = LoggedInUser.Username
	$TopRow/HighScore/Value.text = "%06d" % mole.HighScore
	$TopRow/Coins/Value.text = str(LoggedInUser.AccountCurrency) if LoggedInUser.LoggedIn else "-"
	_idle += delta
	if _idle >= attract_delay and not _paused:
		_idle = 0.0
		chosen.emit("Attract")


func _input(event: InputEvent) -> void:
	_idle = 0.0
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("top_hole", true):
		_step(-1)
	elif event.is_action_pressed("bottom_hole", true):
		_step(1)


func _step(direction: int) -> void:
	var i := _items.find(_selected) + direction
	(_items[wrapi(i, 0, _items.size())] as Button).grab_focus()
	get_viewport().set_input_as_handled()


# selected item swells and tips, the arrow jumps to it
func _on_item_focused(b: Button) -> void:
	if b == _selected:
		return
	if _selected:
		_pop(_selected, Vector2.ONE, 0.0)
		$MoveSound.play()
	_selected = b
	_pop(b, Vector2(1.08, 1.08), -0.025)
	var y := ($Items as Control).position.y + b.position.y + b.size.y * 0.5
	create_tween().tween_property($Arrow, "position:y", y, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop(b: Button, to: Vector2, angle: float) -> void:
	b.pivot_offset = b.size * 0.5
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "scale", to, 0.15)
	t.tween_property(b, "rotation", angle, 0.15)


func _on_item_pressed(b: Button) -> void:
	if b.name == "Play":
		$CoinSound.play()
	else:
		$SelectSound.play()
	b.scale = Vector2(1.12, 0.85)
	_pop(b, Vector2(1.08, 1.08), -0.025)
	chosen.emit(String(b.name))


func _on_visibility_changed() -> void:
	_idle = 0.0
	if is_visible_in_tree():
		(_selected if _selected else _items[0] as Button).grab_focus.call_deferred()
