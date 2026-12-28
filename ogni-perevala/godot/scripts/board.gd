extends Control

signal cell_chosen(cell: int)
const ATLAS = preload("res://assets/atlas.png")
const Journey = preload("res://scripts/journey.gd")
const GROUND := ["#677449","#718051","#778753","#66774e","#36596a","#566648","#938365"]
const BUILDINGS := {41:[15,"Постоялый двор"],45:[17,"Мельница"],86:[16,"Дозорная башня"]}
var game
var radius := 25.0
var hovered := -1
var idle_clock := 0.0
var redraw_clock := 0.0

func _ready():
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	mouse_exited.connect(clear_hover)
	set_process(true)

func clear_hover():
	hovered=-1
	queue_redraw()

func _process(delta: float):
	if not is_visible_in_tree():
		return
	if reduced_motion and not moving:
		return
	idle_clock+=delta
	redraw_clock+=delta
	if redraw_clock>=1.0/30.0:
		redraw_clock=0.0
		queue_redraw()

func plane(p: int) -> Vector2:
	var w: int=game.dimensions().x
	var y:=floori(float(p)/w)
	return Vector2((p%w+0.5*(y&1))*sqrt(3.0)*radius,y*1.5*radius)

func center(p: int) -> Vector2:
	return size*0.5+shift+plane(p)-plane(game.position())

func outline(at: Vector2, scale_factor: float) -> PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in 6:
		pts.append(at+Vector2.from_angle(PI*i/3-PI/2)*radius*scale_factor)
	return pts

func sprite(i: int, pos: Vector2):
	var extent:=Vector2(1.58,1.78)*radius
	draw_texture_rect_region(ATLAS,Rect2(pos-extent*Vector2(0.5,0.65),extent),Rect2((i%8)*32,floori(i/8.0)*36,32,36))

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#172824"))
	if not game or game.state.is_empty():
		return
	var town: bool=game.inside()
	radius=clampf(minf(size.x/23,size.y/10),18,33)
	var dims: Vector2i=game.dimensions()
	var adjacent: Array=Journey.neighbours(game.position(),dims)
	var titles: Dictionary={}
	var camps: Dictionary=game.state.get("camp_sites",{})
	for c in game.world().cities:
		titles[int(c.p)]=str(c.name)
	var area:=Rect2(Vector2.ZERO,size).grow(radius*2)
	for p in dims.x*dims.y:
		var at:=center(p)
		if not area.has_point(at):
			continue
		var discovered: bool=town or game.state.seen.has(str(p))
		var land:=6 if town else int(game.world().land[p])
		var col:=Color(GROUND[land]) if discovered else Color("#283a34")
		if town and p%13 not in [4,6,8] and floori(p/13.0) not in [1,4,7,9]:
			col=Color("#637448")
		draw_colored_polygon(outline(at,0.978),col)
		if not discovered:
			continue
		var tile:=0 if town else int(game.world().tile[p])
		if town and BUILDINGS.has(p):
			tile=BUILDINGS[p][0]
		elif not town and titles.has(p):
			tile=14
		if tile>0:
			sprite(tile,at)
		if not town and camps.has(str(p)):
			draw_camp_marker(at)
		if p in adjacent:
			var edge:=outline(at,0.91)
			edge.append(edge[0])
			if p==hovered:
				draw_polyline(edge,Color("#f5d99e"),2.1,true)
			else:
				draw_polyline(edge,Color("#cac09290"),1.3,true)
		if (town and BUILDINGS.has(p)) or (not town and titles.has(p)):
			var label:String=BUILDINGS[p][1] if town else titles[p]
			var font:=ThemeDB.fallback_font
			var x:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			var pt:=at+Vector2(-x/2,radius*0.93)
			draw_rect(Rect2(pt-Vector2(3,14),Vector2(x+6,18)),Color("#192622e0"))
			draw_string(font,pt,label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#ffe6a2"))
	var hero:=size*0.5
	draw_circle(hero+Vector2(0,radius*0.35),radius*0.43,Color("#10171299"))
	if not reduced_motion:
		var pulse:=0.5+0.5*sin(idle_clock*2.0)
		draw_circle(hero,radius*(0.6+0.04*pulse),Color(0.91,0.79,0.48,0.09+0.05*pulse))
		draw_arc(hero,radius*(0.68+0.045*pulse),0.0,TAU,28,Color(0.94,0.82,0.56,0.2+0.12*pulse),1.4,true)
	hero.y-=lift
	draw_circle(hero,radius*0.55,Color("#e9c97b99"))
	sprite(23,hero)
	if hovered>=0 and adjacent.has(hovered):
		draw_circle(center(hovered),radius*0.1,Color("#fff0c8"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#937949"),false,2)

func draw_camp_marker(at: Vector2):
	var badge:=at+Vector2(radius*0.49,-radius*0.49)
	draw_circle(badge,8,Color("#241b14"),true,-1,true)
	draw_arc(badge,8,0,TAU,20,Color("#dbab67"),1.0,true)
	var tent:=PackedVector2Array([badge+Vector2(-5,3),badge+Vector2(0,-4),badge+Vector2(5,3)])
	draw_colored_polygon(tent,Color("#f0c879"))
	draw_line(badge+Vector2(0,-1),badge+Vector2(0,3),Color("#76532e"),1.5,true)

func _gui_input(event):
	if event is InputEventMouseMotion:
		var next_hover:=hit_cell(event.position)
		if next_hover!=hovered:
			hovered=next_hover
			queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var chosen:=hit_cell(event.position)
		if chosen>=0:
			cell_chosen.emit(chosen)
			accept_event()
			return

func hit_cell(point: Vector2) -> int:
	if not game:
		return -1
	var dims:Vector2i=game.dimensions()
	for p in dims.x*dims.y:
		var at:=center(p)
		if at.distance_squared_to(point)<=radius*radius and Geometry2D.is_point_in_polygon(point,outline(at,1)):
			return p
	return -1

var shift:=Vector2.ZERO
var lift:=0.0
var moving:=false
var reduced_motion:=false
var travel_tween: Tween

func set_motion_reduced(value: bool):
	reduced_motion=value
	if value and is_instance_valid(travel_tween):
		travel_tween.kill()
		shift=Vector2.ZERO
		lift=0.0
		moving=false
	queue_redraw()

func travel(old:int):
	if reduced_motion:
		shift=Vector2.ZERO
		lift=0.0
		moving=false
		queue_redraw()
		return
	moving=true
	var offset:=plane(game.position())-plane(old)
	var frame:=func(t:float):
		shift=offset*(1.0-smoothstep(0.0,1.0,t))
		lift=sin(t*PI)*radius*0.34
		queue_redraw()
	frame.call(0.0)
	travel_tween=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	travel_tween.tween_method(frame,0.0,1.0,0.32)
	travel_tween.tween_callback(func(): moving=false)
