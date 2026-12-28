extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Inventory = preload("res://scripts/services/inventory.gd")

static func name_for(game) -> String:
	return str(game.state.get("settlement_names",{}).get(str(game.state.p),"Свой лагерь"))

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

static func harvest_error(game) -> String:
	if not CampSites.built(game,"garden") or game.combat_active():
		return "Собрать урожай можно на своём огороде."
	var last: int=game.state.get("garden_days",{}).get(str(game.state.p),0)
	if last>=floori(int(game.state.time)/128.0):
		return "Урожай созреет завтра."
	if game.ap()<4 or not Inventory.can_add(game.state,"berries",2):
		return "Для урожая нужны 1 ОХ и место для двух порций ягод."
	return ""

static func harvest(game) -> String:
	var error:=harvest_error(game)
	if not error.is_empty():
		return error
	Inventory.add(game.state,"berries",2)
	if not game.state.has("garden_days"):
		game.state.garden_days={}
	game.state.garden_days[str(game.state.p)]=floori(int(game.state.time)/128.0)
	game.state.time+=4
	return "Урожай · ягоды +2 · −1 ОХ"

static func valid_days(value: Variant, sites: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	for cell in value:
		if not sites.get(cell,{}).has("garden") or not Inventory.whole(value[cell],0,floori(time/128.0)):
			return false
	return true
