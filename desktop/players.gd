class_name Players
## Tells from what is known about the apps that play something whether there may
## be music, and where a video plays. An app is a list of numbers by Fact.

## Numbered like PlayerFact in native/sound.h.
enum Fact { PLAYS_SOUND, USES_MICROPHONE, KEEPS_SCREEN_ON, WINDOW_X, WINDOW_Y, WINDOW_WIDTH, WINDOW_HEIGHT }


static func now() -> Array[PackedInt64Array]:
	var players: Array[PackedInt64Array] = []
	for index in DesktopWindow.find_players():
		var player := PackedInt64Array()
		for fact: Fact in Fact.values():
			player.append(DesktopWindow.player_fact(index, fact))
		players.append(player)
	return players


static func may_be_music_or_video(players: Array[PackedInt64Array]) -> bool:
	return not is_in_call(players) and players.any(func(player: PackedInt64Array) -> bool: return player[Fact.PLAYS_SOUND] != 0)


static func is_in_call(players: Array[PackedInt64Array]) -> bool:
	return players.any(func(player: PackedInt64Array) -> bool: return player[Fact.PLAYS_SOUND] != 0 and player[Fact.USES_MICROPHONE] != 0)


## The window of the app that plays a video: it keeps the screen on for it. Empty
## when there is none. macOS counts places from the corner of the main screen.
static func video_area(players: Array[PackedInt64Array], main_screen_corner := Vector2.ZERO) -> Rect2:
	for player in players:
		if player[Fact.PLAYS_SOUND] and player[Fact.KEEPS_SCREEN_ON] and not player[Fact.USES_MICROPHONE] and player[Fact.WINDOW_WIDTH]:
			var corner := main_screen_corner + Vector2(player[Fact.WINDOW_X], player[Fact.WINDOW_Y])
			return Rect2(corner, Vector2(player[Fact.WINDOW_WIDTH], player[Fact.WINDOW_HEIGHT]))
	return Rect2()
