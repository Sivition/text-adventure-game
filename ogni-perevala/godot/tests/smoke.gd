extends SceneTree

const Journey=preload("res://scripts/journey.gd")
const Storage=preload("res://scripts/storage.gd")
var failures:=0
var checks:=0

func expect(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize():
	call_deferred("exercise")

func exercise():
	var file_path:="user://test-"+str(OS.get_process_id())+".json"
	var ui=load("res://main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	expect(ui.screen=="title","main menu")
	ui.choose_hero()
	ui.hero_name.text="Яра"
	ui.start(false)
	await process_frame
	expect(ui.screen=="play" and ui.game.state.name=="Яра","hero choice")
	var game=ui.game
	var city:=int(game.world().cities[0].p)
	var first:int=game.position()
	ui.move_to(city)
	ui.move_to(first)
	expect(ui.board.moving and game.position()==city,"ignore double step")
	await create_timer(.35).timeout
	expect(not ui.board.moving and ui.board.shift.length()<.01,"camera settles")
	var actions=ui.content.get_child(-1)
	print("Action bar ",actions.size," minimum ",actions.get_combined_minimum_size())
	expect(actions.get_combined_minimum_size().x<=912 and actions.get_child(0).position.y==actions.get_child(5).position.y,"single action row")
	expect(actions.get_child_count()==6,"six actions")
	var edge := 0.0
	for button in actions.get_children():
		var rect: Rect2 = button.get_rect()
		expect(rect.position.x>=edge and rect.end.x<=actions.size.x and rect.position.y==actions.get_child(0).position.y,"action fits: "+button.text)
		edge=rect.end.x
	var base_size: Vector2=ui.size
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for width in [360,960,1920]:
		ui.size=Vector2(width,540)
		await process_frame
		await process_frame
		expect(actions.size.x<=width-48,"action panel fits at %dpx" % width)
		var checked_rects: Array[Rect2]=[]
		for button in actions.get_children():
			var rect:=Rect2(button.position,button.size)
			expect(rect.position.x>=0 and rect.end.x<=actions.size.x,"action fits at %dpx: %s" % [width,button.text])
			for previous_rect in checked_rects:
				expect(not rect.intersects(previous_rect),"actions do not overlap at %dpx: %s" % [width,button.text])
			checked_rects.append(rect)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size=base_size
	await process_frame
	expect(game.state.p==city and game.state.time==4,"world movement")
	game.passage()
	var old_time:int=game.state.time
	var local_step:int=Journey.neighbours(game.position(),Journey.TOWN)[2]
	game.walk(local_step)
	expect(game.state.local==local_step and game.state.time==old_time,"free city step")
	expect(Storage.write(file_path,game.state),"save in city")
	game.passage()
	expect(not game.inside() and game.state.p==city,"exit")
	for index in 3:
		game.begin(index,"Инженер","Мирон")
		var shore_found:=false
		for p in 875:
			if int(game.world().land[p])==4 or int(game.world().tile[p]) in [10,21]:
				continue
			game.state.p=p
			if game.shore() and game.city_name().is_empty():
				var stamina:int=game.state.stamina
				game.forage(true)
				expect(game.state.dirty==1 and game.state.time==8 and game.state.stamina==stamina,"collect at shore")
				shore_found=true
				break
		expect(shore_found,"shore in region")
	game.boil()
	expect(game.state.dirty==0 and game.state.water==3 and game.state.wood==0,"boil")
	game.state.thirst=20
	game.drink()
	expect(game.state.thirst==0 and game.state.water==2,"drink")
	for p in 875:
		game.state.p=p
		if int(game.world().land[p])!=4 and int(game.world().tile[p])==0 and not game.shore():
			break
	expect(game.chance()==25,"field odds")
	game.forage(false)
	expect(game.chance()==16 and game.state.practice==1 and game.state.thirst==2,"repeat field search")
	game.state.dirty=6
	old_time=game.state.time
	game.forage(false)
	expect(game.state.time==old_time,"capacity guard")
	expect(Storage.write(file_path,game.state),"second save")
	var saved:=Storage.restore(file_path)
	expect(saved==game.state,"round trip")
	var f:=FileAccess.open(file_path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	expect(Storage.restore(file_path).local==local_step,"recover city backup")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file_path+suffix):
			DirAccess.remove_absolute(file_path+suffix)
	game.begin(0,"Инженер","Мирон")
	game.gather()
	expect(game.state.wood>1 and game.state.time==8 and game.state.stamina==94,"wood cost")
	expect(Storage.write(file_path,game.state),"save harvest")
	game.state=Storage.restore(file_path)
	game.gather()
	expect(game.state.time==8,"daily limit after reload")
	game.state.time=128
	game.gather()
	expect(game.state.time==136,"new day")
	DirAccess.remove_absolute(file_path)
	ui.queue_free()
	await process_frame
	print("Journey checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
