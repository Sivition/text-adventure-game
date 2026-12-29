extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Weather = preload("res://scripts/services/weather.gd")

static func skill(game) -> int:
	var state: Dictionary = game.state
	return mini(5,floori(state.practice/5.0))

static func chance(game) -> int:
	var state: Dictionary = game.state
	var base := 85 if game.shore() else (42 if int(game.world().tile[int(state.p)]) in [8,9] else 25)
	return mini(96,maxi(8,base-mini(55,9*int(state.searches.get(str(int(state.p)),0))))+game.skill()*9+Weather.water_bonus(state))

static func forage_error(game, direct: bool) -> String:
	var state: Dictionary = game.state
	if game.inside() or (direct and (not game.shore() or not game.city_name().is_empty())):
		return "Здесь нельзя набрать воду."
	if game.ap()<8 or state.dirty>=6 or (not direct and state.stamina<6):
		return "Для воды нужны 2 ОХ, место во фляге, для поиска — ещё 6 сил."
	return ""

static func can_forage(game, direct: bool) -> bool:
	return forage_error(game,direct).is_empty()

static func forage(game, direct: bool) -> String:
	var state: Dictionary = game.state
	var error:=forage_error(game,direct)
	if not error.is_empty(): return error
	Clock.spend(state,8)
	var found := true
	if not direct:
		found=game.random.randi_range(0,99)<game.chance()
		var hard: bool = game.random.randi_range(0,99)<maxi(2,8-game.skill()*2)
		state.stamina=maxi(0,state.stamina-6-(4 if hard else 0))
		state.thirst=mini(100,state.thirst+2)
		var key := str(int(state.p))
		state.searches[key]=state.searches.get(key,0)+1
		state.practice+=1
	if found:
		state.dirty+=1
	return ("Сырая вода +1" if found else "Источник не найден")+" · −2 ОХ"

static func boil_error(game) -> String:
	var state: Dictionary = game.state
	if CampSites.built(game,"hearth"):
		return "" if state.dirty>=1 and game.ap()>=4 else "Для очистки у кострища нужны сырая вода и 1 ОХ."
	return "" if state.wood>=1 and state.dirty>=1 else "Для кипячения нужны дрова и сырая вода."

static func can_boil(game) -> bool:
	return boil_error(game).is_empty()

static func boil(game) -> String:
	var state: Dictionary = game.state
	var error:=boil_error(game)
	if not error.is_empty(): return error
	if CampSites.built(game,"hearth"):
		Clock.spend(state,4)
		state.dirty-=1
		state.water+=1
		return "Кострище · чистая вода +1 · −1 ОХ"
	state.wood-=1
	state.dirty-=1
	state.water+=1
	return "Вода вскипела · чистая вода +1"

static func drink_error(game) -> String:
	var state: Dictionary = game.state
	return "" if state.water>=1 and state.thirst>0 else "Жажды нет или фляга пуста."

static func can_drink(game) -> bool:
	return drink_error(game).is_empty()

static func drink(game) -> String:
	var state: Dictionary = game.state
	var error:=drink_error(game)
	if not error.is_empty(): return error
	state.water-=1
	state.thirst=maxi(0,state.thirst-45)
	return "Вы утолили жажду."
