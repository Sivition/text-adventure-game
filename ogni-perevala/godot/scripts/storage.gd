extends RefCounted

const Journey = preload("res://scripts/journey.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Scavenging = preload("res://scripts/services/scavenging.gd")
const Events = preload("res://scripts/services/events.gd")
const Commerce = preload("res://scripts/services/commerce.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Combat = preload("res://scripts/services/combat.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Companions = preload("res://scripts/services/companions.gd")
const Settlements = preload("res://scripts/services/settlements.gd")
const SettlementStaff = preload("res://scripts/services/settlement_staff.gd")
const Households = preload("res://scripts/services/households.gd")
const SettlementWork = preload("res://scripts/services/settlement_work.gd")
const SettlementTrade = preload("res://scripts/services/settlement_trade.gd")
const Lighting = preload("res://scripts/services/lighting.gd")
const Deliveries = preload("res://scripts/services/deliveries.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
const JourneyLog = preload("res://scripts/services/journey_log.gd")
const TownFounding = preload("res://scripts/services/town_founding.gd")
const Equipment = preload("res://scripts/services/equipment.gd")
const Chronicle = preload("res://scripts/services/chronicle.gd")
const Traps = preload("res://scripts/services/traps.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=low and value<=high and floor(value)==value

static func valid_town_memory(value: Variant, world: Dictionary, charters: Dictionary) -> bool:
	if not value is Dictionary or value.size()>world.cities.size()+charters.size():
		return false
	var city_cells: Dictionary={}
	for city in world.cities:
		city_cells[str(int(city.p))]=true
	for city_cell in value:
		var cells: Variant=value[city_cell]
		if (not city_cells.has(city_cell) and not charters.has(city_cell)) or not cells is Dictionary or cells.size()>143:
			return false
		for cell in cells:
			if not cell is String or not cell.is_valid_int() or str(int(cell))!=cell or not whole(int(cell),0,142) or not is_same(cells[cell],true):
				return false
	return true

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version")!=1:
		return false
	if data.has("hotseat"):
		var pair: Variant=data.hotseat
		if not pair is Dictionary or not whole(pair.get("player"),1,2):
			return false
		var other: Variant=pair.get("other")
		if not other is Dictionary or other.has("hotseat") or not valid(other) or other.region!=data.get("region"):
			return false
	if not JourneyLog.valid_state(data):
		return false
	if data.has("chronicle") and not Chronicle.valid_state(data.chronicle):
		return false
	var limits := {"region":[0,Journey.WORLDS.data.size()-1],"p":[0,874],"local":[-1,142],"time":[0,2147483647],
		"stamina":[0,100],"thirst":[0,100],"dirty":[0,6],"water":[0,1000000],"wood":[0,1000000],
		"tired":[0,30],"practice":[0,2147483647]}
	for k in limits:
		if not whole(data.get(k),limits[k][0],limits[k][1]):
			return false
	if not data.get("name") is String or data.name.strip_edges().is_empty() or data.name.length()>28:
		return false
	var origin_ok := false
	for origin in Journey.ORIGINS.data:
		if origin.name==data.get("origin"):
			origin_ok=true
	if not origin_ok:
		return false
	for field in ["seen","searches","harvest"]:
		if field=="harvest" and not data.has(field):
			continue
		if not data.get(field) is Dictionary or data[field].size()>875:
			return false
		for k in data[field]:
			if not k is String or not k.is_valid_int() or str(int(k))!=k or not whole(int(k),0,874):
				return false
			if field=="seen" and not is_same(data[field][k],true):
				return false
			if field!="seen" and not whole(data[field][k],0,2147483647):
				return false
	if data.has("items") and not Inventory.valid_items(data.items):
		return false
	if data.has("item_harvest") and not Scavenging.valid_history(data.item_harvest):
		return false
	if data.has("event_meter") and not whole(data.event_meter,0,Events.CHANCE_CAP-Events.CHANCE_BASE):
		return false
	if data.has("event_rng") and not whole(data.event_rng,0,2147483647):
		return false
	if data.has("event_last") and not whole(data.event_last,-1,Events.EVENT_COUNT-1):
		return false
	if data.has("illness") and not whole(data.illness,0,100):
		return false
	if data.has("hunger") and not whole(data.hunger,0,100):
		return false
	if data.has("equipment") and not Equipment.valid_state(data.equipment):
		return false
	if data.has("torch_until") and not whole(data.torch_until,0,mini(2147483647,int(data.time)+Lighting.DURATION)):
		return false
	if data.has("coins") and not whole(data.coins,0,1000000000):
		return false
	if data.has("markets") and not Commerce.valid_markets(data.markets,int(data.region),Journey.WORLDS.data):
		return false
	if data.has("people") and not Residents.valid_people(data.people,int(data.region),int(data.time),Journey.WORLDS.data):
		return false
	if data.has("companion") and not Companions.valid_state(data.companion,data.get("people",{})):
		return false
	if data.has("combat") and not Combat.valid_state(data.combat):
		return false
	var world: Dictionary=Journey.WORLDS.data[int(data.region)]
	if data.has("traps") and not Traps.valid_state(data.traps,world,int(data.time)):
		return false
	if data.has("delivery") and not Deliveries.valid_state(data.delivery,world,int(data.time)):
		return false
	if data.has("last_delivery_day") and not whole(data.last_delivery_day,-1,floori(int(data.time)/128.0)):
		return false
	if data.has("town_seen") and (not data.get("charters",{}) is Dictionary or not valid_town_memory(data.town_seen,world,data.get("charters",{}))):
		return false
	if data.has("camp_sites") and not CampSites.valid_sites(data.camp_sites,world):
		return false
	if data.has("caravan"):
		var neighbours:=func(cell: int): return Journey.neighbours(cell,Journey.WORLD)
		if not Caravans.valid_state(data.caravan,world,data.get("camp_sites",{}),int(data.time),neighbours):
			return false
	if data.has("staff") and not SettlementStaff.valid_staff(data.staff,data.get("camp_sites",{}),data.get("people",{}),data.get("companion",{})):
		return false
	if data.has("households") and not Households.valid_state(data.households,data.get("camp_sites",{}),data.get("people",{}),data.get("companion",{}),data.get("staff",{})):
		return false
	if data.has("work_days") and not SettlementWork.valid_days(data.work_days,data.get("camp_sites",{}),int(data.time)):
		return false
	if data.has("work_reports") and not SettlementWork.valid_reports(data.work_reports,data.get("work_days",{})):
		return false
	if data.has("stall_days") and not SettlementTrade.valid_days(data.stall_days,data.get("camp_sites",{}),int(data.time)):
		return false
	if data.has("garden_days") and not Settlements.valid_days(data.garden_days,data.get("camp_sites",{}),int(data.time)):
		return false
	if data.has("settlement_names") and not Settlements.valid_names(data.settlement_names,data.get("camp_sites",{})):
		return false
	if data.has("charters") and not TownFounding.valid_state(data.charters,data.get("camp_sites",{}),data.get("settlement_names",{}),int(data.time)):
		return false
	if data.has("caches") and not GroundCache.valid_caches(data.caches,world,data.get("camp_sites",{}),data.get("charters",{})):
		return false
	if int(world.land[int(data.p)])==4 or int(world.tile[int(data.p)]) in [10,21]:
		return false
	if data.local>=0:
		if data.get("charters",{}).has(str(int(data.p))):
			return true
		for c in world.cities:
			if int(c.p)==int(data.p):
				return true
		return false
	return true

static func read_one(path: String) -> Dictionary:
	if FileAccess.file_exists(path):
		var document:=JSON.new()
		if document.parse(FileAccess.get_file_as_string(path))!=OK or not valid(document.data):
			return {}
		return normalize(document.data)
	return {}

static func normalize(parsed: Dictionary) -> Dictionary:
	if parsed.has("hotseat"):
		parsed.hotseat.player=int(parsed.hotseat.player)
		normalize(parsed.hotseat.other)
	for cell in parsed.get("work_reports",{}):
		var snapshot: Dictionary=parsed.work_reports[cell]
		snapshot.food=int(snapshot.food)
		for id in snapshot.output:
			snapshot.output[id]=int(snapshot.output[id])
	for entry in parsed.get("chronicle",[]):
		entry.time=int(entry.time)
	for cell in parsed.get("traps",{}):
		parsed.traps[cell]=int(parsed.traps[cell])
	for cell in parsed.get("charters",{}):
		parsed.charters[cell]=int(parsed.charters[cell])
	if parsed.has("caravan"):
		parsed.caravan.started=int(parsed.caravan.started)
		for index in parsed.caravan.route.size():
			parsed.caravan.route[index]=int(parsed.caravan.route[index])
	if parsed.has("delivery"):
		for key in ["to","from","issued"]:
			parsed.delivery[key]=int(parsed.delivery[key])
	for cell in parsed.get("stall_days",{}):
		parsed.stall_days[cell]=int(parsed.stall_days[cell])
	for cell in parsed.get("work_days",{}):
		parsed.work_days[cell]=int(parsed.work_days[cell])
	for cell in parsed.get("garden_days",{}):
		parsed.garden_days[cell]=int(parsed.garden_days[cell])
	for cell in parsed.get("caches",{}):
		for id in parsed.caches[cell]:
			parsed.caches[cell][id]=int(parsed.caches[cell][id])
	if not parsed.has("town_seen"):
		parsed.town_seen={}
	if not parsed.has("camp_sites"):
		parsed.camp_sites={}
	for k in parsed.keys():
		if typeof(parsed[k])==TYPE_FLOAT:
			parsed[k]=int(parsed[k])
	for k in parsed.searches.keys():
		parsed.searches[k]=int(parsed.searches[k])
	if not parsed.has("items"):
		parsed.items={}
	for id in parsed.items.keys():
		parsed.items[id]=int(parsed.items[id])
	if not parsed.has("item_harvest"):
		parsed.item_harvest={}
	if not parsed.has("event_meter"):
		parsed.event_meter=0
	if not parsed.has("event_rng"):
		parsed.event_rng=1
	if not parsed.has("event_last"):
		parsed.event_last=-1
	if not parsed.has("coins"):
		parsed.coins=8
	if not parsed.has("markets"):
		parsed.markets={}
	if not parsed.has("people"):
		parsed.people={}
	if not parsed.has("combat"):
		parsed.combat={"active":false,"enemy":0,"hp":0,"max_hp":0,"intent":"attack","turn":0,"rng":1}
	for key in parsed.item_harvest.keys():
		parsed.item_harvest[key]=int(parsed.item_harvest[key])
	for key in parsed.markets.keys():
		parsed.markets[key].day=int(parsed.markets[key].day)
		parsed.markets[key].coins=int(parsed.markets[key].coins)
		for id in parsed.markets[key].stock.keys():
			parsed.markets[key].stock[id]=int(parsed.markets[key].stock[id])
	for key in parsed.people.keys():
		parsed.people[key].last_talk_day=int(parsed.people[key].last_talk_day)
		if parsed.people[key].has("last_aid"):
			parsed.people[key].last_aid=int(parsed.people[key].last_aid)
		if parsed.people[key].has("last_shift"):
			parsed.people[key].last_shift=int(parsed.people[key].last_shift)
		parsed.people[key].trust=Residents.trust_for(parsed.people[key])
	for field in ["enemy","hp","max_hp","turn","rng"]:
		parsed.combat[field]=int(parsed.combat[field])
	return parsed

static func restore(path: String) -> Dictionary:
	var primary := read_one(path)
	return read_one(path+".bak") if primary.is_empty() else primary

static func write(path: String, data: Dictionary) -> bool:
	if not valid(data):
		return false
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	if read_one(path+".tmp").is_empty():
		return false
	if not read_one(path).is_empty():
		if DirAccess.rename_absolute(path,path+".bak")!=OK:
			return false
	elif FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:
		return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK
