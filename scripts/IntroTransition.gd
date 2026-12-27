extends CanvasLayer
class_name IntroTransition

@export var fade_time := 0.7


# stay black until the first slow frames are done, then fade the arcade in
func _ready() -> void:
	$BlackBox.show()
	for i in 4:
		await get_tree().process_frame
	var tween := create_tween()
	tween.tween_property($BlackBox, "color:a", 0.0, fade_time)
	tween.tween_callback($BlackBox.hide)
