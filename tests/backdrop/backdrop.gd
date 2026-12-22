extends ColorRect
## Another app, placed under the avatar to see which clicks reach it.


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		print("backdrop clicked")
