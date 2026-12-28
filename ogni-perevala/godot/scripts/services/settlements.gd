extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")

static func name_for(game) -> String:
	return str(game.state.get("settlement_names",{}).get(str(game.state.p),"Свой лагерь"))

static func tracked_site(game) -> String:
	var sites: Dictionary=game.state.get("camp_sites",{})
	var current:=str(int(game.state.p))
	if sites.has(current): return current
	var best:=""
	for cell in sites:
		if best.is_empty() or sites[cell].size()>sites[best].size() or (sites[cell].size()==sites[best].size() and int(cell)<int(best)):
			best=cell
	return best

static func progress(game, cell: String) -> Array[Dictionary]:
	var state: Dictionary=game.state
	var sites: Dictionary=state.get("camp_sites",{})
	var built: Dictionary=sites.get(cell,{})
	var population: int=state.get("households",{}).get(cell,{}).size()
	var chartered: bool=state.get("charters",{}).has(cell)
	return [
		{"title":"Разбить стоянку","hint":"Выберите клетку вне города. Принесите две ветки и камень.","done":sites.has(cell)},
		{"title":"Построить общий зал","hint":"Устройте навес и кострище, затем постройте верстак и склад.","done":built.has("hall")},
		{"title":"Поселить двух жителей · %d/2" % mini(2,population),"hint":"Постройте жилой дом и предложите спутникам остаться в зале.","done":population>=2 or chartered},
		{"title":"Наладить хозяйство","hint":"Посадите огород, оставьте ягоды на складе, проведите рабочий день и продайте излишек.","done":state.get("stall_days",{}).has(cell) or chartered},
		{"title":"Основать посёлок","hint":"Дайте лагерю имя. Оставьте две порции еды на складе и подготовьте 12 монет.","done":chartered},
		{"title":"Построить ратушу","hint":"Постройте второй дом, поселите третьего жителя и оставьте три порции ягод в запасе.","done":built.has("council")},
	]

static func rename(game, entered: String) -> String:
	if not CampSites.built(game,"hall") or game.combat_active():
		return "Дать имя лагерю можно в общем зале."
	var title:=entered.strip_edges()
	if not valid_name(title):
		return "Нужно название от 1 до 28 знаков в одну строку."
	if not game.state.has("settlement_names"):
		game.state.settlement_names={}
	game.state.settlement_names[str(game.state.p)]=title
	return "Лагерь теперь называется «%s»." % title

static func valid_name(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length()>28 or value!=value.strip_edges():
		return false
	for index in value.length():
		if value.unicode_at(index)<32:
			return false
	return true

static func valid_names(value: Variant, sites: Dictionary) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("hall") or not valid_name(value[cell]):
			return false
	return true

static func harvest_error(game, to_storage: bool = false) -> String:
	if not CampSites.built(game,"garden") or game.combat_active():
		return "Собрать урожай можно на своём огороде."
	var last: int=game.state.get("garden_days",{}).get(str(game.state.p),0)
	if last>=floori(int(game.state.time)/128.0):
		return "Урожай созреет завтра."
	var target: Dictionary=game.state
	if to_storage:
		target={"items":GroundCache.items_at(game)}
	var capacity:=GroundCache.capacity_at(game) if to_storage else Inventory.CAPACITY
	if game.ap()<4 or not Inventory.can_add(target,"berries",2,capacity):
		return "Для урожая нужны 1 ОХ и место для двух порций ягод."
	return ""

static func harvest(game, to_storage: bool = false) -> String:
	var error:=harvest_error(game,to_storage)
	if not error.is_empty():
		return error
	if to_storage:
		var stock: Dictionary={"items":GroundCache.items_at(game)}
		Inventory.add(stock,"berries",2,GroundCache.capacity_at(game))
		if not game.state.has("caches"): game.state.caches={}
		game.state.caches[GroundCache.key(game)]=stock.items
	else:
		Inventory.add(game.state,"berries",2)
	if not game.state.has("garden_days"):
		game.state.garden_days={}
	game.state.garden_days[str(game.state.p)]=floori(int(game.state.time)/128.0)
	Clock.spend(game.state,4)
	return "Урожай · ягоды +2 · −1 ОХ"

static func valid_days(value: Variant, sites: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("garden") or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
