class_name Glide
extends RefCounted
## A number on its way to a goal that starts and stops softly, also when the
## goal changes halfway.

const CLOSE_ENOUGH := 0.001

var place := 0.0
var velocity := 0.0


func rest_at(new_place: float) -> void:
	place = new_place
	velocity = 0.0


func advance(delta: float, goal: float, top_speed: float, speeding_up: float, slowing_down: float) -> void:
	var way := goal - place
	var speed := minf(top_speed, sqrt(2.0 * slowing_down * absf(way)))
	velocity = move_toward(velocity, signf(way) * speed, speeding_up * delta)
	var step := velocity * delta
	if step * way >= 0.0 and absf(step) >= absf(way) - CLOSE_ENOUGH:
		rest_at(goal)
	else:
		place += step
