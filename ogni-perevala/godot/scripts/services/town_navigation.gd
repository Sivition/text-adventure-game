extends RefCounted

const Exploration = preload("res://scripts/services/exploration.gd")

static func route(game, destination: int) -> Array[int]:
	if not game.inside():
		return []
	var start: int=game.position()
	var known:=Exploration.memory(game)
	var visible:=Exploration.visible(game)
	if destination==start or (not known.has(str(destination)) and not visible.has(destination)):
		return []
	var queue: Array[int]=[start]
	var previous: Dictionary={start:-1}
	var cursor:=0
	while cursor<queue.size():
		var cell:=queue[cursor]
		cursor+=1
		if cell==destination:
			var result: Array[int]=[]
			while cell!=start:
				result.push_front(cell)
				cell=previous[cell]
			return result
		for next in game.neighbours(cell,game.dimensions()):
			if next>=0 and not previous.has(next) and (known.has(str(next)) or visible.has(next)):
				previous[next]=cell
				queue.append(next)
	return []
