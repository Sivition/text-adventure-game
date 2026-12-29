extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const Equipment = preload("res://scripts/services/equipment.gd")
const Chronicle = preload("res://scripts/services/chronicle.gd")
const ENEMIES = preload("res://assets/enemies.json")
const STRIKE_COST := 5
const GUARD_COST := 3
const RETREAT_COST := 2
const BRACE_COST := 4
const TIME_COST := 4
const INTENTS := ["attack","heavy","recover"]

static func active(game) -> bool:
	return bool(game.state.get("combat",{}).get("active",false))

static func enemy(combat: Dictionary) -> Dictionary:
	var index:=int(combat.get("enemy",-1))
	return ENEMIES.data[index] if index>=0 and index<ENEMIES.data.size() else {}

static func start(game) -> String:
	if active(game):
		return "Противник уже рядом."
	if game.inside() or not game.city_name().is_empty():
		return "Шорох за воротами стих. В поселении спокойно."
	var state: Dictionary=game.state
	var index:=posmod(int(state.region)+int(state.p)+floori(int(state.time)/32.0),ENEMIES.data.size())
	var definition: Dictionary=ENEMIES.data[index]
	state.combat={"active":true,"enemy":index,"hp":int(definition.hp),"max_hp":int(definition.hp),
		"intent":"heavy","turn":0,"rng":(int(state.event_rng)^int(state.p)^int(state.time))&2147483647}
	return "%s преградил дорогу. Он замахивается для сильного удара." % str(definition.name)

static func action_error(game, action: String) -> String:
	if not active(game):
		return "Сейчас боя нет."
	if action=="endure":
		if game.ap()<TIME_COST or int(game.state.stamina)<RETREAT_COST:
			return ""
		return "Обычные приёмы ещё доступны."
	if action not in ["strike","guard","retreat","brace"]:
		return "Неизвестный боевой приём."
	if game.ap()<TIME_COST:
		return "Для боевого действия нужен 1 ОХ."
	if action=="brace" and (Equipment.weapon(game.state)!="spear" or game.state.combat.intent!="attack"):
		return "Дистанция помогает против обычного удара, если в руках копьё."
	var cost: int={"strike":STRIKE_COST,"guard":GUARD_COST,"retreat":RETREAT_COST,"brace":BRACE_COST}[action]
	if int(game.state.stamina)<cost:
		return "Для этого приёма нужны силы: %d." % cost
	return ""

static func act(game, action: String) -> String:
	var error:=action_error(game,action)
	if not error.is_empty():
		return error
	var state: Dictionary=game.state
	var fight: Dictionary=state.combat
	var target:=enemy(fight)
	var result: String
	match action:
		"strike":
			state.stamina=int(state.stamina)-STRIKE_COST
			var damage:=8+(4 if Equipment.weapon(state)=="spear" else 0)
			fight.hp=maxi(0,int(fight.hp)-damage)
			result="Удар наносит %d урона · у противника %d/%d." % [damage,int(fight.hp),int(fight.max_hp)]
			if int(fight.hp)==0:
				fight.active=false
				state.coins=int(state.coins)+int(target.reward)
				var loot: String=""
				if Inventory.add(state,str(target.drop)):
					loot=" · добыча: %s" % str(Inventory.item(str(target.drop)).name)
				result="Победа над %s · +%d монет%s." % [str(target.name),int(target.reward),loot]
			else:
				result+=enemy_turn(state,target,false)
		"guard":
			state.stamina=int(state.stamina)-GUARD_COST
			result="Вы прикрылись щитом. "+enemy_turn(state,target,true)
		"retreat":
			state.stamina=int(state.stamina)-RETREAT_COST
			var chance:=clampi(45+floori(float(state.stamina)*0.3),45,75)
			if next_random(fight)%100<chance:
				fight.active=false
				state.tired=mini(30,int(state.tired)+1)
				result="Вы отступили в укрытие."
			else:
				result="Не удалось оторваться. "+enemy_turn(state,target,false)
		"endure":
			result="Вы пережидаете в защите. "+enemy_turn(state,target,true)
		"brace":
			state.stamina=int(state.stamina)-BRACE_COST
			result="Вы держите дистанцию копьём. "+enemy_turn(state,target,true,true)
	Clock.spend(state,mini(TIME_COST,game.ap()) if action=="endure" else TIME_COST)
	if not fight.active:
		Chronicle.record(state,"combat",result)
	return result

static func enemy_turn(state: Dictionary, target: Dictionary, guarded: bool, force_recover: bool = false) -> String:
	var fight: Dictionary=state.combat
	if str(fight.intent)=="recover":
		state.stamina=mini(100,int(state.stamina)+4)
		advance_intent(fight)
		return " Противник переводит дух · +4 силы. " + intent_text(fight)
	var damage:=int(target.heavy) if str(fight.intent)=="heavy" else int(target.damage)
	if guarded:
		damage=maxi(1,ceili(damage*0.25))
	state.stamina=maxi(0,int(state.stamina)-damage)
	if int(state.stamina)==0:
		fight.active=false
		state.tired=mini(30,int(state.tired)+3)
		return " Противник наносит %d урона. Силы иссякли, вы отступаете · +3 усталости." % damage
	advance_intent(fight)
	if force_recover:
		fight.intent="recover"
	return " Противник наносит %d урона. %s" % [damage,intent_text(fight)]

static func advance_intent(fight: Dictionary):
	fight.turn=int(fight.turn)+1
	match int(fight.turn)%3:
		0: fight.intent="recover"
		1: fight.intent="attack"
		_: fight.intent="heavy"

static func intent_text(fight: Dictionary) -> String:
	match str(fight.intent):
		"heavy": return "Противник готовит сильный удар."
		"recover": return "Противник переводит дух."
		_: return "Противник собирается атаковать."

static func next_random(fight: Dictionary) -> int:
	var value:=int(fight.get("rng",1))
	value=int((int(value)*1103515245+12345)&2147483647)
	fight.rng=value
	return value

static func valid_state(value: Variant) -> bool:
	if not value is Dictionary or typeof(value.get("active"))!=TYPE_BOOL:
		return false
	for key in ["enemy","hp","max_hp","turn","rng"]:
		if not whole(value.get(key),0,2147483647):
			return false
	if not value.get("intent") is String or value.intent not in INTENTS:
		return false
	if int(value.enemy)>=ENEMIES.data.size() or int(value.max_hp)>100:
		return false
	if bool(value.active):
		if int(value.max_hp)!=int(ENEMIES.data[int(value.enemy)].hp):
			return false
		return int(value.hp)>0 and int(value.hp)<=int(value.max_hp)
	return int(value.hp)<=100 and int(value.max_hp)<=100

static func whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=low and value<=high and floor(value)==value
