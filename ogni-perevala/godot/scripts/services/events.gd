extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const Combat = preload("res://scripts/services/combat.gd")
const Weather = preload("res://scripts/services/weather.gd")
const Nutrition = preload("res://scripts/services/nutrition.gd")
const Chronicle = preload("res://scripts/services/chronicle.gd")
const EVENT_COUNT := 16
const CHANCE_BASE := 3
const CHANCE_STEP := 2
const CHANCE_CAP := 23

static func eligible(game) -> Array[int]:
	if game.inside():
		return [13,14,15]
	var pool: Array[int]=[0,1,2,3,5,6,7,9,10,11]
	if game.city_name().is_empty(): pool.append(8)
	if Weather.current(game.state)==Weather.RAIN:
		pool.erase(2)
		pool.append(4)
		pool.append(12)
	return pool

static func after_action(game, before: int, result: String, allow_world_event: bool = true) -> String:
	if int(game.state.time) <= before:
		return result
	var state: Dictionary = game.state
	state.event_meter = mini(CHANCE_CAP-CHANCE_BASE,int(state.get("event_meter",0))+CHANCE_STEP)
	if not allow_world_event:
		return result
	var roll := next_random(state)
	if roll % 100 >= CHANCE_BASE + int(state.event_meter):
		return result
	var pool:=eligible(game)
	pool.erase(int(state.get("event_last",-1)))
	var event_id: int=pool[next_random(state)%pool.size()]
	state.event_last = event_id
	state.event_meter = 0
	var notice:=apply_event(game,event_id)
	Chronicle.record(state,"event",notice)
	return result + "\n" + notice

static func next_random(state: Dictionary) -> int:
	var value := int(state.get("event_rng",1))
	value = int((int(value) * 1103515245 + 12345) & 2147483647)
	state.event_rng = value
	return value

static func apply_event(game, event_id: int) -> String:
	var state: Dictionary = game.state
	match event_id:
		0:
			if Inventory.add(state,"berries",2):
				return "На тропе нашлись спелые ягоды: +2 ягоды."
			state.thirst = maxi(0,int(state.thirst)-8)
			return "Свежие ягоды утолили жажду, но в рюкзаке не осталось места."
		1:
			state.stamina = mini(100,int(state.stamina)+10)
			return "Короткая передышка у тёплого камня: +10 сил."
		2:
			state.thirst = mini(100,int(state.thirst)+6)
			return "Сухой ветер усилился: +6 жажды."
		3:
			state.tired = mini(30,int(state.tired)+2)
			return "Крутой осыпной склон утомил сильнее: +2 усталости."
		4:
			if int(state.wood)>0:
				state.wood = int(state.wood)-1
				return "Ливень испортил связку дров: −1 дрова."
			state.thirst = mini(100,int(state.thirst)+3)
			return "Ливень промочил одежду и добавил сырости: +3 жажды."
		5:
			if Inventory.add(state,"herb",1):
				return "У тропы найден целебный сбор: +1 трава."
			state.stamina = mini(100,int(state.stamina)+5)
			return "Целебные травы помогли восстановить +5 сил."
		6:
			if int(state.water)>0:
				state.water = int(state.water)-1
				state.dirty = mini(6,int(state.dirty)+1)
				return "Фляга дала течь: −1 чистая вода, +1 сырая вода."
			state.dirty = mini(6,int(state.dirty)+1)
			return "Под камнями обнаружилась сырая вода: +1."
		7:
			state.tired = maxi(0,int(state.tired)-1)
			state.thirst = maxi(0,int(state.thirst)-3)
			return "С попутным ветром дорога далась легче: −1 усталость, −3 жажды."
		8:
			return Combat.start(game)
		9:
			if Inventory.add(state,"fiber"):
				return "У дороги нашлось крепкое волокно · +1 волокно."
			return "Крепкое волокно пришлось оставить у дороги. Рюкзак полон."
		10:
			state.tired=mini(30,int(state.tired)+1)
			return "Камешек попал в сапог · +1 усталость."
		11:
			if int(state.water)<6:
				state.water+=1
				return "Попутчик поделился питьевой водой · +1 порция."
			return "Попутчик указал на родник. Ваша фляга уже полна."
		12:
			if int(state.dirty)<6:
				state.dirty+=1
				return "Дождь наполнил выемку в скале · +1 сырая вода."
			return "В выемке скопилась дождевая вода. Во фляге нет места."
		13:
			state.coins=mini(1000000000,int(state.coins)+1)
			return "У лотка нашлась обронённая монета · +1 монета."
		14:
			state.tired=maxi(0,int(state.tired)-2)
			return "Житель пустил вас посидеть под навесом · −2 усталости."
		15:
			if Nutrition.hunger(state)>0:
				state.hunger=maxi(0,Nutrition.hunger(state)-8)
				return "Уличный пекарь угостил лепёшкой · −8 голода."
			return "Пекарь предложил лепёшку. Вы поблагодарили его и пошли дальше."
		_: return "Ничего необычного не произошло."
