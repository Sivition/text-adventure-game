extends SceneTree

const Journey=preload("res://scripts/journey.gd")
const Storage=preload("res://scripts/storage.gd")
const Availability=preload("res://scripts/services/availability.gd")
const Inventory=preload("res://scripts/services/inventory.gd")
const Scavenging=preload("res://scripts/services/scavenging.gd")
const ItemIcon=preload("res://scripts/item_icon.gd")
const Events=preload("res://scripts/services/events.gd")
const Crafting=preload("res://scripts/services/crafting.gd")
const Commerce=preload("res://scripts/services/commerce.gd")
const Residents=preload("res://scripts/services/residents.gd")
const Combat=preload("res://scripts/services/combat.gd")
const Exploration=preload("res://scripts/services/exploration.gd")
const TileActions=preload("res://scripts/services/tile_actions.gd")
const Survival=preload("res://scripts/services/survival.gd")
const Nutrition=preload("res://scripts/services/nutrition.gd")
const Clock=preload("res://scripts/services/clock.gd")
const Weather=preload("res://scripts/services/weather.gd")
const Lighting=preload("res://scripts/services/lighting.gd")
const Deliveries=preload("res://scripts/services/deliveries.gd")
const Caravans=preload("res://scripts/services/caravans.gd")
const JourneyLog=preload("res://scripts/services/journey_log.gd")
const Equipment=preload("res://scripts/services/equipment.gd")
const Chronicle=preload("res://scripts/services/chronicle.gd")
const FirstJourney=preload("res://tests/first_journey.gd")
const CampWalkthrough=preload("res://tests/camp_walkthrough.gd")
const Traps=preload("res://scripts/services/traps.gd")
const TownFounding=preload("res://scripts/services/town_founding.gd")
const TownNavigation=preload("res://scripts/services/town_navigation.gd")
const CityServices=preload("res://scripts/services/city_services.gd")
const CampSites=preload("res://scripts/services/camp_sites.gd")
const Companions=preload("res://scripts/services/companions.gd")
const Settlements=preload("res://scripts/services/settlements.gd")
const SettlementStaff=preload("res://scripts/services/settlement_staff.gd")
const Households=preload("res://scripts/services/households.gd")
const SettlementWork=preload("res://scripts/services/settlement_work.gd")
const SettlementTrade=preload("res://scripts/services/settlement_trade.gd")
const GroundCache=preload("res://scripts/services/ground_cache.gd")
const TownLayout=preload("res://scripts/town_layout.gd")
var failures:=0
var checks:=0

func expect(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func availability_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Яра")
	var field: int=-1
	var shore: int=-1
	for p in game.world().land.size():
		game.state.p=p
		if int(game.world().land[p])==4 or int(game.world().tile[p]) in [10,21] or not game.city_name().is_empty():
			continue
		if game.shore():
			if shore<0: shore=p
		elif field<0:
			field=p
		if field>=0 and shore>=0: break
	expect(field>=0 and shore>=0,"availability test locations")
	if field<0 or shore<0: return
	game.state.p=field
	game.state.time=0
	game.state.stamina=100
	game.state.dirty=0
	game.state.wood=0
	game.state.water=0
	game.state.thirst=0
	var before: Dictionary=game.state.duplicate(true)
	var random_before: int=game.random.state
	var available: Dictionary=Availability.evaluate(game)
	expect(not available.passage and available.forage and not available.direct_water and available.gather,"field action availability")
	expect(not available.boil and not available.drink and available.rest,"resource action availability")
	expect(game.state==before and game.random.state==random_before,"availability is read-only")
	game.state.time=28
	available=Availability.evaluate(game)
	expect(not available.forage and not available.gather,"no actions at end of phase")
	game.state.time=0
	game.state.dirty=6
	expect(not Availability.evaluate(game).forage,"full dirty-water capacity")
	game.state.dirty=0
	game.state.stamina=5
	available=Availability.evaluate(game)
	expect(not available.forage and not available.gather,"low stamina blocks field actions")
	game.state.p=shore
	expect(Availability.evaluate(game).forage,"shore collection does not require stamina")
	game.state.p=field
	game.state.stamina=100
	game.state.harvest={str(field):0}
	expect(not Availability.evaluate(game).gather,"daily harvest limit")
	game.state.harvest={}
	game.state.p=int(game.world().cities[0].p)
	available=Availability.evaluate(game)
	expect(available.passage and not available.gather,"city passage and wood availability")
	game.state.local=Journey.GATE
	available=Availability.evaluate(game)
	expect(available.passage and not available.forage and not available.gather,"inside-city availability")
	game.state.local=-1
	game.state.p=field
	game.state.wood=1
	game.state.dirty=1
	game.state.water=1
	game.state.thirst=1
	available=Availability.evaluate(game)
	expect(available.boil and available.drink,"boil and drink availability")

func scavenging_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Яра")
	var field: int=-1
	for p in game.world().land.size():
		game.state.p=p
		if int(game.world().land[p])!=4 and int(game.world().tile[p]) not in [10,21] and game.city_name().is_empty():
			field=p
			break
	expect(field>=0,"scavenging test location")
	if field<0: return
	game.state.p=field
	game.state.time=0
	game.state.stamina=100
	var result: String=game.gather_item("fiber")
	expect(result.begins_with("Сбор") and game.state.time==8 and game.state.stamina==94 and game.state.thirst==2,"gather material cost")
	expect(Inventory.count(game.state,"fiber")>=3,"gather material reward")
	var before: Dictionary=game.state.duplicate(true)
	expect(not game.can_gather_item("fiber") and game.gather_item("fiber").contains("сегодня"),"once-per-day material limit")
	expect(game.state==before,"failed duplicate gather changes nothing")
	expect(game.can_gather_item("branch"),"different material remains available")
	var rich_found: Dictionary={"branch":false,"stone":false,"fiber":false,"herb":false,"berries":false}
	for p in game.world().land.size():
		game.state.p=p
		if int(game.world().land[p])==4 or int(game.world().tile[p]) in [10,21] or not game.city_name().is_empty():
			continue
		for id in rich_found.keys():
			if not rich_found[id] and Scavenging.quantity(game,id)==int(Scavenging.AMOUNTS[id])+1:
				rich_found[id]=true
	expect(rich_found.values().all(func(found): return found),"terrain gathering bonuses")
	for material in ["herb","berries"]:
		var gatherable: int=-1
		for p in game.world().land.size():
			game.state.p=p
			if int(game.world().land[p])!=4 and int(game.world().tile[p]) not in [10,21] and game.city_name().is_empty():
				gatherable=p
				break
		game.state.p=gatherable
		game.state.time=0
		game.state.stamina=100
		game.state.item_harvest={}
		game.state.items={}
		expect(gatherable>=0 and game.can_gather_item(material) and game.gather_item(material).begins_with("Сбор") and Inventory.count(game.state,material)>0,"new material can be gathered: "+material)
	game.state.item_harvest={}
	game.state.time=28
	expect(not game.can_gather_item("stone"),"gather requires two action points")
	game.state.time=0
	game.state.stamina=5
	expect(not game.can_gather_item("stone"),"gather requires six stamina")
	game.state.stamina=100
	game.state.items={"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":2}
	expect(not game.can_gather_item("branch"),"gather respects inventory capacity")
	game.state.items={}
	game.state.p=int(game.world().cities[0].p)
	expect(not game.can_gather_item("fiber"),"gather unavailable in a city")
	game.state.local=Journey.GATE
	expect(not game.can_gather_item("branch"),"gather unavailable inside a city")
	game.state.local=-1
	game.state.p=field
	game.state.item_harvest={}
	game.state.time=128
	expect(game.can_gather_item("fiber"),"gather limit resets next day")
	var saved: Dictionary=game.state.duplicate(true)
	saved.item_harvest={"%d-fiber" % field:1}
	expect(Storage.valid(saved),"valid item harvest history")
	saved.item_harvest={"%d-unknown" % field:1}
	expect(not Storage.valid(saved),"invalid item harvest history rejected")

func inventory_checks(game):
	var bag: Dictionary={}
	expect(Inventory.weight(bag)==0.0 and Inventory.can_add(bag,"branch"),"empty inventory accepts a known item")
	expect(Inventory.add(bag,"branch",4) and Inventory.count(bag,"branch")==4,"add up to stack limit")
	expect(not Inventory.can_add(bag,"branch") and not Inventory.add(bag,"unknown"),"reject full and unknown stacks")
	expect(Inventory.weight(bag)==2.8,"item weight calculation")
	expect(Inventory.remove(bag,"branch",2) and Inventory.count(bag,"branch")==2,"remove item stack")
	var before: Dictionary=bag.duplicate(true)
	expect(not Inventory.remove(bag,"branch",3) and bag==before,"failed removal leaves inventory unchanged")
	expect(Inventory.valid_items({"branch":4}) and not Inventory.valid_items({"branch":5}),"inventory stack validation")
	expect(not Inventory.valid_items({"unknown":1}),"unknown item rejected from inventory")
	expect(not Inventory.valid_items({"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":4}),"over-capacity inventory rejected")
	var near_capacity: Dictionary={"items":{"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":2}}
	expect(is_equal_approx(Inventory.weight(near_capacity),17.9) and not Inventory.add(near_capacity,"branch"),"capacity blocks excess weight")
	var usable: Dictionary={"items":{"tonic":1,"berryDrink":1},"stamina":90,"thirst":30}
	expect(Inventory.can_use(usable,"tonic") and Inventory.use(usable,"tonic")=="Травяной настой · силы +15","tonic item action")
	expect(usable.stamina==100 and Inventory.count(usable,"tonic")==0,"tonic restores strength and is consumed")
	expect(Inventory.can_use(usable,"berryDrink") and Inventory.use(usable,"berryDrink")=="Ягодный напиток · жажда −25","berry drink item action")
	expect(usable.thirst==5 and Inventory.count(usable,"berryDrink")==0,"berry drink reduces thirst and is consumed")
	var invalid_save: Dictionary=game.state.duplicate(true)
	invalid_save.items={"branch":5}
	expect(not Storage.valid(invalid_save),"save rejects invalid inventory stacks")
	var old_save: Dictionary=game.state.duplicate(true)
	old_save.erase("items")
	old_save.erase("event_meter")
	old_save.erase("event_rng")
	old_save.erase("event_last")
	old_save.erase("coins")
	old_save.erase("markets")
	old_save.erase("people")
	expect(Storage.valid(old_save),"version 1 save without inventory remains valid")
	var path:="user://legacy-inventory-"+str(OS.get_process_id())+".json"
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old_save))
	file.close()
	var restored:=Storage.restore(path)
	expect(restored.has("items") and restored.items.is_empty() and restored.has("item_harvest") and restored.item_harvest.is_empty(),"legacy save receives empty item state")
	expect(restored.event_meter==0 and restored.event_rng==1 and restored.event_last==-1,"legacy save receives default event state")
	expect(restored.coins==8 and restored.markets.is_empty(),"legacy save receives default economy state")
	expect(restored.people.is_empty(),"legacy save receives empty resident state")
	expect(not restored.combat.active,"legacy save receives inactive combat state")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	var item_path:="user://item-inventory-"+str(OS.get_process_id())+".json"
	var item_save: Dictionary=old_save.duplicate(true)
	item_save.items={"branch":3}
	expect(Storage.write(item_path,item_save),"save inventory contents")
	var item_restore:=Storage.restore(item_path)
	expect(item_restore.items==item_save.items,"restore inventory contents")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(item_path+suffix):
			DirAccess.remove_absolute(item_path+suffix)

func event_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","События")
	game.state.event_rng=1
	game.state.time=8
	var quiet:=Events.after_action(game,0,"Действие")
	expect(quiet=="Действие" and game.state.event_meter==2,"event chance rises after timed action")
	Events.after_action(game,8,"Без времени")
	expect(game.state.event_meter==2,"free action does not build event chance")
	game.state.time=16
	Events.after_action(game,8,"Действие")
	expect(game.state.event_meter==4,"event chance rises again")
	game.state.event_meter=Events.CHANCE_CAP-Events.CHANCE_BASE
	var trigger_seed:=0
	for seed in range(1,10000):
		var probe: Dictionary={"event_rng":seed}
		if Events.next_random(probe)%100 < Events.CHANCE_CAP:
			trigger_seed=seed
			break
	game.state.event_rng=trigger_seed
	game.state.time=24
	var triggered:=Events.after_action(game,16,"Действие")
	expect(triggered.begins_with("Действие\n") and int(game.state.event_meter)==0,"event fires at capped chance and resets meter")
	var previous:=int(game.state.event_last)
	game.state.event_meter=Events.CHANCE_CAP-Events.CHANCE_BASE
	game.state.event_rng=trigger_seed
	game.state.time=32
	Events.after_action(game,24,"Действие")
	expect(int(game.state.event_last)!=previous,"consecutive event variety")
	game.state.time=128
	expect(12 in Events.eligible(game),"rain opens a rainwater event")
	game.state.p=int(game.world().cities[0].p)
	game.state.local=Journey.GATE
	expect(8 not in Events.eligible(game) and 15 in Events.eligible(game),"city event pool cannot ambush the hero")
	for id in range(Events.EVENT_COUNT):
		game.begin(0,"Инженер","События %d" % id)
		var message: String=Events.apply_event(game,id)
		expect(not message.is_empty() and int(game.state.stamina)>=0 and int(game.state.stamina)<=100 and int(game.state.thirst)>=0 and int(game.state.thirst)<=100,"event consequence %d" % id)
	game.begin(0,"Инженер","Полный рюкзак")
	game.state.items={"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":2}
	game.state.thirst=20
	Events.apply_event(game,0)
	expect(game.state.thirst==12 and not game.state.items.has("berries"),"event fallback when inventory is full")
	game.state.water=2
	game.state.dirty=5
	Events.apply_event(game,6)
	expect(game.state.water==1 and game.state.dirty==6,"water event composes with flask limits")
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.event_meter=Events.CHANCE_CAP
	expect(not Storage.valid(invalid),"invalid event progression rejected in save")

func crafting_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Ремесло")
	var before: Dictionary=game.state.duplicate(true)
	expect(not game.can_craft("rope") and game.craft("rope")=="Не хватает материалов для рецепта." and game.state==before,"recipe refusal is atomic")
	Inventory.add(game.state,"fiber",3)
	var time_before:=int(game.state.time)
	var stamina_before:=int(game.state.stamina)
	expect(game.can_craft("rope"),"rope recipe becomes available with ingredients")
	var crafted:=game.craft("rope")
	expect(crafted.begins_with("Изготовлено:") and Inventory.count(game.state,"rope")==1 and Inventory.count(game.state,"fiber")==0,"craft consumes ingredients and adds output")
	expect(game.state.time==time_before+Crafting.TIME_COST and game.state.stamina==stamina_before-Crafting.STAMINA_COST and game.state.event_meter==2,"craft costs compose with event turn")
	game.state.items={"rope":3,"fiber":3}
	before=game.state.duplicate(true)
	expect(not game.can_craft("rope") and game.state==before,"full output stack preserves recipe ingredients")
	game.state.items={"berries":2,"fiber":1}
	game.state.wood=1
	expect(game.can_craft("restPack"),"recipe can use legacy camp wood resource")
	game.state.tired=8
	game.state.stamina=70
	game.craft("restPack")
	expect(game.state.wood==0 and Inventory.count(game.state,"restPack")==1,"rest pack consumes wood and creates an item")
	expect(Inventory.use(game.state,"restPack").begins_with("Сухой дорожный набор") and game.state.tired==3 and game.state.stamina==77,"crafted rest pack has a working item effect")
	game.begin(0,"Инженер","Ремесло")
	game.state.stamina=2
	Inventory.add(game.state,"fiber",3)
	before=game.state.duplicate(true)
	expect(not game.can_craft("rope") and game.state==before,"low stamina refuses crafting without mutation")

func commerce_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Торговля")
	game.state.p=int(game.world().cities[0].p)
	game.state.local=Journey.GATE
	expect(game.market().is_empty() and game.buy_item("berries").contains("Рынок"),"town gate cannot sell goods")
	game.state.local=TownLayout.MARKET
	game.state.event_rng=1
	var shop: Dictionary=game.market()
	expect(Commerce.buy_price(game,"berries")==3 and Commerce.buy_price(game,"rope")==6 and Commerce.buy_price(game,"herb")==5 and Commerce.buy_price(game,"wood")==4 and Commerce.buy_price(game,"stone")==5,"settlement purchase prices match the zero-trust HTML table")
	expect(Commerce.sell_price(game,"berries")==1 and Commerce.sell_price(game,"rope")==3 and Commerce.sell_price(game,"herb")==3 and Commerce.sell_price(game,"wood")==2 and Commerce.sell_price(game,"stone")==3,"settlement sale prices use sixty percent of base")
	var stock_before:=int(shop.stock.berries)
	var coins_before:=int(game.state.coins)
	var price:=Commerce.buy_price(game,"berries")
	expect(stock_before>0 and price>0,"settlement market has priced stock")
	var bought:=game.buy_item("berries")
	expect(bought.begins_with("Куплено") and Inventory.count(game.state,"berries")==1 and game.state.coins==coins_before-price and shop.stock.berries==stock_before-1,"purchase changes purse, stock and inventory")
	var sale_price:=Commerce.sell_price(game,"berries")
	var sale_coins:=int(game.state.coins)
	var sold:=game.sell_item("berries")
	expect(sold.begins_with("Продано") and Inventory.count(game.state,"berries")==0 and game.state.coins==sale_coins+sale_price and shop.stock.berries==stock_before,"sale returns goods and pays the lower price")
	var before: Dictionary
	game.state.items={"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":2}
	game.state.coins=100
	before=game.state.duplicate(true)
	expect(game.buy_item("berries")=="В рюкзаке нет места для покупки." and game.state==before,"market purchase respects inventory weight")
	game.state.items={"berries":1}
	shop.coins=0
	before=game.state.duplicate(true)
	expect(game.sell_item("berries")=="У торговца не хватает монет." and game.state==before,"market sale respects merchant funds")
	game.state.items={}
	shop.coins=10
	before=game.state.duplicate(true)
	game.state.coins=0
	before=game.state.duplicate(true)
	expect(game.buy_item("berries")=="Не хватает монет." and game.state==before,"purchase refusal preserves state")
	game.state.coins=100
	game.state.time=29
	before=game.state.duplicate(true)
	expect(game.buy_item("berries")=="Для сделки нужен 1 ОХ." and game.state==before,"trade refusal with no action point preserves state")
	game.state.time=128
	game.state.local=-1
	before=game.state.duplicate(true)
	expect(game.buy_item("berries")=="Торговать можно на клетке «Рынок»." and game.state==before,"trade requires being inside a town")
	game.state.local=TownLayout.MARKET
	game.state.time=128
	shop=game.market()
	expect(shop.day==1 and shop.stock.berries==Commerce.stock_for(game,0).berries,"market restocks after a day · day %d berries %d expected %d" % [shop.day,shop.stock.berries,Commerce.stock_for(game,0).berries])
	var save: Dictionary=game.state.duplicate(true)
	expect(Storage.valid(save),"save accepts settlement market state")
	var path: String="user://market-save-"+str(OS.get_process_id())+".json"
	var wrote:=Storage.write(path,save)
	var loaded:=Storage.restore(path)
	expect(wrote and loaded==save,"settlement economy survives save round trip · wrote %s equal %s" % [str(wrote),str(loaded==save)])
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	save.markets={"0-0":{"day":1,"coins":3,"stock":{"bad_id":1}}}
	expect(not Storage.valid(save),"save rejects malformed market inventory")

func residents_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Житель")
	expect(game.talk_to_resident()=="Встаньте на одну клетку с жителем.","resident interaction requires a settlement")
	game.state.p=int(game.world().cities[0].p)
	game.state.local=TownLayout.resident_cell(game)
	game.state.event_rng=1
	var person:=game.resident()
	var greeted:=game.talk_to_resident()
	expect(greeted.contains(str(person.name)) and greeted.contains(str(Inventory.item(str(person.request)).name)),"resident introduces a saved request")
	var before: Dictionary=game.state.duplicate(true)
	expect(game.talk_to_resident().contains("уже поговорили") and game.state==before,"resident limits free conversation to once per day")
	before=game.state.duplicate(true)
	expect(game.help_resident().contains("не хватает") and game.state==before,"resident request refuses missing supplies without mutation")
	Inventory.add(game.state,str(person.request))
	var coins_before:=int(game.state.coins)
	var result:=game.help_resident()
	expect(result.begins_with(str(person.name)) and bool(game.resident().completed),"resident accepts requested supply")
	expect(game.state.coins==coins_before+int(person.reward) and Inventory.count(game.state,str(person.request))==0 and game.state.time==4,"resident reward composes with wallet, inventory and time")
	before=game.state.duplicate(true)
	expect(game.help_resident().contains("уже выполнили") and game.state==before,"resident request cannot be repeated")
	expect(Storage.valid(game.state),"save accepts completed resident request")
	var path: String="user://resident-save-"+str(OS.get_process_id())+".json"
	expect(Storage.write(path,game.state) and Storage.restore(path)==game.state,"resident request survives save round trip")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	game.state.time=128
	expect(game.talk_to_resident().contains("уже завершено"),"resident remembers completed request on a new day")
	game.state.local=TownLayout.MARKET
	expect(Residents.trust(game)==5 and Commerce.buy_price(game,"rope")==5 and Commerce.sell_price(game,"rope")==3,"trust discount keeps the buyback price")
	game.state.local=TownLayout.resident_cell(game)
	game.state.time=256
	expect(game.talk_to_resident().contains(str(game.resident().story)),"trusted resident tells a personal story")
	game.state.time=384
	expect(game.tease_resident().contains(str(game.resident().banter)) and Residents.trust(game)==8,"an established friendship welcomes banter")
	var completed: Dictionary=game.state.duplicate(true)
	completed.people[Residents.key(game)].erase("trust")
	expect(Storage.write(path,completed) and Residents.trust_for(Storage.restore(path).people[Residents.key(game)])==3,"legacy completed request restores goodwill")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	var stranger=Journey.new()
	stranger.begin(0,"Инженер","Незнакомец")
	stranger.state.p=int(stranger.world().cities[0].p)
	stranger.state.local=TownLayout.resident_cell(stranger)
	for day in 3:
		stranger.state.time=day*128
		var reply: String=stranger.tease_resident()
		expect(reply.contains("Доверие -1"),"a stranger dislikes the teasing")
	stranger.state.local=TownLayout.MARKET
	expect(Commerce.buy_price(stranger,"rope")==8 and Commerce.sell_price(stranger,"rope")==3,"offended resident raises buying prices only")
	var bad_trust: Dictionary=game.state.duplicate(true)
	bad_trust.people[Residents.key(game)].trust=9
	expect(not Storage.valid(bad_trust),"save rejects trust beyond the limit")
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.people[Residents.key(game)].request="unknown"
	expect(not Storage.valid(invalid),"save rejects an unknown resident request")

func tile_context_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	expect(TileActions.draw_water(game).contains("колодца"),"well requires its own tile")
	game.state.p=int(game.world().cities[0].p)
	game.passage()
	game.state.stamina=0
	var next: int=game.neighbours(Journey.GATE,Journey.TOWN)[2]
	expect(game.walk(next).contains("Силы") and game.position()==Journey.GATE,"zero strength blocks steps")
	expect(game.passage().contains("вышли"),"gate exit remains possible at zero strength")
	game.passage()
	game.rest()
	expect(game.state.stamina>0,"rest prevents a city soft lock")
	game.state.local=TownLayout.WELL
	var time: int=game.state.time
	expect(TileActions.draw_water(game).contains("Колодец") and game.state.water==3 and game.state.time==time+4,"well dispenses clean water for an action point")
	game.state.local=TownLayout.INN
	game.state.stamina=60
	time=game.state.time
	expect(TileActions.rest_at_inn(game).contains("трактире") and game.state.coins==6 and game.state.stamina==84 and game.state.time==time+4,"inn offers paid recovery")
	game.state.local=TownLayout.TOWER
	game.reveal()
	var before:=Exploration.memory(game).size()
	expect(TileActions.survey(game).contains("новые кварталы") and Exploration.memory(game).size()>before,"tower adds map memory")
	expect(Exploration.visible(game).size()<Exploration.memory(game).size(),"explored terrain remains distinct from current sight")
	expect(Storage.write(path,game.state) and Storage.restore(path).town_seen==game.state.town_seen,"city fog round trips")
	var bad_fog: Dictionary=game.state.duplicate(true)
	bad_fog.town_seen[str(game.state.p)]["143"]=true
	expect(not Storage.valid(bad_fog),"save rejects town fog outside the city map")
	var legacy: Dictionary=game.state.duplicate(true)
	legacy.erase("town_seen")
	expect(Storage.write(path,legacy) and Storage.restore(path).town_seen.is_empty(),"old city saves open without exploration memory")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	game.state.time=96
	expect(TownLayout.resident_cell(game)==41 and not Residents.can_talk_here(game),"resident moves to the inn at night")

func survival_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	game.state.event_rng=1
	expect(game.drink_raw()=="Нет сырой воды." and game.state.event_rng==1,"refused raw drink preserves RNG")
	game.state.event_rng=0
	game.state.thirst=50
	game.state.dirty=2
	expect(game.drink_raw().contains("утолили") and game.state.thirst==5 and game.state.dirty==1,"raw drink uses one portion")
	game.state.event_rng=3
	game.state.thirst=25
	game.drink_raw()
	expect(Survival.illness(game.state)==35 and Survival.walking_cost(game.state)==1,"unsafe water can cause a walking penalty")
	Inventory.add(game.state,"antiseptic")
	expect(Inventory.use(game.state,"antiseptic").contains("болезнь") and Survival.illness(game.state)==0,"medicine treats illness")
	game.state.dirty=1
	Inventory.add(game.state,"purifier")
	expect(Inventory.use(game.state,"purifier").contains("чистая вода") and game.state.dirty==0 and game.state.water==3,"portable purification uses no campfire")
	game.state.illness=35
	game.state.event_rng=1
	game.rest()
	expect(Survival.illness(game.state)==25 and Storage.valid(game.state),"rest improves persistent illness")

func companion_checks(path: String):
	var game=Journey.new()
	game.begin(1,"Инженер","Мирон")
	game.state.p=int(game.world().cities[2].p)
	game.state.local=TownLayout.resident_cell(game)
	var person:=game.resident()
	expect(person.id=="nira" and person.skill=="Разведка","new town resident has a stable identity and skill")
	var home:=Residents.key(game)
	expect(not Companions.recruit_error(game).is_empty(),"stranger refuses an invitation")
	game.state.people[home].completed=true
	game.state.people[home].trust=5
	expect(Companions.recruit(game).contains("Нира") and game.resident().is_empty(),"recruited resident leaves the town position")
	game.state.local=-1
	expect(Companions.assist(game).contains("отмечает") and game.state.people[home].last_aid==0,"scout surveys the road")
	expect(Companions.assist(game).contains("уже помог"),"companion aid cannot be repeated the same day")
	expect(Storage.write(path,game.state) and Storage.restore(path).companion==game.state.companion,"companion and home survive save and load")
	DirAccess.remove_absolute(path)
	Companions.dismiss(game)
	game.state.local=TownLayout.resident_cell(game)
	expect(game.resident().id=="nira" and Companions.recruit(game).contains("Нира"),"dismissed resident returns and keeps identity")
	game.state.local=-1
	expect(Companions.assist(game).contains("уже помог"),"rejoining cannot reset daily aid")
	game.state.p=int(game.world().start)
	game.state.camp_sites[str(game.state.p)]={"hall":true,"storage":true,"bench":true,"hearth":true,"shelter":true}
	expect(SettlementStaff.assign(game).contains("смотрителем") and Companions.current(game).is_empty(),"assigning a companion frees the party slot")
	expect(SettlementStaff.request_aid(game).contains("уже помог"),"changing jobs does not reset daily aid")
	expect(Storage.write(path,game.state) and Storage.restore(path).staff==game.state.staff,"settlement staff survives save and load")
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.companion=invalid.staff[str(game.state.p)]
	expect(not Storage.valid(invalid),"same resident cannot staff a camp and travel at the same time")
	DirAccess.remove_absolute(path)
	expect(SettlementStaff.recall(game).contains("снова") and SettlementStaff.at_site(game).is_empty(),"recall returns worker to the travelling party")

	var camp: int=game.state.p
	game.state.camp_sites[str(camp)].housing=true
	expect(Households.settle(game).contains("жилом доме") and Households.at_site(game).size()==1,"companion moves into permanent housing")
	expect(Households.request_aid(game,home).contains("уже помог"),"the householder shares the same personal aid limit")
	game.state.p=int(game.world().cities[0].p)
	game.state.local=TownLayout.resident_cell(game)
	game.resident()
	var second_home:=Residents.key(game)
	game.state.people[second_home].completed=true
	game.state.people[second_home].trust=5
	Companions.recruit(game)
	game.state.local=-1
	game.state.p=camp
	expect(Households.settle(game).contains("жилом доме") and Households.at_site(game).size()==2,"two residents share the house without sharing identity")
	expect(Storage.write(path,game.state) and Storage.restore(path).households==game.state.households,"household survives save and load")
	DirAccess.remove_absolute(path)
	var before_shift: Dictionary=game.state.duplicate(true)
	expect(SettlementWork.run_shift(game).contains("ягод") and game.state==before_shift,"work refuses a missing meal without mutations")
	game.state.caches={GroundCache.key(game):{"berries":2}}
	expect(SettlementWork.run_shift(game).contains("поступили"),"residents produce supplies from a fed work shift")
	var stock:=GroundCache.items_at(game)
	expect(not stock.has("berries") and stock.get("stone")==1 and stock.get("fiber")==1,"work uses both professions and consumes provisions")
	expect(SettlementWork.run_shift(game).contains("уже работало"),"settlement cannot repeat its shift")
	expect(Storage.write(path,game.state) and Storage.restore(path).work_days==game.state.work_days,"work day survives reload")
	expect(SettlementWork.report(game).contains("еда −2") and Storage.restore(path).work_reports==game.state.work_reports,"dated output and provisions survive reload")
	var bad_report: Dictionary=game.state.duplicate(true)
	bad_report.work_reports[str(camp)].food=5
	expect(not Storage.valid(bad_report),"work report cannot claim inconsistent production")
	DirAccess.remove_absolute(path)
	game.state.camp_sites[str(camp)].garden=true
	game.state.items={"branch":3,"stone":2,"rope":1}
	game.state.event_rng=1
	expect(game.build_camp("stall").contains("Торговый навес"),"productive settlement unlocks local trade")
	var coins: int=game.state.coins
	expect(SettlementTrade.sell(game,"stone").contains("купил") and game.state.coins==coins+2,"stall trades stock and pays the journey wallet")
	expect(SettlementTrade.sell(game,"fiber").contains("уже ушёл") and Storage.valid(game.state),"stall trade is limited per day and persists")
	game.state.time=128
	expect(Settlements.harvest(game,true).contains("Урожай") and GroundCache.items_at(game).get("berries")==2,"harvest can supply the shared warehouse directly")
	expect(not Settlements.harvest_error(game,false).is_empty(),"harvesting to the warehouse shares the daily limit")
	expect(TownFounding.found(game).contains("имя"),"founding requires a named camp")
	Settlements.rename(game,"Сосновый Ключ")
	game.state.coins=20
	expect(TownFounding.found(game).contains("Сосновый Ключ") and game.state.coins==8,"prepared camp receives a charter")
	expect(TownFounding.found(game).contains("уже") and Storage.valid(game.state),"charter cannot be purchased twice")
	expect(Storage.write(path,game.state) and Storage.restore(path).charters==game.state.charters,"charter survives save and load")
	expect(game.passage().contains("Сосновый Ключ") and game.state.local==TownLayout.GATE,"owned town has a walkable interior")
	expect(game.market().is_empty() and game.resident().is_empty(),"owned town does not borrow public market or resident")
	game.state.local=TownLayout.OWN_HALL
	expect(TileActions.primary(game)=="hall" and CampSites.built(game,"storage") and GroundCache.key(game).ends_with("/-1"),"town hall connects to the camp's single warehouse")
	game.reveal()
	expect(Storage.write(path,game.state) and Storage.restore(path).local==TownLayout.OWN_HALL,"save can resume inside player town")
	var valid_roads:=true
	for route in TownLayout.OWN_ROUTES:
		for i in range(1,route.size()):
			valid_roads=valid_roads and route[i] in Journey.neighbours(route[i-1],Journey.TOWN)
	expect(valid_roads,"player settlement streets connect adjacent hexes")
	var charter_cell: int=game.state.p
	game.state.local=Journey.GATE
	game.passage()
	game.state.items={"branch":4,"stone":3,"rope":2}
	game.state.event_rng=1
	expect(game.build_camp("housing_expansion").contains("Второй") and Households.capacity(game)==4,"chartered settlement can expand housing")
	game.state.p=int(game.world().cities[1].p)
	game.state.local=TownLayout.resident_cell(game)
	game.resident()
	var third_home:=Residents.key(game)
	game.state.people[third_home].completed=true
	game.state.people[third_home].trust=5
	Companions.recruit(game)
	game.state.p=charter_cell
	game.state.local=-1
	expect(Households.settle(game).contains("жилом доме") and Households.at_site(game).size()==3,"third resident uses expanded housing")
	game.state.caches[GroundCache.key(game)].berries=3
	game.state.items={"branch":4,"stone":4,"rope":3}
	game.state.event_rng=1
	expect(game.build_camp("council").contains("Ратуша") and GroundCache.capacity_at(game)==72.0,"city hall increases shared storage")
	expect(TownLayout.sites(game)[TownLayout.OWN_HALL].name=="Ратуша" and Storage.valid(game.state),"city hall appears in owned geometry and saves")
	expect(Settlements.tracked_site(game)==str(charter_cell) and Settlements.progress(game,str(charter_cell)).all(func(goal): return goal.done),"settlement checklist reflects built city")
	game.state.caches[GroundCache.key(game)].fiber=1
	game.passage()
	game.state.local=TownLayout.OWN_HALL
	expect(CityServices.pack_ration(game).contains("паёк +1") and Inventory.count(game.state,"ration")==1,"town kitchen packs rations from warehouse")
	game.state.local=TownLayout.OWN_WELL
	expect(TileActions.primary(game)=="well" and TileActions.draw_water(game).contains("чистая вода"),"upgraded city has a working well")
	game.state.local=-1
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	expect(Households.recall(game,second_home).contains("снова") and Households.at_site(game).size()==2,"recall removes only the chosen resident")

func nutrition_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	Inventory.add(game.state,"berries",3)
	expect(not Inventory.can_use(game.state,"berries"),"a full hero does not waste food")
	game.state.time=31
	Clock.spend(game.state,1)
	expect(Nutrition.hunger(game.state)==6,"a phase boundary increases hunger")
	Clock.spend(game.state,4)
	expect(Nutrition.hunger(game.state)==6,"time within a phase cannot add extra hunger")
	expect(Inventory.use(game.state,"berries")=="Голод −6" and Inventory.count(game.state,"berries")==2,"berries remove only existing hunger")
	game.state.hunger=64
	Inventory.add(game.state,"ration")
	expect(Nutrition.movement_penalty(game.state)==1 and Inventory.use(game.state,"ration")=="Голод −35" and Nutrition.movement_penalty(game.state)==0,"a ration relieves the road penalty")
	game.state.hunger=101
	expect(not Storage.valid(game.state),"save rejects hunger above the cap")

func weather_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	var dry_chance:=game.chance()
	var clear_view:=Exploration.visible(game).size()
	expect(Weather.current(game.state)==Weather.CLEAR,"first day begins clear")
	game.state.time=128
	expect(Weather.current(game.state)==Weather.RAIN and game.chance()==mini(96,dry_chance+8),"rain improves water foraging")
	expect(Weather.road_effort(game.state,true)==1 and Weather.road_effort(game.state,false)==0,"weather affects open ground only")
	game.state.time=256
	expect(Weather.current(game.state)==Weather.FOG and Exploration.visible(game).size()<clear_view,"fog limits immediate sight")
	expect(game.state.seen.size()>=clear_view,"fog does not erase explored land")
	var fog_view:=Exploration.visible(game).size()
	Inventory.add(game.state,"torch",2)
	expect(Inventory.use(game.state,"torch").contains("горит") and Exploration.visible(game).size()>fog_view,"lit torch restores visibility")
	expect(not Inventory.can_use(game.state,"torch") and Inventory.count(game.state,"torch")==1,"second torch is not wasted")
	Clock.spend(game.state,Lighting.DURATION)
	expect(not Lighting.active(game.state) and Exploration.visible(game).size()==fog_view,"torch expires by game time")
	game.state.torch_until=game.state.time+Lighting.DURATION+1
	expect(not Storage.valid(game.state),"save rejects an impossible burn duration")

func delivery_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	game.state.p=int(game.world().cities[0].p)
	game.state.local=TownLayout.resident_cell(game)
	expect(Deliveries.accept(game).contains("знакомство"),"courier request needs trust")
	game.talk_to_resident()
	expect(Deliveries.accept(game).contains("Письмо"),"friendly resident offers a letter")
	expect(Deliveries.distance(game)>0,"courier journal measures distance to a different city")
	expect(Deliveries.complete(game).contains("месте назначения"),"courier cannot deliver at origin")
	expect(Storage.write(path,game.state) and Storage.restore(path).delivery==game.state.delivery,"letter destination survives a reload")
	DirAccess.remove_absolute(path)
	game.state.p=game.state.delivery.to
	game.state.local=TownLayout.MARKET
	expect(Deliveries.distance(game)==0,"distance vanishes at the destination")
	expect(Deliveries.complete(game).contains("+6") and game.state.coins==14,"same-day market delivery pays the bonus")
	expect(Deliveries.offer_error(game).contains("знакомство"),"market does not create another letter")
	game.state.local=TownLayout.resident_cell(game)
	game.talk_to_resident()
	expect(Deliveries.offer_error(game).contains("завтра"),"courier cannot chain deliveries on the same day")
	game.state.time=128
	expect(Deliveries.accept(game).contains("Письмо"),"courier can choose another route next day")
	expect(Deliveries.abandon(game).contains("отказались") and Deliveries.current(game).is_empty(),"courier may abandon an active letter")

func caravan_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	var origin:=int(game.state.p)
	game.state.camp_sites[str(origin)]={"stall":true,"garden":true,"housing":true,"hall":true,"storage":true,"bench":true,"hearth":true,"shelter":true}
	expect(Caravans.send(game,"stone").contains("две порции"),"caravan refuses insufficient cargo")
	game.state.caches={GroundCache.key(game):{"stone":2}}
	expect(Caravans.send(game,"stone").contains("отправлен") and GroundCache.items_at(game).is_empty(),"dispatch removes goods from local storage")
	var route: Array=game.state.caravan.route
	expect(route.size()>=2 and Caravans.position(game)==origin and Caravans.collect(game).contains("в пути"),"caravan cannot pay before reaching destination")
	expect(Storage.write(path,game.state) and Storage.restore(path).caravan==game.state.caravan,"caravan path survives save and load")
	DirAccess.remove_absolute(path)
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.caravan.route.insert(1,origin)
	expect(not Storage.valid(invalid),"caravan route rejects repeated cells")
	game.state.time=128*ceili((route.size()-1)/float(Caravans.SPEED))
	var destination:=int(route.back())
	expect(Caravans.position(game)==destination,"caravan covers four cells per day")
	var market:=Commerce.market_at(game,destination)
	var original_stock:=int(market.stock.stone)
	var original_coins:=int(market.coins)
	expect(Caravans.collect(game).contains("принята") and game.state.coins==12,"delivered caravan pays at camp")
	expect(market.stock.stone==original_stock+2 and market.coins==original_coins-4 and Caravans.current(game).is_empty(),"arrival transfers cargo and funds exactly once")

func journal_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	expect(JourneyLog.claim(game).contains("Сначала") and game.state.coins==8,"journal cannot reward incomplete progress")
	var city: int=game.world().cities[0].p
	game.state.town_seen[str(city)]={"123":true}
	game.state.people["0-%d" % city]={"request":"berries","completed":true,"last_talk_day":0}
	game.state.delivery_count=1
	game.state.camp_sites[str(game.state.p)]={}
	expect(JourneyLog.claim(game).contains("+8") and game.state.coins==16 and Storage.valid(game.state),"journal awards a completed chapter")
	expect(JourneyLog.claim(game).contains("уже") and game.state.coins==16,"chapter reward cannot be repeated")
	for i in range(20):
		Chronicle.record(game.state,"event","Запись "+str(i))
	expect(game.state.chronicle.size()==16 and game.state.chronicle[0].text=="Запись 4","journal retains only the newest sixteen entries")
	expect(Storage.valid(game.state),"valid chronicle can be saved")
	var bad: Dictionary=game.state.duplicate(true)
	bad.chronicle[0].kind="unknown"
	expect(not Storage.valid(bad),"invalid chronicle category is rejected")

func combat_fallback_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	Combat.start(game)
	expect(not Combat.action_error(game,"endure").is_empty(),"fallback is not an unlimited normal combat move")
	game.state.time=31
	expect(game.combat_action("endure").begins_with("Вы пережидаете") and game.state.time==32 and game.ap()==32,"endure crosses an incomplete phase")
	game.state.stamina=1
	game.state.combat.intent="recover"
	expect(game.combat_action("endure").contains("+4 силы") and game.state.stamina==5,"exhausted player can recover on a safe turn")
	game.state.stamina=1
	game.state.combat.intent="heavy"
	expect(game.combat_action("endure").contains("Силы иссякли") and not game.combat_active(),"exhaustion can end battle without trapping the player")

func equipment_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	Inventory.add(game.state,"spear")
	expect(Equipment.weapon(game.state)=="spear","legacy spear still counts as equipped")
	expect(Equipment.toggle_spear(game.state).contains("убрано") and Equipment.weapon(game.state).is_empty(),"spear can be stowed")
	Equipment.toggle_spear(game.state)
	Combat.start(game)
	expect(not Combat.action_error(game,"brace").is_empty(),"spear brace cannot interrupt a heavy hit")
	game.state.combat.intent="attack"
	expect(game.combat_action("brace").contains("переводит дух") and game.state.combat.intent=="recover","spear brace creates a recovery opening")
	expect(Storage.valid(game.state),"equipment state is compatible with active combat saves")

func traps_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	for p in game.world().land.size():
		if Traps.forest(game.world(),p):
			game.state.p=p
			if game.city_name().is_empty(): break
	Inventory.add(game.state,"trap")
	expect(Traps.place(game).contains("оставлен") and Inventory.count(game.state,"trap")==0,"trap moves from bag to a forest cell")
	expect(Traps.collect(game).contains("полной фазы"),"checking before enough game time is refused")
	expect(Storage.write(path,game.state) and Storage.restore(path).traps==game.state.traps,"placed trap survives save and load")
	DirAccess.remove_absolute(path)
	Clock.spend(game.state,Traps.WAIT)
	expect(Traps.collect(game).contains("возвращён") and Inventory.count(game.state,"trap")==1 and not Traps.at_site(game),"checking returns the device exactly once")
	game.state.dirty=4
	Inventory.add(game.state,"filter")
	expect(Inventory.use(game.state,"filter").contains("+3") and game.state.dirty==1 and game.state.water==5,"portable filter handles up to three portions")

func workshop_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	game.state.items={"branch":4,"stone":2,"rope":2}
	expect(not game.can_craft("spear"),"spear requires a workshop")
	game.state.camp_sites[str(game.state.p)]={}
	expect(game.build_camp("storage").contains("верстак"),"storage requires a workshop")
	game.state.event_rng=1
	expect(game.build_camp("bench").contains("Верстак"),"camp workshop can be constructed")
	game.state.items={"branch":4,"stone":2,"rope":2}
	game.state.event_rng=1
	expect(game.craft("spear").contains("Копьё") and Inventory.count(game.state,"spear")==1,"workshop makes combat spear")
	game.state.items={"branch":4,"rope":1}
	game.state.event_rng=1
	expect(game.build_camp("storage").contains("Склад"),"workshop unlocks storage")
	var heavy: Dictionary={"items":{"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":3}}
	expect(Storage.valid(game.state),"camp upgrades fit version one save")
	game.state.caches={GroundCache.key(game):heavy.items}
	expect(not Inventory.valid_items(heavy.items) and Storage.valid(game.state),"camp storage allows more than backpack capacity")
	expect(Storage.write(path,game.state) and Storage.restore(path).caches==game.state.caches,"stored camp supplies survive reload")
	var buildings: Dictionary=game.state.camp_sites[str(game.state.p)]
	buildings.hearth=true
	buildings.shelter=true
	game.state.items={"branch":4,"stone":4,"rope":2}
	game.state.event_rng=1
	expect(game.build_camp("hall").contains("зал"),"completed camp can add common hall")
	game.state.items={"branch":2,"berries":2}
	game.state.water=2
	game.state.event_rng=1
	expect(game.build_camp("garden").contains("Огород") and game.state.water==0,"garden spends planting materials and clean water")
	expect(Settlements.harvest(game).contains("завтра"),"new garden must mature")
	game.state.time=128
	expect(Settlements.harvest(game).contains("Урожай") and Inventory.count(game.state,"berries")==2,"garden produces berries on the next day")
	expect(Settlements.harvest(game).contains("завтра") and Storage.valid(game.state),"harvest is daily and persistent")
	expect(Settlements.rename(game,"Сосновый Ключ").contains("Сосновый Ключ") and TileActions.name_at(game)=="Сосновый Ключ","hall name is used on the current cell")
	expect(Storage.write(path,game.state) and Storage.restore(path).settlement_names==game.state.settlement_names,"settlement name survives reload")
	var bad_name: Dictionary=game.state.duplicate(true)
	bad_name.settlement_names[str(game.state.p)]="Имя\nДругое"
	expect(not Storage.valid(bad_name),"settlement names are single line")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")


func combat_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Бой")
	var encounter:=Events.apply_event(game,8)
	expect(game.combat_active() and encounter.contains("замахивается"),"world event begins a telegraphed encounter")
	var before: Dictionary=game.state.duplicate(true)
	game.state.stamina=4
	before=game.state.duplicate(true)
	expect(game.combat_action("strike")=="Для этого приёма нужны силы: 5." and game.state==before,"combat refuses a strike without stamina")
	game.state.stamina=100
	game.state.combat.hp=1
	Inventory.add(game.state,"spear")
	var coins_before:=int(game.state.coins)
	var win:=game.combat_action("strike")
	expect(win.begins_with("Победа над") and not game.combat_active() and game.state.coins>coins_before,"weapon strike can win and award coins")
	expect(game.state.time==4 and game.state.event_meter==2,"combat action spends one action point without chaining another event")
	game.begin(0,"Инженер","Бой")
	Combat.start(game)
	game.state.combat.intent="heavy"
	var guarded_damage:=ceili(float(Combat.enemy(game.state.combat).heavy)*0.25)
	var guarded:=game.combat_action("guard")
	expect(guarded.contains("наносит %d урона" % guarded_damage) and game.state.stamina==97-guarded_damage and game.state.combat.intent=="attack","guard reduces a telegraphed heavy strike")
	game.state.combat.intent="recover"
	var stamina_before:=int(game.state.stamina)
	game.combat_action("guard")
	expect(game.state.stamina==stamina_before+1,"guard during enemy recovery restores strength after its cost")
	game.begin(0,"Инженер","Отход")
	Combat.start(game)
	var escape_seed:=0
	for seed in range(1,10000):
		var probe: Dictionary={"rng":seed}
		if Combat.next_random(probe)%100<75:
			escape_seed=seed
			break
	game.state.combat.rng=escape_seed
	expect(game.combat_action("retreat").contains("отступили") and not game.combat_active(),"retreat succeeds on its random check")
	game.begin(0,"Инженер","Отход")
	Combat.start(game)
	var fail_seed:=0
	for seed in range(1,10000):
		var probe: Dictionary={"rng":seed}
		if Combat.next_random(probe)%100>=75:
			fail_seed=seed
			break
	game.state.combat.rng=fail_seed
	game.state.combat.intent="attack"
	var failed_escape:=game.combat_action("retreat")
	expect(failed_escape.contains("Не удалось") and game.combat_active() and game.state.stamina<100,"failed retreat exposes player to counterattack")
	game.state.time=29
	before=game.state.duplicate(true)
	expect(game.combat_action("guard")=="Для боевого действия нужен 1 ОХ." and game.state==before,"combat action respects action-point limit")
	game.state.time=0
	game.state.stamina=11
	game.state.combat.intent="heavy"
	var defeat:=game.combat_action("strike")
	expect(defeat.contains("Силы иссякли") and not game.combat_active() and game.state.stamina==0 and game.state.tired>=3,"combat defeat ends safely with fatigue")
	game.begin(0,"Инженер","Сохранение боя")
	Combat.start(game)
	var path: String="user://combat-save-"+str(OS.get_process_id())+".json"
	expect(Storage.write(path,game.state) and Storage.restore(path)==game.state,"active combat survives save round trip")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.combat.hp=999
	expect(not Storage.valid(invalid),"save rejects invalid combat health")

func camp_checks(path: String):
	var game=Journey.new()
	game.begin(0,"Инженер","Мирон")
	var cell: int=game.position()
	var city: int=game.world().cities[0].p
	game.state.p=city
	expect(game.build_camp("site").contains("вне поселений") and game.state.camp_sites.is_empty(),"no campsite in town")
	game.state.p=cell
	expect(game.build_camp("site").contains("материалов") and game.state.time==0,"missing materials leave campsite untouched")
	game.state.items={"branch":4,"stone":4}
	game.state.event_rng=1
	expect(game.build_camp("site").contains("готово") and game.state.time==4 and Inventory.count(game.state,"branch")==2,"found a campsite")
	expect(game.build_camp("site")=="Уже построено." and game.state.time==4,"campsite cannot be built twice")
	Inventory.add(game.state,"branch",1)
	game.state.event_rng=1
	expect(game.build_camp("hearth").contains("Кострище") and Inventory.count(game.state,"stone")==0,"build hearth")
	game.state.dirty=1
	game.state.wood=0
	game.state.time=31
	expect(game.boil().contains("нужны") and game.state.dirty==1,"hearth requires a full action point")
	game.state.time=32
	game.state.event_rng=1
	expect(game.boil().contains("Кострище") and game.state.time==36 and game.state.water==3 and game.state.wood==0,"hearth cleans water without fuel")
	game.state.items={"branch":4,"fiber":4,"rope":1}
	game.state.event_rng=1
	expect(game.build_camp("shelter").contains("Навес") and game.state.items.is_empty(),"shelter accepts the full branch stack")
	game.state.stamina=40
	game.state.event_rng=1
	expect(game.rest().contains("навесом") and game.state.stamina==77,"shelter increases local rest")
	game.state.p=city
	game.state.stamina=40
	game.state.event_rng=1
	expect(not game.rest().contains("навесом") and game.state.stamina==70,"camp bonuses stay at their map cell")
	game.state.p=cell
	expect(Storage.write(path,game.state) and Storage.restore(path).camp_sites==game.state.camp_sites,"camp survives save and load")
	var invalid: Dictionary=game.state.duplicate(true)
	invalid.camp_sites[str(city)]={}
	expect(not Storage.valid(invalid),"save rejects camps in towns")
	game.state.stamina=70
	game.state.tired=4
	game.state.time=31
	expect(game.catch_breath().contains("2 ОХ") and game.state.time==31 and game.state.stamina==70,"breather needs time before next phase")
	game.state.time=32
	game.state.event_rng=1
	expect(game.catch_breath().contains("Передышка") and game.state.time==40 and game.state.stamina==88 and game.state.tired==2,"breather preserves remaining phase time")
	var legacy: Dictionary=game.state.duplicate(true)
	legacy.erase("camp_sites")
	expect(Storage.write(path,legacy) and Storage.restore(path).camp_sites.is_empty(),"old saves load with no established camps")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)

func _initialize():
	call_deferred("exercise")

func exercise():
	var file_path:="user://test-"+str(OS.get_process_id())+".json"
	var ui=load("res://main.tscn").instantiate()
	ui.save_path=file_path
	root.add_child(ui)
	await process_frame
	expect(ui.screen=="title" and ui.title_art.visible and ui.title_art.texture!=null,"illustrated main menu")
	var score_enabled: bool=ui.score.enabled
	ui.score.enabled=true
	ui.score.sync("title",false)
	expect(ui.score.playing and ui.score.stream.loop,"title plays looping original score")
	ui.score.sync("title",true)
	expect(ui.score.stream_paused,"master mute pauses score")
	ui.score.sync("play",false)
	ui.score.sync("combat",false)
	await create_timer(0.6).timeout
	expect(ui.score.stream_paused,"combat fades the score")
	ui.score.enabled=score_enabled
	ui.score.sync("title",ui.fx.muted)
	ui.choose_hero(true)
	ui.start(false)
	ui.start(false)
	await process_frame
	ui.game.state.coins=12
	ui.pass_turn()
	expect(ui.game.state.name=="Путник 2" and ui.game.state.coins==8,"second player starts independently")
	var pair_path:String=ui.active_path()
	expect(pair_path==file_path+".duo" and Storage.write(pair_path,ui.game.state),"pair saves separately")
	ui.title_screen()
	ui.save_library()
	ui.load_file(pair_path)
	ui.pass_turn()
	expect(ui.game.state.name=="Путник 1" and ui.game.state.coins==12,"restore both players and turn")
	DirAccess.remove_absolute(pair_path)
	ui.choose_hero()
	ui.hero_name.text="Яра"
	ui.start(false)
	await process_frame
	expect(ui.screen=="play" and ui.game.state.name=="Яра" and not ui.title_art.visible,"hero choice swaps title art for map")
	var game=ui.game
	availability_checks()
	scavenging_checks()
	inventory_checks(game)
	event_checks()
	crafting_checks()
	commerce_checks()
	residents_checks()
	combat_checks()
	camp_checks(file_path+"-camp")
	tile_context_checks(file_path+"-tiles")
	survival_checks()
	companion_checks(file_path+"-companion")
	combat_fallback_checks()
	equipment_checks()
	traps_checks(file_path+"-trap")
	nutrition_checks()
	weather_checks()
	delivery_checks(file_path+"-letter")
	caravan_checks(file_path+"-caravan")
	journal_checks()
	var walkthrough:=FirstJourney.run(file_path+"-first-journey")
	expect(walkthrough.is_empty(),"fresh journey through settlement, delivery and save · "+walkthrough)
	var camp_walkthrough:=CampWalkthrough.run(file_path+"-camp-walkthrough")
	expect(camp_walkthrough.is_empty(),"fresh journey through camp, settlement and city hall · "+camp_walkthrough)
	workshop_checks(file_path+"-workshop")
	var available: Dictionary=Availability.evaluate(game)
	ui.refresh_field_actions()
	var tiles: Dictionary=ui.field_tiles
	expect(ui.tile_btn.text=="Осмотреть" and not ui.field_btn.disabled,"current cell can be inspected")
	expect(tiles[5].disabled==not available.forage and tiles[6].disabled==not available.boil and tiles[4].disabled==not available.drink,"context menu follows water availability")
	expect(tiles[7].disabled==not available.gather,"context menu follows gathering availability")
	ui.select_field_tab(1)
	expect(tiles[7].visible and tiles[7].icon!=null and not tiles[4].visible,"gather tab isolates illustrated resource actions")
	ui.select_field_tab(0)
	expect(tiles[4].visible and not tiles[7].visible,"traveller tab restores water actions")
	var stored_water: int=game.state.water
	game.state.thirst=20
	ui.refresh()
	tiles[4].pressed.emit()
	expect(game.state.water==stored_water-1 and game.state.thirst==0,"drinking through water menu")
	game.state.water=stored_water
	game.state.dirty=1
	game.state.wood=1
	ui.refresh()
	tiles[6].pressed.emit()
	expect(game.state.water==stored_water+1 and game.state.dirty==0 and game.state.wood==0,"boiling through water menu")
	game.state.water=stored_water
	game.state.wood=1
	var menu: PopupMenu=ui.game_menu.get_popup()
	menu.id_pressed.emit(0)
	expect(Storage.restore(file_path).name=="Яра","save through journey menu")
	game.state.name="Черновик"
	menu.id_pressed.emit(1)
	expect(ui.confirm_load.visible and game.state.name=="Черновик","load asks before replacing active journey")
	ui.confirm_load.hide()
	ui.confirm_load.confirmed.emit()
	expect(game.state.name=="Яра" and ui.screen=="play","load restores saved journey")
	game.state.name="Контроль"
	ui.game_menu.get_popup().id_pressed.emit(5)
	expect(Storage.restore(ui.checkpoint_path()).name=="Контроль" and Storage.restore(file_path).name=="Яра","checkpoint preserves the ordinary save")
	game.state.name="Черновик"
	ui.game_menu.get_popup().id_pressed.emit(6)
	expect(ui.confirm_load.visible and game.state.name=="Черновик","checkpoint asks before loading")
	ui.confirm_load.hide()
	ui.confirm_load.confirmed.emit()
	expect(game.state.name=="Контроль" and Storage.restore(file_path).name=="Яра","checkpoint restores its own state only")
	DirAccess.remove_absolute(ui.checkpoint_path())
	game.state.name="Яра"
	menu=ui.game_menu.get_popup()
	menu.id_pressed.emit(2)
	await process_frame
	var settings_popup: PopupMenu=ui.game_menu.get_child(-1)
	expect(settings_popup.visible and settings_popup.item_count>=2,"journey settings open separately")
	settings_popup.hide()
	var original_mute: bool=ui.fx.muted
	ui.fx.muted=false
	ui.fx.cue("tap")
	ui.fx.cue("step")
	expect(ui.fx.players.tap.playing and ui.fx.players.step.playing,"interface and footstep cues can overlap")
	var original_wind: bool=ui.fx.wind_enabled
	ui.fx.wind_enabled=true
	ui.fx.set_wind_context(true)
	expect(ui.fx.wind.playing and ui.fx.wind.stream.loop,"outdoor ambience loops")
	ui.fx.muted=true
	ui.fx.sync_wind()
	expect(not ui.fx.wind.playing,"mute also silences ambience")
	ui.fx.wind_enabled=original_wind
	ui.fx.muted=original_mute
	ui.fx.sync_wind()
	await process_frame
	var city:=int(game.world().cities[0].p)
	var first:int=game.position()
	ui.move_to(city)
	ui.move_to(first)
	expect(ui.board.moving and game.position()==city,"ignore double step")
	await create_timer(.35).timeout
	expect(not ui.board.moving and ui.board.shift.length()<.01,"camera settles")
	var actions=ui.content.get_child(-1).get_child(0)
	print("Action bar ",actions.size," minimum ",actions.get_combined_minimum_size())
	expect(actions.get_combined_minimum_size().x<=912 and actions.get_child(1).position.y==actions.get_child(2).position.y,"single action row")
	expect(actions.get_child_count()==3,"cell label and two contextual controls")
	var edge := 0.0
	for button in actions.get_children():
		var rect: Rect2 = button.get_rect()
		expect(rect.position.x>=edge and rect.end.x<=actions.size.x and rect.position.y>=0 and rect.end.y<=actions.size.y,"action fits: "+button.text)
		edge=rect.end.x
	var base_size: Vector2=ui.size
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for width in [360,960,1920]:
		ui.size=Vector2(width,540)
		await process_frame
		await process_frame
		expect(actions.size.x<=width-48,"action panel fits at %dpx" % width)
		var checked_rects: Array[Rect2]=[]
		for button in actions.get_children():
			var rect:=Rect2(button.position,button.size)
			expect(rect.position.x>=0 and rect.end.x<=actions.size.x,"action fits at %dpx: %s" % [width,button.text])
			for previous_rect in checked_rects:
				expect(not rect.intersects(previous_rect),"actions do not overlap at %dpx: %s" % [width,button.text])
			checked_rects.append(rect)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size=base_size
	await process_frame
	game.state.stamina=80
	expect(Inventory.add(game.state,"tonic") and Inventory.add(game.state,"berryDrink"),"prepare inventory UI items")
	var hover_target:=int(Journey.neighbours(game.position(),game.dimensions())[0])
	var pointer:=InputEventMouseMotion.new()
	pointer.position=ui.board.center(hover_target)
	ui.board._gui_input(pointer)
	expect(ui.board.hovered==hover_target,"map highlights the hovered neighboring hex")
	var palette_image: Image=ItemIcon.ATLAS.get_image()
	var branch_tint:=palette_image.get_pixel(10,10)
	var stone_tint:=palette_image.get_pixel(138,10)
	expect(absf(branch_tint.r-stone_tint.r)+absf(branch_tint.g-stone_tint.g)+absf(branch_tint.b-stone_tint.b)>0.1,"item atlas uses distinct material backdrops")
	var original_motion:=bool(ui.board.reduced_motion)
	ui.board.shift=Vector2(12,5)
	ui.board.lift=3.0
	ui.board.set_motion_reduced(true)
	expect(ui.board.reduced_motion and ui.board.shift==Vector2.ZERO and ui.board.lift==0.0,"reduced motion stops map travel immediately")
	ui.board.set_motion_reduced(original_motion)
	for definition in Inventory.ITEMS.data:
		var icon: TextureRect=ItemIcon.new(str(definition.id))
		var atlas:=icon.texture as AtlasTexture
		expect(atlas!=null and atlas.region.size==Vector2(64,64) and atlas.region.position.x<448 and atlas.region.position.y<192,"item icon texture: "+str(definition.id))
		icon.free()
	ui.open_inventory()
	await process_frame
	expect(ui.screen=="inventory" and ui.inventory_grid.get_child_count()==Inventory.SLOT_COUNT,"inventory slot screen")
	ui.inventory_filter=3
	ui.open_inventory()
	expect(ui.inventory_selected.is_empty() or Inventory.category(ui.inventory_selected)=="gear","inventory filter does not select hidden supplies")
	ui.inventory_filter=0
	ui.open_inventory()
	ui.open_crafting()
	await process_frame
	expect(ui.screen=="crafting" and ui.crafting_buttons.size()==Crafting.RECIPES.data.size() and ui.crafting_buttons.rope.disabled,"crafting screen lists recipes and respects ingredients")
	ui.open_inventory()
	await process_frame
	var inventory_base_size: Vector2=ui.size
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.size=Vector2(360,540)
	ui.open_inventory()
	await process_frame
	await process_frame
	expect(ui.inventory_grid.columns==3 and ui.inventory_grid.get_combined_minimum_size().x<=264 and ui.content.size.x<=312,"inventory panel fits at narrow width · columns %d · content %.1f" % [ui.inventory_grid.columns,ui.content.size.x])
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size=inventory_base_size
	ui.open_inventory()
	await process_frame
	ui.use_inventory_item("tonic")
	await process_frame
	expect(game.state.stamina==95 and Inventory.count(game.state,"tonic")==0,"inventory use action")
	ui.open_inventory_selection("berryDrink")
	for control in ui.inventory_details.find_children("*","Button",true,false):
		if control.text.begins_with("Оставить"):
			control.pressed.emit()
			break
	expect(ui.confirm_discard.visible and Inventory.count(game.state,"berryDrink")==1,"discard waits for confirmation")
	ui.confirm_discard.hide()
	ui.confirm_discard.confirmed.emit()
	await process_frame
	expect(Inventory.count(game.state,"berryDrink")==0,"inventory discard action")
	expect(GroundCache.items_at(game).get("berryDrink",0)==1,"discard leaves a recoverable item on the current cell")
	expect(Storage.write(file_path,game.state) and Storage.restore(file_path).caches==game.state.caches,"cache survives save and load")
	GroundCache.transfer(game,"berryDrink",true)
	expect(Inventory.count(game.state,"berryDrink")==1 and GroundCache.items_at(game).is_empty(),"recover item and remove empty cache")
	ui.play("Поход продолжается.")
	await process_frame
	expect(ui.screen=="play","return from inventory")
	expect(game.state.p==city and game.state.time==4,"world movement")
	ui.tile_btn.pressed.emit()
	await process_frame
	expect(game.inside() and ui.tile_btn.text=="На тракт","entering reveals the context for the gate")
	expect(TownNavigation.route(game,6).is_empty(),"unknown streets cannot be an automatic walk destination")
	var known_route:=TownNavigation.route(game,97)
	expect(known_route.size()==2 and known_route.back()==97,"visible city route contains legal steps")
	var before_preview: int=game.state.stamina
	ui.move_to(97)
	expect(ui.route_target==97 and ui.board.route_preview.size()==2 and game.state.stamina==before_preview,"route preview spends no strength")
	ui.cancel_route()
	expect(ui.route_target==-1 and ui.board.route_preview.is_empty(),"route cancellation clears preview")
	expect(not Exploration.memory(game).has("6") and Exploration.visible(game).has(TownLayout.GATE),"town begins partially hidden")
	expect(game.market().is_empty() and game.resident().is_empty(),"gate cannot open market or resident")
	ui.open_inventory()
	await process_frame
	var market_base_size: Vector2=ui.size
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.size=Vector2(360,540)
	game.state.local=TownLayout.MARKET
	ui.play("Рынок")
	ui.interact_tile()
	await process_frame
	await process_frame
	expect(ui.screen=="market" and game.market().has("stock") and ui.content.size.x<=312,"market screen opens and fits at a settlement on narrow screens · %.1f" % ui.content.size.x)
	var market_scroll:=ui.content.get_child(-1) as ScrollContainer
	var market_bar:=market_scroll.get_v_scroll_bar()
	var market_bottom:=int(market_bar.max_value-market_bar.page)
	market_scroll.scroll_vertical=market_bottom
	await process_frame
	var last_good:=market_scroll.get_child(0).get_child(-1) as Control
	expect(market_bottom>0 and last_good.get_global_rect().end.y<=market_scroll.get_global_rect().end.y+1,"the last market card can be scrolled into view")
	ui.trade_market_item("berries",true,market_scroll.scroll_vertical)
	await process_frame
	await process_frame
	var refreshed_market:=ui.content.get_child(-1) as ScrollContainer
	expect(refreshed_market.scroll_vertical>0,"trading preserves the market scroll position")
	game.state.local=TownLayout.resident_cell(game)
	ui.play("Житель")
	ui.interact_tile()
	await process_frame
	await process_frame
	expect(ui.screen=="resident" and game.resident().has("request") and ui.content.size.x<=312,"resident request screen fits at narrow width · %.1f" % ui.content.size.x)
	expect(ui.resident_row.vertical and ui.resident_portrait.artwork.texture!=null,"phone layout places the resident portrait above dialogue")
	var portrait_paths: Dictionary={}
	for person in Residents.PEOPLE.data:
		var path: String="res://assets/portraits-v2/%s.jpg" % person.id
		var portrait:=load(path) as Texture2D
		expect(portrait!=null and portrait.get_height()>portrait.get_width() and not portrait_paths.has(path),"portrait for "+str(person.name))
		portrait_paths[path]=true
	var combat_demo=Journey.new()
	combat_demo.begin(0,"Инженер","Бой")
	Combat.start(combat_demo)
	ui.game=combat_demo
	ui.open_combat()
	await process_frame
	expect(ui.screen=="combat" and ui.combat_buttons.size()==3 and not ui.combat_buttons.guard.disabled,"combat screen exposes all three choices")
	combat_demo.state.combat.hp=1
	ui.combat_choice("strike")
	await process_frame
	expect(ui.screen=="play" and not combat_demo.combat_active(),"victory returns to the journey screen")
	ui.game=game
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size=market_base_size
	game.state.local=Journey.GATE
	ui.play("Поход продолжается.")
	await process_frame
	var old_time:int=game.state.time
	var local_step:int=Journey.neighbours(game.position(),Journey.TOWN)[2]
	expect(TownLayout.SITES.has(Journey.GATE) and ui.board.hit_cell(ui.board.center(Journey.GATE))==Journey.GATE,"town gate is both marked and selectable")
	for route in TownLayout.ROUTES:
		for i in range(1,route.size()):
			expect(Journey.neighbours(route[i-1],Journey.TOWN).has(route[i]),"town route connects adjacent hexes")
	var city_stamina: int=game.state.stamina
	var local_start: Vector2=ui.board.center(game.position())
	ui.board.reduced_motion=false
	ui.move_to(local_step)
	expect((ui.board.center(local_step)+ui.board.hero_walk_delta).distance_to(local_start)<0.01,"town movement starts at the old visible position")
	await create_timer(0.35).timeout
	expect(ui.board.hit_cell(ui.board.center(local_step))==local_step and ui.board.hero_walk_delta==Vector2.ZERO,"hero and city hit test settle at the destination")
	expect(game.state.local==local_step and game.state.time==old_time and game.state.stamina==city_stamina-1,"city step costs one strength without spending action points")
	expect(Storage.write(file_path,game.state),"save in city")
	expect(game.passage().contains("через ворота") and game.inside(),"exit requires gate")
	game.walk(Journey.GATE)
	game.passage()
	expect(not game.inside() and game.state.p==city,"exit")
	var field: int=-1
	for p in game.world().land.size():
		game.state.p=p
		if int(game.world().land[p])!=4 and int(game.world().tile[p]) not in [10,21] and game.city_name().is_empty():
			field=p
			break
	expect(field>=0,"inventory gathering location")
	if field>=0:
		game.state.p=field
		game.state.time=0
	game.state.stamina=100
	game.state.item_harvest={}
	ui.open_inventory()
	await process_frame
	expect(not ui.inventory_gather_buttons.fiber.disabled,"inventory exposes available gathering")
	ui.gather_inventory_item("fiber")
	await process_frame
	expect(Inventory.count(game.state,"fiber")>=3 and ui.inventory_gather_buttons.fiber.disabled,"inventory gathering action")
	ui.play("Поход продолжается.")
	await process_frame
	for index in 3:
		game.begin(index,"Инженер","Мирон")
		var shore_found:=false
		for p in 875:
			if int(game.world().land[p])==4 or int(game.world().tile[p]) in [10,21]:
				continue
			game.state.p=p
			if game.shore() and game.city_name().is_empty():
				var stamina:int=game.state.stamina
				game.forage(true)
				expect(game.state.dirty==1 and game.state.time==8 and game.state.stamina==stamina,"collect at shore")
				shore_found=true
				break
		expect(shore_found,"shore in region")
	game.boil()
	expect(game.state.dirty==0 and game.state.water==3 and game.state.wood==0,"boil")
	game.state.thirst=20
	game.drink()
	expect(game.state.thirst==0 and game.state.water==2,"drink")
	for p in 875:
		game.state.p=p
		if int(game.world().land[p])!=4 and int(game.world().tile[p])==0 and not game.shore():
			break
	expect(game.chance()==25,"field odds")
	game.forage(false)
	expect(game.chance()==16 and game.state.practice==1 and game.state.thirst==2,"repeat field search")
	game.state.dirty=6
	old_time=game.state.time
	game.forage(false)
	expect(game.state.time==old_time,"capacity guard")
	expect(Storage.write(file_path,game.state),"second save")
	var saved:=Storage.restore(file_path)
	expect(saved==game.state,"round trip")
	var f:=FileAccess.open(file_path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	expect(Storage.restore(file_path).local==local_step,"recover city backup")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file_path+suffix):
			DirAccess.remove_absolute(file_path+suffix)
	game.begin(0,"Инженер","Мирон")
	game.gather()
	expect(game.state.wood>1 and game.state.time==8 and game.state.stamina==94,"wood cost")
	expect(Storage.write(file_path,game.state),"save harvest")
	game.state=Storage.restore(file_path)
	game.gather()
	expect(game.state.time==8,"daily limit after reload")
	game.state.time=128
	game.gather()
	expect(game.state.time==136,"new day")
	DirAccess.remove_absolute(file_path)
	ui.fx.muted=true
	ui.fx.sync_wind()
	ui.score.stop()
	for player in ui.fx.players.values():
		player.stop()
	await create_timer(0.55).timeout
	ui.queue_free()
	await process_frame
	print("Journey checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
