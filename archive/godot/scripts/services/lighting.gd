extends RefCounted

const Weather = preload("res://scripts/services/weather.gd")
const DURATION := 24

static func active(state: Dictionary) -> bool:
	return int(state.get("torch_until",0))>int(state.time)

static func limited(state: Dictionary) -> bool:
	var night:=floori(int(state.time)/32.0)%4==3
	return night or Weather.current(state)==Weather.FOG

static func light_error(state: Dictionary) -> String:
	if int(state.local)>=0:
		return "Факел нужен на тракте."
	if active(state):
		return "Факел ещё горит."
	return ""

static func ignite(state: Dictionary) -> String:
	state.torch_until=mini(2147483647,int(state.time)+DURATION)
	return "Факел горит 6 ОХ и расширяет обзор ночью и в тумане."
