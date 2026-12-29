extends RefCounted

static func pair(first: Dictionary, second: Dictionary):
	first.hotseat={"player":1,"other":second}

static func swap(current: Dictionary) -> Dictionary:
	var turn: Dictionary=current.hotseat
	var incoming: Dictionary=turn.other
	current.erase("hotseat")
	incoming.hotseat={"player":3-int(turn.player),"other":current}
	return incoming
