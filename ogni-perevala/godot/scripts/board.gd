extends Control

signal cell_chosen(cell: int)
const ATLAS = preload("res://assets/atlas.png")
const Journey = preload("res://scripts/journey.gd")
const GROUND := ["#677449","#718051","#778753","#66774e","#36596a","#566648","#938365"]
const TownLayout = preload("res://scripts/town_layout.gd")
var game
var radius := 25.0
var hovered := -1
var idle_clock := 0.0
var redraw_clock := 0.0
var town_roads: Dictionary={}

func _ready():
	for route in TownLayout.ROUTES:
		for cell in route:
			town_roads[cell]=true
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	mouse_exited.connect(clear_hover)
	set_process(true)

func clear_hover():
	hovered=-1
	tooltip_text=""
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

func camera_anchor(cell: int) -> Vector2:
	var target:=plane(cell)
	if not game.inside():
		return target
	var spacing:=sqrt(3.0)*radius
	var bounds:=Rect2(Vector2(-spacing*0.5,-radius),
		Vector2((game.dimensions().x+0.5)*spacing,(1.5*(game.dimensions().y-1)+2)*radius))
	var margin:=Vector2.ONE*10
	var half_view:=size*0.5-margin
	for axis in 2:
		if half_view[axis]*2>=bounds.size[axis]:
			target[axis]=bounds.get_center()[axis]
		else:
			target[axis]=clampf(target[axis],bounds.position[axis]+half_view[axis],bounds.end[axis]-half_view[axis])
	return target

func center(p: int) -> Vector2:
	return size*0.5+shift+plane(p)-camera_anchor(game.position())

func outline(at: Vector2, scale_factor: float) -> PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in 6:
		pts.append(at+Vector2.from_angle(PI*i/3-PI/2)*radius*scale_factor)
	return pts

func sprite(i: int, pos: Vector2, scale_factor: float = 1.0):
	var extent:=Vector2(1.58,1.78)*radius*scale_factor
	draw_texture_rect_region(ATLAS,Rect2(pos-extent*Vector2(0.5,0.65),extent),Rect2((i%8)*32,floori(i/8.0)*36,32,36))

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#172824"))
	if not game or game.state.is_empty():
		return
	var town: bool=game.inside()
	radius=clampf((size.y-20.0)/17.0,17,28) if town else clampf(minf(size.x/23,size.y/10),18,33)
	var dims: Vector2i=game.dimensions()
	var adjacent: Array=Journey.neighbours(game.position(),dims)
	var titles: Dictionary={}
	var camps: Dictionary=game.state.get("camp_sites",{})
	if town:
		for cell in TownLayout.SITES:
			titles[cell]=TownLayout.SITES[cell].name
	else:
		for city in game.world().cities:
			titles[int(city.p)]=str(city.name)
	var area:=Rect2(Vector2.ZERO,size).grow(radius*2)
	var origin:=size*0.5+shift-camera_anchor(game.position())
	var drawn: Array[int]=[]
	for p in dims.x*dims.y:
		var at:=origin+plane(p)
		if not area.has_point(at):
			continue
		var discovered: bool=town or game.state.seen.has(str(p))
		var color:=Color("#283a34")
		if town:
			var palette: Array=TownLayout.PAVING if town_roads.has(p) else TownLayout.GRASS
			color=palette[posmod(p*31+floori(p/7.0),palette.size())]
		elif discovered:
			color=Color(GROUND[int(game.world().land[p])])
		draw_colored_polygon(outline(at,0.986 if town else 0.978),color)
		if discovered:
			drawn.append(p)
	if town:
		draw_town_routes()
	for p in drawn:
		var at:=origin+plane(p)
		if p in adjacent:
			var edge:=outline(at,0.91)
			edge.append(edge[0])
			draw_polyline(edge,Color("#f5d99e") if p==hovered else Color("#cac09290"),2.1 if p==hovered else 1.3,true)
		var tile:=int(TownLayout.DECOR.get(p,0)) if town else int(game.world().tile[p])
		if titles.has(p):
			tile=int(TownLayout.SITES[p].tile) if town else 14
		if tile>0:
			sprite(tile,at,1.16 if town and titles.has(p) else 1.0)
		if not town and camps.has(str(p)):
			draw_camp_marker(at)
	var hero:=center(game.position())+hero_walk_delta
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
	draw_landmark_labels(titles,drawn,hero)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#937949"),false,2)

func draw_town_routes():
	for route in TownLayout.ROUTES:
		var points:=PackedVector2Array()
		for p in route:
			points.append(center(p))
		draw_polyline(points,Color("#343429"),radius*0.57,true)
		draw_polyline(points,Color("#9a7955"),radius*0.42,true)
		for point in points:
			draw_circle(point,radius*0.19,Color("#9a7955"),true,-1,true)

func draw_landmark_labels(titles: Dictionary, drawn: Array[int], hero: Vector2):
	var canvas:=Rect2(Vector2(5,5),size-Vector2(10,10))
	var font:=get_theme_default_font()
	var font_size:=15
	var label_height:=ceilf(font.get_height(font_size))+4.0
	var occupied: Array[Rect2]=[Rect2(hero-Vector2(radius*0.7,radius*1.1),Vector2(radius*1.4,radius*1.65))]
	for p in titles:
		if not drawn.has(p) or not canvas.grow(radius*0.5).has_point(center(p)):
			continue
		var label: String=titles[p]
		var at:=center(p)
		var width:=ceilf(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+12
		if width>canvas.size.x:
			continue
		var x:=clampf(at.x-width*0.5,canvas.position.x,canvas.end.x-width)
		for y in [at.y+radius*0.50,at.y-radius*1.90,at.y+radius*1.12]:
			var plate:=Rect2(Vector2(x,y),Vector2(width,label_height))
			if not canvas.encloses(plate):
				continue
			var overlap:=false
			for rect in occupied:
				if rect.grow(2).intersects(plate):
					overlap=true
					break
			if overlap:
				continue
			draw_rect(plate,Color("#211b17f5"))
			draw_rect(plate,Color("#a78856"),false,1)
			draw_string(font,plate.position+Vector2(6,2+font.get_ascent(font_size)),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("#ffe6a2"))
			occupied.append(plate)
			break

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
			tooltip_text=str(TownLayout.SITES.get(hovered,{}).get("name","")) if game.inside() else ""
			queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var chosen:=hit_cell(event.position)
		if chosen>=0:
			cell_chosen.emit(chosen)
			accept_event()
			return

func hit_cell(point: Vector2) -> int:
	if not game or not Rect2(Vector2.ZERO,size).has_point(point):
		return -1
	var dims:Vector2i=game.dimensions()
	for p in dims.x*dims.y:
		var at:=center(p)
		if at.distance_squared_to(point)<=radius*radius and Geometry2D.is_point_in_polygon(point,outline(at,1)):
			return p
	return -1

var shift:=Vector2.ZERO
var hero_walk_delta:=Vector2.ZERO
var lift:=0.0
var moving:=false
var reduced_motion:=false
var travel_tween: Tween

func set_motion_reduced(value: bool):
	reduced_motion=value
	if value and is_instance_valid(travel_tween):
		travel_tween.kill()
		shift=Vector2.ZERO
		hero_walk_delta=Vector2.ZERO
		lift=0.0
		moving=false
	queue_redraw()

func travel(old:int):
	if reduced_motion:
		shift=Vector2.ZERO
		hero_walk_delta=Vector2.ZERO
		lift=0.0
		moving=false
		queue_redraw()
		return
	moving=true
	var current: int=game.position()
	var camera_offset:=camera_anchor(current)-camera_anchor(old)
	var walk_offset:=plane(old)-plane(current)
	var frame:=func(t:float):
		var remaining:=1.0-smoothstep(0.0,1.0,t)
		shift=camera_offset*remaining
		hero_walk_delta=walk_offset*remaining
		lift=sin(t*PI)*radius*0.34
		queue_redraw()
	frame.call(0.0)
	travel_tween=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	travel_tween.tween_method(frame,0.0,1.0,0.32)
	travel_tween.tween_callback(func(): moving=false)
