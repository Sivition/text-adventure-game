extends Control

const Journey = preload("res://scripts/journey.gd")
const Storage = preload("res://scripts/storage.gd")
const Board = preload("res://scripts/board.gd")
const Skyline = preload("res://scripts/skyline.gd")
const Availability = preload("res://scripts/services/availability.gd")
const Inventory = preload("res://scripts/services/inventory.gd")
const Crafting = preload("res://scripts/services/crafting.gd")
const Commerce = preload("res://scripts/services/commerce.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Combat = preload("res://scripts/services/combat.gd")
const ItemIcon = preload("res://scripts/item_icon.gd")
const CommandTheme = preload("res://scripts/command_theme.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const CAMP_PROJECTS := ["site","hearth","shelter"]
const FULLSCREEN := "user://fullscreen"
const SAVE := "user://journey-v1.json"
var game=Journey.new()
var save_path:=SAVE
var content: VBoxContainer
var board
var status: Label
var message: Label
var caption: Label
var water_btn: MenuButton
var game_menu: MenuButton
var confirm_load: ConfirmationDialog
var city_btn: Button
var wood_btn: Button
var rest_btn: MenuButton
var inventory_grid: GridContainer
var inventory_gather_buttons: Dictionary = {}
var crafting_buttons: Dictionary = {}
var combat_buttons: Dictionary = {}
var inventory_selected := ""
var inventory_notice := ""
var reduced_motion := FileAccess.file_exists("user://reduced_motion")
var screen := ""
var hero_name: LineEdit
var origins: OptionButton
var biography: Label
var accent:=Color("#e4c28a")

var sky=Skyline.new()
var fx=preload("res://scripts/effects.gd").new()
var energy:ProgressBar
var thirst:ProgressBar
var transition:Tween
func _ready():
	add_child(fx)
	if can_fullscreen() and FileAccess.file_exists(FULLSCREEN):
		get_window().mode=Window.MODE_FULLSCREEN
	confirm_load=ConfirmationDialog.new()
	confirm_load.title="Загрузить поход"
	confirm_load.dialog_text="Заменить текущий поход сохранённым?"
	confirm_load.ok_button_text="Загрузить"
	confirm_load.cancel_button_text="Отмена"
	confirm_load.confirmed.connect(load_journey)
	add_child(confirm_load)

	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame:=MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:
		frame.add_theme_constant_override("margin_"+side,14 if side in ["top","bottom"] else 24)
	content=VBoxContainer.new()
	frame.add_child(content)
	content.add_theme_constant_override("separation",7)
	title_screen()

func clear(view: String):
	screen=view
	sky.village=view=="title"
	sky.queue_redraw()
	if transition: transition.kill()
	content.modulate.a=1.0 if reduced_motion else 0.15
	if not reduced_motion:
		transition=create_tween()
		transition.tween_property(content,"modulate:a",1.0,0.25)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func words(parent: Control, value: String, px: int, color:=Color("#f4efdf")) -> Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func skin(bg: Color) -> StyleBoxFlat:
	return CommandTheme.plate(bg)

func button(parent: Control, title: String, action: Callable) -> Button:
	var btn:=Button.new()
	btn.text=title
	btn.custom_minimum_size=Vector2(0,44)
	CommandTheme.decorate(btn)
	btn.pressed.connect(func():
		if screen=="play" and board.moving: return
		fx.cue("tap")
		action.call())
	parent.add_child(btn)
	return btn

func menu_button(parent: Control, title: String) -> MenuButton:
	var btn:=MenuButton.new()
	btn.text=title
	btn.flat=false
	btn.custom_minimum_size.y=44
	parent.add_child(btn)
	CommandTheme.decorate(btn)
	CommandTheme.popup(btn.get_popup())
	return btn

func spacer(parent: Control):
	var c:=Control.new()
	c.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(c)

func title_screen():
	clear("title")
	var tools:=HBoxContainer.new()
	tools.alignment=BoxContainer.ALIGNMENT_END
	content.add_child(tools)
	settings(tools)
	spacer(content)
	var header:=VBoxContainer.new()
	content.add_child(header)
	header.add_theme_constant_override("separation",4)
	for label in [words(header,"ХРОНИКИ ПОГРАНИЧЬЯ",16,accent),words(header,"Огни Перевала",48),words(header,"Первый поход",22,accent)]:
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	button(row,"Новая игра",choose_hero)
	var saved:=Storage.restore(save_path)
	var resume:=button(row,"Продолжить",load_journey)
	resume.disabled=saved.is_empty()
	spacer(content)

func choose_hero():
	clear("hero")
	spacer(content)
	words(content,"НА ПОРОГЕ ПЕРЕВАЛА",15,accent)
	words(content,"Кем вы были до перехода?",34)
	words(content,"На остановке замер дождь. Из темноты слышен голос.",18)
	hero_name=LineEdit.new()
	hero_name.placeholder_text="Имя путника"
	hero_name.max_length=28
	hero_name.custom_minimum_size.y=44
	content.add_child(hero_name)
	origins=OptionButton.new()
	content.add_child(origins)
	origins.custom_minimum_size.y=44
	for origin in Journey.ORIGINS.data:
		origins.add_item(str(origin.name))
	biography=words(content,"",17,accent)
	origins.item_selected.connect(show_skills)
	show_skills(0)
	var row:=HBoxContainer.new()
	content.add_child(row)
	button(row,"В путь",func(): start(false))
	button(row,"Пусть решит судьба",func(): start(true))
	button(row,"Назад",title_screen)
	spacer(content)

func show_skills(index:int):
	biography.text="Прежние навыки · "+", ".join(Journey.ORIGINS.data[index].skills)

func start(fate: bool):
	var names:=["Мирон","Яра","Веста","Финн"]
	var i:=randi_range(0,origins.item_count-1) if fate else origins.selected
	var name_value:String=names.pick_random() if fate else hero_name.text
	game.begin(randi_range(0,Journey.WORLDS.data.size()-1),Journey.ORIGINS.data[i].name,name_value)
	play("Дорога к "+str(game.world().cities[0].name)+" ведёт на север. Коснитесь соседнего гекса.")

func play(info: String):
	clear("play")
	var head:=HFlowContainer.new()
	content.add_child(head)
	caption=words(head,"",22,accent)
	head.alignment=FlowContainer.ALIGNMENT_BEGIN
	head.add_theme_constant_override("h_separation",6)
	head.add_theme_constant_override("v_separation",6)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	caption.custom_minimum_size.x=150
	caption.clip_text=true
	journey_menu(head)
	button(head,"Рюкзак",open_inventory)
	if game.inside():
		button(head,"Торговля",open_market)
		button(head,"Житель",open_resident)
	var row:=HFlowContainer.new()
	content.add_child(row)
	row.add_theme_constant_override("h_separation",10)
	row.add_theme_constant_override("v_separation",6)
	row.alignment=FlowContainer.ALIGNMENT_BEGIN
	status=words(row,"",15)
	status.custom_minimum_size.x=190
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.clip_text=true
	energy=meter(row,Color("#83bf87"))
	thirst=meter(row,Color("#eba761"))
	board=Board.new()
	board.game=game
	board.reduced_motion=reduced_motion
	board.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(board)
	board.cell_chosen.connect(move_to)
	message=words(content,info,16,accent)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var dock:=PanelContainer.new()
	dock.add_theme_stylebox_override("panel",skin(Color("#181d19")))
	content.add_child(dock)
	var actions:=HFlowContainer.new()
	dock.add_child(actions)
	actions.add_theme_constant_override("h_separation",6)
	actions.add_theme_constant_override("v_separation",6)
	actions.alignment=FlowContainer.ALIGNMENT_CENTER
	city_btn=command(actions,"Город",game.passage,"step")
	water_btn=menu_button(actions,"Вода")
	add_command_icon(water_btn,"Искать")
	var water_menu:=water_btn.get_popup()
	water_menu.add_item("Поиск воды",0)
	water_menu.add_item("Вскипятить одну порцию",1)
	water_menu.add_item("Выпить чистую воду",2)
	water_menu.about_to_popup.connect(refresh_water)
	water_menu.id_pressed.connect(water_action)
	wood_btn=command(actions,"Дрова",game.gather,"wood")
	wood_btn.tooltip_text="2 ОХ и 6 сил · в лесу вдвое больше"
	rest_btn=menu_button(actions,"Привал")
	add_command_icon(rest_btn,"Привал")
	var camp_menu:=rest_btn.get_popup()
	camp_menu.add_item("Отдохнуть до следующей фазы",0)
	camp_menu.add_separator()
	camp_menu.add_item("Разбить стоянку · 2 ветки, 1 камень",1)
	camp_menu.add_item("Кострище · 3 ветки, 3 камня",2)
	camp_menu.add_item("Навес · 4 ветки, 4 волокна, 1 верёвка",3)
	camp_menu.about_to_popup.connect(refresh_camp)
	camp_menu.id_pressed.connect(camp_action)
	refresh()
	if game.combat_active():
		open_combat(info)

func open_inventory(notice: String = ""):
	inventory_notice=notice
	clear("inventory")
	var head:=HFlowContainer.new()
	content.add_child(head)
	head.alignment=FlowContainer.ALIGNMENT_BEGIN
	words(head,"Рюкзак",30,accent)
	var weight_text: String="%.1f / %.1f кг · %d мон." % [Inventory.weight(game.state),Inventory.CAPACITY,int(game.state.coins)]
	words(head,weight_text,18)
	button(head,"Назад",func(): play("Поход продолжается."))
	button(head,"Ремесло",open_crafting)
	if game.inside():
		button(head,"Торговля",open_market)
		button(head,"Житель",open_resident)
	journey_menu(head)
	words(content,"Предметы",19,accent)
	var inventory_scroll:=ScrollContainer.new()
	inventory_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(inventory_scroll)
	inventory_grid=GridContainer.new()
	inventory_grid.columns=clampi(floori((size.x-78.0)/90.0),2,6)
	inventory_grid.add_theme_constant_override("h_separation",6)
	inventory_grid.add_theme_constant_override("v_separation",6)
	inventory_scroll.add_child(inventory_grid)
	var owned: Array[String]=[]
	for definition in Inventory.ITEMS.data:
		if Inventory.count(game.state,str(definition.id))>0:
			owned.append(str(definition.id))
	if not owned.has(inventory_selected):
		inventory_selected=owned[0] if not owned.is_empty() else ""
	for index in Inventory.SLOT_COUNT:
		if index<owned.size():
			var id:=owned[index]
			var slot:=button(inventory_grid,"",func(): open_inventory_selection(id))
			slot.custom_minimum_size=Vector2(84,74)
			slot.tooltip_text="%s ×%d" % [str(Inventory.item(id).name),Inventory.count(game.state,id)]
			if id==inventory_selected:
				slot.add_theme_stylebox_override("normal",skin(Color("#584c34")))
			var stack:=VBoxContainer.new()
			stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
			stack.alignment=BoxContainer.ALIGNMENT_CENTER
			slot.add_child(stack)
			var icon:=ItemIcon.new(id)
			icon.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			stack.add_child(icon)
			words(stack,"×%d" % Inventory.count(game.state,id),13)
		else:
			var empty:=PanelContainer.new()
			empty.custom_minimum_size=Vector2(84,74)
			empty.add_theme_stylebox_override("panel",skin(Color("#182720")))
			inventory_grid.add_child(empty)
	var details:=PanelContainer.new()
	details.add_theme_stylebox_override("panel",skin(Color("#1b2b24")))
	content.add_child(details)
	var detail_body:=HFlowContainer.new()
	detail_body.alignment=FlowContainer.ALIGNMENT_BEGIN
	detail_body.add_theme_constant_override("h_separation",12)
	detail_body.add_theme_constant_override("v_separation",6)
	details.add_child(detail_body)
	if inventory_selected.is_empty():
		words(detail_body,"Рюкзак пока пуст. Предметы появятся после переноса добычи.",16)
	else:
		var definition:=Inventory.item(inventory_selected)
		var item_info:=VBoxContainer.new()
		item_info.add_child(ItemIcon.new(inventory_selected))
		words(item_info,str(definition.name),19,accent)
		words(item_info,"Количество %d · %.2f кг за штуку" % [Inventory.count(game.state,inventory_selected),float(definition.weight)],14)
		detail_body.add_child(item_info)
		var item_actions:=VBoxContainer.new()
		detail_body.add_child(item_actions)
		if Inventory.can_use(game.state,inventory_selected):
			button(item_actions,"Применить",func(): use_inventory_item(inventory_selected))
		else:
			words(item_actions,"Доступного применения пока нет.",14)
		button(item_actions,"Выбросить 1",func(): discard_inventory_item(inventory_selected))
	words(content,"Собрать за городом",19,accent)
	var gather_actions:=HFlowContainer.new()
	gather_actions.add_theme_constant_override("h_separation",6)
	gather_actions.add_theme_constant_override("v_separation",6)
	content.add_child(gather_actions)
	inventory_gather_buttons.clear()
	for id in ["branch","fiber","stone","herb","berries"]:
		var gather_button:=button(gather_actions,"Собрать "+str(Inventory.item(id).name),func(): gather_inventory_item(id))
		gather_button.disabled=not game.can_gather_item(id)
		inventory_gather_buttons[id]=gather_button
	var provisions:=words(content,"Припасы похода · чистая вода %d · сырая вода %d · дрова %d" % [int(game.state.water),int(game.state.dirty),int(game.state.wood)],15)
	provisions.custom_minimum_size.x=180
	provisions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not inventory_notice.is_empty():
		words(content,inventory_notice,16,accent)

func open_crafting(notice: String = ""):
	clear("crafting")
	crafting_buttons.clear()
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,"Ремесло",30,accent)
	button(head,"К рюкзаку",open_inventory)
	button(head,"В поход",func(): play("Поход продолжается."))
	words(content,"Рецепты · 1 ОХ и 3 силы за изготовление. Недоступные рецепты покажут, чего не хватает.",14)
	var listing:=VBoxContainer.new()
	listing.add_theme_constant_override("separation",7)
	content.add_child(listing)
	for definition in Crafting.RECIPES.data:
		var card:=PanelContainer.new()
		card.add_theme_stylebox_override("panel",skin(Color("#182720")))
		listing.add_child(card)
		var body:=VBoxContainer.new()
		body.add_theme_constant_override("separation",4)
		card.add_child(body)
		words(body,str(definition.name),17,accent)
		words(body,str(definition.description),13)
		var needs: PackedStringArray=[]
		for id in definition.need:
			var available:=int(game.state.wood) if id=="wood" else Inventory.count(game.state,str(id))
			var label: String="Дрова" if id=="wood" else str(Inventory.item(str(id)).name)
			needs.append("%s %d/%d" % [label,available,int(definition.need[id])])
		words(body,"Материалы · "+" · ".join(needs),13)
		var outputs: PackedStringArray=[]
		for id in definition.out:
			outputs.append("%s ×%d" % [str(Inventory.item(str(id)).name),int(definition.out[id])])
		var action:=button(body,"Изготовить · "+" · ".join(outputs),func(): craft_inventory_recipe(str(definition.id)))
		action.disabled=not game.can_craft(str(definition.id))
		crafting_buttons[str(definition.id)]=action
	if not notice.is_empty():
		words(content,notice,16,accent)

func craft_inventory_recipe(id: String):
	open_crafting(game.craft(id))

func open_market(notice: String = ""):
	var shop:=game.market()
	clear("market")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,"Рынок · "+game.city_name(),27,accent)
	button(head,"К рюкзаку",open_inventory)
	button(head,"В поход",func(): play("Поход продолжается."))
	var summary:=words(content,"У вас %d монет · у торговца %d. Сделка занимает 1 ОХ. Запас обновляется на следующий день." % [int(game.state.coins),int(shop.coins)],14)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var goods:=VBoxContainer.new()
	goods.add_theme_constant_override("separation",7)
	content.add_child(goods)
	for id in Commerce.GOODS:
		var card:=PanelContainer.new()
		card.add_theme_stylebox_override("panel",skin(Color("#182720")))
		goods.add_child(card)
		var body:=VBoxContainer.new()
		body.add_theme_constant_override("separation",4)
		card.add_child(body)
		words(body,str(Inventory.item(id).name)+" · в наличии %d" % int(shop.stock.get(id,0)),16,accent)
		var price_info:=words(body,"Покупка %d монет · продажа %d монет · у вас %d" % [Commerce.buy_price(game,id),Commerce.sell_price(game,id),Inventory.count(game.state,id)],13)
		price_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var actions:=HFlowContainer.new()
		body.add_child(actions)
		var buy:=button(actions,"Купить",func(): trade_market_item(id,true))
		buy.disabled=not Commerce.trade_error(game,id,true).is_empty()
		var sell:=button(actions,"Продать",func(): trade_market_item(id,false))
		sell.disabled=not Commerce.trade_error(game,id,false).is_empty()
	if not notice.is_empty():
		words(content,notice,16,accent)

func trade_market_item(id: String, buying: bool):
	open_market(game.buy_item(id) if buying else game.sell_item(id))

func open_resident(notice: String = ""):
	var person:=game.resident()
	if person.is_empty():
		play("Жителей можно встретить только в поселении.")
		return
	clear("resident")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,str(person.name),28,accent)
	button(head,"К рынку",open_market)
	button(head,"В поход",func(): play("Поход продолжается."))
	var role:=words(content,"Житель · "+str(person.role)+" · "+game.city_name(),15)
	role.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var greeting:=words(content,str(person.greeting),17)
	greeting.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var request_id:=str(person.request)
	if bool(person.completed):
		words(content,"Вы помогли этому жителю. Он благодарит вас и обещает помнить услугу.",15,accent)
	else:
		var request:=words(content,"Просьба · %s ×1" % str(Inventory.item(request_id).name),19,accent)
		request.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var available:=Inventory.count(game.state,request_id)
		var reward:=words(content,"У вас %d · награда %d монет · передача занимает 1 ОХ." % [available,int(person.reward)],14)
		reward.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var help:=button(content,"Передать припасы",help_resident)
		help.disabled=not Residents.help_error(game).is_empty()
	var talk:=button(content,"Поговорить",func(): open_resident(game.talk_to_resident()))
	talk.tooltip_text="Беседа бесплатна и доступна один раз в день."
	if not notice.is_empty():
		var response:=words(content,notice,16,accent)
		response.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func help_resident():
	open_resident(game.help_resident())

func open_combat(notice: String = ""):
	if not game.combat_active():
		play(notice)
		return
	var fight: Dictionary=game.state.combat
	var enemy:=Combat.enemy(fight)
	clear("combat")
	combat_buttons.clear()
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,"Схватка",28,accent)
	journey_menu(head)
	var opponent:=words(content,str(enemy.name),24)
	opponent.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words(content,"Силы противника · %d / %d" % [int(fight.hp),int(fight.max_hp)],18,accent)
	var intent:=words(content,Combat.intent_text(fight),18,Color("#e9b08a"))
	intent.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words(content,"Ваши силы · %d · оружие %s" % [int(game.state.stamina),"копьё" if Inventory.count(game.state,"spear")>0 else "кулаки"],15)
	words(content,"Удар · %d сил" % Combat.STRIKE_COST,14)
	var strike:=button(content,"Ударить",func(): combat_choice("strike"))
	strike.disabled=not Combat.action_error(game,"strike").is_empty()
	combat_buttons.strike=strike
	words(content,"Защита · %d сил, сильный удар наносит меньше вреда" % Combat.GUARD_COST,14)
	var guard:=button(content,"Прикрыться",func(): combat_choice("guard"))
	guard.disabled=not Combat.action_error(game,"guard").is_empty()
	combat_buttons.guard=guard
	words(content,"Отход · %d сил, шанс зависит от оставшихся сил" % Combat.RETREAT_COST,14)
	var retreat:=button(content,"Отступить",func(): combat_choice("retreat"))
	retreat.disabled=not Combat.action_error(game,"retreat").is_empty()
	combat_buttons.retreat=retreat
	if not notice.is_empty():
		var result:=words(content,notice,16,accent)
		result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func combat_choice(action: String):
	var before:=int(game.state.time)
	var result:=game.combat_action(action)
	if game.state.time!=before:
		fx.cue({"strike":"wood","guard":"tap","retreat":"step"}[action])
	if game.combat_active():
		open_combat(result)
	else:
		play(result)

func open_inventory_selection(id: String):
	inventory_selected=id
	open_inventory()

func use_inventory_item(id: String):
	var result:=Inventory.use(game.state,id)
	if Inventory.count(game.state,id)==0:
		inventory_selected=""
	open_inventory(result)

func discard_inventory_item(id: String):
	var result: String="Предмет выброшен." if Inventory.remove(game.state,id) else "Предмет нельзя выбросить."
	if Inventory.count(game.state,id)==0:
		inventory_selected=""
	open_inventory(result)

func gather_inventory_item(id: String):
	var result:=game.gather_item(id)
	if Inventory.count(game.state,id)>0:
		inventory_selected=id
	open_inventory(result)

func feedback(info: String):
	if game.combat_active():
		open_combat(info)
		return
	message.text=info
	refresh()

func refresh():
	var s: Dictionary=game.state
	caption.text=("%s · %s" % [s.name,game.city_name() if game.inside() else "Перевал"])
	status.text="День %d · %s    ОХ %s/8    Вода %d · сырая %d    Дрова %d" % [1+floori(s.time/128.0),Journey.PHASES[floori(s.time/32.0)%4],game.ap()/4.0,s.water,s.dirty,s.wood]
	energy.value=s.stamina
	thirst.value=s.thirst
	energy.get_child(0).text="Силы  %d" % s.stamina
	thirst.get_child(0).text="Жажда  %d" % s.thirst
	city_btn.text="Выйти" if game.inside() else "Войти"
	var available: Dictionary=Availability.evaluate(game)
	city_btn.disabled=not available.passage
	wood_btn.disabled=not available.gather
	rest_btn.disabled=not available.rest
	refresh_camp()
	water_btn.text="Вода · %d" % s.water
	refresh_water()
	board.queue_redraw()

func refresh_water():
	var available: Dictionary=Availability.evaluate(game)
	var menu:=water_btn.get_popup()
	menu.set_item_text(0,"Набрать у берега · 2 ОХ" if available.direct_water else "Искать воду · %d%%" % game.chance())
	if CampSites.built(game,"hearth"):
		menu.set_item_text(1,"Очистить на кострище · 1 ОХ")
	else:
		menu.set_item_text(1,"Очистить воду · 1 полено")
	menu.set_item_tooltip(1,"Сырая вода: %d. Дрова: %d." % [game.state.dirty,game.state.wood])
	menu.set_item_text(2,"Выпить чистую воду · %d" % game.state.water)
	menu.set_item_disabled(0,not available.forage)
	menu.set_item_disabled(1,not available.boil)
	menu.set_item_disabled(2,not available.drink)

func water_action(id: int):
	if screen!="play" or board.moving:
		return
	match id:
		0: run_command(func(): return game.forage(Availability.evaluate(game).direct_water),"water")
		1: run_command(game.boil,"fire")
		2: run_command(game.drink,"water")

func refresh_camp():
	var menu:=rest_btn.get_popup()
	var shelter:=CampSites.built(game,"shelter")
	rest_btn.text="Стоянка" if CampSites.at_site(game) else "Привал"
	menu.set_item_text(0,"Отдохнуть под навесом · +37 сил" if shelter else "Отдохнуть · +30 сил")
	for project_index in CAMP_PROJECTS.size():
		var id: String=CAMP_PROJECTS[project_index]
		var index:=menu.get_item_index(project_index+1)
		var error:=CampSites.project_error(game,id)
		menu.set_item_disabled(index,not error.is_empty())
		menu.set_item_tooltip(index,error if not error.is_empty() else "Стоимость: 1 ОХ, %d сил." % CampSites.PROJECTS[id].cost)

func camp_action(id: int):
	if screen!="play" or board.moving:
		return
	if id==0:
		run_command(game.rest,"fire")
	elif id>=1 and id<=CAMP_PROJECTS.size():
		run_command(func(): return game.build_camp(CAMP_PROJECTS[id-1]),"wood")

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode==KEY_ESCAPE and is_instance_valid(game_menu):
		game_menu.show_popup()
		get_viewport().set_input_as_handled()
		return
	if screen!="play":
		return
	var index = {KEY_Q:0,KEY_E:1,KEY_A:2,KEY_D:3,KEY_Z:4,KEY_X:5,KEY_C:5,KEY_LEFT:2,KEY_RIGHT:3}.get(event.physical_keycode,-1)
	var dims:Vector2i=game.dimensions()
	var p:int=game.position()
	var parity:=floori(float(p)/dims.x)&1
	if event.physical_keycode in [KEY_W,KEY_UP]: index=1-parity
	if event.physical_keycode in [KEY_S,KEY_DOWN]: index=5-parity
	if index>=0:
		move_to(Journey.neighbours(p,dims)[index])
		get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and screen in ["play","inventory","crafting","market","resident","combat"]:
		Storage.write(save_path,game.state)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and screen in ["play","inventory","crafting","market","resident","combat"]:
		Storage.write(save_path,game.state)

func journey_menu(row):
	game_menu=menu_button(row,"Меню")
	var menu:=game_menu.get_popup()
	menu.add_item("Сохранить поход",0)
	menu.add_item("Загрузить поход…",1)
	menu.add_item("Настройки…",2)
	menu.add_separator()
	menu.add_item("Сохранить и выйти в главное меню",3)
	var options:=PopupMenu.new()
	game_menu.add_child(options)
	configure_settings(options)
	menu.about_to_popup.connect(func(): menu.set_item_disabled(1,Storage.restore(save_path).is_empty()))
	menu.id_pressed.connect(func(id: int):
		fx.cue("tap")
		match id:
			0: show_journey_notice("Поход сохранён." if Storage.write(save_path,game.state) else "Ошибка записи.")
			1: confirm_load.popup_centered()
			2: options.popup_centered.call_deferred()
			3:
				if Storage.write(save_path,game.state):
					title_screen()
				else:
					show_journey_notice("Не удалось сохранить поход.")
	)

func show_journey_notice(notice: String):
	match screen:
		"combat": open_combat(notice)
		"inventory": open_inventory(notice)
		_: feedback(notice)

func load_journey():
	var saved:=Storage.restore(save_path)
	if saved.is_empty():
		if screen!="title":
			show_journey_notice("Не удалось загрузить поход.")
		return
	game.state=saved
	play("Поход восстановлен.")

func settings(row):
	configure_settings(menu_button(row,"Настройки").get_popup())

func configure_settings(menu: PopupMenu):
	CommandTheme.popup(menu)
	menu.add_check_item("Звуки игры",0)
	menu.add_check_item("Плавные анимации",1)
	if can_fullscreen():
		menu.add_check_item("Полный экран",2)
	menu.about_to_popup.connect(func():
		menu.set_item_checked(0,not fx.muted)
		menu.set_item_checked(1,not reduced_motion)
		if can_fullscreen():
			menu.set_item_checked(2,get_window().mode==Window.MODE_FULLSCREEN))
	menu.id_pressed.connect(func(id: int):
		match id:
			0: fx.toggle()
			1: toggle_motion()
			2: toggle_fullscreen()
		if id!=0: fx.cue("tap")
	)

func can_fullscreen() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name()!="headless"

func toggle_fullscreen():
	var window:=get_window()
	if window.mode==Window.MODE_FULLSCREEN:
		window.mode=Window.MODE_WINDOWED
		DirAccess.remove_absolute(FULLSCREEN)
	else:
		window.mode=Window.MODE_FULLSCREEN
		var setting:=FileAccess.open(FULLSCREEN,FileAccess.WRITE)
		if setting: setting.close()

func toggle_motion():
	reduced_motion=not reduced_motion
	if is_instance_valid(board):
		board.set_motion_reduced(reduced_motion)
	if reduced_motion:
		var file:=FileAccess.open("user://reduced_motion",FileAccess.WRITE)
		if file: file.close()
	else:
		DirAccess.remove_absolute("user://reduced_motion")

func meter(row, tint:Color) -> ProgressBar:
	var bar:=ProgressBar.new()
	row.add_child(bar)
	bar.custom_minimum_size=Vector2(125,26)
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.show_percentage=false
	bar.add_theme_stylebox_override("background",skin(Color("#102022")))
	bar.add_theme_stylebox_override("fill",skin(tint.darkened(.48)))
	var label:=words(bar,"",15)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return bar

func run_command(action: Callable, sound: String):
	var before: Array=[game.state.time,game.state.wood,game.state.water,game.state.local]
	feedback(action.call())
	if before!=[game.state.time,game.state.wood,game.state.water,game.state.local]:
		fx.cue(sound)

func command(row,title:String,action:Callable,sound:String)->Button:
	var btn:=button(row,title,func(): run_command(action,sound))
	add_command_icon(btn,title)
	return btn

func add_command_icon(btn: Button, title: String):
	btn.add_theme_font_size_override("font_size",15)
	for style in ["normal","hover","pressed","disabled"]:
		var panel:=btn.get_theme_stylebox(style).duplicate() as StyleBox
		panel.content_margin_left=43
		btn.add_theme_stylebox_override(style,panel)
	var icon=preload("res://scripts/emblem.gd").new(title)
	btn.add_child(icon)
	icon.position=Vector2(6,6)

func move_to(p:int):
	if board.moving: return
	var old:int=game.position()
	feedback(game.walk(p))
	if old!=game.position() and screen=="play":
		board.travel(old)
		fx.cue("step")
