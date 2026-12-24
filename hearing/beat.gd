class_name Beat
extends RefCounted
## Finds the beat in how loud music is from moment to moment.

const MOMENTS_PER_SECOND := 100
## A beat outside these is counted at half or double speed, like people do.
const SHORTEST_BEAT := 40
const LONGEST_BEAT := 100
## So many moments are remembered to find the beat in.
const MEMORY := 600
const MOMENTS_BETWEEN_LOOKS := 50
const MOMENTS_BEFORE_FIRST_LOOK := 300
## The beat that people hear most easily, in moments, and how much they prefer it.
const EASIEST_BEAT := 55.0
const PREFERENCE := 0.7
## Below the first, what repeats is chance; at the second it is unmistakable.
const WEAKEST := 0.15
const CLEAREST := 0.42
## So quickly it believes a look that says otherwise.
const BELIEVES := 0.4
const LOUDNESS_THAT_COUNTS := 0.001
## How much of a difference with the music is made up for at every look.
const CATCHES_UP := 0.35
## Farther off than this part of a beat, it joins in anew.
const JOINS_ANEW_FROM := 0.25

## How clear the beat is, from 0 to 1.
var clearness := 0.0
## In seconds.
var length := 0.5
## Counts the beats; a whole number is the beat itself.
var count := 0.0

var _attacks := PackedFloat32Array()
var _next := 0
var _heard := 0
var _loudness_before := Vector2.ZERO
var _moments_to_look := MOMENTS_BEFORE_FIRST_LOOK


func _init() -> void:
	_attacks.resize(MEMORY)


## The next moment of the music: how loud it is, and how loud its bass is.
func hear(loudness: float, bass: float) -> void:
	var now := Vector2(log(LOUDNESS_THAT_COUNTS + loudness), log(LOUDNESS_THAT_COUNTS + bass))
	var rise := now - _loudness_before
	_loudness_before = now
	_attacks[_next] = maxf(rise.y, 0.0) + 0.5 * maxf(rise.x, 0.0)
	_next = (_next + 1) % MEMORY
	_heard = mini(_heard + 1, MEMORY)
	_moments_to_look -= 1
	if _moments_to_look <= 0:
		_moments_to_look = MOMENTS_BETWEEN_LOOKS
		_look_for_beat()


func advance(delta: float) -> void:
	count += delta / length


func forget() -> void:
	_heard = 0
	_moments_to_look = MOMENTS_BEFORE_FIRST_LOOK
	clearness = 0.0


func _look_for_beat() -> void:
	var attacks := _latest_first()
	var power := 0.0
	for attack in attacks:
		power += attack * attack
	if power <= 0.0:
		clearness = 0.0
		return
	var likeness := PackedFloat32Array()
	for shift in range(SHORTEST_BEAT - 1, LONGEST_BEAT + 2):
		likeness.append(_likeness(attacks, shift) / power)
	var best := 1
	var best_score := -INF
	for index in range(1, likeness.size() - 1):
		var octaves := log((index + SHORTEST_BEAT - 1) / EASIEST_BEAT) / log(2.0)
		var score := likeness[index] * exp(-0.5 * (octaves / PREFERENCE) ** 2)
		if score > best_score:
			best_score = score
			best = index
	clearness = lerpf(clearness, smoothstep(WEAKEST, CLEAREST, likeness[best]), BELIEVES)
	if likeness[best] <= WEAKEST:
		return
	var moments := best + SHORTEST_BEAT - 1 + _top_between(likeness[best - 1], likeness[best], likeness[best + 1])
	length = moments / MOMENTS_PER_SECOND
	_follow(_since_last_beat(attacks, moments) / moments)


## The newest moment comes first, and what is always there is left out.
func _latest_first() -> PackedFloat32Array:
	var attacks := PackedFloat32Array()
	var average := 0.0
	for age in _heard:
		attacks.append(_attacks[posmod(_next - 1 - age, MEMORY)])
		average += attacks[age] / _heard
	for age in _heard:
		attacks[age] -= average
	return attacks


## How much the music is like itself so many moments earlier. An attack is
## rarely on the exact moment, so its neighbours count too.
func _likeness(attacks: PackedFloat32Array, shift: int) -> float:
	var sum := 0.0
	for age in range(1, attacks.size() - shift - 1):
		var attack := attacks[age]
		if attack > 0.0:
			sum += attack * (attacks[age + shift] + 0.5 * (attacks[age + shift - 1] + attacks[age + shift + 1]))
	# A longer shift leaves fewer moments to compare.
	return sum * attacks.size() / (attacks.size() - shift)


## Where the top of a curve through three points is, from the middle one.
func _top_between(before: float, middle: float, after: float) -> float:
	var bend := before - 2.0 * middle + after
	return clampf(0.5 * (before - after) / bend, -0.5, 0.5) if bend < 0.0 else 0.0


## Tries every moment in the last beat and takes the one with the most attacks
## a whole number of beats earlier.
func _since_last_beat(attacks: PackedFloat32Array, moments: float) -> float:
	var best := 0
	var best_sum := -INF
	for since in floori(moments):
		var sum := 0.0
		var age := float(since)
		while age < attacks.size() - 1:
			sum += attacks[roundi(age)] * (1.0 - 0.5 * age / MEMORY)
			age += moments
		if sum > best_sum:
			best_sum = sum
			best = since
	return best


func _follow(part_of_beat: float) -> void:
	var difference := wrapf(part_of_beat - count, -0.5, 0.5)
	count += difference if absf(difference) > JOINS_ANEW_FROM else CATCHES_UP * difference
