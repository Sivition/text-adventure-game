extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")
const Survival = preload("res://scripts/services/survival.gd")
const Nutrition = preload("res://scripts/services/nutrition.gd")
const Weather = preload("res://scripts/services/weather.gd")
const Town = preload("res://scripts/town_layout.gd")

static func can_passage(game) -> bool:
	return game.position()==game.GATE if game.inside() else not game.city_name().is_empty() or Town.owned(game)

static func walk(game, to: int) -> String:
	var state: Dictionary = game.state
	if to<0 or not game.neighbours(game.position(),game.dimensions()).has(to):
		return "Выберите соседний гекс."
	if game.inside():
		if state.stamina<1:
			return "Силы на исходе. Передохните или устройте привал."
		state.local=to
		state.stamina-=1
		game.reveal()
		return "Шаг по городу · −1 сила"
	if int(game.world().land[to])==4 or int(game.world().tile[to]) in [10,21]:
		return "Здесь пути нет."
	var cost := 4 + floori(state.tired/10.0) + (3 if state.thirst>=90 else (1 if state.thirst>=65 else 0))
	if state.stamina<4 or game.ap()<cost:
		return "Перед дорогой нужен привал."
	state.p=to
	Clock.spend(state,cost)
	var exposed: bool=int(game.world().land[to])!=6 and int(game.world().tile[to])!=20
	var extra:=Survival.walking_cost(state)+Nutrition.movement_penalty(state)+Weather.road_effort(state,exposed)
	state.stamina=maxi(0,state.stamina-(8 if state.thirst>=80 else 4)-extra)
	state.tired=mini(30,state.tired+1)
	game.reveal()
	return "Шаг · −%s ОХ" % (cost/4.0)

static func passage(game) -> String:
	var state: Dictionary = game.state
	if game.inside():
		if not can_passage(game):
			return "Выход из города через ворота."
		state.local=-1
		return "Вы вышли на тракт."
	if not can_passage(game):
		return "Для входа встаньте на гекс города."
	state.local=game.GATE
	game.reveal()
	var title: String=game.state.settlement_names[str(state.p)] if Town.owned(game) else game.city_name()
	return "Вы вошли в "+title+". Шаг по улицам стоит 1 силу."
