extends AudioStreamPlayer

const OFF_FILE := "user://silent_score"
const THEMATIC_LEVEL := -15.0
const TRAVEL_LEVEL := -21.0
var enabled := not FileAccess.file_exists(OFF_FILE)
var scene := "title"
var master_muted := false
var transition: Tween

func _ready():
	var theme := preload("res://assets/pass-theme.ogg").duplicate() as AudioStreamOggVorbis
	theme.loop=true
	stream=theme
	volume_db=-42.0

func sync(view: String, muted: bool):
	scene=view
	master_muted=muted
	if transition:
		transition.kill()
	if master_muted or not enabled:
		stream_paused=true
		volume_db=-42.0
		return
	if scene=="combat":
		if playing and not stream_paused:
			transition=create_tween()
			transition.tween_property(self,"volume_db",-42.0,0.5)
			transition.tween_callback(func(): stream_paused=true)
		return
	stream_paused=false
	if not playing:
		play()
	var level:=THEMATIC_LEVEL if scene in ["title","hero"] else TRAVEL_LEVEL
	transition=create_tween()
	transition.tween_property(self,"volume_db",level,0.55)

func toggle_score():
	enabled=not enabled
	if enabled:
		DirAccess.remove_absolute(OFF_FILE)
	else:
		var file:=FileAccess.open(OFF_FILE,FileAccess.WRITE)
		if file: file.close()
	sync(scene,master_muted)
