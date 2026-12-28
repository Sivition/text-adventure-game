extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Survival = preload("res://scripts/services/survival.gd")

static func breath_error(game) -> String:
	if game.combat_active():
		return "Передышка доступна после схватки."
	if game.ap()<8:
		return "Для передышки нужны 2 ОХ."
	if game.state.stamina>=100 and game.state.tired==0:
		return "Вы уже отдохнули."
	return ""

static func catch_breath(game) -> String:
	var error:=breath_error(game)
	if not error.is_empty():
		return error
	var state: Dictionary=game.state
	Clock.spend(state,8)
	state.stamina=mini(100,state.stamina+18)
	state.tired=maxi(0,state.tired-2)
	return "Передышка · силы +18, усталость −2 · −2 ОХ"

static func rest(game) -> String:
	var state: Dictionary = game.state
	Clock.spend(state,game.ap())
	var shelter:=CampSites.built(game,"shelter")
	state.stamina=mini(100,state.stamina+30+(7 if shelter else 0))
	state.tired=maxi(0,state.tired-5)
	state.thirst=mini(100,state.thirst+3)
	Survival.recovery(state,10)
	return "Привал под навесом окончен. Началась следующая часть дня." if shelter else "Привал окончен. Началась следующая часть дня."
