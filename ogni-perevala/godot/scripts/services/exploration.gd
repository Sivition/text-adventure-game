extends RefCounted

const Lighting = preload("res://scripts/services/lighting.gd")

static func area(game, start: int, dimensions: Vector2i, distance: int) -> Dictionary:
	var frontier := [start]
	var seen := {start:true}
	for i in distance:
		var next := []
		for p in frontier:
			for n in game.neighbours(p,dimensions):
				if n>=0 and not seen.has(n):
					seen[n]=true
					next.append(n)
		frontier=next
	return seen

static func visible(game) -> Dictionary:
	var distance:=2 if game.inside() or (Lighting.limited(game.state) and not Lighting.active(game.state)) else 3
	return area(game,game.position(),game.dimensions(),distance)

static func reveal(game):
	var state: Dictionary=game.state
	var seen:=visible(game)
	var memory: Dictionary=state.seen
	if game.inside():
		if not state.has("town_seen"):
			state.town_seen={}
		var city:=str(int(state.p))
		if not state.town_seen.has(city):
			state.town_seen[city]={}
		memory=state.town_seen[city]
	for p in seen:
		memory[str(p)]=true

static func memory(game) -> Dictionary:
	return game.state.get("town_seen",{}).get(str(int(game.state.p)),{}) if game.inside() else game.state.seen

static func survey_town(game) -> bool:
	var memory_map:=memory(game)
	var known:=memory_map.size()
	for cell in area(game,game.position(),game.dimensions(),4):
		memory_map[str(cell)]=true
	return memory_map.size()>known

static func shore(game) -> bool:
	var state: Dictionary = game.state
	if int(game.world().tile[int(state.p)]) in [20,21]:
		return true
	for n in game.neighbours(int(state.p),game.WORLD):
		if n>=0 and int(game.world().land[n])==4:
			return true
	return false
