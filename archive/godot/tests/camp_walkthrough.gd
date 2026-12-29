extends RefCounted

const Journey = preload("res://scripts/journey.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Exploration = preload("res://scripts/services/exploration.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
const FirstJourney = preload("res://tests/first_journey.gd")
const Storage = preload("res://scripts/storage.gd")
const Town = preload("res://scripts/town_layout.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Companions = preload("res://scripts/services/companions.gd")
const Households = preload("res://scripts/services/households.gd")
const Settlements = preload("res://scripts/services/settlements.gd")
const SettlementWork = preload("res://scripts/services/settlement_work.gd")
const SettlementTrade = preload("res://scripts/services/settlement_trade.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const TownFounding = preload("res://scripts/services/town_founding.gd")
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

static func build(game, camp: int, id: String) -> String:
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
	return ""

static func tomorrow(game):
	var today:=Residents.today(game)
	for phase in range(5):
		if Residents.today(game)>today: return
		game.rest()
		FirstJourney.resolve(game)

static func invite(game, camp: int, city_index: int) -> String:
	var request: String=Residents.REQUESTS[(int(game.state.region)+city_index)%Residents.REQUESTS.size()]
	if not collect(game,camp,request,1):
		return "Не найден подарок для жителя."
	var city: int=game.world().cities[city_index].p
	if not FirstJourney.reach(game,city):
		return "Не удалось дойти до города %s." % city_index
	game.passage()
	if game.ap()<4: game.rest()
	if not FirstJourney.reach(game,Town.resident_cell(game)):
		return "Не найден житель."
	game.talk_to_resident()
	game.help_resident()
	tomorrow(game)
	if not FirstJourney.reach(game,Town.resident_cell(game)):
		return "Не удалось встретиться с жителем на следующий день."
	game.talk_to_resident()
	if not Companions.recruit(game).contains("отряде"):
		return "Не удалось позвать спутника."
	if not FirstJourney.reach(game,Town.GATE):
		return "Не удалось дойти до ворот."
	game.passage()
	if not FirstJourney.reach(game,camp):
		return "Спутник не дошёл до лагеря."
	return "" if Households.settle(game).contains("жилом доме") else "Не удалось поселить спутника."

static func develop(game, camp: int) -> String:
	var error:=build(game,camp,"housing")
	if not error.is_empty(): return error
	for city_index in [0,1]:
		error=invite(game,camp,city_index)
		if not error.is_empty(): return error
	if not Settlements.harvest(game,true).contains("Урожай"):
		tomorrow(game)
		Settlements.harvest(game,true)
	if not SettlementWork.run_shift(game).contains("поступили"):
		return "Не запустилась первая смена."
	error=build(game,camp,"stall")
	if not error.is_empty(): return error
	if not SettlementTrade.sell(game,"herb").contains("купил"):
		return "Не удалось продать результат работы."
	Settlements.rename(game,"Сосновый Ключ")
	while int(GroundCache.items_at(game).get("berries",0))<2:
		tomorrow(game)
		if not Settlements.harvest(game,true).contains("Урожай"):
			return "Не получилось запасти еду для посёлка."
	if not TownFounding.found(game).contains("Основан посёлок"):
		return TownFounding.error_at_site(game)
	error=build(game,camp,"housing_expansion")
	if not error.is_empty(): return error
	error=invite(game,camp,2)
	if not error.is_empty(): return error
	while int(GroundCache.items_at(game).get("berries",0))<3:
		tomorrow(game)
		if not Settlements.harvest(game,true).contains("Урожай"):
			return "Не получилось запасти еду для ратуши."
	return build(game,camp,"council")

static func run(save_path: String) -> String:
	var game=Journey.new()
	game.begin(0,"Инженер","Строитель")
	var camp:int=game.position()
	for id in PROJECTS:
		var error:=build(game,camp,id)
		if not error.is_empty(): return error
	if not CampSites.built(game,"garden") or not Storage.write(save_path,game.state):
		return "Огород не построен или не сохранился."
	var restored:=Storage.restore(save_path)
	DirAccess.remove_absolute(save_path)
	if restored.get("camp_sites",{}).get(str(camp),{}).size()!=PROJECTS.size()-1:
		return "После загрузки потеряна часть построек."
	print("Fresh camp completed on day ",1+floori(int(game.state.time)/128.0))
	var error:=develop(game,camp)
	if not error.is_empty(): return error
	if not CampSites.built(game,"council") or not Storage.write(save_path,game.state):
		return "Ратуша не построена или не сохранилась."
	restored=Storage.restore(save_path)
	DirAccess.remove_absolute(save_path)
	if not restored.get("camp_sites",{}).get(str(camp),{}).has("council"):
		return "При загрузке потерялся городской статус."
	print("Fresh player town completed on day ",1+floori(int(game.state.time)/128.0))
	return ""
