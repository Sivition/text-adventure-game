extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const Town = preload("res://scripts/town_layout.gd")
const PROJECTS := {
	"site":{"name":"Стоянка","need":{"branch":2,"stone":1},"cost":4},
	"hearth":{"name":"Кострище","need":{"branch":3,"stone":3},"cost":4},
	"shelter":{"name":"Навес","need":{"branch":4,"fiber":4,"rope":1},"cost":6},
	"bench":{"name":"Верстак","need":{"branch":3,"stone":1,"rope":1},"cost":5},
	"storage":{"name":"Склад","need":{"branch":4,"rope":1},"cost":5},
	"hall":{"name":"Общий зал","need":{"branch":4,"stone":4,"rope":2},"cost":8},
	"garden":{"name":"Огород","need":{"branch":2,"berries":2,"water":2},"cost":5},
	"housing":{"name":"Жилой дом","need":{"branch":4,"stone":3,"rope":2},"cost":8},
	"stall":{"name":"Торговый навес","need":{"branch":3,"stone":2,"rope":1},"cost":6},
	"housing_expansion":{"name":"Второй жилой дом","need":{"branch":4,"stone":3,"rope":2},"cost":8},
	"council":{"name":"Ратуша","need":{"branch":4,"stone":4,"rope":3},"cost":10},
}

static func at_site(game) -> bool:
	return (not game.inside() or Town.at_owned_services(game)) and game.state.get("camp_sites",{}).has(str(game.state.p))

static func built(game, id: String) -> bool:
	if not at_site(game):
		return false
	return game.state.camp_sites[str(game.state.p)].has(id)

static func project_error(game, id: String) -> String:
	if not PROJECTS.has(id):
		return "Неизвестная постройка."
	if game.inside() or not game.city_name().is_empty() or game.combat_active():
		return "Стоянки строятся вне поселений и схваток."
	if (id=="site" and at_site(game)) or built(game,id):
		return "Уже построено."
	if id!="site" and not at_site(game):
		return "Сначала разбейте стоянку."
	if id=="storage" and not built(game,"bench"):
		return "Для склада сначала нужен верстак."
	if id=="hall" and not (built(game,"storage") and built(game,"hearth") and built(game,"shelter")):
		return "Для общего зала нужны склад, кострище и навес."
	if id=="garden" and not built(game,"hall"):
		return "Для огорода сначала нужен общий зал."
	if id=="housing" and not built(game,"hall"):
		return "Для жилого дома сначала нужен общий зал."
	if id=="stall" and not (built(game,"garden") and built(game,"housing") and game.state.get("work_days",{}).has(str(game.state.p))):
		return "Для торговли нужны огород, жилой дом и хотя бы один рабочий день."
	if id=="housing_expansion" and not (Town.owned(game) and built(game,"housing")):
		return "Второй дом можно построить после основания посёлка."
	if id=="council":
		var cell:=str(game.state.p)
		if not built(game,"housing_expansion") or game.state.get("households",{}).get(cell,{}).size()<3:
			return "Для ратуши нужны два дома и хотя бы три постоянных жителя."
		if int(game.state.get("caches",{}).get("%d/-1" % int(game.state.p),{}).get("berries",0))<3:
			return "Ратуше нужны три порции ягод в городском запасе."
	var project: Dictionary=PROJECTS[id]
	if game.ap()<4 or game.state.stamina<project.cost:
		return "Нужны 1 ОХ и %d сил." % project.cost
	for item in project.need:
		if item=="water" and int(game.state.water)<int(project.need[item]):
			return "Не хватает чистой воды."
		if item!="water" and not Inventory.can_remove(game.state,item,project.need[item]):
			return "Не хватает материалов."
	return ""

static func build(game, id: String) -> String:
	var error:=project_error(game,id)
	if not error.is_empty():
		return error
	var project: Dictionary=PROJECTS[id]
	var state: Dictionary=game.state
	for item in project.need:
		if item=="water":
			state.water-=int(project.need[item])
		else:
			Inventory.remove(state,item,project.need[item])
	var cell:=str(state.p)
	if not state.has("camp_sites"):
		state.camp_sites={}
	if id=="site":
		state.camp_sites[cell]={}
	else:
		state.camp_sites[cell][id]=true
	if id=="garden":
		if not state.has("garden_days"): state.garden_days={}
		state.garden_days[cell]=floori(int(state.time+4)/128.0)
	Clock.spend(state,4)
	state.stamina-=project.cost
	return "%s готово · −1 ОХ" % ("Место для стоянки" if id=="site" else project.name)

static func valid_sites(value: Variant, world: Dictionary) -> bool:
	if not value is Dictionary or value.size()>world.land.size():
		return false
	var cities: Dictionary={}
	for city in world.cities:
		cities[str(int(city.p))]=true
	for key in value:
		if not key is String or not key.is_valid_int() or str(int(key))!=key:
			return false
		var cell:=int(key)
		if cell<0 or cell>=world.land.size() or cities.has(key):
			return false
		if int(world.land[cell])==4 or int(world.tile[cell]) in [10,21]:
			return false
		var buildings: Variant=value[key]
		if not buildings is Dictionary or buildings.size()>PROJECTS.size()-1:
			return false
		for id in buildings:
			if id=="site" or not PROJECTS.has(id) or not is_same(buildings[id],true):
				return false
		if buildings.has("storage") and not buildings.has("bench"):
			return false
		if buildings.has("hall") and not (buildings.has("storage") and buildings.has("hearth") and buildings.has("shelter")):
			return false
		if (buildings.has("garden") or buildings.has("housing")) and not buildings.has("hall"):
			return false
		if buildings.has("stall") and not (buildings.has("garden") and buildings.has("housing")):
			return false
		if buildings.has("housing_expansion") and not buildings.has("stall"):
			return false
		if buildings.has("council") and not buildings.has("housing_expansion"):
			return false
	return true
