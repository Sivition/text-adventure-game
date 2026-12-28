extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const Companions = preload("res://scripts/services/companions.gd")
const Residents = preload("res://scripts/services/residents.gd")
const LIMIT := 2
const EXPANDED_LIMIT := 4

static func capacity(game) -> int:
	return EXPANDED_LIMIT if CampSites.built(game,"housing_expansion") else LIMIT

static func at_site(game) -> Dictionary:
	if not CampSites.built(game,"housing"):
		return {}
	return game.state.get("households",{}).get(str(game.state.p),{})

static func settle(game) -> String:
	var person:=Companions.current(game)
	if not CampSites.built(game,"housing") or game.combat_active() or person.is_empty():
		return "Для переселения нужны жилой дом и спутник."
	if at_site(game).size()>=capacity(game):
		return "В жилых домах уже нет свободных мест."
	var cell:=str(game.state.p)
	if not game.state.has("households"): game.state.households={}
	if not game.state.households.has(cell): game.state.households[cell]={}
	var assignment: Dictionary=game.state.companion
	game.state.households[cell][assignment.home]=assignment
	game.state.erase("companion")
	return "%s получает место в жилом доме." % person.name

static func recall(game, home: String) -> String:
	var households:=at_site(game)
	if not households.has(home) or game.combat_active():
		return "Этого жителя здесь нет."
	if not Companions.current(game).is_empty():
		return "Сначала освободите место спутника."
	game.state.companion=households[home]
	households.erase(home)
	if households.is_empty():
		game.state.households.erase(str(game.state.p))
		if game.state.households.is_empty(): game.state.erase("households")
	return "%s снова отправляется с вами." % Residents.by_id(game.state.companion.id).name

static func request_aid(game, home: String) -> String:
	var households:=at_site(game)
	if not households.has(home) or game.combat_active():
		return "Поручение можно дать при встрече с жителем."
	return Companions.assist_person(game,households[home])

static func valid_state(value: Variant, sites: Dictionary, people: Dictionary, companion: Dictionary, staff: Dictionary) -> bool:
	if not value is Dictionary or value.size()>sites.size():
		return false
	var occupied: Dictionary={}
	if companion.has("home"): occupied[companion.home]=true
	for worker in staff.values():
		occupied[worker.home]=true
	for cell in value:
		var residents: Variant=value[cell]
		var buildings: Dictionary=sites.get(cell,{})
		var limit:=EXPANDED_LIMIT if buildings.has("housing_expansion") else LIMIT
		if not buildings.has("housing") or not residents is Dictionary or residents.is_empty() or residents.size()>limit:
			return false
		for home in residents:
			var assignment: Variant=residents[home]
			if not Companions.valid_state(assignment,people) or assignment.home!=home or occupied.has(home):
				return false
			occupied[home]=true
	return true
