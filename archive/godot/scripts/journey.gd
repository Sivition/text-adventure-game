extends RefCounted

const Movement = preload("res://scripts/services/movement.gd")
const Water = preload("res://scripts/services/water.gd")
const Camp = preload("res://scripts/services/camp.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const Wood = preload("res://scripts/services/wood.gd")
const Clock = preload("res://scripts/services/clock.gd")
const Exploration = preload("res://scripts/services/exploration.gd")
const Scavenging = preload("res://scripts/services/scavenging.gd")
const Events = preload("res://scripts/services/events.gd")
const Crafting = preload("res://scripts/services/crafting.gd")
const Commerce = preload("res://scripts/services/commerce.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Combat = preload("res://scripts/services/combat.gd")
const TownLayout = preload("res://scripts/town_layout.gd")
const Survival = preload("res://scripts/services/survival.gd")

const WORLDS = preload("res://assets/worlds.json")
const ORIGINS = preload("res://assets/origins.json")
const WORLD := Vector2i(35,25)
const TOWN := Vector2i(13,11)
const GATE := TownLayout.GATE
const PHASES := ["Утро","День","Вечер","Ночь"]
var state: Dictionary
var random := RandomNumberGenerator.new()

func begin(region: int, origin: String, hero_name: String):
	state = {"version":1,"region":region,"origin":origin,"name":hero_name.strip_edges().left(28),
		"p":int(WORLDS.data[region].start),"local":-1,"time":0,"stamina":100,"thirst":0,
		"dirty":0,"water":2,"wood":1,"tired":0,"practice":0,"searches":{},"seen":{},"items":{},"item_harvest":{},
		"event_meter":0,"event_rng":int(hash(hero_name + str(region))) & 2147483647,"event_last":-1,"coins":8,"markets":{},"people":{},
		"combat":{"active":false,"enemy":0,"hp":0,"max_hp":0,"intent":"attack","turn":0,"rng":1},"camp_sites":{},"town_seen":{}}
	if state.name.is_empty():
		state.name = "Странник"
	reveal()

func world() -> Dictionary:
	return WORLDS.data[int(state.region)]

func inside() -> bool:
	return state.local >= 0

func dimensions() -> Vector2i:
	return TOWN if inside() else WORLD

func position() -> int:
	return int(state.local if inside() else state.p)

static func neighbours(p: int, dims: Vector2i) -> Array[int]:
	var result: Array[int] = []
	var y := floori(float(p)/dims.x)
	var x := p % dims.x
	var shift := y & 1
	for d in [Vector2i(-1+shift,-1),Vector2i(shift,-1),Vector2i.LEFT,Vector2i.RIGHT,Vector2i(-1+shift,1),Vector2i(shift,1)]:
		var cell: Vector2i = Vector2i(x,y)+d
		result.append(cell.y*dims.x+cell.x if Rect2i(Vector2i.ZERO,dims).has_point(cell) else -1)
	return result

func city_name() -> String:
	for c in world().cities:
		if int(c.p)==int(state.p):
			return str(c.name)
	return ""

func reveal():
	Exploration.reveal(self)

func ap() -> int:
	return Clock.ap(self)

func walk(to: int) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Movement.walk(self,to))

func passage() -> String:
	return Movement.passage(self)

func shore() -> bool:
	return Exploration.shore(self)

func skill() -> int:
	return Water.skill(self)

func chance() -> int:
	return Water.chance(self)

func forage(direct: bool) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Water.forage(self,direct))

func boil() -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Water.boil(self))

func drink() -> String:
	return Water.drink(self)

func drink_raw() -> String:
	var error:=Survival.raw_water_error(state)
	if not error.is_empty():
		return error
	return Survival.drink_raw(state,Events.next_random(state)%100)

func rest() -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Camp.rest(self))

func catch_breath() -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Camp.catch_breath(self))

func build_camp(id: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,CampSites.build(self,id))

func gather() -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Wood.gather(self))

func can_gather_item(id: String) -> bool:
	return Scavenging.can_gather(self,id)

func gather_item(id: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Scavenging.gather(self,id))

func can_craft(id: String) -> bool:
	return Crafting.can_craft(self,id)

func craft(id: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Crafting.craft(self,id))

func market() -> Dictionary:
	return Commerce.market(self)

func buy_item(id: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Commerce.transact(self,id,true))

func sell_item(id: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Commerce.transact(self,id,false))

func resident() -> Dictionary:
	return Residents.profile(self)

func talk_to_resident() -> String:
	return Residents.talk(self)

func tease_resident() -> String:
	return Residents.talk(self,"tease")

func help_resident() -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Residents.help(self))

func combat_active() -> bool:
	return Combat.active(self)

func combat_action(action: String) -> String:
	var before := int(state.time)
	return Events.after_action(self,before,Combat.act(self,action),false)
