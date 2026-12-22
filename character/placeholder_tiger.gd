class_name PlaceholderTiger
extends Node3D
## Stand-in for the real tiger until the look proof replaces it.

const BROWN := Color("9a6a3c")
const CREAM := Color("efe6d2")
const ORANGE := Color("e0703a")
const DARK := Color("2b1d14")


func _ready() -> void:
	_add_ball(Vector3(0.0, 0.55, 0.0), Vector3(0.95, 1.2, 0.85), BROWN)
	_add_ball(Vector3(0.0, 0.72, 0.3), Vector3(0.55, 0.7, 0.45), CREAM)
	_add_ball(Vector3(0.0, 1.45, 0.1), Vector3(0.95, 0.85, 0.85), BROWN)
	_add_ball(Vector3(0.0, 1.32, 0.45), Vector3(0.5, 0.36, 0.35), CREAM)
	_add_ball(Vector3(0.0, 1.42, 0.62), Vector3(0.14, 0.1, 0.08), ORANGE)
	_add_ball(Vector3(0.75, 0.15, -0.1), Vector3(0.8, 0.22, 0.22), BROWN)
	for side: float in [-1.0, 1.0]:
		_add_ball(Vector3(side * 0.36, 1.85, 0.0), Vector3(0.3, 0.32, 0.16), BROWN)
		_add_ball(Vector3(side * 0.2, 1.55, 0.46), Vector3(0.12, 0.15, 0.1), DARK)
		_add_ball(Vector3(side * 0.25, 0.35, 0.4), Vector3(0.28, 0.75, 0.3), BROWN)


func _add_ball(center: Vector3, size: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = material
	ball.position = center
	ball.scale = size
	add_child(ball)
