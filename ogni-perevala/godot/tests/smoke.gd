extends SceneTree

const Journey=preload("res://scripts/journey.gd")
const Storage=preload("res://scripts/storage.gd")
const Availability=preload("res://scripts/services/availability.gd")
const Inventory=preload("res://scripts/services/inventory.gd")
var failures:=0
var checks:=0

func expect(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func availability_checks():
	var game=Journey.new()
	game.begin(0,"Инженер","Яра")
	var field: int=-1
	var shore: int=-1
	for p in game.world().land.size():
		game.state.p=p
		if int(game.world().land[p])==4 or int(game.world().tile[p]) in [10,21] or not game.city_name().is_empty():
			continue
		if game.shore():
			if shore<0: shore=p
		elif field<0:
			field=p
		if field>=0 and shore>=0: break
	expect(field>=0 and shore>=0,"availability test locations")
	if field<0 or shore<0: return
	game.state.p=field
	game.state.time=0
	game.state.stamina=100
	game.state.dirty=0
	game.state.wood=0
	game.state.water=0
	game.state.thirst=0
	var before: Dictionary=game.state.duplicate(true)
	var random_before: int=game.random.state
	var available: Dictionary=Availability.evaluate(game)
	expect(not available.passage and available.forage and not available.direct_water and available.gather,"field action availability")
	expect(not available.boil and not available.drink and available.rest,"resource action availability")
	expect(game.state==before and game.random.state==random_before,"availability is read-only")
	game.state.time=28
	available=Availability.evaluate(game)
	expect(not available.forage and not available.gather,"no actions at end of phase")
	game.state.time=0
	game.state.dirty=6
	expect(not Availability.evaluate(game).forage,"full dirty-water capacity")
	game.state.dirty=0
	game.state.stamina=5
	available=Availability.evaluate(game)
	expect(not available.forage and not available.gather,"low stamina blocks field actions")
	game.state.p=shore
	expect(Availability.evaluate(game).forage,"shore collection does not require stamina")
	game.state.p=field
	game.state.stamina=100
	game.state.harvest={str(field):0}
	expect(not Availability.evaluate(game).gather,"daily harvest limit")
	game.state.harvest={}
	game.state.p=int(game.world().cities[0].p)
	available=Availability.evaluate(game)
	expect(available.passage and not available.gather,"city passage and wood availability")
	game.state.local=Journey.GATE
	available=Availability.evaluate(game)
	expect(available.passage and not available.forage and not available.gather,"inside-city availability")
	game.state.local=-1
	game.state.p=field
	game.state.wood=1
	game.state.dirty=1
	game.state.water=1
	game.state.thirst=1
	available=Availability.evaluate(game)
	expect(available.boil and available.drink,"boil and drink availability")

func inventory_checks(game):
	var bag: Dictionary={}
	expect(Inventory.weight(bag)==0.0 and Inventory.can_add(bag,"branch"),"empty inventory accepts a known item")
	expect(Inventory.add(bag,"branch",4) and Inventory.count(bag,"branch")==4,"add up to stack limit")
	expect(not Inventory.can_add(bag,"branch") and not Inventory.add(bag,"unknown"),"reject full and unknown stacks")
	expect(Inventory.weight(bag)==2.8,"item weight calculation")
	expect(Inventory.remove(bag,"branch",2) and Inventory.count(bag,"branch")==2,"remove item stack")
	var before: Dictionary=bag.duplicate(true)
	expect(not Inventory.remove(bag,"branch",3) and bag==before,"failed removal leaves inventory unchanged")
	expect(Inventory.valid_items({"branch":4}) and not Inventory.valid_items({"branch":5}),"inventory stack validation")
	expect(not Inventory.valid_items({"unknown":1}),"unknown item rejected from inventory")
	expect(not Inventory.valid_items({"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":4}),"over-capacity inventory rejected")
	var near_capacity: Dictionary={"items":{"stone":4,"scrap":3,"wood":2,"spear":1,"fiber":10,"branch":2}}
	expect(is_equal_approx(Inventory.weight(near_capacity),17.9) and not Inventory.add(near_capacity,"branch"),"capacity blocks excess weight")
	var invalid_save: Dictionary=game.state.duplicate(true)
	invalid_save.items={"branch":5}
	expect(not Storage.valid(invalid_save),"save rejects invalid inventory stacks")
	var old_save: Dictionary=game.state.duplicate(true)
	old_save.erase("items")
	expect(Storage.valid(old_save),"version 1 save without inventory remains valid")
	var path:="user://legacy-inventory-"+str(OS.get_process_id())+".json"
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old_save))
	file.close()
	var restored:=Storage.restore(path)
	expect(restored.has("items") and restored.items.is_empty(),"legacy save receives an empty inventory")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	var item_path:="user://item-inventory-"+str(OS.get_process_id())+".json"
	var item_save: Dictionary=old_save.duplicate(true)
	item_save.items={"branch":3}
	expect(Storage.write(item_path,item_save),"save inventory contents")
	var item_restore:=Storage.restore(item_path)
	expect(item_restore.items==item_save.items,"restore inventory contents")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(item_path+suffix):
			DirAccess.remove_absolute(item_path+suffix)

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
	availability_checks()
	inventory_checks(game)
	var available: Dictionary=Availability.evaluate(game)
	expect(ui.city_btn.disabled==not available.passage and ui.water_btn.disabled==not available.forage,"UI passage and water availability")
	expect(ui.wood_btn.disabled==not available.gather and ui.boil_btn.disabled==not available.boil and ui.drink_btn.disabled==not available.drink and ui.rest_btn.disabled==not available.rest,"UI resource availability")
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
