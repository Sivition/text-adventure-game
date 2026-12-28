extends RefCounted

static func ap(game) -> int:
	var state: Dictionary = game.state
	return 32-int(state.time)%32
