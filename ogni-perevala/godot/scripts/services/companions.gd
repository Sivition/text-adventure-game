extends RefCounted

const Residents = preload("res://scripts/services/residents.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Survival = preload("res://scripts/services/survival.gd")
const Exploration = preload("res://scripts/services/exploration.gd")

static func current(game) -> Dictionary:
	return Residents.by_id(str(game.state.get("companion",{}).get("id","")))

static func recruit_error(game) -> String:
	if not current(game).is_empty():
		return "С вами уже один спутник."
	if not Residents.can_talk_here(game):
		return "Пригласить можно при личной встрече."
	var person:=Residents.profile(game)
	return "" if person.completed and int(person.trust)>=5 else "Нужно выполнить просьбу и заслужить доверие 5."

static func recruit(game) -> String:
	var error:=recruit_error(game)
	if not error.is_empty():
		return error
	var person:=Residents.profile(game)
	game.state.people[Residents.key(game)].id=person.id
	game.state.companion={"id":person.id,"home":Residents.key(game)}
	return "%s теперь в вашем отряде." % person.name

static func dismiss(game) -> String:
	var person:=current(game)
	if person.is_empty():
		return "Спутника пока нет."
	game.state.erase("companion")
	return "%s возвращается домой." % person.name

static func assist(game) -> String:
	if current(game).is_empty() or game.inside() or game.combat_active():
		return "Помощь спутника доступна на тракте."
	return assist_person(game,game.state.companion)

static func assist_person(game, assignment: Dictionary) -> String:
	var person:=Residents.by_id(str(assignment.id))
	var state: Dictionary=game.state
	var home: Dictionary=state.people[assignment.home]
	var today:=Residents.today(game)
	if int(home.get("last_aid",-1))==today:
		return "Сегодня спутник уже помог."
	var line: String
	match str(person.effect):
		"medicine":
			if Survival.illness(state)==0 and state.stamina==100:
				return "Силы восстановлены, признаков болезни нет."
			Survival.recovery(state,int(person.level)*2+2)
			state.stamina=mini(100,int(state.stamina)+8)
			line="помогает восстановиться."
		"gather":
			var amount:=2 if int(person.level)>=5 else 1
			if not Inventory.add(state,"berries",amount):
				return "В рюкзаке нет места для ягод."
			line="находит ягоды ×%d." % amount
		"camp":
			if state.wood>=6:
				return "Дров уже достаточно."
			state.wood+=1
			line="заготавливает связку дров."
		"trail":
			var before: int=state.seen.size()
			for cell in Exploration.area(game,game.position(),game.dimensions(),4):
				state.seen[str(cell)]=true
			if state.seen.size()==before:
				return "Окрестности уже разведаны."
			line="отмечает окрестности на карте."
		_: return "Спутник пока не может помочь."
	home.last_aid=today
	return "%s %s" % [person.name,line]

static func valid_state(value: Variant, people: Dictionary) -> bool:
	if not value is Dictionary or not value.get("home") is String or not value.get("id") is String:
		return false
	var progress: Dictionary=people.get(value.home,{})
	return not Residents.by_id(value.id).is_empty() and progress.get("id")==value.id and progress.get("completed",false) and Residents.trust_for(progress)>=5
