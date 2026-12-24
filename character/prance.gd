class_name Prance
extends RefCounted
## The way between its place on the desktop and beyond the edge of the screen:
## it gets up, trots off, and later trots back and sits down. Distances are in
## metres of the model, to the right of its place.

enum Stage { AWAY, COMING, HERE, LEAVING }

## A long way goes faster, up to a point.
const CALM_SPEED := 1.0
const HIGHEST_SPEED := 1.7
const SECONDS_FOR_THE_WAY := 3.0
const SPEEDING_UP := 1.6
const SLOWING_DOWN := 1.0
## As good as at once: it is out of sight before it has to stop.
const NO_NEED_TO_SLOW_DOWN := 1000.0
## Getting up and sitting down, as parts of the whole in a second.
const RISING_SPEED := 1.6
const RISING_SPEEDS_UP := 5.0
const RISING_SLOWS_DOWN := 4.0
## In radians.
const TURNING_SPEED := 1.5
const TURNING_SPEEDS_UP := 4.0
const TURNING_SLOWS_DOWN := 3.0
## It sets off, and sits down, before it is quite done getting up or turning.
const STANDS_WELL_ENOUGH := 0.7
## Lower, its tail would sweep out of the window.
const HIGH_ENOUGH_TO_TURN := 0.25
const FACES_WELL_ENOUGH := deg_to_rad(12.0)
## So close to its place it starts to turn to the viewer.
const LAST_STEPS := 0.3
## The desktop may need a moment before the window is where it was sent, and
## before an empty window is on screen.
const WINDOW_SECONDS := 0.2
## Not quite sideways, so its face stays in view.
const HEADING := deg_to_rad(56.0)
const STRIDES_PER_SECOND := 1.6
## Its rhythm changes by so much in a second.
const RHYTHM_CHANGES := 1.0
## How far the paws go for a turn of one radian, and for getting up.
const METRES_PER_RADIAN := 0.5
const METRES_TO_GET_UP := 0.5
## From this speed over the ground it lifts its paws all the way.
const LIFTS_PAWS_FROM := 0.6
const LIFTING_SPEED := 3.0
const LIFTING_SPEEDS_UP := 14.0
const LIFTING_SLOWS_DOWN := 10.0
## It walks behind its place, where a step looks smaller.
const FARTHER_AWAY := 1.18
const TAIL_HELD_HIGH := 1.7
## Ears and tail flap up and down with every skip, a little after the body.
const EARS_FLAP := 0.3
const TAIL_FLAPS := 0.5
const FLAPS_LATER := 0.9
const LONGEST_TICK := 1.0 / 60.0

## How far it is from its place now.
var shift: float:
	get:
		return _way.place

var _way := Glide.new()
## From 0 to 1.
var _standing := Glide.new()
var _heading := Glide.new()
var _stage := Stage.AWAY
var _seconds_away := INF
var _seconds_to_wait := 0.0
var _cruising_speed := CALM_SPEED
var _strides_per_second := STRIDES_PER_SECOND
## How high it lifts its paws, from 0 to 1.
var _step_size := Glide.new()
var _stride_phase := 0.0


func is_here() -> bool:
	return _stage == Stage.HERE


func is_away() -> bool:
	return _stage == Stage.AWAY


func is_in_view() -> bool:
	return not is_away() and _seconds_to_wait <= 0.0


## Without a trot, for a character that has to hold still.
func skip(should_be_here: bool) -> void:
	_stage = Stage.HERE if should_be_here else Stage.AWAY


func advance(delta: float, should_be_here: bool, way_out: float) -> void:
	if should_be_here and _stage in [Stage.AWAY, Stage.LEAVING]:
		_set_off(Stage.COMING, way_out)
	elif not should_be_here and _stage in [Stage.HERE, Stage.COMING]:
		_set_off(Stage.LEAVING, way_out)
	var ticks := maxi(ceili(delta / LONGEST_TICK), 1)
	for tick in ticks:
		_tick(delta / ticks, way_out)


func add_to(pose: Pose) -> void:
	if is_here():
		return
	var standing := clampf(_standing.place, 0.0, 1.0)
	for channel: Pose.Channel in [
		Pose.Channel.CURL_UP, Pose.Channel.ARM_LEFT_RAISE, Pose.Channel.ARM_RIGHT_RAISE, Pose.Channel.LEAN,
		Pose.Channel.PAWS_UP, Pose.Channel.PAWS_APART, Pose.Channel.FOOT_LEFT_UP, Pose.Channel.FOOT_RIGHT_UP,
		Pose.Channel.HEAD_YAW, Pose.Channel.HEAD_PITCH, Pose.Channel.HEAD_ROLL, Pose.Channel.HOP, Pose.Channel.TAIL_SWING,
	]:
		pose.values[channel] *= 1.0 - standing
	var heading := _heading.place
	pose.add(Pose.Channel.STANDING, standing)
	pose.add(Pose.Channel.HEADING, heading)
	pose.add(Pose.Channel.STRIDE, _stride_phase)
	var step_size := clampf(_step_size.place, 0.0, 1.0) * standing
	pose.add(Pose.Channel.STEP_SIZE, step_size)
	pose.add(Pose.Channel.WAY, _way.place * FARTHER_AWAY)
	pose.add(Pose.Channel.TRAVEL, _way.velocity * FARTHER_AWAY / _strides_per_second)
	pose.add(Pose.Channel.TURNING, _heading.velocity / _strides_per_second)
	pose.add(Pose.Channel.RISING, _standing.velocity / _strides_per_second)
	# It glances at the viewer.
	pose.add(Pose.Channel.HEAD_YAW, -0.35 * heading * standing)
	pose.add(Pose.Channel.TAIL_LIFT, TAIL_HELD_HIGH * standing)
	var flap := step_size * sin(_stride_phase - FLAPS_LATER)
	pose.add(Pose.Channel.TAIL_LIFT, TAIL_FLAPS * flap)
	pose.add(Pose.Channel.EAR_LEFT_BACK, EARS_FLAP * (step_size + flap))
	pose.add(Pose.Channel.EAR_RIGHT_BACK, EARS_FLAP * (step_size + flap))
	pose.add(Pose.Channel.SMILE, 0.8 * standing)
	pose.add(Pose.Channel.CHEEKS_UP, 0.6 * standing)
	pose.add(Pose.Channel.MOUTH_OPEN, 0.35 * standing)
	pose.limit_weights()


func _set_off(stage: Stage, way_out: float) -> void:
	var comes_from_away := _stage == Stage.AWAY
	_stage = stage
	if comes_from_away:
		_way.rest_at(way_out)
		_seconds_to_wait = WINDOW_SECONDS
	_cruising_speed = clampf(absf(_goal(way_out) - shift) / SECONDS_FOR_THE_WAY, CALM_SPEED, HIGHEST_SPEED)
	if comes_from_away:
		# It has been trotting for a while before it comes into view.
		_standing.rest_at(1.0)
		_heading.rest_at(-signf(way_out) * HEADING)
		_way.velocity = -signf(way_out) * _cruising_speed
		_strides_per_second = _rhythm()
		_step_size.rest_at(1.0)


func _goal(way_out: float) -> float:
	return way_out if _stage == Stage.LEAVING else 0.0


func _tick(delta: float, way_out: float) -> void:
	if is_here():
		return
	if is_away():
		_seconds_away += delta
		if _seconds_away >= WINDOW_SECONDS:
			_way.rest_at(0.0)
		return
	if _seconds_to_wait > 0.0:
		_seconds_to_wait -= delta
		return
	_go(delta, _goal(way_out))
	_turn_and_stand(delta, _goal(way_out) - shift)
	_step(delta)
	if shift != _goal(way_out):
		return
	if _stage == Stage.LEAVING:
		_stage = Stage.AWAY
		_seconds_away = 0.0
	elif _standing.place == 0.0 and _heading.place == 0.0:
		_stage = Stage.HERE


func _go(delta: float, goal: float) -> void:
	var speed := _cruising_speed if _standing.place >= STANDS_WELL_ENOUGH else 0.0
	var slowing_down := SLOWING_DOWN if _stage == Stage.COMING else NO_NEED_TO_SLOW_DOWN
	_way.advance(delta, goal, speed, SPEEDING_UP, slowing_down)


func _turn_and_stand(delta: float, way: float) -> void:
	var is_nearly_there := _stage == Stage.COMING and absf(way) < LAST_STEPS
	if _standing.place >= HIGH_ENOUGH_TO_TURN:
		var heading := 0.0 if is_nearly_there else signf(way) * HEADING
		_heading.advance(delta, heading, TURNING_SPEED, TURNING_SPEEDS_UP, TURNING_SLOWS_DOWN)
	var sits_down := way == 0.0 and _stage == Stage.COMING and absf(_heading.place) < FACES_WELL_ENOUGH
	_standing.advance(delta, 0.0 if sits_down else 1.0, RISING_SPEED, RISING_SPEEDS_UP, RISING_SLOWS_DOWN)


func _step(delta: float) -> void:
	var ground_speed := (
		absf(_way.velocity) * FARTHER_AWAY
		+ absf(_heading.velocity) * METRES_PER_RADIAN
		+ absf(_standing.velocity) * METRES_TO_GET_UP
	)
	_step_size.advance(
		delta, minf(ground_speed / LIFTS_PAWS_FROM, 1.0), LIFTING_SPEED, LIFTING_SPEEDS_UP, LIFTING_SLOWS_DOWN
	)
	_strides_per_second = move_toward(_strides_per_second, _rhythm(), RHYTHM_CHANGES * delta)
	_stride_phase = fmod(_stride_phase + TAU * _strides_per_second * delta, TAU)


## In a hurry its steps are both longer and quicker.
func _rhythm() -> float:
	return STRIDES_PER_SECOND * sqrt(_cruising_speed / CALM_SPEED)
