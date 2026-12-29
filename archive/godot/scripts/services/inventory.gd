extends RefCounted
const Survival = preload("res://scripts/services/survival.gd")
const Nutrition = preload("res://scripts/services/nutrition.gd")
const Lighting = preload("res://scripts/services/lighting.gd")

const ITEMS = preload("res://assets/items.json")
const CAPACITY := 18.0
const SLOT_COUNT := 24
const MATERIALS := ["branch","fiber","stone","herb","scrap","wood","rope"]
const CONSUMABLES := ["berries","ration","bandage","salve","tonic","antiseptic","purifier","berryDrink","restPack"]

static func category(id: String) -> String:
	if id in MATERIALS: return "materials"
	if id in CONSUMABLES: return "supplies"
	return "gear"

static func purpose(id: String) -> String:
	match id:
		"torch": return "Освещает дорогу на 6 ОХ."
		"spear": return "Усиливает удар и даёт защитный приём против обычной атаки."
		"trap": return "Можно оставить в лесу и проверить после одной фазы."
		"filter": return "Очищает до трёх порций сырой воды."
		"purifier": return "Очищает одну порцию сырой воды."
		"ration": return "Снимает до 35 голода."
		"berries": return "Снимают до 12 голода или идут в рецепты."
		"antiseptic": return "Снижает болезнь на 35."
		"tonic": return "Восстанавливает до 15 сил."
		"restPack": return "Снимает до 5 усталости, восстанавливает до 10 сил."
		"berryDrink": return "Снимает до 25 жажды."
		_: return "Припас для ремесла, обмена или поручений."

static func item(id: String) -> Dictionary:
	for definition in ITEMS.data:
		if definition.id == id:
			return definition
	return {}

static func count(state: Dictionary, id: String) -> int:
	return int(state.get("items", {}).get(id, 0))

static func weight(state: Dictionary) -> float:
	var total := 0.0
	var items: Dictionary = state.get("items", {})
	for id in items:
		var definition := item(str(id))
		if not definition.is_empty():
			total += float(definition.weight) * int(items[id])
	return total

static func valid_items(value: Variant, capacity: float = CAPACITY) -> bool:
	if not value is Dictionary or value.size() > ITEMS.data.size():
		return false
	var total := 0.0
	for id in value:
		if not id is String or not whole(value[id], 1, int(item(id).get("limit", 0))):
			return false
		total += float(item(id).weight) * int(value[id])
	return total <= capacity + 0.001

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and value >= low and value <= high and floor(value) == value

static func can_add(state: Dictionary, id: String, amount: int = 1, capacity: float = CAPACITY) -> bool:
	var definition := item(id)
	if definition.is_empty() or amount < 1:
		return false
	var items: Dictionary = state.get("items", {})
	if not valid_items(items,capacity) or count(state,id) + amount > int(definition.limit):
		return false
	return weight(state) + float(definition.weight) * amount <= capacity + 0.001

static func add(state: Dictionary, id: String, amount: int = 1, capacity: float = CAPACITY) -> bool:
	if not can_add(state,id,amount,capacity):
		return false
	if not state.has("items"):
		state.items = {}
	state.items[id] = count(state,id) + amount
	return true

static func can_remove(state: Dictionary, id: String, amount: int = 1) -> bool:
	return not item(id).is_empty() and amount >= 1 and count(state,id) >= amount

static func remove(state: Dictionary, id: String, amount: int = 1) -> bool:
	if not can_remove(state,id,amount):
		return false
	state.items[id] -= amount
	if state.items[id] == 0:
		state.items.erase(id)
	return true

static func use_error(state: Dictionary, id: String) -> String:
	if item(id).is_empty():
		return "Неизвестный предмет."
	if count(state,id) < 1:
		return "Предмета нет в рюкзаке."
	match id:
		"torch":
			return Lighting.light_error(state)
		"berries","ration":
			return "" if Nutrition.hunger(state)>0 else "Вы не голодны."
		"tonic":
			return "" if int(state.get("stamina",100)) < 100 else "Выносливость уже полная."
		"berryDrink":
			return "" if int(state.get("thirst",0)) > 0 else "Жажды нет."
		"restPack":
			return "" if int(state.get("tired",0)) > 0 else "Усталость уже снята."
		"antiseptic":
			return "" if Survival.illness(state)>0 else "Признаков болезни нет."
		"purifier","filter":
			return "" if int(state.dirty)>0 else "Нет сырой воды для очистки."
		_:
			return "Для этого предмета ещё нет действия."

static func can_use(state: Dictionary, id: String) -> bool:
	return use_error(state,id).is_empty()

static func use(state: Dictionary, id: String) -> String:
	var error := use_error(state,id)
	if not error.is_empty():
		return error
	remove(state,id)
	if id=="torch":
		return Lighting.ignite(state)
	if Nutrition.FOOD.has(id):
		return Nutrition.eat(state,id)
	if id == "tonic":
		state.stamina = mini(100,int(state.stamina) + 15)
		return "Травяной настой · силы +15"
	if id == "berryDrink":
		state.thirst = maxi(0,int(state.thirst) - 25)
		return "Ягодный напиток · жажда −25"
	if id == "antiseptic":
		Survival.recovery(state,35)
		return "Антисептический отвар · болезнь −35"
	if id == "purifier":
		state.dirty-=1
		state.water+=1
		return "Очищающая смесь · чистая вода +1"
	if id=="filter":
		var cleaned:=mini(3,int(state.dirty))
		state.dirty-=cleaned
		state.water+=cleaned
		return "Фильтр израсходован · чистая вода +%d" % cleaned
	state.tired = maxi(0,int(state.tired)-5)
	state.stamina = mini(100,int(state.stamina)+10)
	return "Сухой дорожный набор · усталость −5, силы +10"
