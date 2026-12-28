extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const Combat = preload("res://scripts/services/combat.gd")
const EVENT_COUNT := 9
const CHANCE_BASE := 3
const CHANCE_STEP := 2
const CHANCE_CAP := 23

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
	var event_id := next_random(state) % EVENT_COUNT
	if event_id == int(state.get("event_last",-1)):
		event_id = (event_id + 1 + next_random(state) % (EVENT_COUNT-1)) % EVENT_COUNT
	state.event_last = event_id
	state.event_meter = 0
	return result + "\n" + apply_event(game,event_id)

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
		_:
			return Combat.start(game)
