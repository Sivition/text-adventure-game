extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const Clock = preload("res://scripts/services/clock.gd")
const WAIT := 32
const LIMIT := 16

static func at_site(game) -> bool:
	return not game.inside() and game.state.get("traps",{}).has(str(game.state.p))

static func forest(world: Dictionary, cell: int) -> bool:
	return int(world.tile[cell]) in [8,9] and int(world.land[cell])!=4

static func place_error(game) -> String:
	var state: Dictionary=game.state
	if game.inside() or game.combat_active() or not game.city_name().is_empty() or not forest(game.world(),int(state.p)):
		return "Силок можно оставить в лесу вне города."
	if at_site(game) or state.get("traps",{}).size()>=LIMIT:
		return "На этом месте уже есть силок или достигнут предел."
	if game.ap()<4 or Inventory.count(state,"trap")==0:
		return "Нужны силок и 1 ОХ."
	return ""

static func place(game) -> String:
	var error:=place_error(game)
	if not error.is_empty(): return error
	Inventory.remove(game.state,"trap")
	Clock.spend(game.state,4)
	if not game.state.has("traps"): game.state.traps={}
	game.state.traps[str(game.state.p)]=int(game.state.time)
	return "Силок оставлен. Проверьте его через 8 ОХ."

static func collect(game) -> String:
	if not at_site(game) or game.combat_active():
		return "Здесь нет доступного силка."
	var state: Dictionary=game.state
	var cell:=str(state.p)
	var placed:=int(state.traps[cell])
	if int(state.time)-placed<WAIT:
		return "Проверьте силок после полной фазы."
	if game.ap()<4:
		return "Для проверки нужен 1 ОХ."
	var caught:=posmod(int(state.p)*31+placed*19+int(state.region)*7,100)<70
	var projected: Dictionary={"items":state.get("items",{}).duplicate(true)}
	if not Inventory.add(projected,"trap") or (caught and not Inventory.add(projected,"ration")):
		return "В рюкзаке не хватает места для силка и добычи."
	state.items=projected.items
	state.traps.erase(cell)
	if state.traps.is_empty(): state.erase("traps")
	Clock.spend(state,4)
	return "Силок возвращён. Из добычи получен паёк." if caught else "Силок возвращён. На этот раз добычи нет."

static func valid_state(value: Variant, world: Dictionary, time: int) -> bool:
	if not value is Dictionary or value.size()>LIMIT:
		return false
	for key in value:
		if not key is String or not key.is_valid_int() or key!=str(int(key)):
			return false
		var cell:=int(key)
		if cell<0 or cell>=world.land.size() or not forest(world,cell) or not Inventory.whole(value[key],0,time):
			return false
		for city in world.cities:
			if int(city.p)==cell: return false
	return true
