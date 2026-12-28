extends SceneTree

const Journey = preload("res://scripts/journey.gd")

func _initialize():
	var game = Journey.new()
	game.begin(0, "Инженер", "Яра")
	game.random.seed = 123
	var city := int(game.world().cities[0].p)
	var steps := [["ap"], ["walk",-1], ["boil"], ["drink"], ["gather"], ["gather"],
		["walk",city], ["passage"], ["walk",122], ["passage"], ["walk",123], ["passage"], ["rest"], ["drink"],
		["skill"], ["shore"], ["chance"], ["forage",false], ["rest"]]
	var records := []
	for step in steps:
		var before: Dictionary = game.state.duplicate(true)
		var result = game.callv(step[0],step.slice(1))
		var delta := {}
		for key in game.state:
			if key in ["event_meter","event_rng","event_last","town_seen"]:
				continue
			if not before.has(key) or game.state[key] != before[key]:
				delta[key] = game.state[key]
		records.append({"input":step,"output":result,"changes":delta.duplicate(true)})
	var actual: Variant = JSON.parse_string(JSON.stringify(records))
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/contracts.json"))
	if JSON.stringify(actual) != JSON.stringify(expected):
		printerr("Contract mismatch: ",JSON.stringify(records,"  "))
		quit(1)
		return
	print("Contracts OK: ",records.size())
	quit(0)
