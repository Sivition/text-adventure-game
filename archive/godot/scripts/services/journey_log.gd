extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const REWARD := 8

static func milestones(game) -> Array[Dictionary]:
	var visited:=false
	for map in game.state.get("town_seen",{}).values():
		if not map.is_empty():
			visited=true
			break
	var helped:=false
	for person in game.state.get("people",{}).values():
		if person.get("completed",false):
			helped=true
			break
	var founded: bool=not game.state.get("camp_sites",{}).is_empty()
	return [
		{"title":"Войти в поселение","hint":"Встаньте на городской гекс и выберите «Войти».","done":visited or game.inside()},
		{"title":"Помочь жителю","hint":"Найдите собеседника на городской карте и принесите то, о чём он просит.","done":helped},
		{"title":"Доставить письмо","hint":"После знакомства возьмите письмо у жителя и передайте его в городе назначения.","done":int(game.state.get("delivery_count",0))>0},
		{"title":"Разбить постоянную стоянку","hint":"За городом откройте «Действия». Понадобятся две ветки и камень.","done":founded},
	]

static func claim_error(game) -> String:
	if game.state.get("first_journey_reward",false):
		return "Награда за первый поход уже получена."
	if game.combat_active():
		return "Вернитесь к журналу после схватки."
	for entry in milestones(game):
		if not entry.done:
			return "Сначала завершите цели первого похода."
	return ""

static func claim(game) -> String:
	var error:=claim_error(game)
	if not error.is_empty(): return error
	game.state.first_journey_reward=true
	game.state.coins+=REWARD
	return "Первый поход завершён · +%d монет. Стоянку можно развить в поселение." % REWARD

static func valid_state(data: Dictionary) -> bool:
	if data.has("first_journey_reward") and not data.first_journey_reward is bool:
		return false
	return not data.has("delivery_count") or Inventory.whole(data.delivery_count,0,1000000)
