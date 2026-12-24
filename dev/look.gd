extends Node3D
## Photographs the tiger: at the size it has on the desktop, from a few sides,
## and close up. The pictures land in build/look/, with a see-through background.

const FOLDER := "res://build/look/"
const EYES := Vector3(0.0, 1.5, 0.2)
const FACE := Vector3(0.0, 1.49, 0.2)
const PAWS := Vector3(0.0, 0.25, 0.4)
const MIDDLE := Vector3(0.1, 0.98, 0.0)
const SHOTS := {
	"front": [0.0, 5.6, MIDDLE],
	"three-quarter": [32.0, 5.6, MIDDLE],
	"side": [-80.0, 5.6, MIDDLE],
	"close": [18.0, 2.3, EYES],
	"face": [0.0, 2.9, FACE],
	"paws": [12.0, 3.0, PAWS],
}

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	($KeyLight as Node3D).look_at_from_position(Vector3(-2.0, 3.0, 3.0), Vector3.ZERO)
	($RimLight as Node3D).look_at_from_position(Vector3(2.0, 2.5, -3.0), Vector3.ZERO)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var wanted := OS.get_cmdline_user_args()
	for shot: String in wanted if wanted else PackedStringArray(SHOTS.keys()):
		var angle: float = SHOTS[shot][0]
		var distance: float = SHOTS[shot][1]
		var target: Vector3 = SHOTS[shot][2]
		_camera.look_at_from_position(target + Vector3(0.0, 0.04, 1.0).normalized().rotated(Vector3.UP, deg_to_rad(angle)) * distance, target)
		for frame in 2:
			await RenderingServer.frame_post_draw
		get_window().get_texture().get_image().save_png(FOLDER + shot + ".png")
		print("ok    ", shot)
	get_tree().quit()
