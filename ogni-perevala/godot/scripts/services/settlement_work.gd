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
	if not state.has("work_reports"): state.work_reports={}
	state.work_reports[str(state.p)]={"food":result.food,"output":result.output}
	for home in result.homes:
		state.people[home].last_shift=result.day
	state.caches[GroundCache.key(game)]=result.stock
	Clock.spend(state,4)
	return "В склад поступили %s. Ягоды −%d · −1 ОХ." % [list_goods(result.output),result.food]

static func list_goods(output: Dictionary) -> String:
	var names: PackedStringArray=[]
	for id in output:
		names.append("%s ×%d" % [Inventory.item(id).name,int(output[id])])
	return ", ".join(names)

static func report(game) -> String:
	var key:=str(int(game.state.p))
	var snapshot: Dictionary=game.state.get("work_reports",{}).get(key,{})
	if snapshot.is_empty():
		return ""
	var day:=1+int(game.state.work_days[key])
	return "День %d · еда −%d · получено %s" % [day,int(snapshot.food),list_goods(snapshot.output)]

static func valid_reports(value: Variant, work_days: Dictionary) -> bool:
	if not value is Dictionary or value.size()>work_days.size():
		return false
	for cell in value:
		var snapshot: Variant=value[cell]
		if not work_days.has(cell) or not snapshot is Dictionary or not Inventory.whole(snapshot.get("food"),1,5):
			return false
		var output: Variant=snapshot.get("output")
		if not output is Dictionary or output.is_empty() or output.size()>PRODUCTS.size():
			return false
		var total:=0
		for id in output:
			if id not in PRODUCTS.values() or not Inventory.whole(output[id],1,5):
				return false
			total+=int(output[id])
		if total!=int(snapshot.food):
			return false
	return true

static func valid_days(value: Variant, sites: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("hall") or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
