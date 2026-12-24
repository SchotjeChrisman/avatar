class_name GraphicsLoad
extends Node
## Prints how long the graphics card works on a frame, to judge what the fur
## costs on a real computer.

const SECONDS_BETWEEN_LINES := 2.0

var _seconds := 0.0
var _frames := 0
var _milliseconds := 0.0


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	_seconds += delta
	_frames += 1
	_milliseconds += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _seconds < SECONDS_BETWEEN_LINES:
		return
	print("graphics: %.1f ms a frame, %.0f frames a second" % [_milliseconds / _frames, _frames / _seconds])
	_seconds = 0.0
	_frames = 0
	_milliseconds = 0.0
