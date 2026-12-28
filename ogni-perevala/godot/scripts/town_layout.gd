extends RefCounted

const GATE := 123
const INN := 41
const MARKET := 71
const WELL := 85
const TOWER := 86
const OWN_HALL := 86
const OWN_GARDEN := 85
const OWN_HOUSING := 41
const OWN_EXPANSION := 98
const OWN_WELL := 84
const SITES := {
	INN:{"tile":35,"name":"Постоялый двор"},
	45:{"tile":17,"name":"Мельница"},
	MARKET:{"tile":34,"name":"Рынок"},
	WELL:{"tile":48,"name":"Колодец"},
	TOWER:{"tile":16,"name":"Дозорная башня"},
	GATE:{"tile":19,"name":"Ворота"},
}
const OWN_SITES := {
	OWN_HOUSING:{"tile":35,"name":"Жилой дом"},
	45:{"tile":17,"name":"Верстак"},
	MARKET:{"tile":34,"name":"Торговый навес"},
	OWN_GARDEN:{"tile":11,"name":"Огород"},
	OWN_HALL:{"tile":14,"name":"Общий зал"},
	GATE:{"tile":19,"name":"Ворота"},
}
const ROUTES := [
	[123,110,97,84,71,58,45,32,19,6],
	[71,70,69,56,42,41,40,39],
	[71,72,86,87,88,89,90],
]
const OWN_ROUTES := [
	[GATE,110,97,84,MARKET,58,45],
	[MARKET,70,69,56,42,OWN_HOUSING],
	[MARKET,72,OWN_HALL,OWN_GARDEN,98],
]
const DECOR := {
	16:8, 24:9, 29:9, 31:36, 34:8, 36:8, 38:9,
	43:37, 46:11, 48:8, 50:9, 54:38, 56:39, 59:33, 61:8,
	65:9, 68:32, 73:37, 74:39, 77:9, 81:9, 83:36,
	94:9, 96:38, 98:40, 100:8, 105:9, 108:8, 113:9,
	118:8, 120:9, 125:8, 128:8, 132:9, 136:9, 140:8,
}
const GRASS := [Color("#44533a"),Color("#4c5d40"),Color("#526244"),Color("#49593e")]
const PAVING := [Color("#665747"),Color("#6b5b4a"),Color("#716050")]
const OWN_DECOR := {
	17:8, 24:9, 28:8, 34:8, 36:8, 51:9, 53:9, 57:36, 60:33,
	65:8, 75:37, 77:9, 80:8, 87:39, 93:9, 96:38, 101:9,
	108:8, 111:36, 113:9, 117:8, 128:8, 132:9, 137:8, 140:8,
}

static func resident_cell(game) -> int:
	# The resident walks between the gate road, square and inn as phases change.
	var phase:=floori(int(game.state.time)/32.0)%4
	return [97,97,70,INN][phase]

static func is_road(cell: int, private_town: bool = false) -> bool:
	for route in OWN_ROUTES if private_town else ROUTES:
		if cell in route:
			return true
	return false

static func owned(game) -> bool:
	return game.state.get("charters",{}).has(str(game.state.p))

static func sites(game) -> Dictionary:
	if not owned(game):
		return SITES
	var result:=OWN_SITES.duplicate()
	var buildings: Dictionary=game.state.get("camp_sites",{}).get(str(game.state.p),{})
	if buildings.has("housing_expansion"):
		result[OWN_EXPANSION]={"tile":38,"name":"Второй жилой дом"}
	if buildings.has("council"):
		result[OWN_HALL]={"tile":37,"name":"Ратуша"}
		result[OWN_WELL]={"tile":48,"name":"Городской колодец"}
	return result

static func at_owned_services(game) -> bool:
	if not game.inside() or not owned(game):
		return false
	var cell: int=game.position()
	return cell in [OWN_HALL,MARKET,OWN_HOUSING,OWN_GARDEN] or (cell==OWN_EXPANSION and sites(game).has(cell))
