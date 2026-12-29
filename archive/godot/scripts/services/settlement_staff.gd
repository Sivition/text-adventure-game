extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Companions = preload("res://scripts/services/companions.gd")
const Residents = preload("res://scripts/services/residents.gd")

static func at_site(game) -> Dictionary:
	if not CampSites.built(game,"hall"):
		return {}
	return game.state.get("staff",{}).get(str(game.state.p),{})

static func assign(game) -> String:
	var person:=Companions.current(game)
	if not CampSites.built(game,"hall") or game.combat_active() or person.is_empty():
		return "Для назначения нужны спутник и общий зал."
	if not at_site(game).is_empty():
		return "В этом зале уже есть смотритель."
	if not game.state.has("staff"): game.state.staff={}
	game.state.staff[str(game.state.p)]=game.state.companion
	game.state.erase("companion")
	return "%s остаётся смотрителем лагеря." % person.name

static func recall(game) -> String:
	var worker:=at_site(game)
	if worker.is_empty() or game.combat_active():
		return "Смотрителя можно позвать из общего зала."
	if not Companions.current(game).is_empty():
		return "Сначала освободите место спутника."
	game.state.companion=worker
	game.state.staff.erase(str(game.state.p))
	if game.state.staff.is_empty():
		game.state.erase("staff")
	return "%s снова отправляется с вами." % Residents.by_id(worker.id).name

static func request_aid(game) -> String:
	var worker:=at_site(game)
	if worker.is_empty() or game.combat_active():
		return "Поручение можно дать смотрителю в общем зале."
	return Companions.assist_person(game,worker)

static func valid_staff(value: Variant, sites: Dictionary, people: Dictionary, companion: Dictionary) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	var occupied: Dictionary={}
	if companion.has("home"):
		occupied[companion.home]=true
	for cell in value:
		var worker: Variant=value[cell]
		if not sites.get(cell,{}).has("hall") or not Companions.valid_state(worker,people):
			return false
		if occupied.has(worker.home):
			return false
		occupied[worker.home]=true
	return true
