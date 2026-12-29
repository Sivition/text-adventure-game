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
const ResidentPortrait = preload("res://scripts/resident_portrait.gd")
const Camp = preload("res://scripts/services/camp.gd")
const CampSites = preload("res://scripts/services/camp_sites.gd")
const TileActions = preload("res://scripts/services/tile_actions.gd")
const TownLayout = preload("res://scripts/town_layout.gd")
const Scavenging = preload("res://scripts/services/scavenging.gd")
const Companions = preload("res://scripts/services/companions.gd")
const Settlements = preload("res://scripts/services/settlements.gd")
const SettlementStaff = preload("res://scripts/services/settlement_staff.gd")
const Households = preload("res://scripts/services/households.gd")
const SettlementWork = preload("res://scripts/services/settlement_work.gd")
const SettlementTrade = preload("res://scripts/services/settlement_trade.gd")
const Survival = preload("res://scripts/services/survival.gd")
const Nutrition = preload("res://scripts/services/nutrition.gd")
const Equipment = preload("res://scripts/services/equipment.gd")
const Traps = preload("res://scripts/services/traps.gd")
const Weather = preload("res://scripts/services/weather.gd")
const Lighting = preload("res://scripts/services/lighting.gd")
const Deliveries = preload("res://scripts/services/deliveries.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
const JourneyLog = preload("res://scripts/services/journey_log.gd")
const TownFounding = preload("res://scripts/services/town_founding.gd")
const TownNavigation = preload("res://scripts/services/town_navigation.gd")
const CityServices = preload("res://scripts/services/city_services.gd")
const GroundCache = preload("res://scripts/services/ground_cache.gd")
const CAMP_PROJECTS := ["site","hearth","shelter","bench","storage","hall","garden","housing","stall","housing_expansion","council"]
const FULLSCREEN := "user://fullscreen"
const SAVE := "user://journey-v1.json"
var game=Journey.new()
const Hotseat=preload("res://scripts/services/hotseat.gd")
var pairing:=false
var first_player: Dictionary={}
var save_path:=SAVE
var pending_load_path:=""
var content: VBoxContainer
var board
var route_target:=-1
var route_ticket:=0
var route_walking:=false
var status: Label
var message: Label
var caption: Label
var game_menu: MenuButton
var confirm_load: ConfirmationDialog
var tile_btn: Button
var field_btn: Button
var field_panel: PopupPanel
const FieldCards=preload("res://scripts/field_cards.gd")
var field_tabs: HFlowContainer
var field_scroll: ScrollContainer
var field_grid: GridContainer
var field_tiles: Dictionary={}
var tile_name: Label
const GATHER_ITEMS := ["branch","fiber","stone","herb","berries"]
var inventory_grid: GridContainer
var inventory_scroll: ScrollContainer
var inventory_body: BoxContainer
var inventory_details: PanelContainer
var gather_expanded:=false
var inventory_gather_buttons: Dictionary = {}
var crafting_buttons: Dictionary = {}
var combat_buttons: Dictionary = {}
var inventory_selected := ""
var inventory_filter := 0
const INVENTORY_FILTERS := ["all","materials","supplies","gear"]
var inventory_notice := ""
var reduced_motion := FileAccess.file_exists("user://reduced_motion")
var screen := ""
var hero_name: LineEdit
var origins: OptionButton
var biography: Label
var accent:=Color("#e4c28a")

var sky=Skyline.new()
var fx=preload("res://scripts/effects.gd").new()
var score=preload("res://scripts/score_player.gd").new()
var energy:ProgressBar
var thirst:ProgressBar
var transition:Tween
var title_art:=TextureRect.new()
var resident_row: BoxContainer
var resident_portrait: PanelContainer
var confirm_discard: ConfirmationDialog
func _ready():
	add_child(fx)
	add_child(score)
	if can_fullscreen() and FileAccess.file_exists(FULLSCREEN):
		get_window().mode=Window.MODE_FULLSCREEN
	confirm_load=ConfirmationDialog.new()
	confirm_load.title="Загрузить поход"
	confirm_load.dialog_text="Заменить текущий поход сохранённым?"
	confirm_load.ok_button_text="Загрузить"
	confirm_load.cancel_button_text="Отмена"
	confirm_load.confirmed.connect(func(): load_file(pending_load_path))
	add_child(confirm_load)

	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_art.texture=preload("res://assets/title-goat.jpg")
	title_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	title_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade:=TextureRect.new()
	var gradient:=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("#091522e8"),Color("#11142800")])
	gradient.fill_to=Vector2(0.76,0)
	shade.texture=gradient
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_art.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(title_art)
	title_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_discard=ConfirmationDialog.new()
	confirm_discard.title="Оставить предмет?"
	confirm_discard.ok_button_text="Оставить здесь"
	confirm_discard.cancel_button_text="Оставить"
	add_child(confirm_discard)
	confirm_discard.confirmed.connect(func(): discard_inventory_item(str(confirm_discard.get_meta("item"))))
	resized.connect(layout_inventory)
	resized.connect(layout_resident)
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
	cancel_route()
	var animate:=screen!=view and not reduced_motion
	screen=view
	score.sync(view,fx.muted)
	title_art.visible=view in ["title","hero","saves"]
	title_art.modulate=Color("#7785a0") if view in ["hero","saves"] else Color.WHITE
	fx.set_wind_context(title_art.visible or (not game.state.is_empty() and not game.inside()))
	sky.village=view=="title"
	sky.queue_redraw()
	if transition: transition.kill()
	content.modulate.a=0.15 if animate else 1.0
	if animate:
		transition=create_tween()
		transition.tween_property(content,"modulate:a",1.0,0.25)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func words(parent: Control, value: String, px: int, color:=Color("#f4efdf")) -> Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",px)
	if px>=22:
		label.add_theme_font_override("font",get_theme_font("heading","Label"))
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

func spacer(parent: Control, weight: float = 1.0):
	var c:=Control.new()
	c.size_flags_stretch_ratio=weight
	c.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(c)

func title_screen():
	clear("title")
	var tools:=HBoxContainer.new()
	tools.alignment=BoxContainer.ALIGNMENT_END
	content.add_child(tools)
	settings(tools)
	spacer(content,0.5)
	var header:=VBoxContainer.new()
	content.add_child(header)
	header.add_theme_constant_override("separation",4)
	var title:=words(header,"Огни Перевала",60,Color("#ffe6af"))
	header.move_child(words(header,"ХРОНИКИ ПОГРАНИЧЬЯ",17,accent),0)
	title.add_theme_color_override("font_outline_color",Color("#271b23"))
	title.add_theme_constant_override("outline_size",3)
	for label in header.get_children():
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_color_override("font_shadow_color",Color("#111833"))
		label.add_theme_constant_override("shadow_offset_x",2)
		label.add_theme_constant_override("shadow_offset_y",2)
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel",skin(Color("#101e26e8")))
	content.add_child(panel)
	var row:=VBoxContainer.new()
	panel.add_child(row)
	row.custom_minimum_size.x=238
	if not Storage.restore(save_path).is_empty():
		button(row,"Продолжить одному",load_journey)
	if not Storage.restore(save_path+".duo").is_empty():
		button(row,"Продолжить вдвоём",load_file.bind(save_path+".duo"))
	button(row,"Новый поход",choose_hero)
	button(row,"Вдвоём по очереди",func(): choose_hero(true))
	button(row,"Сохранения",save_library)
	for entry in row.get_children():
		CommandTheme.title_button(entry,entry==row.get_child(0))
	spacer(content,1.5)

func save_library():
	clear("saves")
	words(content,"Сохранения",32,accent)
	button(content,"Назад",title_screen)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for suffix in ["",".duo"]:
		for slot in ["",".checkpoint"]:
			var path:String=save_path+suffix+slot
			var data:=Storage.restore(path)
			var label: String="Один игрок" if suffix=="" else "Вдвоём"
			if slot!="": label+=" · Контрольная точка"
			words(list,label,17,accent)
			if data.is_empty():
				words(list,"Пусто",15)
				continue
			var names:=str(data.name)
			if data.has("hotseat"): names+=" и "+str(data.hotseat.other.name)
			var entry:=button(list,"%s · День %d" % [names,1+floori(data.time/128.0)],load_file.bind(path))
			entry.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func choose_hero(two: bool=false):
	pairing=two
	first_player={}
	hero_form()

func hero_form():
	clear("hero")
	spacer(content)
	words(content,("ИГРОК 1" if first_player.is_empty() else "ИГРОК 2") if pairing else "НА ПОРОГЕ ПЕРЕВАЛА",15,accent)
	words(content,"Кем вы были до перехода?",34)
	words(content,"На остановке замер дождь. Из темноты слышен голос.",18)
	hero_name=LineEdit.new()
	if pairing: hero_name.text="Путник 1" if first_player.is_empty() else "Путник 2"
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
	var row:=HFlowContainer.new()
	content.add_child(row)
	button(row,"Второй герой" if pairing and first_player.is_empty() else "В путь",func(): start(false))
	button(row,"Пусть решит судьба",func(): start(true))
	button(row,"Назад",title_screen)
	spacer(content)

func show_skills(index:int):
	biography.text="Прежние навыки · "+", ".join(Journey.ORIGINS.data[index].skills)

func start(fate: bool):
	var names:=["Мирон","Яра","Веста","Финн"]
	var i:=randi_range(0,origins.item_count-1) if fate else origins.selected
	var name_value:String=names.pick_random() if fate else hero_name.text
	var region:=randi_range(0,Journey.WORLDS.data.size()-1) if first_player.is_empty() else int(first_player.region)
	game.begin(region,Journey.ORIGINS.data[i].name,name_value)
	if pairing:
		if first_player.is_empty():
			first_player=game.state
			hero_form()
			return
		Hotseat.pair(first_player,game.state)
		game.state=first_player
		first_player={}
		pairing=false
	play("Начните с ближайшего города. Цели первого похода можно открыть через «Меню» → «Журнал».")

func play(info: String):
	if game.inside(): game.reveal()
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
	button(head,"Рюкзак",show_pack)
	if game.state.has("hotseat"):
		button(head,"Передать ход",pass_turn)
	var row:=HFlowContainer.new()
	content.add_child(row)
	row.add_theme_constant_override("h_separation",10)
	row.add_theme_constant_override("v_separation",6)
	row.alignment=FlowContainer.ALIGNMENT_BEGIN
	status=words(row,"",15)
	status.custom_minimum_size.x=190
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=24
	energy=meter(row,Color("#83bf87"))
	thirst=meter(row,Color("#eba761"))
	board=Board.new()
	board.game=game
	board.reduced_motion=reduced_motion
	board.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(board)
	board.cell_chosen.connect(move_to)
	board.route_cancelled.connect(cancel_route)
	message=words(content,info,16,accent)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var dock:=PanelContainer.new()
	dock.add_theme_stylebox_override("panel",skin(Color("#101e2c")))
	content.add_child(dock)
	var actions:=HFlowContainer.new()
	dock.add_child(actions)
	actions.add_theme_constant_override("h_separation",6)
	actions.add_theme_constant_override("v_separation",6)
	actions.alignment=FlowContainer.ALIGNMENT_CENTER
	tile_name=words(actions,"",18,accent)
	tile_name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tile_name.custom_minimum_size.x=96
	tile_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile_btn=button(actions,"Осмотреть",interact_tile)
	field_btn=button(actions,"Действия",show_field_actions)
	CommandTheme.title_button(field_btn,true)
	CommandTheme.title_button(tile_btn,false)
	field_panel=PopupPanel.new()
	field_panel.add_theme_stylebox_override("panel",skin(Color("#111f2a")))
	field_btn.add_child(field_panel)
	var page:=VBoxContainer.new()
	field_panel.add_child(page)
	var heading:=HBoxContainer.new()
	page.add_child(heading)
	var heading_text:=words(heading,"Действия на клетке",23,accent)
	heading_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(heading,"Закрыть",field_panel.hide)
	field_tabs=HFlowContainer.new()
	page.add_child(field_tabs)
	for title in ["Путник","Добыча","Стройка"]:
		var tab:=button(field_tabs,title,select_field_tab.bind(field_tabs.get_child_count()))
		tab.toggle_mode=true
		tab.add_theme_stylebox_override("pressed",skin(Color("#884122")))
	field_scroll=ScrollContainer.new()
	field_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	field_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	field_scroll.follow_focus=true
	page.add_child(field_scroll)
	field_grid=GridContainer.new()
	field_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field_grid.add_theme_constant_override("h_separation",8)
	field_grid.add_theme_constant_override("v_separation",8)
	field_scroll.add_child(field_grid)
	refresh()
	if game.combat_active():
		open_combat(info)

func show_pack():
	fx.cue("pack")
	open_inventory()

func open_inventory(notice: String = ""):
	var scroll_position:=inventory_scroll.scroll_vertical if screen=="inventory" and is_instance_valid(inventory_scroll) else 0
	inventory_notice=notice
	clear("inventory")
	var head:=HFlowContainer.new()
	content.add_child(head)
	head.alignment=FlowContainer.ALIGNMENT_BEGIN
	words(head,"Рюкзак",30,accent)
	var weight_text: String="%.1f / %.1f кг · %d мон." % [Inventory.weight(game.state),Inventory.CAPACITY,int(game.state.coins)]
	words(head,weight_text,16)
	button(head,"Назад",func(): play("Поход продолжается."))
	button(head,"Ремесло",open_crafting)
	journey_menu(head)
	var provisions:=words(content,"Вода %d · сырая %d · дрова %d" % [int(game.state.water),int(game.state.dirty),int(game.state.wood)],15,accent)
	provisions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var filters:=OptionButton.new()
	filters.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	for title in ["Все предметы","Материалы","Припасы","Снаряжение"]:
		filters.add_item(title)
	filters.select(inventory_filter)
	filters.item_selected.connect(func(index: int):
		inventory_filter=index
		inventory_scroll.scroll_vertical=0
		open_inventory())
	content.add_child(filters)
	inventory_scroll=ScrollContainer.new()
	inventory_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	inventory_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(inventory_scroll)
	var page:=VBoxContainer.new()
	page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",10)
	inventory_scroll.add_child(page)
	inventory_body=BoxContainer.new()
	inventory_body.add_theme_constant_override("separation",12)
	page.add_child(inventory_body)
	inventory_grid=GridContainer.new()
	inventory_grid.add_theme_constant_override("h_separation",6)
	inventory_grid.add_theme_constant_override("v_separation",6)
	inventory_body.add_child(inventory_grid)
	var owned: Array[String]=[]
	for definition in Inventory.ITEMS.data:
		var id: String=definition.id
		if Inventory.count(game.state,id)>0 and (inventory_filter==0 or Inventory.category(id)==INVENTORY_FILTERS[inventory_filter]):
			owned.append(id)
	if not owned.has(inventory_selected):
		inventory_selected=owned[0] if not owned.is_empty() else ""
	for index in Inventory.SLOT_COUNT:
		if index<owned.size():
			var id:=owned[index]
			var slot:=button(inventory_grid,"",func(): open_inventory_selection(id))
			slot.custom_minimum_size=Vector2(80,67)
			slot.tooltip_text="%s ×%d" % [str(Inventory.item(id).name),Inventory.count(game.state,id)]
			if id==inventory_selected:
				slot.add_theme_stylebox_override("normal",skin(Color("#584c34")))
			var icon:=ItemIcon.new(id)
			slot.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			icon.offset_left=-21
			icon.offset_top=-21
			icon.offset_right=21
			icon.offset_bottom=21
			icon.custom_minimum_size=Vector2.ZERO
			var count:=words(slot,"×%d" % Inventory.count(game.state,id),13)
			count.mouse_filter=Control.MOUSE_FILTER_IGNORE
			count.add_theme_color_override("font_shadow_color",Color.BLACK)
			count.add_theme_constant_override("shadow_offset_x",1)
			count.add_theme_constant_override("shadow_offset_y",2)
			count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			count.position-=Vector2(5,3)
		else:
			var empty:=PanelContainer.new()
			empty.custom_minimum_size=Vector2(80,67)
			empty.add_theme_stylebox_override("panel",skin(Color("#182720")))
			inventory_grid.add_child(empty)
	inventory_details=PanelContainer.new()
	inventory_details.add_theme_stylebox_override("panel",skin(Color("#24231d")))
	inventory_details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	inventory_details.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	inventory_body.add_child(inventory_details)
	var item_info:=VBoxContainer.new()
	inventory_details.add_child(item_info)
	if inventory_selected.is_empty():
		var empty_label:=words(item_info,"Рюкзак пуст" if inventory_filter==0 else "Нет предметов в этой категории",18,accent)
		empty_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		var id:=inventory_selected
		var definition:=Inventory.item(id)
		var heading:=words(item_info,str(definition.name),19,accent)
		heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var weight:=words(item_info,"%d шт. · %.2f кг за штуку" % [Inventory.count(game.state,id),float(definition.weight)],14)
		weight.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		words(item_info,Inventory.purpose(id),14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var actions:=HFlowContainer.new()
		item_info.add_child(actions)
		if Inventory.can_use(game.state,id):
			button(actions,"Применить",func(): use_inventory_item(id))
		if id=="spear":
			var ready:=Equipment.weapon(game.state)=="spear"
			button(actions,"Убрать копьё" if ready else "Взять копьё",func(): open_inventory(Equipment.toggle_spear(game.state)))
		button(actions,"Оставить…",func():
			confirm_discard.set_meta("item",id)
			confirm_discard.dialog_text="Оставить один предмет на этой клетке?\n%s" % definition.name
			confirm_discard.popup_centered())
	if not inventory_notice.is_empty():
		var result:=words(item_info,inventory_notice,15,accent)
		result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var gather_actions:=HFlowContainer.new()
	var gather_toggle:=button(page,"Сбор материалов ▾" if gather_expanded else "Сбор материалов ▸",func():
		gather_expanded=not gather_expanded
		gather_actions.visible=gather_expanded)
	gather_actions.visibility_changed.connect(func():
		gather_toggle.text="Сбор материалов ▾" if gather_expanded else "Сбор материалов ▸")
	gather_toggle.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	gather_actions.visible=gather_expanded
	gather_actions.add_theme_constant_override("h_separation",6)
	gather_actions.add_theme_constant_override("v_separation",6)
	page.add_child(gather_actions)
	inventory_gather_buttons.clear()
	for id in GATHER_ITEMS:
		var gather_button:=button(gather_actions,str(Inventory.item(id).name),func(): gather_inventory_item(id))
		gather_button.disabled=not game.can_gather_item(id)
		inventory_gather_buttons[id]=gather_button
	var ground:=GroundCache.items_at(game)
	if not ground.is_empty():
		words(page,"Склад · до %d кг" % int(GroundCache.capacity_at(game)) if CampSites.built(game,"storage") else "Предметы на этой клетке",19,accent)
		var ground_actions:=HFlowContainer.new()
		page.add_child(ground_actions)
		for id in ground:
			var take:=button(ground_actions,"Взять %s · %d" % [Inventory.item(id).name,ground[id]],func():
				open_inventory(GroundCache.transfer(game,id,true)))
			take.disabled=not Inventory.can_add(game.state,id)
	layout_inventory()
	inventory_scroll.set_deferred("scroll_vertical",scroll_position)

func layout_inventory():
	if screen!="inventory" or not is_instance_valid(inventory_body):
		return
	var wide:=size.x>=760.0
	inventory_body.vertical=not wide
	inventory_body.move_child(inventory_details,1 if wide else 0)
	inventory_grid.columns=6 if wide else clampi(floori((size.x-60.0)/86.0),2,6)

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
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	listing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(listing)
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
		action.tooltip_text=Crafting.craft_error(game,str(definition.id))
		action.disabled=not action.tooltip_text.is_empty()
		crafting_buttons[str(definition.id)]=action
	if not notice.is_empty():
		words(content,notice,16,accent)

func craft_inventory_recipe(id: String):
	var before:=int(game.state.time)
	var result:=game.craft(id)
	if game.state.time!=before: fx.cue("craft")
	if game.combat_active():
		open_combat(result)
	else:
		open_crafting(result)

func open_market(notice: String = "", scroll_position: int = 0):
	var shop:=game.market()
	if shop.is_empty():
		play("Торговля открывается на клетке «Рынок».")
		return
	clear("market")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,"Рынок · "+game.city_name(),27,accent)
	button(head,"К рюкзаку",open_inventory)
	button(head,"В поход",func(): play("Поход продолжается."))
	if Deliveries.at_destination(game):
		button(head,"Передать письмо",func(): open_market(Deliveries.complete(game)))
	var summary:=words(content,"У вас %d монет · у торговца %d. Сделка занимает 1 ОХ. Запас обновляется на следующий день." % [int(game.state.coins),int(shop.coins)],14)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var trust:=Residents.trust(game)
	if trust>=Residents.TRUST_DISCOUNT:
		words(content,"Цена для своих · −1 монета при покупке",15,accent)
	elif trust<=Residents.TRUST_SURCHARGE:
		words(content,"Наценка за обиду · +2 монеты при покупке",15,accent)
	if not notice.is_empty():
		var result:=words(content,notice,16,accent)
		result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	content.add_child(scroll)
	var goods:=VBoxContainer.new()
	goods.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	goods.add_theme_constant_override("separation",7)
	scroll.add_child(goods)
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
		var buy:=button(actions,"Купить",func(): trade_market_item(id,true,scroll.scroll_vertical))
		buy.disabled=not Commerce.trade_error(game,id,true).is_empty()
		var sell:=button(actions,"Продать",func(): trade_market_item(id,false,scroll.scroll_vertical))
		sell.disabled=not Commerce.trade_error(game,id,false).is_empty()
	if scroll_position>0:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(scroll):
			scroll.scroll_vertical=scroll_position

func trade_market_item(id: String, buying: bool, scroll_position: int = 0):
	open_market(game.buy_item(id) if buying else game.sell_item(id),scroll_position)

func open_resident(notice: String = ""):
	var person:=game.resident()
	if person.is_empty():
		play(notice if not notice.is_empty() else "Встаньте на одну клетку с жителем.")
		return
	clear("resident")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,str(person.name),28,accent)
	button(head,"В поход",func(): play("Поход продолжается."))
	var role:=words(content,"Житель · "+str(person.role)+" · "+game.city_name(),15)
	role.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words(content,"%s · доверие %+d" % [Residents.description(int(person.trust)),int(person.trust)],15,accent)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	resident_row=BoxContainer.new()
	resident_row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	resident_row.add_theme_constant_override("separation",14)
	scroll.add_child(resident_row)
	resident_portrait=ResidentPortrait.new(str(person.id))
	resident_row.add_child(resident_portrait)
	var card:=PanelContainer.new()
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	card.add_theme_stylebox_override("panel",skin(Color("#24231d")))
	resident_row.add_child(card)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	card.add_child(body)
	var greeting:=words(body,str(person.greeting) if notice.is_empty() else notice,17)
	greeting.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var profile_text:=words(body,"%s · %s %d/5 · сила %d · смекалка %d" % [person.personality,person.skill,person.level,person.strength,person.wits],15,accent)
	profile_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var invite:=button(body,"Позвать в поход",func():
		var result:=Companions.recruit(game)
		play(result))
	invite.tooltip_text=Companions.recruit_error(game)
	invite.disabled=not invite.tooltip_text.is_empty()
	if Deliveries.at_destination(game):
		button(body,"Передать письмо",func(): open_resident(Deliveries.complete(game)))
	elif Deliveries.offer_error(game).is_empty():
		button(body,"Взять письмо в дорогу",func(): open_resident(Deliveries.accept(game)))
	var request_id:=str(person.request)
	if bool(person.completed):
		words(body,"Просьба выполнена",15,accent)
	else:
		var available:=Inventory.count(game.state,request_id)
		var reward:=words(body,"У вас %d · награда %d монет · 1 ОХ" % [available,int(person.reward)],14)
		reward.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var help:=button(body,"Передать «%s» ×1" % str(Inventory.item(request_id).name),help_resident)
		help.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		help.disabled=not Residents.help_error(game).is_empty()
	var has_talked:=int(person.last_talk_day)==Residents.today(game)
	if has_talked:
		words(body,"До завтра.",14,accent)
	else:
		var talk:=button(body,"Послушать",func(): open_resident(game.talk_to_resident()))
		talk.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		talk.tooltip_text="Доверие +1. Один разговор в день."
		var joke:=button(body,"«%s»" % person.tease_line,func(): open_resident(game.tease_resident()))
		joke.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		var aside:=words(body,"С незнакомыми шутят осторожно." if int(person.trust)<2 else "С таким знакомством можно и подколоть.",14)
		aside.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	layout_resident()

func layout_resident():
	if screen!="resident" or not is_instance_valid(resident_row):
		return
	var wide:=size.x>=700
	resident_row.vertical=not wide
	resident_portrait.fit(wide)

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
	words(content,"Ваши силы · %d · оружие %s" % [int(game.state.stamina),"копьё" if Equipment.weapon(game.state)=="spear" else "кулаки"],15)
	words(content,"До смены фазы · %s ОХ" % String.num(game.ap()/4.0,2),15,accent)
	var actions:=HFlowContainer.new()
	actions.add_theme_constant_override("h_separation",8)
	actions.add_theme_constant_override("v_separation",8)
	content.add_child(actions)
	combat_tile(actions,"strike","Ударить\n5 сил",Color("#472f27"))
	combat_tile(actions,"guard","Прикрыться\n3 силы",Color("#283c41"))
	combat_tile(actions,"retreat","Отступить\n2 силы",Color("#363d2a"))
	if Combat.action_error(game,"endure").is_empty():
		combat_tile(actions,"endure","Переждать в защите",Color("#423326"))
	if Equipment.weapon(game.state)=="spear" and fight.intent=="attack":
		combat_tile(actions,"brace","Держать дистанцию · 4 силы",Color("#283c41"))
	if not notice.is_empty():
		var result:=words(content,notice,16,accent)
		result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func combat_tile(row: HFlowContainer, action: String, title: String, color: Color):
	var tile:=button(row,title,func(): combat_choice(action))
	tile.custom_minimum_size=Vector2(122,70)
	tile.add_theme_stylebox_override("normal",skin(color))
	tile.tooltip_text=Combat.action_error(game,action)
	tile.disabled=not tile.tooltip_text.is_empty()
	combat_buttons[action]=tile

func combat_choice(action: String):
	var before:=int(game.state.time)
	var result:=game.combat_action(action)
	if game.state.time!=before:
		fx.cue({"strike":"wood","guard":"tap","retreat":"step","endure":"tap","brace":"wood"}[action])
	if game.combat_active():
		open_combat(result)
	else:
		play(result)

func open_inventory_selection(id: String):
	inventory_selected=id
	open_inventory()

func use_inventory_item(id: String):
	var before:=Inventory.count(game.state,id)
	var result:=Inventory.use(game.state,id)
	if id=="torch" and Inventory.count(game.state,id)<before:
		game.reveal()
	if Inventory.count(game.state,id)<before: fx.cue("pack")
	if Inventory.count(game.state,id)==0:
		inventory_selected=""
	open_inventory(result)

func discard_inventory_item(id: String):
	var result:=GroundCache.transfer(game,id,false)
	if Inventory.count(game.state,id)==0:
		inventory_selected=""
	open_inventory(result)

func gather_inventory_item(id: String):
	var result:=game.gather_item(id)
	if Inventory.count(game.state,id)>0:
		inventory_selected=id
	if game.combat_active():
		open_combat(result)
	else:
		open_inventory(result)

func feedback(info: String):
	if game.combat_active():
		open_combat(info)
		return
	message.text=info
	refresh()

func pass_turn():
	if screen!="play" or board.moving or game.combat_active() or not game.state.has("hotseat"):
		return
	game.state=Hotseat.swap(game.state)
	play("Ход игрока %d · %s" % [game.state.hotseat.player,game.state.name])

func refresh():
	var s: Dictionary=game.state
	var place: String=Settlements.name_for(game) if TownLayout.owned(game) else (game.city_name() if game.inside() else "Перевал")
	caption.text="%s · %s" % [s.name,place]
	if s.has("hotseat"): caption.text="Игрок %d · %s" % [s.hotseat.player,caption.text]
	status.text="День %d · %s · ОХ %s/8" % [1+floori(s.time/128.0),Journey.PHASES[floori(s.time/32.0)%4],String.num(game.ap()/4.0,2)]
	if not game.inside():
		status.text+=" · "+Weather.name_for(s)
		if Lighting.active(s): status.text+=" · Факел"
	if Survival.illness(s)>0:
		status.text+=" · Болезнь %d" % Survival.illness(s)
	if Nutrition.hunger(s)>0:
		status.text+=" · Голод %d" % Nutrition.hunger(s)
	if not Deliveries.current(game).is_empty():
		status.text+=" · Письмо → "+Deliveries.destination(game)
		if not game.inside():
			status.text+=" (%d кл.)" % Deliveries.distance(game)
	energy.value=s.stamina
	thirst.value=s.thirst
	energy.get_child(0).text="Силы  %d" % s.stamina
	thirst.get_child(0).text="Жажда  %d" % s.thirst
	tile_name.text="Здесь · "+TileActions.name_at(game)
	if not GroundCache.items_at(game).is_empty():
		tile_name.text+=" · Припасы"
	var action:=TileActions.primary(game)
	var has_npc: bool=Residents.can_talk_here(game)
	if has_npc:
		tile_name.text+=" · Житель"
	tile_btn.text={"inspect":"Осмотреть","enter":"Войти","exit":"На тракт","market":"Торговать",
		"well":"Набрать воду","survey":"Подняться на башню","talk":"Поговорить","inn":"Отдых в трактире","hall":"В общий зал"}[action]
	board.queue_redraw()

func interact_tile():
	if screen!="play" or board.moving:
		return
	match TileActions.primary(game):
		"enter","exit": change_map()
		"market": open_market()
		"talk": open_resident()
		"hall": open_hall()
		"well": run_command(func(): return TileActions.draw_water(game),"water")
		"inn": run_command(func(): return TileActions.rest_at_inn(game),"fire")
		"survey": feedback(TileActions.survey(game))
		_: feedback(TileActions.inspect(game))

func open_hall(notice: String = ""):
	if not CampSites.built(game,"hall"):
		play("На этой клетке нет общего зала.")
		return
	clear("hall")
	var head:=HFlowContainer.new()
	content.add_child(head)
	var heading:=words(head,Settlements.name_for(game),27,accent)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.custom_minimum_size.x=152
	button(head,"В поход",func(): play("Вы у общего зала."))
	journey_menu(head)
	var hall_scroll:=ScrollContainer.new()
	hall_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	hall_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(hall_scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hall_scroll.add_child(body)
	var rename_row:=HFlowContainer.new()
	body.add_child(rename_row)
	var name_input:=LineEdit.new()
	name_input.text=Settlements.name_for(game)
	name_input.max_length=28
	name_input.custom_minimum_size.x=168
	rename_row.add_child(name_input)
	button(rename_row,"Назвать лагерь",func(): open_hall(Settlements.rename(game,name_input.text)))
	var worker:=SettlementStaff.at_site(game)
	var role_text:="Смотрителя пока нет."
	if not worker.is_empty():
		var person:=Residents.by_id(worker.id)
		role_text="%s · %s %d/5 · смотритель" % [person.name,person.skill,person.level]
	words(body,role_text,17).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if CampSites.built(game,"housing"):
		var households:=Households.at_site(game)
		words(body,"Жильё · %d/%d" % [households.size(),Households.capacity(game)],16,accent)
		var residents:=HFlowContainer.new()
		body.add_child(residents)
		var settle:=button(residents,"Поселить спутника",func(): open_hall(Households.settle(game)))
		settle.disabled=households.size()>=Households.capacity(game) or Companions.current(game).is_empty()
		for home in households:
			var resident:=Residents.by_id(households[home].id)
			button(residents,"%s · %s" % [resident.name,resident.skill],func(): open_householder(home))
	var structures: PackedStringArray=[]
	for id in game.state.camp_sites[str(game.state.p)]:
		structures.append(CampSites.PROJECTS[id].name)
	words(body,"Постройки · "+" / ".join(structures),15,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for goal in Settlements.progress(game,str(game.state.p)):
		if not goal.done:
			words(body,"Дальше · "+str(goal.title),19,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			words(body,str(goal.hint),15).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			break
	var work_row:=HFlowContainer.new()
	body.add_child(work_row)
	var work:=SettlementWork.plan(game)
	var shift:=button(work_row,"Распределить работу · 1 ОХ",func(): open_hall(SettlementWork.run_shift(game)))
	shift.disabled=not work.error.is_empty()
	if shift.disabled:
		shift.tooltip_text=work.error
	button(work_row,"Открыть склад",open_inventory)
	if CampSites.built(game,"council"):
		var ration:=button(work_row,"Упаковать паёк · 1 ОХ",func(): open_hall(CityServices.pack_ration(game)))
		ration.tooltip_text=CityServices.ration_error(game)
		ration.disabled=not ration.tooltip_text.is_empty()
	words(body,"На складе ягод · %d" % int(GroundCache.items_at(game).get("berries",0)),15)
	var report:=SettlementWork.report(game)
	if not report.is_empty():
		words(body,"Последняя смена · "+report,15,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not work.error.is_empty():
		words(body,work.error,14,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if CampSites.built(game,"garden"):
		var reason:=Settlements.harvest_error(game)
		words(body,"Огород · урожай готов" if reason.is_empty() else "Огород · "+reason,15).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var harvest:=button(work_row,"Урожай на склад",func(): open_hall(Settlements.harvest(game,true)))
		harvest.tooltip_text=Settlements.harvest_error(game,true)
		harvest.disabled=not harvest.tooltip_text.is_empty()
	if CampSites.built(game,"stall"):
		var market:=HFlowContainer.new()
		body.add_child(market)
		for id in SettlementTrade.PRICES:
			var offer:=button(market,"%s · %d мон." % [Inventory.item(id).name,SettlementTrade.PRICES[id]],func(): open_hall(SettlementTrade.sell(game,id)))
			offer.tooltip_text=SettlementTrade.sale_error(game,id)
			offer.disabled=not offer.tooltip_text.is_empty()
		var caravan:=Caravans.current(game)
		if caravan.is_empty():
			var freight:=HFlowContainer.new()
			body.add_child(freight)
			for id in Caravans.GOODS:
				var send:=button(freight,"Караван · %s ×2" % Inventory.item(id).name,func(): open_hall(Caravans.send(game,id)))
				send.disabled=int(GroundCache.items_at(game).get(id,0))<Caravans.LOT or game.ap()<4
		else:
			words(body,Caravans.description(game),15,accent)
			if int(caravan.route[0])==int(game.state.p):
				var receipt:=button(body,"Получить плату за груз",func(): open_hall(Caravans.collect(game)))
				receipt.disabled=Caravans.position(game)!=int(caravan.route.back())
		if TownFounding.registered(game):
			words(body,"Город · ратуша и склад на 72 кг" if CampSites.built(game,"council") else "Посёлок основан",17,accent)
		else:
			var founding_error:=TownFounding.error_at_site(game)
			var found:=button(body,"Основать посёлок · 12 монет",func(): open_hall(TownFounding.found(game)))
			found.disabled=not founding_error.is_empty()
			if found.disabled:
				words(body,founding_error,14,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not notice.is_empty():
		words(body,notice,16,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func open_householder(home: String, notice: String = ""):
	var household:=Households.at_site(game)
	if not household.has(home):
		open_hall("Этого жителя сейчас здесь нет.")
		return
	var person:=Residents.by_id(household[home].id)
	clear("householder")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,str(person.name),27,accent)
	button(head,"К списку жителей",open_hall)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var page:=VBoxContainer.new()
	page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	var portrait:=ResidentPortrait.new(str(person.id))
	page.add_child(portrait)
	portrait.fit(false)
	words(page,"%s · %s · %s %d/5" % [person.role,person.personality,person.skill,person.level],17,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words(page,str(person.story) if notice.is_empty() else notice,17).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var controls:=HFlowContainer.new()
	page.add_child(controls)
	button(controls,"Попросить помощи",func(): open_householder(home,Households.request_aid(game,home)))
	var recall:=button(controls,"Позвать в поход",func(): open_hall(Households.recall(game,home)))
	recall.disabled=not Companions.current(game).is_empty()

func refresh_field_actions():
	build_field_actions()
	for tab in field_tabs.get_children():
		var count:=0
		for id in field_tiles:
			if FieldCards.category(id)==tab.get_index(): count+=1
		tab.visible=count>0
		tab.text=["Путник","Добыча","Стройка"][tab.get_index()]+"  "+str(count)

func show_field_actions():
	refresh_field_actions()
	select_field_tab(0)
	var viewport_size:=get_viewport_rect().size
	field_panel.popup_centered(Vector2i(minf(670,viewport_size.x-24),minf(310,viewport_size.y-24)))

func add_field_option(id: int, title: String, allowed: bool=true, hint: String=""):
	var tile:=button(field_grid,title,func():
		field_panel.hide()
		field_action(id))
	tile.custom_minimum_size=Vector2(0,66)
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tile.tooltip_text=hint
	FieldCards.decorate(tile,id,allowed)
	field_tiles[id]=tile

func select_field_tab(index:int):
	for tab in field_tabs.get_children():
		tab.set_pressed_no_signal(tab.get_index()==index)
	for id in field_tiles:
		var tile:Button=field_tiles[id]
		tile.visible=FieldCards.category(id)==index
		if tile.visible and not reduced_motion:
			tile.modulate.a=0.25
			tile.create_tween().tween_property(tile,"modulate:a",1.0,0.16)
	field_scroll.set_deferred("scroll_vertical",0)
	resize_field_panel.call_deferred()

func resize_field_panel():
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(field_panel) or not field_panel.visible: return
	var bounds:=get_viewport_rect().size
	var height:=clampf(field_grid.get_combined_minimum_size().y+126,270,440)
	var old_height:=field_panel.size.y
	field_panel.size.y=mini(int(height),int(bounds.y)-24)
	field_panel.position.y+=roundi((old_height-field_panel.size.y)*0.5)

func build_field_actions():
	for tile in field_grid.get_children():
		field_grid.remove_child(tile)
		tile.queue_free()
	field_tiles.clear()
	field_grid.columns=clampi(floori((get_viewport_rect().size.x-32)/155.0),1,3)
	var available: Dictionary=Availability.evaluate(game)
	add_field_option(0,"Осмотреть клетку")
	var companion:=Companions.current(game)
	if not companion.is_empty():
		if not game.inside(): add_field_option(16,"Помощь · "+str(companion.name))
		add_field_option(17,"Отпустить · "+str(companion.name))
	if Deliveries.at_destination(game):
		add_field_option(36,"Передать письмо")
	if not Deliveries.current(game).is_empty():
		add_field_option(37,"Отказаться от доставки")
	var worker:=SettlementStaff.at_site(game)
	if CampSites.built(game,"hall"):
		if not companion.is_empty() and worker.is_empty():
			add_field_option(40,"Оставить смотрителем · "+str(companion.name))
		elif not worker.is_empty():
			var worker_name: String=Residents.by_id(worker.id).name
			add_field_option(41,"Поручение · "+worker_name)
			add_field_option(42,"Вернуть в отряд · "+worker_name,companion.is_empty())
	if not GroundCache.items_at(game).is_empty():
		add_field_option(15,"Подобрать припасы")
	if Residents.can_talk_here(game):
		add_field_option(1,"Поговорить")
	add_field_option(2,"Передохнуть · 2 ОХ",Camp.breath_error(game).is_empty())
	var shelter:=CampSites.built(game,"shelter")
	add_field_option(3,"Привал до следующей фазы · +%d сил" % (37 if shelter else 30))
	add_field_option(4,"Выпить чистую воду · %d" % game.state.water,available.drink)
	if Inventory.count(game.state,"berries")>0:
		add_field_option(33,"Поесть ягод",Inventory.can_use(game.state,"berries"))
	if Inventory.count(game.state,"ration")>0:
		add_field_option(34,"Съесть паёк",Inventory.can_use(game.state,"ration"))
	if not game.inside() and Inventory.count(game.state,"torch")>0:
		add_field_option(35,"Зажечь факел",Inventory.can_use(game.state,"torch"))
	if Traps.at_site(game):
		add_field_option(39,"Проверить силок")
	elif not game.inside() and Inventory.count(game.state,"trap")>0:
		add_field_option(38,"Оставить силок",Traps.place_error(game).is_empty())
	if game.state.dirty>0:
		add_field_option(9,"Выпить сырую · риск болезни 35%",Survival.raw_water_error(game.state).is_empty())
	add_field_option(6,"Очистить на кострище · 1 ОХ" if CampSites.built(game,"hearth") else "Очистить воду · 1 полено",available.boil)
	if game.inside():
		if game.position()==TownLayout.INN:
			add_field_option(8,"Отдохнуть в трактире · 2 монеты",TileActions.inn_error(game).is_empty())
		return
	var water_label: String="Набрать сырую воду · 2 ОХ" if available.direct_water else "Искать воду · %d%%" % game.chance()
	add_field_option(5,water_label,available.forage)
	add_field_option(7,"Запасти дрова · 2 ОХ",available.gather)
	for index in GATHER_ITEMS.size():
		var id: String=GATHER_ITEMS[index]
		add_field_option(10+index,"Собрать · %s ×%d" % [str(Inventory.item(id).name),Scavenging.carryable(game,id)],game.can_gather_item(id))
	if CampSites.built(game,"garden"):
		add_field_option(18,"Собрать урожай · 1 ОХ",Settlements.harvest_error(game).is_empty())
	var project_labels:=["Разбить стоянку · 2 ветки, 1 камень","Кострище · 3 ветки, 3 камня","Навес · 4 ветки, 4 волокна, 1 верёвка","Верстак · 3 ветки, 1 камень, 1 верёвка","Склад · 4 ветки, 1 верёвка","Общий зал · 4 ветки, 4 камня, 2 верёвки","Огород · 2 ветки, 2 ягоды, 2 воды","Жилой дом · 4 ветки, 3 камня, 2 верёвки","Торговый навес · 3 ветки, 2 камня, 1 верёвка","Второй дом · 4 ветки, 3 камня, 2 верёвки","Ратуша · 4 ветки, 4 камня, 3 верёвки"]
	for i in CAMP_PROJECTS.size():
		var project: String=CAMP_PROJECTS[i]
		if (project=="site" and CampSites.at_site(game)) or CampSites.built(game,project):
			continue
		var reason:=CampSites.project_error(game,project)
		add_field_option(20+i,project_labels[i] if reason.is_empty() else project_labels[i]+"\n"+reason,reason.is_empty(),reason)

func field_action(id: int):
	if screen!="play" or board.moving:
		return
	match id:
		0: feedback(TileActions.inspect(game))
		1: open_resident()
		2: run_command(game.catch_breath,"fire")
		3: run_command(game.rest,"fire")
		4: run_command(game.drink,"water")
		5: run_command(func(): return game.forage(Availability.evaluate(game).direct_water),"water")
		6: run_command(game.boil,"fire")
		7: run_command(game.gather,"wood")
		8: run_command(func(): return TileActions.rest_at_inn(game),"fire")
		9: run_command(game.drink_raw,"water")
		15: show_pack()
		16: feedback(Companions.assist(game))
		17: feedback(Companions.dismiss(game))
		18: run_command(func(): return Settlements.harvest(game),"wood")
		40: feedback(SettlementStaff.assign(game))
		41: feedback(SettlementStaff.request_aid(game))
		42: feedback(SettlementStaff.recall(game))
		33: feedback(Inventory.use(game.state,"berries"))
		34: feedback(Inventory.use(game.state,"ration"))
		35:
			var result:=Inventory.use(game.state,"torch")
			game.reveal()
			feedback(result)
		36: feedback(Deliveries.complete(game))
		37: feedback(Deliveries.abandon(game))
		38: run_command(func(): return Traps.place(game),"wood")
		39: run_command(func(): return Traps.collect(game),"pack")
		_:
			if id>=10 and id<10+GATHER_ITEMS.size():
				run_command(func(): return game.gather_item(GATHER_ITEMS[id-10]),"wood")
			elif id>=20 and id<20+CAMP_PROJECTS.size():
				run_command(func(): return game.build_camp(CAMP_PROJECTS[id-20]),"wood")

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode==KEY_ESCAPE and route_target>=0:
		cancel_route()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode==KEY_ESCAPE and is_instance_valid(game_menu):
		game_menu.show_popup()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode==KEY_I and screen in ["play","inventory"]:
		if screen=="inventory":
			play("Поход продолжается.")
		elif not board.moving:
			show_pack()
		get_viewport().set_input_as_handled()
		return
	if screen!="play":
		return
	if event.physical_keycode in [KEY_SPACE,KEY_ENTER]:
		interact_tile()
		get_viewport().set_input_as_handled()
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
	if what==NOTIFICATION_APPLICATION_PAUSED and screen in ["play","inventory","crafting","market","resident","combat","hall","journal","householder"]:
		Storage.write(active_path(),game.state)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and screen in ["play","inventory","crafting","market","resident","combat","hall","journal","householder"]:
		Storage.write(active_path(),game.state)

func journey_menu(row):
	game_menu=menu_button(row,"Меню")
	var menu:=game_menu.get_popup()
	menu.add_item("Сохранить поход",0)
	menu.add_item("Загрузить поход…",1)
	menu.add_item("Настройки…",2)
	menu.add_item("Журнал похода",4)
	menu.add_separator()
	menu.add_item("Записать контрольную точку",5)
	menu.add_item("Загрузить контрольную точку…",6)
	menu.add_separator()
	menu.add_item("Сохранить и выйти в главное меню",3)
	var options:=PopupMenu.new()
	game_menu.add_child(options)
	configure_settings(options)
	menu.about_to_popup.connect(func():
		menu.set_item_disabled(menu.get_item_index(1),Storage.restore(active_path()).is_empty())
		menu.set_item_disabled(menu.get_item_index(6),Storage.restore(checkpoint_path()).is_empty()))
	menu.id_pressed.connect(func(id: int):
		fx.cue("tap")
		match id:
			0: show_journey_notice("Поход сохранён." if Storage.write(active_path(),game.state) else "Ошибка записи.")
			1: request_load(active_path())
			2: options.popup_centered.call_deferred()
			4: open_journey_log()
			5: show_journey_notice("Контрольная точка записана." if Storage.write(checkpoint_path(),game.state) else "Не удалось записать контрольную точку.")
			6: request_load(checkpoint_path())
			3:
				if Storage.write(active_path(),game.state):
					title_screen()
				else:
					show_journey_notice("Не удалось сохранить поход.")
	)

func show_journey_notice(notice: String):
	match screen:
		"combat": open_combat(notice)
		"inventory": open_inventory(notice)
		"hall": open_hall(notice)
		"journal": open_journey_log(notice)
		_: feedback(notice)

func open_journey_log(notice: String = ""):
	clear("journal")
	var head:=HFlowContainer.new()
	content.add_child(head)
	words(head,"Первый поход",28,accent)
	if game.combat_active():
		button(head,"К схватке",open_combat)
	else:
		button(head,"В поход",func(): play("Поход продолжается."))
	journey_menu(head)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var page:=VBoxContainer.new()
	page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",10)
	scroll.add_child(page)
	var intro:=words(page,"На перевале мало одному знать дорогу. Познакомьтесь с людьми, свяжите два города письмом и найдите место, куда сможете возвращаться.",17)
	intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for entry in JourneyLog.milestones(game):
		var card:=PanelContainer.new()
		card.add_theme_stylebox_override("panel",skin(Color("#111f2a")))
		page.add_child(card)
		var line:=VBoxContainer.new()
		card.add_child(line)
		words(line,("Готово · " if entry.done else "")+str(entry.title),18,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if not entry.done:
			words(line,str(entry.hint),14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var reward:=button(page,"Получить награду · 8 монет",func(): open_journey_log(JourneyLog.claim(game)))
	reward.tooltip_text=JourneyLog.claim_error(game)
	reward.disabled=not reward.tooltip_text.is_empty()
	if not notice.is_empty():
		words(page,notice,16,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var camp_cell:=Settlements.tracked_site(game)
	if not camp_cell.is_empty():
		var camp_name: String=game.state.get("settlement_names",{}).get(camp_cell,"Стоянка")
		words(page,"Развитие · "+camp_name,21,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		for goal in Settlements.progress(game,camp_cell):
			words(page,("Готово · " if goal.done else "Дальше · ")+str(goal.title),16).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			if not goal.done:
				words(page,str(goal.hint),14,accent).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				break
	var history: Array=game.state.get("chronicle",[])
	if not history.is_empty():
		words(page,"Последние записи",21,accent)
	for index in range(history.size()-1,-1,-1):
		var entry: Dictionary=history[index]
		var day:=1+floori(int(entry.time)/128.0)
		words(page,"День %d · %s" % [day,entry.text],15).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART


func load_journey():
	load_file(save_path)

func active_path() -> String:
	return save_path+".duo" if game.state.has("hotseat") else save_path

func checkpoint_path() -> String:
	return active_path()+".checkpoint"

func request_load(path: String):
	pending_load_path=path
	confirm_load.dialog_text="Заменить текущий поход контрольной точкой?" if path==checkpoint_path() else "Заменить текущий поход сохранённым?"
	confirm_load.popup_centered()

func load_file(path: String):
	var saved:=Storage.restore(path)
	if saved.is_empty():
		if screen!="title":
			show_journey_notice("Не удалось загрузить поход.")
		return
	game.state=saved
	play("Контрольная точка восстановлена." if path==checkpoint_path() else "Поход восстановлен.")

func settings(row):
	configure_settings(menu_button(row,"Настройки").get_popup())

func configure_settings(menu: PopupMenu):
	CommandTheme.popup(menu)
	menu.add_check_item("Звуки игры",0)
	menu.add_check_item("Плавные анимации",1)
	menu.add_check_item("Фоновый ветер",3)
	menu.add_check_item("Музыка",4)
	if can_fullscreen():
		menu.add_check_item("Полный экран",2)
	menu.about_to_popup.connect(func():
		menu.set_item_checked(0,not fx.muted)
		menu.set_item_checked(1,not reduced_motion)
		menu.set_item_checked(menu.get_item_index(3),fx.wind_enabled)
		menu.set_item_checked(menu.get_item_index(4),score.enabled)
		if can_fullscreen():
			menu.set_item_checked(menu.get_item_index(2),get_window().mode==Window.MODE_FULLSCREEN))
	menu.id_pressed.connect(func(id: int):
		match id:
			0:
				fx.toggle()
				score.sync(screen,fx.muted)
			1: toggle_motion()
			2: toggle_fullscreen()
			3: fx.toggle_wind()
			4: score.toggle_score()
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
	bar.add_theme_stylebox_override("background",skin(Color("#101829")))
	bar.add_theme_stylebox_override("fill",skin(tint.darkened(.37)))
	var label:=words(bar,"",15)
	label.add_theme_constant_override("outline_size",3)
	label.add_theme_color_override("font_outline_color",Color("#111c29"))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return bar

func run_command(action: Callable, sound: String):
	var before: Array=[game.state.time,game.state.wood,game.state.water,game.state.local]
	feedback(action.call())
	if before!=[game.state.time,game.state.wood,game.state.water,game.state.local]:
		fx.cue(sound)

func change_map():
	var was_inside:=game.inside()
	var result:=game.passage()
	if was_inside==game.inside():
		feedback(result)
		return
	fx.cue("step")
	play(result)

func move_to(p:int):
	if route_walking:
		cancel_route()
		return
	if board.moving: return
	if p==game.position():
		cancel_route()
		interact_tile()
		return
	if game.inside() and not p in Journey.neighbours(game.position(),game.dimensions()):
		var route:=TownNavigation.route(game,p)
		if route.is_empty():
			cancel_route()
			feedback("Маршрут можно проложить только по открытым улицам.")
		elif route_target==p:
			walk_route(route)
		else:
			route_target=p
			board.route_preview=route
			feedback("Маршрут · %d сил. Нажмите на цель ещё раз. Esc или правая кнопка — отмена." % route.size())
		return
	cancel_route()
	step_once(p)

func step_once(p: int) -> bool:
	var old:int=game.position()
	feedback(game.walk(p))
	if old!=game.position() and screen=="play":
		board.travel(old)
		fx.cue("step")
		return true
	return false

func cancel_route():
	route_target=-1
	route_ticket+=1
	route_walking=false
	if is_instance_valid(board):
		board.route_preview.clear()
		board.queue_redraw()

func walk_route(route: Array[int]):
	route_walking=true
	var ticket:=route_ticket
	var active_board=board
	for index in route.size():
		if ticket!=route_ticket or screen!="play" or board!=active_board or not game.inside():
			return
		active_board.route_preview=route.slice(index+1)
		if not step_once(route[index]):
			break
		while is_instance_valid(active_board) and active_board.moving and ticket==route_ticket:
			await get_tree().process_frame
	if ticket==route_ticket:
		cancel_route()
