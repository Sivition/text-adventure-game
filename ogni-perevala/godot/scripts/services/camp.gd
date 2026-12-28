extends RefCounted
const CampSites = preload("res://scripts/services/camp_sites.gd")

static func rest(game) -> String:
	var state: Dictionary = game.state
	state.time+=game.ap()
	var shelter:=CampSites.built(game,"shelter")
	state.stamina=mini(100,state.stamina+30+(7 if shelter else 0))
	state.tired=maxi(0,state.tired-5)
	state.thirst=mini(100,state.thirst+3)
	return "Привал под навесом окончен. Началась следующая часть дня." if shelter else "Привал окончен. Началась следующая часть дня."
