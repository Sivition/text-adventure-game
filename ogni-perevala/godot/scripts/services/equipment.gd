extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")

static func weapon(state: Dictionary) -> String:
	var selected: String=state.get("equipment",{}).get("weapon","spear")
	return selected if selected=="spear" and Inventory.count(state,selected)>0 else ""

static func toggle_spear(state: Dictionary) -> String:
	if Inventory.count(state,"spear")==0:
		return "В рюкзаке нет копья."
	var selected: String="" if weapon(state)=="spear" else "spear"
	state.equipment={"weapon":selected}
	return "Копьё убрано в рюкзак." if selected.is_empty() else "Копьё приготовлено к бою."

static func valid_state(value: Variant) -> bool:
	return value is Dictionary and value.get("weapon") in ["","spear"]
