extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Households = preload("res://scripts/services/households.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Clock = preload("res://scripts/services/clock.gd")
const Chronicle = preload("res://scripts/services/chronicle.gd")
const COST := 12

static func registered(game) -> bool:
	return game.state.get("charters",{}).has(str(game.state.p))

static func error_at_site(game) -> String:
	var cell:=str(game.state.p)
	if registered(game):
		return "Посёлок уже основан."
	if not CampSites.built(game,"stall") or game.combat_active():
		return "Для основания посёлка нужен торговый навес."
	if not game.state.get("settlement_names",{}).has(cell):
		return "Сначала дайте лагерю имя."
	if Households.at_site(game).size()<Households.LIMIT:
		return "Для посёлка нужны два постоянных жителя."
	if not game.state.get("work_days",{}).has(cell) or not game.state.get("stall_days",{}).has(cell):
		return "Сначала проведите рабочий день и продайте товар путнику."
	if int(GroundCache.items_at(game).get("berries",0))<2:
		return "Оставьте в местном складе две порции еды."
	if int(game.state.coins)<COST or game.ap()<4:
		return "Оформление требует 12 монет и 1 ОХ."
	return ""

static func found(game) -> String:
	var error:=error_at_site(game)
	if not error.is_empty(): return error
	if not game.state.has("charters"): game.state.charters={}
	game.state.charters[str(game.state.p)]=Residents.today(game)
	game.state.coins-=COST
	Clock.spend(game.state,4)
	var result:="Основан посёлок «%s» · −12 монет · −1 ОХ" % game.state.settlement_names[str(game.state.p)]
	Chronicle.record(game.state,"settlement",result)
	return result

static func valid_state(value: Variant, sites: Dictionary, names: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("stall") or not names.has(cell) or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
