extends RefCounted

const Journey = preload("res://scripts/journey.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Exploration = preload("res://scripts/services/exploration.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
const FirstJourney = preload("res://tests/first_journey.gd")
const Storage = preload("res://scripts/storage.gd")
const PROJECTS := ["site","hearth","shelter","bench","storage","hall","garden"]

static func collect(game, camp: int, id: String, amount: int) -> bool:
	var search:=Exploration.area(game,camp,game.WORLD,2)
	var world: Dictionary=game.world()
	var town_cells: Dictionary={}
	for city in world.cities:
		town_cells[int(city.p)]=true
	for attempt in 12:
		if Inventory.count(game.state,id)>=amount:
			return true
		var gathered:=false
		for cell in search:
			if town_cells.has(cell) or not Caravans.open_cell(world,cell):
				continue
			var day:=floori(int(game.state.time)/128.0)
			var key:="%d-%s" % [cell,id]
			if int(game.state.get("item_harvest",{}).get(key,-1))==day or not FirstJourney.reach(game,cell):
				continue
			if not game.can_gather_item(id):
				game.rest()
				FirstJourney.resolve(game)
			if game.can_gather_item(id):
				game.gather_item(id)
				FirstJourney.resolve(game)
				gathered=true
				break
		if not gathered:
			game.rest()
			FirstJourney.resolve(game)
	return Inventory.count(game.state,id)>=amount

static func stock(game, camp: int, id: String, amount: int) -> bool:
	if id=="water":
		while int(game.state.water)<amount and int(game.state.wood)>0 and int(game.state.dirty)>0:
			if not game.boil().contains("вскипела"):
				break
		return int(game.state.water)>=amount
	if id!="rope":
		return collect(game,camp,id,amount)
	while Inventory.count(game.state,"rope")<amount:
		if not collect(game,camp,"fiber",3):
			return false
		if not game.can_craft("rope"):
			game.rest()
			FirstJourney.resolve(game)
		if not game.can_craft("rope"):
			return false
		game.craft("rope")
		FirstJourney.resolve(game)
	return true

static func run(save_path: String) -> String:
	var game=Journey.new()
	game.begin(0,"Инженер","Строитель")
	var camp:int=game.position()
	for id in PROJECTS:
		var need: Dictionary=CampSites.PROJECTS[id].need
		if need.has("rope") and not stock(game,camp,"rope",int(need.rope)):
			return "Не хватает верёвки для проекта %s." % id
		for material in need:
			if material=="rope": continue
			var amount:int=need[material]
			if not stock(game,camp,material,amount):
				return "Не хватает %s для проекта %s." % [material,id]
		if not FirstJourney.reach(game,camp):
			return "Не удалось вернуться к стоянке."
		if not CampSites.project_error(game,id).is_empty():
			game.rest()
			FirstJourney.resolve(game)
		var error:=CampSites.project_error(game,id)
		if not error.is_empty():
			return "%s · %s" % [id,error]
		game.build_camp(id)
		FirstJourney.resolve(game)
	if not CampSites.built(game,"garden") or not Storage.write(save_path,game.state):
		return "Огород не построен или не сохранился."
	var restored:=Storage.restore(save_path)
	DirAccess.remove_absolute(save_path)
	if restored.get("camp_sites",{}).get(str(camp),{}).size()!=PROJECTS.size()-1:
		return "После загрузки потеряна часть построек."
	print("Fresh camp completed on day ",1+floori(int(game.state.time)/128.0))
	return ""
