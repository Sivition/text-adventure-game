extends Control

const Journey = preload("res://scripts/journey.gd")
const Storage = preload("res://scripts/storage.gd")
const Board = preload("res://scripts/board.gd")
const Skyline = preload("res://scripts/skyline.gd")
const SAVE := "user://journey-v1.json"
var game=Journey.new()
var content: VBoxContainer
var board
var status: Label
var message: Label
var caption: Label
var water_btn: Button
var city_btn: Button
var screen := ""
var hero_name: LineEdit
var origins: OptionButton
var biography: Label
var accent:=Color("#e4c28a")

func _ready():
	var sky=Skyline.new()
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
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.set_border_width_all(1)
	style.border_color=Color("#897a54")
	style.set_corner_radius_all(4)
	style.content_margin_left=12
	style.content_margin_right=12
	return style

func button(parent: Control, title: String, action: Callable) -> Button:
	var btn:=Button.new()
	btn.text=title
	btn.custom_minimum_size=Vector2(0,44)
	btn.add_theme_stylebox_override("normal",skin(Color("#253a33")))
	btn.add_theme_stylebox_override("hover",skin(Color("#405447")))
	btn.add_theme_stylebox_override("pressed",skin(Color("#584c34")))
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func spacer(parent: Control):
	var c:=Control.new()
	c.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(c)

func title_screen():
	clear("title")
	spacer(content)
	words(content,"Х Р О Н И К И   П О Г Р А Н И Ч Ь Я",16,accent)
	words(content,"Огни Перевала",56)
	words(content,"Первый поход",23,accent)
	var row:=HBoxContainer.new()
	content.add_child(row)
	button(row,"Новая игра",choose_hero)
	var saved:=Storage.restore(SAVE)
	var resume:=button(row,"Продолжить",func(): game.state=Storage.restore(SAVE); play("Поход восстановлен."))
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
	var head:=HBoxContainer.new()
	content.add_child(head)
	caption=words(head,"",22,accent)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(head,"Сохранить",func(): feedback("Поход сохранён." if Storage.write(SAVE,game.state) else "Ошибка записи."))
	button(head,"В меню",func():
		if Storage.write(SAVE,game.state): title_screen()
		else: feedback("Не удалось сохранить поход."))
	status=words(content,"",17)
	board=Board.new()
	board.game=game
	board.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(board)
	board.cell_chosen.connect(func(p): feedback(game.walk(p)))
	message=words(content,info,16,accent)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var actions:=HFlowContainer.new()
	content.add_child(actions)
	city_btn=button(actions,"",func(): feedback(game.passage()))
	water_btn=button(actions,"",func(): feedback(game.forage(game.shore() and game.city_name().is_empty())))
	button(actions,"Кипятить",func(): feedback(game.boil()))
	button(actions,"Пить",func(): feedback(game.drink()))
	button(actions,"Привал",func(): feedback(game.rest()))
	refresh()

func feedback(info: String):
	message.text=info
	refresh()

func refresh():
	var s: Dictionary=game.state
	caption.text=("%s · %s" % [s.name,game.city_name() if game.inside() else "Перевал"])
	status.text="День %d · %s     ОХ %s     Силы %d     Жажда %d     Вода %d / сырая %d     Дрова %d" % [1+floori(s.time/128.0),Journey.PHASES[floori(s.time/32.0)%4],game.ap()/4.0,s.stamina,s.thirst,s.water,s.dirty,s.wood]
	city_btn.text="Выйти из города" if game.inside() else "Войти в город"
	city_btn.disabled=game.city_name().is_empty()
	var direct:bool=game.shore() and game.city_name().is_empty()
	water_btn.text="Набрать воду · 2 ОХ" if direct else "Искать воду · %d%%" % game.chance()
	water_btn.disabled=game.inside() or game.ap()<8 or s.dirty>=6 or (not direct and s.stamina<6)
	board.queue_redraw()

func _unhandled_key_input(event):
	if screen!="play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	var index = {KEY_Q:0,KEY_E:1,KEY_A:2,KEY_D:3,KEY_Z:4,KEY_X:5,KEY_C:5,KEY_LEFT:2,KEY_RIGHT:3}.get(event.physical_keycode,-1)
	var dims:Vector2i=game.dimensions()
	var p:int=game.position()
	var parity:=floori(float(p)/dims.x)&1
	if event.physical_keycode in [KEY_W,KEY_UP]: index=1-parity
	if event.physical_keycode in [KEY_S,KEY_DOWN]: index=5-parity
	if index>=0:
		feedback(game.walk(Journey.neighbours(p,dims)[index]))
		get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and screen=="play":
		Storage.write(SAVE,game.state)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and screen=="play":
		Storage.write(SAVE,game.state)
