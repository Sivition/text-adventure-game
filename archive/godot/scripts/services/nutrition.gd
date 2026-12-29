extends RefCounted

const PER_PHASE := 6
const FOOD := {"berries":12,"ration":35}

static func hunger(state: Dictionary) -> int:
	return int(state.get("hunger",0))

static func advance(state: Dictionary, old_time: int):
	var phases:=floori(int(state.time)/32.0)-floori(old_time/32.0)
	if phases>0:
		state.hunger=mini(100,hunger(state)+phases*PER_PHASE)

static func eat(state: Dictionary, id: String) -> String:
	var before:=hunger(state)
	state.hunger=maxi(0,before-int(FOOD[id]))
	return "Голод −%d" % (before-int(state.hunger))

static func movement_penalty(state: Dictionary) -> int:
	return 1 if hunger(state)>=60 else 0
