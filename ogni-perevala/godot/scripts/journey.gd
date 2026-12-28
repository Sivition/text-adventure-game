extends RefCounted

const WORLDS = preload("res://assets/worlds.json")
const ORIGINS = preload("res://assets/origins.json")
const WORLD := Vector2i(35,25)
const TOWN := Vector2i(13,11)
const GATE := 123
const PHASES := ["Утро","День","Вечер","Ночь"]
var state: Dictionary
var random := RandomNumberGenerator.new()

func begin(region: int, origin: String, hero_name: String):
	state = {"version":1,"region":region,"origin":origin,"name":hero_name.strip_edges().left(28),
		"p":int(WORLDS.data[region].start),"local":-1,"time":0,"stamina":100,"thirst":0,
		"dirty":0,"water":2,"wood":1,"tired":0,"practice":0,"searches":{},"seen":{}}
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
	var frontier := [int(state.p)]
	var seen := {int(state.p):true}
	for i in 3:
		var next := []
		for p in frontier:
			for n in neighbours(p,WORLD):
				if n>=0 and not seen.has(n):
					seen[n]=true
					next.append(n)
		frontier=next
	for p in seen:
		state.seen[str(p)]=true

func ap() -> int:
	return 32-int(state.time)%32

func walk(to: int) -> String:
	if to<0 or not neighbours(position(),dimensions()).has(to):
		return "Выберите соседний гекс."
	if inside():
		state.local=to
		return "Шаг по городу · бесплатно"
	if int(world().land[to])==4 or int(world().tile[to]) in [10,21]:
		return "Здесь пути нет."
	var cost := 4 + floori(state.tired/10.0) + (3 if state.thirst>=90 else (1 if state.thirst>=65 else 0))
	if state.stamina<4 or ap()<cost:
		return "Перед дорогой нужен привал."
	state.p=to
	state.time+=cost
	state.stamina=maxi(0,state.stamina-(8 if state.thirst>=80 else 4))
	state.tired=mini(30,state.tired+1)
	reveal()
	return "Шаг · −%s ОХ" % (cost/4.0)

func passage() -> String:
	if inside():
		state.local=-1
		return "Вы вышли на тракт."
	if city_name().is_empty():
		return "Для входа встаньте на гекс города."
	state.local=GATE
	return "Вы вошли в "+city_name()+". В городе шаги бесплатны."

func shore() -> bool:
	if int(world().tile[int(state.p)]) in [20,21]:
		return true
	for n in neighbours(int(state.p),WORLD):
		if n>=0 and int(world().land[n])==4:
			return true
	return false

func skill() -> int:
	return mini(5,floori(state.practice/5.0))

func chance() -> int:
	var base := 85 if shore() else (42 if int(world().tile[int(state.p)]) in [8,9] else 25)
	return mini(96,maxi(8,base-mini(55,9*int(state.searches.get(str(int(state.p)),0))))+skill()*9)

func forage(direct: bool) -> String:
	if inside() or (direct and (not shore() or not city_name().is_empty())):
		return "Здесь нельзя набрать воду."
	if ap()<8 or state.dirty>=6 or (not direct and state.stamina<6):
		return "Для воды нужны 2 ОХ, место во фляге, для поиска — ещё 6 сил."
	state.time+=8
	var found := true
	if not direct:
		found=random.randi_range(0,99)<chance()
		var hard := random.randi_range(0,99)<maxi(2,8-skill()*2)
		state.stamina=maxi(0,state.stamina-6-(4 if hard else 0))
		state.thirst=mini(100,state.thirst+2)
		var key := str(int(state.p))
		state.searches[key]=state.searches.get(key,0)+1
		state.practice+=1
	if found:
		state.dirty+=1
	return ("Сырая вода +1" if found else "Источник не найден")+" · −2 ОХ"

func boil() -> String:
	if state.wood<1 or state.dirty<1:
		return "Для кипячения нужны дрова и сырая вода."
	state.wood-=1
	state.dirty-=1
	state.water+=1
	return "Вода вскипела · чистая вода +1"

func drink() -> String:
	if state.water<1 or state.thirst==0:
		return "Жажды нет или фляга пуста."
	state.water-=1
	state.thirst=maxi(0,state.thirst-45)
	return "Вы утолили жажду."

func rest() -> String:
	state.time+=ap()
	state.stamina=mini(100,state.stamina+30)
	state.tired=maxi(0,state.tired-5)
	state.thirst=mini(100,state.thirst+3)
	return "Привал окончен. Началась следующая часть дня."

func gather() -> String:
	if inside() or not city_name().is_empty():
		return "Ищите ветки за городом."
	var key:=str(int(state.p))
	var day:=floori(state.time/128.0)
	if state.get("harvest",{}).get(key,-1)==day:
		return "Здесь уже собрали ветки. Вернитесь завтра."
	if ap()<8 or state.stamina<6:
		return "Для сбора нужны 2 ОХ и 6 сил."
	var amount:=2 if int(world().tile[int(state.p)]) in [8,9,11] else 1
	if not state.has("harvest"):
		state.harvest={}
	state.harvest[key]=day
	state.time+=8
	state.stamina-=6
	state.wood+=amount
	return "Дрова +%d · −2 ОХ · −6 сил" % amount
