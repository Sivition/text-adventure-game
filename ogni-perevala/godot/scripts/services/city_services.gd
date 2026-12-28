extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Clock = preload("res://scripts/services/clock.gd")

static func ration_error(game) -> String:
	if not CampSites.built(game,"council") or game.combat_active():
		return "Городская кухня открывается при ратуше."
	var stock:=GroundCache.items_at(game)
	if int(stock.get("berries",0))<3 or int(stock.get("fiber",0))<1:
		return "Кухне нужны три порции ягод и одно волокно на складе."
	if game.ap()<4 or not Inventory.can_add(game.state,"ration"):
		return "Нужны 1 ОХ и место в рюкзаке."
	return ""

static func pack_ration(game) -> String:
	var error:=ration_error(game)
	if not error.is_empty(): return error
	var key:=GroundCache.key(game)
	var stock: Dictionary={"items":GroundCache.items_at(game)}
	Inventory.add(game.state,"ration")
	Inventory.remove(stock,"berries",3)
	Inventory.remove(stock,"fiber")
	if stock.items.is_empty():
		game.state.caches.erase(key)
		if game.state.caches.is_empty(): game.state.erase("caches")
	Clock.spend(game.state,4)
	return "Городская кухня · паёк +1 · −1 ОХ"
