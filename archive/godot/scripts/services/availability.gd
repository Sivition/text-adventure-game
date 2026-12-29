extends RefCounted

const Movement = preload("res://scripts/services/movement.gd")
const Water = preload("res://scripts/services/water.gd")
const Wood = preload("res://scripts/services/wood.gd")

static func evaluate(game) -> Dictionary:
	var direct_water: bool = game.shore() and game.city_name().is_empty()
	return {
		"passage": Movement.can_passage(game),
		"forage": Water.can_forage(game,direct_water),
		"direct_water": direct_water,
		"gather": Wood.can_gather(game),
		"boil": Water.can_boil(game),
		"drink": Water.can_drink(game),
		"rest": true,
	}
