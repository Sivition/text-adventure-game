extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Town = preload("res://scripts/town_layout.gd")
const Residents = preload("res://scripts/services/residents.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Settlements = preload("res://scripts/services/settlements.gd")
const Exploration = preload("res://scripts/services/exploration.gd")
const INN_COST := 2

static func name_at(game) -> String:
	var cell: int=game.position()
	if game.inside():
		var sites:=Town.sites(game)
		if sites.has(cell):
			return sites[cell].name
		if Town.is_road(cell,Town.owned(game)):
			return "Городская улица"
		if Town.DECOR.has(cell):
			return "Двор или сад"
		return "Окраина"
	var city: String=game.city_name()
	if CampSites.built(game,"hall"):
		return Settlements.name_for(game)
	if CampSites.at_site(game):
		return "Постоянная стоянка"
	if not city.is_empty():
		return city
	var tile:=int(game.world().tile[cell])
	match tile:
		8,9: return "Лес"
		11: return "Запас веток"
		12: return "Каменистый участок"
		20: return "Мост"
	if game.shore():
		return "Берег"
	return "Поляна" if int(game.world().land[cell]) in [0,1,2,3] else "Перевальная тропа"

static func primary(game) -> String:
	if not game.inside():
		if Town.owned(game): return "enter"
		if CampSites.built(game,"hall"):
			return "hall"
		return "inspect" if game.city_name().is_empty() else "enter"
	if Town.owned(game):
		if game.position()==Town.GATE: return "exit"
		if at_well(game): return "well"
		if Town.at_owned_services(game): return "hall"
		return "inspect"
	match int(game.position()):
		Town.GATE: return "exit"
		Town.MARKET: return "market"
		Town.WELL: return "well"
		Town.TOWER: return "survey"
	if Residents.can_talk_here(game):
		return "talk"
	return "inn" if game.position()==Town.INN else "inspect"

static func inspect(game) -> String:
	if game.inside():
		if at_well(game):
			return "В колодце чистая вода. Набор порции займёт 1 ОХ."
		if Town.owned(game) and Town.at_owned_services(game):
			return "Здесь доступны запасы и журнал вашего посёлка."
		if Town.owned(game) and game.position()!=Town.GATE:
			return "Улица вашего посёлка. Общий зал и торговый навес связаны со складом."
		match int(game.position()):
			Town.GATE: return "Ворота выводят на тракт. Выйти можно даже без сил."
			Town.MARKET: return "У прилавков можно купить припасы или продать находки."
			Town.WELL: return "В колодце чистая вода. Набор порции займёт 1 ОХ."
			Town.TOWER: return "С башни можно разглядеть соседние кварталы."
			Town.INN: return "В трактире можно быстро восстановить силы. Вечером ищите жителя у площади, ночью — здесь."
			45: return "У мельницы пахнет мукой. С тропы видно, куда ведут городские улицы."
		if game.position()==Town.resident_cell(game):
			return "На этой клетке есть собеседник."
		if Town.is_road(game.position()):
			return "Улица связывает ворота и кварталы. Шаг по городу стоит 1 силу."
		return "Здесь можно остановиться и восстановить силы. За припасами отправляйтесь на рынок."
	if not game.city_name().is_empty():
		return "Отсюда можно войти в поселение."
	if game.shore():
		return "Рядом вода. На берегу можно набрать порцию сырой воды без поисков."
	match int(game.world().tile[game.position()]):
		8,9: return "В лесу больше веток и ягод, а воду найти легче, чем в поле."
		11: return "Среди сухих веток есть кусты с ягодами. В меню действий можно собрать и то и другое."
		12: return "Осыпь у дороги. Здесь пригодится сбор камней для стоянки и кострища."
	return "Здесь можно поискать воду, собрать материалы или разбить стоянку."

static func inn_error(game) -> String:
	if not game.inside() or game.position()!=Town.INN:
		return "Оплатить отдых можно в постоялом дворе."
	if game.ap()<4 or game.state.coins<INN_COST:
		return "Для отдыха в трактире нужны 2 монеты и 1 ОХ."
	if game.state.stamina>=100 and game.state.tired==0:
		return "Силы уже восстановлены."
	return ""

static func rest_at_inn(game) -> String:
	var error:=inn_error(game)
	if not error.is_empty():
		return error
	var stamina: int=game.state.stamina
	game.state.coins-=INN_COST
	Clock.spend(game.state,4)
	game.state.stamina=mini(100,stamina+24)
	game.state.tired=maxi(0,game.state.tired-2)
	return "Отдых в трактире · +%d сил · −2 монеты · −1 ОХ" % (int(game.state.stamina)-stamina)

static func at_well(game) -> bool:
	if not game.inside():
		return false
	if Town.owned(game):
		return game.position()==Town.OWN_WELL and Town.sites(game).has(Town.OWN_WELL)
	return game.position()==Town.WELL

static func well_error(game) -> String:
	if not at_well(game):
		return "Набирать чистую воду можно у городского колодца."
	if game.ap()<4 or game.state.water>=6:
		return "Нужны 1 ОХ и место для воды. В колодце можно наполнить флягу до 6 порций."
	return ""

static func draw_water(game) -> String:
	var error:=well_error(game)
	if not error.is_empty():
		return error
	game.state.water+=1
	Clock.spend(game.state,4)
	return "Колодец · чистая вода +1 · −1 ОХ"

static func survey(game) -> String:
	if not game.inside() or game.position()!=Town.TOWER:
		return "Осмотреть кварталы сверху можно на дозорной башне."
	game.reveal()
	return "С башни видны новые кварталы." if Exploration.survey_town(game) else "Вы уже нанесли окрестности башни на карту."
