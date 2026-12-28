extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const Residents = preload("res://scripts/services/residents.gd")
const PRICES := {"branch":1,"stone":2,"fiber":1,"herb":3}

static func sale_error(game, id: String) -> String:
	if not CampSites.built(game,"stall") or game.combat_active():
		return "Для обмена нужен торговый навес."
	if not PRICES.has(id):
		return "Путники не покупают этот товар."
	if int(game.state.get("stall_days",{}).get(str(game.state.p),-1))>=Residents.today(game):
		return "Сегодня покупатель уже ушёл."
	if game.ap()<4:
		return "Для сделки нужен 1 ОХ."
	if int(GroundCache.items_at(game).get(id,0))<1:
		return "На складе нет этого товара."
	return ""

static func sell(game, id: String) -> String:
	var error:=sale_error(game,id)
	if not error.is_empty():
		return error
	var day:=Residents.today(game)
	var state: Dictionary=game.state
	var stock: Dictionary={"items":GroundCache.items_at(game)}
	Inventory.remove(stock,id)
	if stock.items.is_empty():
		state.caches.erase(GroundCache.key(game))
		if state.caches.is_empty(): state.erase("caches")
	if not state.has("stall_days"): state.stall_days={}
	state.stall_days[str(state.p)]=day
	Clock.spend(state,4)
	state.coins+=int(PRICES[id])
	return "Путник купил «%s» · +%d монет · −1 ОХ" % [Inventory.item(id).name,PRICES[id]]

static func valid_days(value: Variant, sites: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("stall") or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
