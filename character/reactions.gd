class_name Reactions
extends RefCounted
## How the character responds to its person: the cursor coming near, a poke, a
## stroke, and the computer being left alone.

enum Wakefulness { AWAKE, DROWSY, ASLEEP }

## Distances are in logical pixels from the middle of the body.
const NEAR := 260.0
const SECONDS_BETWEEN_GREETINGS := 20.0
const PATIENCE_POKES := 5
const PATIENCE_SECONDS := 3.0
const GRUMPY_SECONDS := 4.0
## How long it is stroked before it closes its eyes, and how long a pause may be.
const SECONDS_TO_ENJOY := 1.0
const LONGEST_PAUSE := 1.5
## Going back and forth is what makes it a stroke and not a cursor passing by.
const FEWEST_TURNS := 2
## Less than this is a hand that is not quite steady.
const SHORTEST_WAY_BACK := 25.0
const DROWSY_SECONDS := 12.0

var _life: Life
var _wakefulness := Wakefulness.AWAKE
var _is_near := false
var _seconds_since_greeting := INF
var _recent_pokes: Array[float] = []
var _grumpy_seconds := 0.0
var _stroked_seconds := 0.0
var _seconds_since_stroke := INF
var _turns := 0
var _stroke_place := Vector2.ZERO
var _last_turn := Vector2.ZERO
var _farthest_since_turn := Vector2.ZERO
var _drowsy_seconds := 0.0


func _init(life: Life) -> void:
	_life = life


## The mood these reactions ask for, or an empty name to keep its own.
func mood() -> StringName:
	if _wakefulness == Wakefulness.ASLEEP:
		return Mood.ASLEEP
	if _grumpy_seconds > 0.0:
		return &"grumpy"
	if _stroked_seconds >= SECONDS_TO_ENJOY and _turns >= FEWEST_TURNS:
		return &"cozy"
	if _wakefulness == Wakefulness.DROWSY:
		return &"sleepy"
	return &""


func advance(delta: float, distance_to_cursor: float, is_left_alone: bool) -> void:
	_grumpy_seconds = maxf(_grumpy_seconds - delta, 0.0)
	_feel_stroke(delta)
	_forget_pokes(delta)
	if is_left_alone:
		_fall_asleep(delta)
		return
	_wake_up()
	_notice_cursor(delta, distance_to_cursor)


## The person clicked a spot, one of Gesture.when_poked.
func poke(spot: StringName) -> void:
	_recent_pokes.append(0.0)
	if _recent_pokes.size() >= PATIENCE_POKES:
		_recent_pokes.clear()
		_grumpy_seconds = GRUMPY_SECONDS
		_life.play(Gesture.all[&"huff"])
	elif _grumpy_seconds == 0.0:
		_life.play(Gesture.when_poked[spot])


## The cursor moved by so many pixels over the character.
func stroke(movement: Vector2) -> void:
	_seconds_since_stroke = 0.0
	_stroke_place += movement
	if _stroke_place.distance_to(_last_turn) > _farthest_since_turn.distance_to(_last_turn):
		_farthest_since_turn = _stroke_place
	elif _stroke_place.distance_to(_farthest_since_turn) >= SHORTEST_WAY_BACK:
		_turns += 1
		_last_turn = _farthest_since_turn
		_farthest_since_turn = _stroke_place


func _feel_stroke(delta: float) -> void:
	_seconds_since_stroke += delta
	if _seconds_since_stroke <= LONGEST_PAUSE:
		_stroked_seconds += delta
		return
	_stroked_seconds = 0.0
	_turns = 0
	_last_turn = _stroke_place
	_farthest_since_turn = _stroke_place


func _forget_pokes(delta: float) -> void:
	for index in _recent_pokes.size():
		_recent_pokes[index] += delta
	while not _recent_pokes.is_empty() and _recent_pokes[0] > PATIENCE_SECONDS:
		_recent_pokes.remove_at(0)


func _notice_cursor(delta: float, distance: float) -> void:
	_seconds_since_greeting += delta
	var was_near := _is_near
	_is_near = distance < NEAR
	if not _is_near or was_near or _seconds_since_greeting < SECONDS_BETWEEN_GREETINGS:
		return
	_seconds_since_greeting = 0.0
	if not _life.is_playing():
		_life.play(Gesture.all[&"perk-up"])
		print_verbose("noticed the cursor")


func _fall_asleep(delta: float) -> void:
	if _wakefulness == Wakefulness.AWAKE:
		_wakefulness = Wakefulness.DROWSY
		_drowsy_seconds = 0.0
		_life.play(Gesture.all[&"yawn"])
	_drowsy_seconds += delta
	if _drowsy_seconds >= DROWSY_SECONDS:
		_wakefulness = Wakefulness.ASLEEP


func _wake_up() -> void:
	if _wakefulness == Wakefulness.ASLEEP:
		_life.play(Gesture.all[&"stretch"])
	elif _wakefulness == Wakefulness.DROWSY:
		_life.play(Gesture.all[&"perk-up"])
	_wakefulness = Wakefulness.AWAKE
