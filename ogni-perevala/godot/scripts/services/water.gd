extends RefCounted

static func skill(game) -> int:
	var state: Dictionary = game.state
	return mini(5,floori(state.practice/5.0))

static func chance(game) -> int:
	var state: Dictionary = game.state
	var base := 85 if game.shore() else (42 if int(game.world().tile[int(state.p)]) in [8,9] else 25)
	return mini(96,maxi(8,base-mini(55,9*int(state.searches.get(str(int(state.p)),0))))+game.skill()*9)

static func forage(game, direct: bool) -> String:
	var state: Dictionary = game.state
	if game.inside() or (direct and (not game.shore() or not game.city_name().is_empty())):
		return "Здесь нельзя набрать воду."
	if game.ap()<8 or state.dirty>=6 or (not direct and state.stamina<6):
		return "Для воды нужны 2 ОХ, место во фляге, для поиска — ещё 6 сил."
	state.time+=8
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

static func boil(game) -> String:
	var state: Dictionary = game.state
	if state.wood<1 or state.dirty<1:
		return "Для кипячения нужны дрова и сырая вода."
	state.wood-=1
	state.dirty-=1
	state.water+=1
	return "Вода вскипела · чистая вода +1"

static func drink(game) -> String:
	var state: Dictionary = game.state
	if state.water<1 or state.thirst==0:
		return "Жажды нет или фляга пуста."
	state.water-=1
	state.thirst=maxi(0,state.thirst-45)
	return "Вы утолили жажду."
