extends Node

var players: Dictionary={}
var muted:=FileAccess.file_exists("user://silent")
const QUIET_WIND := "user://silent_wind"
var wind_enabled:=not FileAccess.file_exists(QUIET_WIND)
var wind_context:=false
var wind:=AudioStreamPlayer.new()

func _ready():
	var loop:=preload("res://assets/pass-wind.ogg").duplicate() as AudioStreamOggVorbis
	loop.loop=true
	wind.stream=loop
	wind.volume_db=-3.0
	add_child(wind)
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for id in ["step","tap","water","wood","fire","pack","craft"]:
		var clip:=AudioStreamWAV.new()
		clip.mix_rate=22050
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		var bytes:=PackedByteArray()
		var count:=3300 if id=="step" else (1100 if id=="tap" else 9800)
		bytes.resize(count*2)
		var noise:=0.0
		for i in count:
			var t:=i/22050.0
			noise=lerpf(noise,rng.randf_range(-1,1),0.18 if id=="step" else .48)
			var v:=noise
			match id:
				"step": v=(noise+0.35*sin(520*t))*exp(-24*t)
				"tap": v=(noise+.25*sin(4600*t))*exp(-90*t)
				"wood": v=(noise+.55*sin(1190*t))*exp(-35*fmod(t,.22))
				"water": v=.24*noise+.28*sin(3900*t+8800*t*t)*exp(-25*fmod(t,.132))
				"fire": v=noise*(.21+.72*exp(-80*fmod(t,.093)))
				"pack": v=noise*(0.6*exp(-26*t)+0.4*exp(-55*absf(t-0.09)))
				"craft": v=(noise*0.36+0.4*sin(2400*t))*exp(-45*fmod(t,0.12))*exp(-6*t)
			bytes.encode_s16(i*2,int(14000*v*minf(1,i/40.0)*minf(1,(count-i)/600.0)))
		clip.data=bytes
		var player:=AudioStreamPlayer.new()
		player.stream=clip
		player.max_polyphony=2
		player.volume_db=2.0 if id in ["tap","step"] else -2.0
		add_child(player)
		players[id]=player

func cue(id:String):
	if not muted and players.has(id):
		players[id].play()

func set_wind_context(exposed: bool):
	wind_context=exposed
	sync_wind()

func sync_wind():
	if wind_context and wind_enabled and not muted:
		if not wind.playing:
			wind.play()
	elif wind.playing:
		wind.stop()

func toggle_wind():
	wind_enabled=not wind_enabled
	if wind_enabled:
		DirAccess.remove_absolute(QUIET_WIND)
	else:
		var file:=FileAccess.open(QUIET_WIND,FileAccess.WRITE)
		if file: file.close()
	sync_wind()

func toggle():
	muted=not muted
	if muted:
		for player in players.values():
			player.stop()
		var f:=FileAccess.open("user://silent",FileAccess.WRITE)
		if f: f.close()
	else:
		DirAccess.remove_absolute("user://silent")
		cue("tap")
	sync_wind()
