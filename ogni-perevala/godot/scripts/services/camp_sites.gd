extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const PROJECTS := {
	"site":{"name":"Стоянка","need":{"branch":2,"stone":1},"cost":4},
	"hearth":{"name":"Кострище","need":{"branch":3,"stone":3},"cost":4},
	"shelter":{"name":"Навес","need":{"branch":4,"fiber":4,"rope":1},"cost":6},
	"bench":{"name":"Верстак","need":{"branch":3,"stone":1,"rope":1},"cost":5},
	"storage":{"name":"Склад","need":{"branch":4,"rope":1},"cost":5},
}

static func at_site(game) -> bool:
	return not game.inside() and game.state.get("camp_sites",{}).has(str(game.state.p))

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
	var project: Dictionary=PROJECTS[id]
	if game.ap()<4 or game.state.stamina<project.cost:
		return "Нужны 1 ОХ и %d сил." % project.cost
	for item in project.need:
		if not Inventory.can_remove(game.state,item,project.need[item]):
			return "Не хватает материалов."
	return ""

static func build(game, id: String) -> String:
	var error:=project_error(game,id)
	if not error.is_empty():
		return error
	var project: Dictionary=PROJECTS[id]
	var state: Dictionary=game.state
	for item in project.need:
		Inventory.remove(state,item,project.need[item])
	var cell:=str(state.p)
	if not state.has("camp_sites"):
		state.camp_sites={}
	if id=="site":
		state.camp_sites[cell]={}
	else:
		state.camp_sites[cell][id]=true
	state.time+=4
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
	return true
