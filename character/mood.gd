class_name Mood
extends RefCounted
## How the character holds itself for as long as it feels a certain way.

const CALM := &"calm"
const ASLEEP := &"asleep"

static var all: Dictionary[StringName, Mood] = {
	CALM: Mood.new("At ease, the way it sits when nothing is going on.", 1.0, {
		Pose.Channel.SMILE: 0.2,
	}),
	&"happy": Mood.new("Smiling, tail swishing.", 1.6, {
		Pose.Channel.SMILE: 0.8, Pose.Channel.CHEEKS_UP: 0.6, Pose.Channel.SQUINT: 0.2,
		Pose.Channel.BROWS_UP: 0.2, Pose.Channel.TAIL_LIFT: 0.3,
	}),
	&"excited": Mood.new("Wide awake and beaming, hardly able to sit still.", 2.6, {
		Pose.Channel.SMILE: 1.0, Pose.Channel.MOUTH_OPEN: 0.45, Pose.Channel.CHEEKS_UP: 0.7,
		Pose.Channel.BROWS_UP: 0.8, Pose.Channel.TAIL_LIFT: 0.6, Pose.Channel.SQUASH: -0.03,
	}),
	&"proud": Mood.new("Chest out, chin up, for something that went well.", 1.2, {
		Pose.Channel.SMILE: 0.6, Pose.Channel.SQUINT: 0.45, Pose.Channel.CHEEKS_UP: 0.3,
		Pose.Channel.HEAD_PITCH: 0.16, Pose.Channel.SQUASH: -0.05, Pose.Channel.TAIL_LIFT: 0.4,
	}),
	&"curious": Mood.new("Head tilted, brows up, wants to know more.", 1.3, {
		Pose.Channel.BROWS_UP: 0.6, Pose.Channel.HEAD_ROLL: 0.24, Pose.Channel.LEAN: 0.05,
		Pose.Channel.SMILE: 0.15, Pose.Channel.TAIL_LIFT: 0.2,
	}),
	&"thinking": Mood.new("Looking up and away, working something out.", 0.7, {
		Pose.Channel.EYES_YAW: -0.3, Pose.Channel.EYES_PITCH: 0.28, Pose.Channel.HEAD_ROLL: -0.1,
		Pose.Channel.HEAD_PITCH: 0.08, Pose.Channel.BROWS_DOWN: 0.3, Pose.Channel.MOUTH_ROUND: 0.25,
		Pose.Channel.ARM_RIGHT_RAISE: 0.7,
	}),
	&"worried": Mood.new("Ears back, brows drawn, something may be wrong.", 0.8, {
		Pose.Channel.BROWS_SAD: 0.8, Pose.Channel.FROWN: 0.4, Pose.Channel.EAR_LEFT_BACK: 0.55,
		Pose.Channel.EAR_RIGHT_BACK: 0.55, Pose.Channel.SQUASH: 0.04, Pose.Channel.HEAD_PITCH: -0.05,
	}),
	&"sad": Mood.new("Head down, ears drooping, for bad news.", 0.4, {
		Pose.Channel.BROWS_SAD: 1.0, Pose.Channel.FROWN: 0.8, Pose.Channel.EAR_LEFT_BACK: 0.85,
		Pose.Channel.EAR_RIGHT_BACK: 0.85, Pose.Channel.SQUASH: 0.08, Pose.Channel.HEAD_PITCH: -0.22,
		Pose.Channel.EYES_PITCH: -0.12, Pose.Channel.SQUINT: 0.2, Pose.Channel.TAIL_LIFT: -0.3,
	}),
	&"grumpy": Mood.new("Brows down, nose wrinkled, not amused.", 1.4, {
		Pose.Channel.BROWS_DOWN: 1.0, Pose.Channel.FROWN: 0.6, Pose.Channel.NOSE_WRINKLE: 0.6,
		Pose.Channel.SQUINT: 0.35, Pose.Channel.EAR_LEFT_BACK: 0.4, Pose.Channel.EAR_RIGHT_BACK: 0.4,
		Pose.Channel.HEAD_PITCH: -0.08,
	}),
	&"surprised": Mood.new("Eyes wide, mouth round, did not see that coming.", 0.6, {
		Pose.Channel.BROWS_UP: 1.0, Pose.Channel.MOUTH_ROUND: 0.8, Pose.Channel.MOUTH_OPEN: 0.4,
		Pose.Channel.SQUASH: -0.06, Pose.Channel.TAIL_LIFT: 0.5,
	}),
	&"cozy": Mood.new("Eyes closed, enjoying a cuddle.", 0.8, {
		Pose.Channel.BLINK_LEFT: 1.0, Pose.Channel.BLINK_RIGHT: 1.0, Pose.Channel.SMILE: 0.9,
		Pose.Channel.CHEEKS_UP: 0.7, Pose.Channel.HEAD_PITCH: 0.12, Pose.Channel.HEAD_ROLL: 0.12,
		Pose.Channel.EAR_LEFT_BACK: 0.35, Pose.Channel.EAR_RIGHT_BACK: 0.35, Pose.Channel.SQUASH: 0.03,
	}),
	&"sleepy": Mood.new("Eyelids heavy, head sinking.", 0.4, {
		Pose.Channel.BLINK_LEFT: 0.55, Pose.Channel.BLINK_RIGHT: 0.55, Pose.Channel.HEAD_PITCH: -0.14,
		Pose.Channel.SQUASH: 0.05, Pose.Channel.EAR_LEFT_BACK: 0.3, Pose.Channel.EAR_RIGHT_BACK: 0.3,
	}),
	ASLEEP: Mood.new("Curled up with its eyes closed.", 0.0, {
		Pose.Channel.BLINK_LEFT: 1.0, Pose.Channel.BLINK_RIGHT: 1.0, Pose.Channel.CURL_UP: 1.0,
		Pose.Channel.EAR_LEFT_BACK: 0.4, Pose.Channel.EAR_RIGHT_BACK: 0.4, Pose.Channel.SMILE: 0.15,
	}),
}

var description: String
## How much the tail and head move by themselves; 1 is calm.
var energy: float
var pose: Dictionary[Pose.Channel, float]


func _init(what_it_shows: String, how_lively: float, held_pose: Dictionary[Pose.Channel, float]) -> void:
	description = what_it_shows
	energy = how_lively
	pose = held_pose
