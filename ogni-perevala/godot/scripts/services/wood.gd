extends RefCounted

static func gather(game) -> String:
	var state: Dictionary = game.state
	if game.inside() or not game.city_name().is_empty():
		return "Ищите ветки за городом."
	var key:=str(int(state.p))
	var day:=floori(state.time/128.0)
	if state.get("harvest",{}).get(key,-1)==day:
		return "Здесь уже собрали ветки. Вернитесь завтра."
	if game.ap()<8 or state.stamina<6:
		return "Для сбора нужны 2 ОХ и 6 сил."
	var amount:=2 if int(game.world().tile[int(state.p)]) in [8,9,11] else 1
	if not state.has("harvest"):
		state.harvest={}
	state.harvest[key]=day
	state.time+=8
	state.stamina-=6
	state.wood+=amount
	return "Дрова +%d · −2 ОХ · −6 сил" % amount
