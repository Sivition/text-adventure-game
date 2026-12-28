extends RefCounted

const Clock = preload("res://scripts/services/clock.gd")

const Inventory = preload("res://scripts/services/inventory.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const RECIPES = preload("res://assets/recipes.json")
const TIME_COST := 4
const STAMINA_COST := 3

static func recipe(id: String) -> Dictionary:
	for definition in RECIPES.data:
		if str(definition.id) == id:
			return definition
	return {}

static func ingredients_available(state: Dictionary, definition: Dictionary) -> bool:
	for id in definition.need:
		var available: int = int(state.wood) if id == "wood" else Inventory.count(state,str(id))
		if available < int(definition.need[id]):
			return false
	return true

static func craft_error(game, id: String) -> String:
	var definition := recipe(id)
	if definition.is_empty():
		return "Такого рецепта нет."
	if definition.get("station")=="bench" and not CampSites.built(game,"bench"):
		return "Нужен верстак на этой стоянке."
	var state: Dictionary = game.state
	if game.ap() < TIME_COST:
		return "Для изготовления нужен 1 ОХ."
	if int(state.stamina) < STAMINA_COST:
		return "Для изготовления нужны 3 силы."
	if not ingredients_available(state,definition):
		return "Не хватает материалов для рецепта."
	var projected: Dictionary = state.duplicate(true)
	for id_material in definition.need:
		if id_material == "wood":
			projected.wood = int(projected.wood)-int(definition.need[id_material])
		else:
			Inventory.remove(projected,str(id_material),int(definition.need[id_material]))
	for id_output in definition.out:
		if not Inventory.add(projected,str(id_output),int(definition.out[id_output])):
			return "В рюкзаке нет места для результата."
	return ""

static func can_craft(game, id: String) -> bool:
	return craft_error(game,id).is_empty()

static func craft(game, id: String) -> String:
	var error := craft_error(game,id)
	if not error.is_empty():
		return error
	var definition := recipe(id)
	var state: Dictionary = game.state
	for id_material in definition.need:
		if id_material == "wood":
			state.wood = int(state.wood)-int(definition.need[id_material])
		else:
			Inventory.remove(state,str(id_material),int(definition.need[id_material]))
	for id_output in definition.out:
		Inventory.add(state,str(id_output),int(definition.out[id_output]))
	Clock.spend(state,TIME_COST)
	state.stamina = maxi(0,int(state.stamina)-STAMINA_COST)
	var outputs: PackedStringArray=[]
	for id_output in definition.out:
		outputs.append("%s ×%d" % [str(Inventory.item(str(id_output)).name),int(definition.out[id_output])])
	return "Изготовлено: %s · −1 ОХ, −3 силы" % ", ".join(outputs)
