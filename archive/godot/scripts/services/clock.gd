extends RefCounted

const Nutrition = preload("res://scripts/services/nutrition.gd")

static func ap(game) -> int:
	var state: Dictionary = game.state
	return 32-int(state.time)%32

static func spend(state: Dictionary, amount: int):
	var old_time:=int(state.time)
	state.time=old_time+amount
	Nutrition.advance(state,old_time)
