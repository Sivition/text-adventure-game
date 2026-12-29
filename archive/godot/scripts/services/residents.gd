extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const TownLayout = preload("res://scripts/town_layout.gd")
const PEOPLE = preload("res://assets/residents.json")
const REQUESTS := ["berries","herb","fiber","stone","rope"]
const HELP_TIME := 4
const TRUST_MIN := -5
const TRUST_MAX := 8
const TRUST_DISCOUNT := 5
const TRUST_SURCHARGE := -3

static func key(game) -> String:
	return "%d-%d" % [int(game.state.region),int(game.state.p)]

static func city_index(game) -> int:
	for i in game.world().cities.size():
		if int(game.world().cities[i].p)==int(game.state.p):
			return i
	return 0

static func can_talk_here(game) -> bool:
	return game.inside() and game.position()==TownLayout.resident_cell(game) and not game.city_name().is_empty() and not is_away(game)

static func is_away(game) -> bool:
	var home:=key(game)
	if game.state.get("companion",{}).get("home")==home:
		return true
	for worker in game.state.get("staff",{}).values():
		if worker.home==home:
			return true
	for household in game.state.get("households",{}).values():
		if household.has(home):
			return true
	return false

static func identity(region: int, index: int, established: bool) -> int:
	if not established and region==1 and index in [2,3]:
		return 6+index-2
	return posmod(region*2+index,6)

static func by_id(id: String) -> Dictionary:
	for person in PEOPLE.data:
		if person.id==id:
			return person
	return {}

static func trust_for(progress: Dictionary) -> int:
	return int(progress.get("trust",3 if progress.get("completed",false) else 0))

static func trust(game) -> int:
	return trust_for(game.state.get("people",{}).get(key(game),{}))

static func description(value: int) -> String:
	if value>=TRUST_DISCOUNT:
		return "Считает своим"
	if value>=2:
		return "Рад встрече"
	if value<=TRUST_SURCHARGE:
		return "Держит обиду"
	if value<0:
		return "Насторожен"
	return "Присматривается"

static func today(game) -> int:
	return floori(int(game.state.time)/128.0)

static func profile(game) -> Dictionary:
	if not can_talk_here(game):
		return {}
	var index := city_index(game)
	var person_key := key(game)
	if not game.state.people.has(person_key):
		var request_index := posmod(int(game.state.region)+index,REQUESTS.size())
		var id: String=PEOPLE.data[identity(int(game.state.region),index,false)].id
		game.state.people[person_key]={"request":REQUESTS[request_index],"completed":false,"last_talk_day":-1,"trust":0,"id":id}
	var progress: Dictionary=game.state.people[person_key]
	var fallback: String=PEOPLE.data[identity(int(game.state.region),index,true)].id
	var person:=by_id(str(progress.get("id",fallback)))
	return {"id":str(person.id),"name":str(person.name),"role":str(person.role),"greeting":str(person.greeting),
		"request":str(progress.request),"completed":bool(progress.completed),
		"last_talk_day":int(progress.last_talk_day),"reward":3+index%3,"trust":trust_for(progress),
		"banter":str(person.banter),"rebuff":str(person.rebuff),"story":str(person.story),"thanks":str(person.thanks),
		"tease_line":str(person.tease_line),"personality":str(person.personality),"skill":str(person.skill),
		"level":int(person.level),"strength":int(person.strength),"wits":int(person.wits)}

static func talk(game, tone: String = "friendly") -> String:
	if not can_talk_here(game):
		return "Встаньте на одну клетку с жителем."
	if tone not in ["friendly","tease"]:
		return "Этот ответ недоступен."
	var person := profile(game)
	var day := today(game)
	var progress: Dictionary=game.state.people[key(game)]
	if int(progress.last_talk_day)==day:
		return "Вы уже поговорили с %s сегодня." % str(person.name)
	progress.last_talk_day=day
	var previous: int=person.trust
	var change:=1
	var line: String=person.greeting
	if tone=="tease":
		change=2 if previous>=2 else -1
		line=person.banter if change>0 else person.rebuff
	elif previous>=TRUST_DISCOUNT:
		line=person.story
	progress.trust=clampi(previous+change,TRUST_MIN,TRUST_MAX)
	var note:="Ваше общее дело уже завершено." if person.completed else "Просьба · %s ×1." % str(Inventory.item(str(person.request)).name)
	return "%s · %s\n%s %s" % [person.name,line,note,trust_change(int(progress.trust)-previous)]

static func trust_change(change: int) -> String:
	return "Доверие %+d." % change if change!=0 else ""

static func help_error(game) -> String:
	if not can_talk_here(game):
		return "Встаньте на одну клетку с жителем."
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
	var previous:=trust_for(progress)
	progress.completed=true
	progress.trust=mini(TRUST_MAX,previous+3)
	game.state.coins=int(game.state.coins)+int(person.reward)
	Clock.spend(game.state,HELP_TIME)
	return "%s · %s\n+%d монет, −1 ОХ. %s" % [person.name,person.thanks,int(person.reward),trust_change(int(progress.trust)-previous)]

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
		if progress.has("trust") and not whole(progress.trust,TRUST_MIN,TRUST_MAX):
			return false
		if progress.has("last_aid") and not whole(progress.last_aid,-1,current_day):
			return false
		if progress.has("last_shift") and not whole(progress.last_shift,-1,current_day):
			return false
		if progress.has("id"):
			var index:=0
			for city in worlds[r].cities:
				if int(city.p)==p: break
				index+=1
			if progress.id not in [PEOPLE.data[identity(r,index,true)].id,PEOPLE.data[identity(r,index,false)].id]:
				return false
	return true

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=low and value<=high and floor(value)==value
