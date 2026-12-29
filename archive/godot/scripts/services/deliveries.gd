extends RefCounted

const Residents = preload("res://scripts/services/residents.gd")
const Town = preload("res://scripts/town_layout.gd")
const Clock = preload("res://scripts/services/clock.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Chronicle = preload("res://scripts/services/chronicle.gd")

static func current(game) -> Dictionary:
	return game.state.get("delivery",{})

static func city_name(game, cell: int) -> String:
	for city in game.world().cities:
		if int(city.p)==cell: return city.name
	return ""

static func destination(game) -> String:
	return city_name(game,int(current(game).get("to",-1)))

static func distance(game) -> int:
	var to:=int(current(game).get("to",-1))
	if to<0:
		return 0
	var width: int=game.WORLD.x
	var first:=axial(int(game.state.p),width)
	var finish:=axial(to,width)
	var delta:=finish-first
	return maxi(absi(delta.x),maxi(absi(delta.y),absi(delta.x+delta.y)))

static func axial(cell: int, width: int) -> Vector2i:
	var row:=floori(float(cell)/width)
	return Vector2i(cell%width-floori(row/2.0),row)

static func offer_error(game) -> String:
	if not current(game).is_empty():
		return "Сначала доставьте действующее письмо."
	if not Residents.can_talk_here(game) or Residents.trust(game)<1:
		return "Нужно знакомство с жителем."
	if int(game.state.get("last_delivery_day",-1))>=Residents.today(game):
		return "Следующее письмо можно взять завтра."
	return ""

static func accept(game) -> String:
	var error:=offer_error(game)
	if not error.is_empty(): return error
	var cities: Array=game.world().cities
	var to:=int(cities[(Residents.city_index(game)+1)%cities.size()].p)
	game.state.delivery={"from":int(game.state.p),"to":to,"issued":Residents.today(game)}
	return "Письмо для города %s. Передайте его на рынке или жителю." % destination(game)

static func at_destination(game) -> bool:
	var delivery:=current(game)
	return not delivery.is_empty() and game.inside() and int(delivery.to)==int(game.state.p) and (game.position()==Town.MARKET or Residents.can_talk_here(game))

static func complete(game) -> String:
	if not at_destination(game):
		return "Письмо нужно передать в месте назначения."
	if game.ap()<4:
		return "Для передачи письма нужен 1 ОХ."
	var today:=Residents.today(game)
	var reward:=6 if int(current(game).issued)==today else 4
	game.state.coins+=reward
	game.state.delivery_count=mini(1000000,int(game.state.get("delivery_count",0))+1)
	game.state.last_delivery_day=today
	game.state.erase("delivery")
	Clock.spend(game.state,4)
	var result:="Письмо доставлено · +%d монет · −1 ОХ" % reward
	Chronicle.record(game.state,"delivery",result)
	return result

static func abandon(game) -> String:
	if current(game).is_empty():
		return "Писем в пути нет."
	game.state.erase("delivery")
	game.state.last_delivery_day=Residents.today(game)
	return "Вы отказались от доставки."

static func valid_state(value: Variant, world: Dictionary, time: int) -> bool:
	if not value is Dictionary or not Inventory.whole(value.get("issued"),0,floori(time/128.0)):
		return false
	var cities: Dictionary={}
	for city in world.cities:
		cities[int(city.p)]=true
	return Inventory.whole(value.get("from"),0,874) and Inventory.whole(value.get("to"),0,874) and int(value.from)!=int(value.to) and cities.has(int(value.from)) and cities.has(int(value.to))
