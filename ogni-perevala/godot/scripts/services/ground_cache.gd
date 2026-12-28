extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Town = preload("res://scripts/town_layout.gd")
const MAX_LOCATIONS := 1000
const STORAGE_CAPACITY := 54.0
const CITY_CAPACITY := 72.0

static func capacity_at(game) -> float:
	if CampSites.built(game,"council"):
		return CITY_CAPACITY
	return STORAGE_CAPACITY if CampSites.built(game,"storage") else Inventory.CAPACITY

static func key(game) -> String:
	return "%d/%d" % [int(game.state.p),-1 if Town.at_owned_services(game) else int(game.state.local)]

static func items_at(game) -> Dictionary:
	return game.state.get("caches",{}).get(key(game),{})

static func transfer(game, id: String, taking: bool) -> String:
	var state: Dictionary=game.state
	var location:=key(game)
	var items: Dictionary=items_at(game)
	var cache: Dictionary={"items":items}
	var source:=cache if taking else state
	var target:=state if taking else cache
	var limit:=Inventory.CAPACITY if taking else capacity_at(game)
	if not Inventory.can_remove(source,id):
		return "Здесь нет этого предмета."
	if not Inventory.can_add(target,id,1,limit):
		return "Для предмета не хватает места."
	if not taking and items.is_empty() and state.get("caches",{}).size()>=MAX_LOCATIONS:
		return "В походе уже слишком много мест с припасами."
	Inventory.add(target,id,1,limit)
	Inventory.remove(source,id)
	if items.is_empty():
		state.caches.erase(location)
		if state.caches.is_empty():
			state.erase("caches")
	else:
		if not state.has("caches"): state.caches={}
		state.caches[location]=items
	return "%s · %s ×1" % ["В рюкзаке" if taking else "Оставлено на клетке",Inventory.item(id).name]

static func valid_caches(value: Variant, world: Dictionary, camp_sites: Dictionary = {}, charters: Dictionary = {}) -> bool:
	if not value is Dictionary or value.size()>MAX_LOCATIONS:
		return false
	var cities: Dictionary={}
	for city in world.cities:
		cities[int(city.p)]=true
	for address in value:
		if not address is String:
			return false
		var parts: PackedStringArray=address.split("/")
		if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return false
		var cell:=int(parts[0])
		var local:=int(parts[1])
		if address!="%d/%d" % [cell,local] or cell<0 or cell>=world.land.size() or local< -1 or local>=143:
			return false
		if int(world.land[cell])==4 or int(world.tile[cell]) in [10,21] or (local>=0 and not cities.has(cell) and not charters.has(str(cell))):
			return false
		var buildings: Dictionary=camp_sites.get(str(cell),{}) if local==-1 else {}
		var limit:=CITY_CAPACITY if buildings.has("council") else (STORAGE_CAPACITY if buildings.has("storage") else Inventory.CAPACITY)
		if not Inventory.valid_items(value[address],limit) or value[address].is_empty():
			return false
	return true
