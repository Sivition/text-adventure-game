extends RefCounted

static func reveal(game):
	var state: Dictionary = game.state
	var frontier := [int(state.p)]
	var seen := {int(state.p):true}
	for i in 3:
		var next := []
		for p in frontier:
			for n in game.neighbours(p,game.WORLD):
				if n>=0 and not seen.has(n):
					seen[n]=true
					next.append(n)
		frontier=next
	for p in seen:
		state.seen[str(p)]=true

static func shore(game) -> bool:
	var state: Dictionary = game.state
	if int(game.world().tile[int(state.p)]) in [20,21]:
		return true
	for n in game.neighbours(int(state.p),game.WORLD):
		if n>=0 and int(game.world().land[n])==4:
			return true
	return false
