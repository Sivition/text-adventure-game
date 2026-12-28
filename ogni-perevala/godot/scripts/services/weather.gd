extends RefCounted

const CLEAR := "clear"
const FOG := "fog"
const RAIN := "rain"
const WIND := "wind"
const NAMES := {CLEAR:"Ясно",FOG:"Туман",RAIN:"Дождь",WIND:"Ветер"}
const CALENDAR := [CLEAR,RAIN,FOG,CLEAR,WIND,CLEAR,RAIN,FOG,WIND,CLEAR,RAIN]

static func current(state: Dictionary) -> String:
	var day:=floori(int(state.time)/128.0)
	if day==0:
		return CLEAR
	# All systems consult the same regional forecast and it survives reloads.
	return CALENDAR[posmod(day+int(state.region)*3,CALENDAR.size())]

static func name_for(state: Dictionary) -> String:
	return NAMES[current(state)]

static func water_bonus(state: Dictionary) -> int:
	return 8 if current(state)==RAIN else 0

static func road_effort(state: Dictionary, exposed: bool) -> int:
	return 1 if exposed and current(state) in [RAIN,WIND] else 0
