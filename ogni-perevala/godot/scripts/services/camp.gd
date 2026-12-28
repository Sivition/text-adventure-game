extends RefCounted

static func rest(game) -> String:
	var state: Dictionary = game.state
	state.time+=game.ap()
	state.stamina=mini(100,state.stamina+30)
	state.tired=maxi(0,state.tired-5)
	state.thirst=mini(100,state.thirst+3)
	return "Привал окончен. Началась следующая часть дня."
