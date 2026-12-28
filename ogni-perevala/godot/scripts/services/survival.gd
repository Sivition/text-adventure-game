extends RefCounted

const MAX_ILLNESS := 100

static func illness(state: Dictionary) -> int:
	return int(state.get("illness",0))

static func raw_water_error(state: Dictionary) -> String:
	if int(state.dirty)<1:
		return "Нет сырой воды."
	if int(state.thirst)<1:
		return "Жажды нет."
	return ""

static func drink_raw(state: Dictionary, roll: int) -> String:
	state.dirty-=1
	state.thirst=maxi(0,int(state.thirst)-45)
	if roll<35:
		state.illness=mini(MAX_ILLNESS,illness(state)+35)
		return "Вы утолили жажду, но заболели от сырой воды."
	return "Вы выпили сырую воду и утолили жажду."

static func recovery(state: Dictionary, amount: int):
	if illness(state)>0:
		state.illness=maxi(0,illness(state)-amount)

static func walking_cost(state: Dictionary) -> int:
	return ceili(illness(state)/50.0)
