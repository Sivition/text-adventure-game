extends RefCounted

const CampSites = preload("res://scripts/services/camp_sites.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const Commerce = preload("res://scripts/services/commerce.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Clock = preload("res://scripts/services/clock.gd")
const SPEED := 4
const LOT := 2
const PRICE := 4
const GOODS := ["stone","herb"]

static func open_cell(world: Dictionary, cell: int) -> bool:
	return cell>=0 and cell<world.land.size() and int(world.land[cell])!=4 and int(world.tile[cell]) not in [10,21]

static func route_to_market(game) -> Array:
	var origin:=int(game.state.p)
	var world: Dictionary=game.world()
	var markets: Dictionary={}
	for city in world.cities:
		markets[int(city.p)]=true
	var pending: Array[int]=[origin]
	var previous: Dictionary={origin:-1}
	var cursor:=0
	while cursor<pending.size():
		var cell:=pending[cursor]
		cursor+=1
		if markets.has(cell) and cell!=origin:
			var route: Array[int]=[]
			while cell>=0:
				route.push_front(cell)
				cell=previous[cell]
			return route
		for next in game.neighbours(cell,game.WORLD):
			if not previous.has(next) and open_cell(world,next):
				previous[next]=cell
				pending.append(next)
	return []

static func current(game) -> Dictionary:
	return game.state.get("caravan",{})

static func send(game, id: String) -> String:
	if not CampSites.built(game,"stall") or game.combat_active():
		return "Груз отправляют от торгового навеса."
	if not current(game).is_empty():
		return "Сначала завершите предыдущую поставку."
	if id not in GOODS or int(GroundCache.items_at(game).get(id,0))<LOT:
		return "В запасе нужны две порции трав или камней."
	if game.ap()<4:
		return "На отправку нужен 1 ОХ."
	var route:=route_to_market(game)
	if route.size()<2:
		return "До городов нет проходимой дороги."
	var state: Dictionary=game.state
	var stock: Dictionary={"items":GroundCache.items_at(game)}
	Inventory.remove(stock,id,LOT)
	if stock.items.is_empty():
		state.caches.erase(GroundCache.key(game))
		if state.caches.is_empty(): state.erase("caches")
	Clock.spend(state,4)
	state.caravan={"route":route,"goods":id,"started":Residents.today(game)}
	return "Груз отправлен · %s ×2 · −1 ОХ" % Inventory.item(id).name

static func position(game) -> int:
	var run:=current(game)
	if run.is_empty(): return -1
	var travelled:=maxi(0,Residents.today(game)-int(run.started))*SPEED
	return int(run.route[mini(travelled,run.route.size()-1)])

static func description(game) -> String:
	var run:=current(game)
	if run.is_empty(): return ""
	var to:=int(run.route.back())
	var name: String=game.world().cities[Commerce.index_for(game,to)].name
	var remaining:=maxi(0,run.route.size()-1-(Residents.today(game)-int(run.started))*SPEED)
	return "Караван · %s · в пути %d дн." % [name,ceili(remaining/float(SPEED))] if remaining>0 else "Караван прибыл · "+name

static func collect(game) -> String:
	var run:=current(game)
	if run.is_empty() or int(game.state.p)!=int(run.route[0]) or not CampSites.built(game,"stall") or game.combat_active():
		return "Расчёт за груз доступен в месте отправления."
	var destination:=int(run.route.back())
	if position(game)!=destination:
		return "Караван ещё в пути."
	var market:=Commerce.market_at(game,destination)
	var id: String=run.goods
	if int(market.coins)<PRICE or int(market.stock[id])+LOT>24:
		return "Рынок пока не может принять груз. Проверьте завтра."
	market.coins-=PRICE
	market.stock[id]+=LOT
	game.state.coins+=PRICE
	game.state.erase("caravan")
	return "Поставка принята · +%d монет" % PRICE

static func valid_state(value: Variant, world: Dictionary, sites: Dictionary, time: int, neighbours: Callable) -> bool:
	if not value is Dictionary or value.get("goods") not in GOODS:
		return false
	var route: Variant=value.get("route")
	if not route is Array or route.size()<2 or route.size()>world.land.size():
		return false
	if not Inventory.whole(value.get("started"),0,floori(time/128.0)):
		return false
	var visited: Dictionary={}
	var last:=-1
	for token in route:
		if not Inventory.whole(token,0,world.land.size()-1): return false
		var cell:=int(token)
		if visited.has(cell) or not open_cell(world,cell) or (last>=0 and cell not in neighbours.call(last)):
			return false
		visited[cell]=true
		last=cell
	for city in world.cities:
		if int(city.p)==last:
			return sites.get(str(int(route[0])),{}).has("stall")
	return false
