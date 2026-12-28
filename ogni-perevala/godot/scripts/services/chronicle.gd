extends RefCounted

const Inventory = preload("res://scripts/services/inventory.gd")
const MAX_ENTRIES := 16
const TYPES := ["event","delivery","settlement","combat"]

static func record(state: Dictionary, kind: String, message: String):
	if not state.has("chronicle"): state.chronicle=[]
	var entries: Array=state.chronicle
	entries.append({"time":int(state.time),"kind":kind,"text":message.strip_edges().left(180)})
	if entries.size()>MAX_ENTRIES: entries.pop_front()

static func valid_state(entries: Variant) -> bool:
	if not entries is Array or entries.size()>MAX_ENTRIES:
		return false
	for entry in entries:
		if not entry is Dictionary or entry.get("kind") not in TYPES or not Inventory.whole(entry.get("time"),0,2147483647):
			return false
		if not entry.get("text") is String or entry.text.is_empty() or entry.text.length()>180:
			return false
	return true
