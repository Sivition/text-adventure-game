extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const AMOUNTS := {"branch":2,"stone":2,"fiber":3,"herb":1,"berries":2}

static func quantity(game, id: String) -> int:
	var amount: int = AMOUNTS.get(id,0)
	if amount == 0:
		return 0
	var p: int = int(game.state.p)
	var world: Dictionary = game.world()
	if id == "branch" and int(world.tile[p]) in [8,9]:
		amount += 1
	elif id == "stone":
		for neighbor in game.neighbours(p,game.dimensions()):
			if neighbor >= 0 and int(world.tile[neighbor]) == 10:
				amount += 1
				break
	elif id == "fiber":
		for neighbor in game.neighbours(p,game.dimensions()):
			if neighbor >= 0 and int(world.land[neighbor]) == 4:
				amount += 1
				break
	elif id == "herb":
		if int(world.land[p]) in [2,3,5]:
			amount += 1
	elif id == "berries":
		if int(world.tile[p]) in [8,9,11]:
			amount += 1
	return amount

static func carryable(game, id: String) -> int:
	for amount in range(quantity(game,id),0,-1):
		if Inventory.can_add(game.state,id,amount):
			return amount
	return 0

static func gather_error(game, id: String) -> String:
	if not AMOUNTS.has(id):
		return "Такой материал нельзя собрать вручную."
	if game.inside() or not game.city_name().is_empty():
		return "Собирать предметы можно только за городом."
	var state: Dictionary = game.state
	var key: String = "%d-%s" % [int(state.p),id]
	var day: int = floori(state.time / 128.0)
	if state.get("item_harvest",{}).get(key,-1) == day:
		return "Этот материал здесь уже собрали сегодня."
	if game.ap() < 8:
		return "Для сбора нужны 2 ОХ."
	if int(state.stamina) < 6:
		return "Для сбора нужны 6 сил."
	if carryable(game,id)==0:
		return "В рюкзаке нет места для этого материала."
	return ""

static func can_gather(game, id: String) -> bool:
	return gather_error(game,id).is_empty()

static func gather(game, id: String) -> String:
	var error: String = gather_error(game,id)
	if not error.is_empty():
		return error
	var state: Dictionary = game.state
	var key: String = "%d-%s" % [int(state.p),id]
	var amount:=carryable(game,id)
	Inventory.add(state,id,amount)
	if not state.has("item_harvest"):
		state.item_harvest = {}
	state.item_harvest[key] = floori(state.time / 128.0)
	Clock.spend(state,8)
	state.stamina = maxi(0,int(state.stamina)-6)
	state.thirst = mini(100,int(state.thirst)+2)
	return "Сбор · %s +%d · −2 ОХ, −6 сил, +2 жажды" % [str(Inventory.item(id).name),amount]

static func valid_history(value: Variant) -> bool:
	if not value is Dictionary or value.size() > 4375:
		return false
	for key in value:
		if not key is String:
			return false
		var parts: PackedStringArray = key.split("-",false,1)
		if parts.size() != 2 or not parts[0].is_valid_int() or str(int(parts[0])) != parts[0] or int(parts[0]) < 0 or int(parts[0]) > 874:
			return false
		if not AMOUNTS.has(parts[1]) or not whole(value[key],0,2147483647):
			return false
	return true

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value >= low and value <= high and floor(value) == value
