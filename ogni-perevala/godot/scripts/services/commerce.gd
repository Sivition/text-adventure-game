extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const Residents = preload("res://scripts/services/residents.gd")
const TownLayout = preload("res://scripts/town_layout.gd")
const BASE_PRICES := {"berries":3,"rope":6,"herb":5,"wood":4,"stone":5}
const GOODS := ["berries","rope","herb","wood","stone"]
const TIME_COST := 4

static func market_key(game) -> String:
	return "%d-%d" % [int(game.state.region),int(game.state.p)]

static func can_trade_here(game) -> bool:
	return game.inside() and game.position()==TownLayout.MARKET and not game.city_name().is_empty()

static func city_index(game) -> int:
	return index_for(game,int(game.state.p))

static func index_for(game, cell: int) -> int:
	for i in game.world().cities.size():
		if int(game.world().cities[i].p)==cell:
			return i
	return -1

static func stock_for(game, city_index: int) -> Dictionary:
	var cell:=int(game.world().cities[city_index].p)
	var marker: int = posmod(int(game.state.region)*17+cell*7+city_index*2,5)
	return {"berries":2+marker%2,"rope":1 if marker%2==0 else 0,"herb":1+marker%3,"wood":1,"stone":1 if marker%2==1 else 0}

static func initial_coins(game, city_index: int) -> int:
	var cell:=int(game.world().cities[city_index].p)
	return 4+posmod(int(game.state.region)*3+cell+city_index*2,5)

static func market(game) -> Dictionary:
	if not can_trade_here(game):
		return {}
	return market_at(game,int(game.state.p))

static func market_at(game, cell: int) -> Dictionary:
	var index:=index_for(game,cell)
	if index<0: return {}
	var key := "%d-%d" % [int(game.state.region),cell]
	if not game.state.markets.has(key):
		game.state.markets[key]={"day":floori(int(game.state.time)/128.0),"coins":initial_coins(game,index),"stock":stock_for(game,index)}
	var current: Dictionary=game.state.markets[key]
	var day := floori(int(game.state.time)/128.0)
	if int(current.day)<day:
		current.day=day
		current.stock=stock_for(game,index)
		current.coins=maxi(int(current.coins),initial_coins(game,index))
	return current

static func buy_price(game, id: String) -> int:
	if not BASE_PRICES.has(id):
		return 0
	var base: int=BASE_PRICES[id]
	if not can_trade_here(game):
		return base
	var trust:=Residents.trust(game)
	if trust>=Residents.TRUST_DISCOUNT:
		return base-1
	if trust<=Residents.TRUST_SURCHARGE:
		return base+2
	return base

static func sell_price(game, id: String) -> int:
	return maxi(1,floori(int(BASE_PRICES[id])*0.6)) if BASE_PRICES.has(id) else 0

static func trade_error(game, id: String, buying: bool) -> String:
	if not BASE_PRICES.has(id):
		return "Этот товар не торгуется."
	if not can_trade_here(game):
		return "Торговать можно на клетке «Рынок»."
	var shop := market(game)
	var price := buy_price(game,id) if buying else sell_price(game,id)
	if game.ap()<TIME_COST:
		return "Для сделки нужен 1 ОХ."
	if buying:
		if int(shop.stock.get(id,0))<1:
			return "У торговца этот товар закончился."
		if int(game.state.coins)<price:
			return "Не хватает монет."
		if not Inventory.can_add(game.state,id):
			return "В рюкзаке нет места для покупки."
	else:
		if Inventory.count(game.state,id)<1:
			return "В рюкзаке нет этого товара."
		if int(shop.coins)<price:
			return "У торговца не хватает монет."
	return ""

static func transact(game, id: String, buying: bool) -> String:
	var error := trade_error(game,id,buying)
	if not error.is_empty():
		return error
	var shop := market(game)
	var price := buy_price(game,id) if buying else sell_price(game,id)
	if buying:
		shop.stock[id]=int(shop.stock[id])-1
		shop.coins=int(shop.coins)+price
		game.state.coins=int(game.state.coins)-price
		Inventory.add(game.state,id)
	else:
		Inventory.remove(game.state,id)
		shop.stock[id]=int(shop.stock.get(id,0))+1
		shop.coins=int(shop.coins)-price
		game.state.coins=int(game.state.coins)+price
	Clock.spend(game.state,TIME_COST)
	return ("Куплено" if buying else "Продано")+" · %s · %d монет · −1 ОХ" % [str(Inventory.item(id).name),price]

static func valid_markets(value: Variant, region: int, worlds: Array) -> bool:
	if not value is Dictionary or value.size()>12:
		return false
	for key in value:
		if not key is String:
			return false
		var parts: PackedStringArray=key.split("-",false,1)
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
		var shop: Variant=value[key]
		if not shop is Dictionary or not whole(shop.get("day"),0,2147483647) or not whole(shop.get("coins"),0,1000000000) or not shop.get("stock") is Dictionary or shop.stock.size()>GOODS.size():
			return false
		for id in shop.stock:
			if not BASE_PRICES.has(id) or not whole(shop.stock[id],0,99):
				return false
	return true

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=low and value<=high and floor(value)==value
