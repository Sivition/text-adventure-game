extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Households = preload("res://scripts/services/households.gd")
const Staff = preload("res://scripts/services/settlement_staff.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const PRODUCTS := {"medicine":"herb","gather":"fiber","camp":"branch","trail":"stone"}

static func plan(game) -> Dictionary:
	if not CampSites.built(game,"hall") or game.combat_active():
		return {"error":"Работу поселения организуют в общем зале."}
	var today:=Residents.today(game)
	if int(game.state.get("work_days",{}).get(str(game.state.p),-1))>=today:
		return {"error":"Сегодня поселение уже работало."}
	var crew: Array=Households.at_site(game).values()
	var caretaker:=Staff.at_site(game)
	if not caretaker.is_empty(): crew.append(caretaker)
	if crew.is_empty():
		return {"error":"Нужен хотя бы один житель или смотритель."}
	var homes: Array[String]=[]
	for worker in crew:
		if int(game.state.people[worker.home].get("last_shift",-1))>=today:
			return {"error":"%s сегодня уже работал в другом лагере." % Residents.by_id(worker.id).name}
		homes.append(worker.home)
	if game.ap()<4:
		return {"error":"Для распределения работы нужен 1 ОХ."}
	var projected: Dictionary={"items":GroundCache.items_at(game).duplicate(true)}
	if not Inventory.remove(projected,"berries",crew.size()):
		return {"error":"Нужно оставить в местном складе ягод ×%d, по порции на человека." % crew.size()}
	var output: Dictionary={}
	for worker in crew:
		var person:=Residents.by_id(worker.id)
		var id: String=PRODUCTS[person.effect]
		if not Inventory.add(projected,id,1,GroundCache.capacity_at(game)):
			return {"error":"На складе нет места для результата. Заберите часть запасов."}
		output[id]=int(output.get(id,0))+1
	return {"error":"","stock":projected.items,"food":crew.size(),"output":output,"day":today,"homes":homes}

static func run_shift(game) -> String:
	var result:=plan(game)
	if not result.error.is_empty():
		return result.error
	var state: Dictionary=game.state
	if not state.has("work_days"): state.work_days={}
	state.work_days[str(state.p)]=result.day
	for home in result.homes:
		state.people[home].last_shift=result.day
	state.caches[GroundCache.key(game)]=result.stock
	Clock.spend(state,4)
	var names: PackedStringArray=[]
	for id in result.output:
		names.append("%s ×%d" % [Inventory.item(id).name,result.output[id]])
	return "В склад поступили %s. Ягоды −%d · −1 ОХ." % [", ".join(names),result.food]

static func valid_days(value: Variant, sites: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("hall") or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
