extends RefCounted

const Journey = preload("res://scripts/journey.gd")
const Storage = preload("res://scripts/storage.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
const Town = preload("res://scripts/town_layout.gd")
const Deliveries = preload("res://scripts/services/deliveries.gd")
const Journal = preload("res://scripts/services/journey_log.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")

static func path(game, destination: int) -> Array[int]:
	var origin: int=game.position()
	var queue: Array[int]=[origin]
	var parent: Dictionary={origin:-1}
	var cursor:=0
	while cursor<queue.size():
		var cell:=queue[cursor]
		cursor+=1
		if cell==destination:
			var route: Array[int]=[]
			while cell!=origin:
				route.push_front(cell)
				cell=parent[cell]
			return route
		for next in Journey.neighbours(cell,game.dimensions()):
			if next<0 or parent.has(next) or (not game.inside() and not Caravans.open_cell(game.world(),next)):
				continue
			queue.append(next)
			parent[next]=cell
	return []

static func resolve(game):
	for turn in 18:
		if not game.combat_active(): break
		var move:="endure" if game.ap()<4 or game.state.stamina<2 else "retreat"
		game.combat_action(move)

static func reach(game, cell: int) -> bool:
	var route:=path(game,cell)
	for step in route:
		game.walk(step)
		resolve(game)
		if game.position()!=step:
			game.rest()
			resolve(game)
			game.walk(step)
			resolve(game)
		if game.position()!=step:
			return false
	return game.position()==cell

static func run(save_path: String) -> String:
	var game=Journey.new()
	game.begin(0,"Инженер","Проверка похода")
	var camp: int=game.position()
	for id in ["branch","stone","berries"]:
		game.gather_item(id)
		resolve(game)
	if not CampSites.at_site(game):
		game.build_camp("site")
		resolve(game)
	if not CampSites.at_site(game):
		return "Не удалось построить первую стоянку."
	var first:=int(game.world().cities[0].p)
	if not reach(game,first):
		return "Не удалось дойти до первого города."
	game.passage()
	if not game.inside() or not reach(game,Town.resident_cell(game)):
		return "Не удалось встретить жителя."
	game.talk_to_resident()
	game.help_resident()
	if not reach(game,Town.resident_cell(game)) or not game.resident().get("completed",false):
		return "Просьба жителя осталась незаконченной."
	Deliveries.accept(game)
	if Deliveries.current(game).is_empty():
		return "Не удалось получить письмо."
	var destination:=int(Deliveries.current(game).to)
	if not reach(game,Town.GATE):
		return "Не получилось вернуться к воротам."
	game.passage()
	if not reach(game,destination):
		return "Не получилось пройти маршрут доставки."
	game.passage()
	if not reach(game,Town.MARKET):
		return "Не получилось дойти до рынка."
	if game.ap()<4: game.rest()
	if not Deliveries.complete(game).contains("доставлено"):
		return "Рынок не принял письмо."
	if not Journal.claim(game).contains("завершён"):
		return "Журнал не засчитал первый поход."
	if not Storage.write(save_path,game.state):
		return "Первый поход не сохранился."
	var saved:=Storage.restore(save_path)
	DirAccess.remove_absolute(save_path)
	if not saved.get("first_journey_reward",false) or not saved.camp_sites.has(str(camp)):
		return "После загрузки потеряна стоянка или награда."
	return ""
