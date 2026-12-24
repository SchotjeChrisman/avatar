class_name Life
extends RefCounted
## Decides from moment to moment how the character holds itself: breathing,
## blinking, small idle movements, its mood, a gesture and where it looks.

const BREATHS_PER_SECOND := 0.25
const ASLEEP_BREATHS_PER_SECOND := 0.14
const BLINK_CLOSE_SECONDS := 0.07
const BLINK_OPEN_SECONDS := 0.16
const SECOND_BLINK_CHANCE := 0.15
const LONGEST_TALK := 6.0
const WIDEST_TALK := 0.7
const EAR_FLICK_SECONDS := 0.16
const HEAD_FOLLOW_SPEED := 4.0
const FARTHEST_GAZE := Vector2(0.75, 0.5)
## Faster than this needs the full frame rate. People look to a face, so there
## even a slow turn has to be smooth; breathing and tail swishing stay under it.
const LIVELY_SPEED := 0.9
const LIVELY_FACE_SPEED := 0.12
const FACE_CHANNELS: Array[Pose.Channel] = [
	Pose.Channel.HEAD_YAW, Pose.Channel.HEAD_PITCH, Pose.Channel.HEAD_ROLL,
]
const IDLE_GESTURES: Array[StringName] = [&"tilt-head", &"settle", &"look-around"]
## The chest rises a little with every breath.
const BREATH_STRETCH := 0.012

var mood := Mood.CALM
## Then it does not fidget or look away of its own accord.
var is_absorbed := false
var groove := Groove.new()

var _random := RandomNumberGenerator.new()
var _springs := Springs.new()
var _age := 0.0
var _breath_phase := 0.0
var _tail_phase := 0.0
var _blink_age := INF
var _next_blink := 1.5
var _ear_flick_age := INF
var _flicks_left_ear := false
var _next_ear_flick := 4.0
var _gesture: Gesture
var _gesture_age := 0.0
var _is_idle_gesture := false
var _next_idle_gesture := 12.0
var _idle_gesture_count := 0
var _seconds_to_talk := 0.0
var _voice_opening := 0.0
var _gaze := Vector2.ZERO
var _head_gaze := Vector2.ZERO


func _init(random_seed: int) -> void:
	_random.seed = random_seed


## Starts a gesture, blending out of the one that is playing.
func play(gesture: Gesture) -> void:
	_gesture = gesture
	_gesture_age = 0.0
	_is_idle_gesture = false


## Whether a gesture is playing that was asked for.
func is_playing() -> bool:
	return _gesture != null and not _is_idle_gesture


## Moves its mouth as if it says something.
func talk(seconds: float) -> void:
	_seconds_to_talk = clampf(seconds, 0.6, LONGEST_TALK)


## Moves its mouth with a real voice, from 0 for closed to 1, for one frame.
func speak(opening: float) -> void:
	_seconds_to_talk = 0.0
	_voice_opening = opening


## Turns the head, by angles to the right and up from straight ahead.
func look(angles: Vector2) -> void:
	_gaze = angles.clamp(-FARTHEST_GAZE, FARTHEST_GAZE)


func is_lively() -> bool:
	if _gesture != null or (_blink_age < INF and mood != Mood.ASLEEP):
		return true
	for channel: Pose.Channel in Pose.Channel.values():
		if _springs.speed_of(channel) > (LIVELY_FACE_SPEED if channel in FACE_CHANNELS else LIVELY_SPEED):
			return true
	return false


## Lets delta seconds pass and returns the pose to show.
func advance(delta: float) -> Pose:
	_age += delta
	var feeling := Mood.all[mood]
	var target := Pose.new()
	for channel in feeling.pose:
		target.add(channel, feeling.pose[channel])
	_breathe(target, delta)
	_fidget(target, feeling.energy, delta)
	if mood != Mood.ASLEEP:
		_follow_gaze(target, delta)
		_play_idle_gesture()
	_continue_gesture(target, delta)
	_talk(target, delta)
	_flick_ears(target, delta)
	var pose := _springs.follow(target, delta)
	groove.add_to(pose)
	_blink(pose, delta)
	pose.limit_weights()
	return pose


func _breathe(target: Pose, delta: float) -> void:
	var speed := ASLEEP_BREATHS_PER_SECOND if mood == Mood.ASLEEP else BREATHS_PER_SECOND
	_breath_phase = fmod(_breath_phase + delta * speed, 1.0)
	var breath := 0.5 - 0.5 * cos(_breath_phase * TAU)
	target.add(Pose.Channel.BREATH, breath)
	target.add(Pose.Channel.SQUASH, -BREATH_STRETCH * breath)


func _fidget(target: Pose, energy: float, delta: float) -> void:
	_tail_phase = fmod(_tail_phase + delta * (0.12 + 0.2 * energy), 1.0)
	target.add(Pose.Channel.TAIL_SWING, 0.22 * energy * sin(_tail_phase * TAU))
	# Two slow waves that do not line up, so the sway never visibly repeats.
	target.add(Pose.Channel.HEAD_ROLL, 0.035 * energy * (sin(_age * 0.43) + sin(_age * 0.71)))
	target.add(Pose.Channel.HEAD_YAW, 0.03 * energy * (sin(_age * 0.31) + sin(_age * 0.57)))


func _follow_gaze(target: Pose, delta: float) -> void:
	_head_gaze = _head_gaze.lerp(_gaze, 1.0 - exp(-HEAD_FOLLOW_SPEED * delta))
	target.add(Pose.Channel.HEAD_YAW, _head_gaze.x)
	target.add(Pose.Channel.HEAD_PITCH, _head_gaze.y)


## Now and then it moves of its own accord, so it never looks like a picture.
func _play_idle_gesture() -> void:
	if is_absorbed or _age < _next_idle_gesture:
		return
	_next_idle_gesture = _age + _random.randf_range(12.0, 30.0)
	if _gesture == null:
		play(Gesture.all[IDLE_GESTURES[_idle_gesture_count % IDLE_GESTURES.size()]])
		_idle_gesture_count += 1
		_is_idle_gesture = true


func _continue_gesture(target: Pose, delta: float) -> void:
	if _gesture == null:
		return
	_gesture_age += delta
	if _gesture_age >= _gesture.duration:
		_gesture = null
		return
	_gesture.add_to(target, _gesture_age)


func _talk(target: Pose, delta: float) -> void:
	target.add(Pose.Channel.MOUTH_OPEN, WIDEST_TALK * _voice_opening)
	_voice_opening = 0.0
	if _seconds_to_talk <= 0.0:
		return
	_seconds_to_talk -= delta
	# Two rhythms together sound out syllables of different lengths.
	var opening := 0.5 + 0.3 * sin(_age * 25.0) + 0.2 * sin(_age * 11.0)
	target.add(Pose.Channel.MOUTH_OPEN, WIDEST_TALK * opening)


func _flick_ears(target: Pose, delta: float) -> void:
	_ear_flick_age += delta
	if _age >= _next_ear_flick:
		_ear_flick_age = 0.0
		_flicks_left_ear = _random.randf() < 0.5
		_next_ear_flick = _age + _random.randf_range(4.0, 12.0)
	if _ear_flick_age < EAR_FLICK_SECONDS:
		target.add(Pose.Channel.EAR_LEFT_BACK if _flicks_left_ear else Pose.Channel.EAR_RIGHT_BACK, 0.5)


## Blinks are added after the springs, which would make them too slow.
func _blink(pose: Pose, delta: float) -> void:
	_blink_age += delta
	if _age >= _next_blink:
		_blink_age = 0.0
		var blinks_again := _random.randf() < SECOND_BLINK_CHANCE
		_next_blink = _age + (0.3 if blinks_again else _random.randf_range(2.0, 6.5))
	if _blink_age >= BLINK_CLOSE_SECONDS + BLINK_OPEN_SECONDS:
		_blink_age = INF
		return
	var closed := smoothstep(0.0, BLINK_CLOSE_SECONDS, _blink_age)
	closed -= smoothstep(BLINK_CLOSE_SECONDS, BLINK_CLOSE_SECONDS + BLINK_OPEN_SECONDS, _blink_age)
	pose.raise_to(Pose.Channel.BLINK_LEFT, closed)
	pose.raise_to(Pose.Channel.BLINK_RIGHT, closed)
