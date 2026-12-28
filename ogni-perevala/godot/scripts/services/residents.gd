extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const PEOPLE = preload("res://assets/residents.json")
const REQUESTS := ["berries","herb","fiber","stone","rope"]
const HELP_TIME := 4

static func key(game) -> String:
	return "%d-%d" % [int(game.state.region),int(game.state.p)]

static func city_index(game) -> int:
	for i in game.world().cities.size():
		if int(game.world().cities[i].p)==int(game.state.p):
			return i
	return 0

static func can_talk_here(game) -> bool:
	return game.inside() and not game.city_name().is_empty()

static func profile(game) -> Dictionary:
	if not can_talk_here(game):
		return {}
	var index := city_index(game)
	var person: Dictionary=PEOPLE.data[posmod(int(game.state.region)*2+index,PEOPLE.data.size())]
	var person_key := key(game)
	if not game.state.people.has(person_key):
		var request_index := posmod(int(game.state.region)+index,REQUESTS.size())
		game.state.people[person_key]={"request":REQUESTS[request_index],"completed":false,"last_talk_day":-1}
	var progress: Dictionary=game.state.people[person_key]
	return {"name":str(person.name),"role":str(person.role),"greeting":str(person.greeting),
		"request":str(progress.request),"completed":bool(progress.completed),
		"last_talk_day":int(progress.last_talk_day),"reward":3+index%3}

static func talk(game) -> String:
	if not can_talk_here(game):
		return "Поговорить с жителем можно только в поселении."
	var person := profile(game)
	var day := floori(int(game.state.time)/128.0)
	var progress: Dictionary=game.state.people[key(game)]
	if int(progress.last_talk_day)==day:
		return "Вы уже поговорили с %s сегодня." % str(person.name)
	progress.last_talk_day=day
	if bool(person.completed):
		return "%s кивает вам. Ваше общее дело уже завершено." % str(person.name)
	return "%s · %s. %s Просит принести: %s ×1." % [str(person.name),str(person.role),str(person.greeting),str(Inventory.item(str(person.request)).name)]

static func help_error(game) -> String:
	if not can_talk_here(game):
		return "Помочь жителю можно только в поселении."
	var person := profile(game)
	if bool(person.completed):
		return "Вы уже выполнили просьбу этого жителя."
	if Inventory.count(game.state,str(person.request))<1:
		return "Для просьбы не хватает предмета: %s." % str(Inventory.item(str(person.request)).name)
	if game.ap()<HELP_TIME:
		return "Чтобы передать припасы, нужен 1 ОХ."
	return ""

static func help(game) -> String:
	var error := help_error(game)
	if not error.is_empty():
		return error
	var person := profile(game)
	Inventory.remove(game.state,str(person.request))
	var progress: Dictionary=game.state.people[key(game)]
	progress.completed=true
	game.state.coins=int(game.state.coins)+int(person.reward)
	game.state.time=int(game.state.time)+HELP_TIME
	return "%s получил припасы · +%d монет, −1 ОХ." % [str(person.name),int(person.reward)]

static func valid_people(value: Variant, region: int, time: int, worlds: Array) -> bool:
	if not value is Dictionary or value.size()>12:
		return false
	var current_day := floori(time/128.0)
	for person_key in value:
		if not person_key is String:
			return false
		var parts: PackedStringArray=person_key.split("-",false,1)
		if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return false
		var r:=int(parts[0])
		var p:=int(parts[1])
		if r!=region or r<0 or r>=worlds.size() or str(r)!=parts[0] or str(p)!=parts[1] or p<0 or p>=875:
			return false
		var is_city:=false
		for city in worlds[r].cities:
			if int(city.p)==p:
				is_city=true
		if not is_city:
			return false
		var progress: Variant=value[person_key]
		if not progress is Dictionary or not REQUESTS.has(progress.get("request")) or typeof(progress.get("completed"))!=TYPE_BOOL:
			return false
		if not whole(progress.get("last_talk_day"),-1,current_day):
			return false
	return true

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=low and value<=high and floor(value)==value
