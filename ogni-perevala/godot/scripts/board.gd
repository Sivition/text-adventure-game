extends Control

signal cell_chosen(cell: int)
signal route_cancelled
const PASS=preload("res://assets/title-pass.jpg")
const ATLAS = preload("res://assets/atlas.png")
const Journey = preload("res://scripts/journey.gd")
const GROUND := ["#75854f","#809556","#8c9955","#58754e","#316776","#586950","#a48a61"]
const Exploration = preload("res://scripts/services/exploration.gd")
const TownLayout = preload("res://scripts/town_layout.gd")
const Residents = preload("res://scripts/services/residents.gd")
const Weather = preload("res://scripts/services/weather.gd")
const Lighting = preload("res://scripts/services/lighting.gd")
const Caravans = preload("res://scripts/services/caravans.gd")
var game
var radius := 25.0
var hovered := -1
var route_preview: Array[int]=[]

func _ready():
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	mouse_exited.connect(clear_hover)

func clear_hover():
	hovered=-1
	tooltip_text=""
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

func sprite(i: int, pos: Vector2, scale_factor: float = 1.0, tint: Color = Color.WHITE):
	var extent:=Vector2(1.58,1.78)*radius*scale_factor
	draw_texture_rect_region(ATLAS,Rect2(pos-extent*Vector2(0.5,0.65),extent),Rect2((i%8)*32,floori(i/8.0)*36,32,36),tint)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#172824"))
	if not game or game.state.is_empty() or size.x<=10 or size.y<=10:
		return
	var art_size:=PASS.get_size()
	var extent:=art_size*maxf(size.x/art_size.x,size.y/art_size.y)
	draw_texture_rect(PASS,Rect2((size-extent)*0.5,extent),false,Color("#8195ac"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0c1b31a6"))
	var town: bool=game.inside()
	var player_town:=town and TownLayout.owned(game)
	var decor:=TownLayout.OWN_DECOR if player_town else TownLayout.DECOR
	radius=clampf((size.y-20.0)/17.0,17,28) if town else clampf(minf(size.x/23,size.y/10),18,33)
	var dims: Vector2i=game.dimensions()
	var adjacent: Array=Journey.neighbours(game.position(),dims)
	var titles: Dictionary={}
	var camps: Dictionary=game.state.get("camp_sites",{})
	var caravan_cell:=Caravans.position(game) if not town else -1
	var settlement_names: Dictionary=game.state.get("settlement_names",{})
	var charters: Dictionary=game.state.get("charters",{})
	var caches: Dictionary=game.state.get("caches",{})
	var visible:=Exploration.visible(game)
	var weather: String=Weather.current(game.state)
	var torch_lit:=not town and Lighting.active(game.state)
	var memory:=Exploration.memory(game)
	var resident_cell:=TownLayout.resident_cell(game) if town and not TownLayout.owned(game) and not Residents.is_away(game) else -1
	var sites:=TownLayout.sites(game)
	if town:
		for cell in sites:
			titles[cell]=sites[cell].name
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
		var clear_tile:=visible.has(p)
		var discovered:=clear_tile or memory.has(str(p))
		var road:=town and TownLayout.is_road(p,player_town)
		var color:=Color("#1c2b2c") if p%3==0 else Color("#202f30")
		if town and discovered:
			var palette: Array=TownLayout.PAVING if road else TownLayout.GRASS
			color=palette[posmod(p*31+floori(p/7.0),palette.size())]
		elif discovered:
			color=Color(GROUND[int(game.world().land[p])])
			if weather==Weather.RAIN:
				color=color.lerp(Color("#33526a"),0.13)
			elif weather==Weather.FOG:
				color=color.lerp(Color("#a5bac0"),0.17)
			if torch_lit and clear_tile:
				var light:=maxf(0.0,1.0-at.distance_to(origin+plane(game.position()))/(radius*4.5))
				color=color.lerp(Color("#d39753"),light*0.25)
		if discovered and not clear_tile:
			color=color.lerp(Color("#19292e"),0.62)
		if not discovered:
			continue
		var face:=outline(at,0.987)
		var sun:=color.lightened(0.13)
		var shade:=color.darkened(0.16)
		draw_polygon(face,PackedColorArray([sun,color,shade,shade,color,sun]))
		if clear_tile:
			draw_ground_detail(at,p,color,town,road)
		if discovered:
			drawn.append(p)
	if town:
		draw_town_routes(visible,memory,player_town)
		if not route_preview.is_empty():
			var points:=PackedVector2Array([center(game.position())+hero_walk_delta])
			for cell in route_preview:
				points.append(center(cell))
			draw_polyline(points,Color("#4c3921"),5.0,true)
			draw_polyline(points,Color("#ffce78"),2.4,true)
			draw_circle(points[-1],radius*0.19,Color("#ffe6a2"),true,-1,true)
	for p in drawn:
		var at:=origin+plane(p)
		if p in adjacent:
			var edge:=outline(at,0.91)
			edge.append(edge[0])
			draw_polyline(edge,Color("#f5d99e") if p==hovered else Color("#cac09290"),2.1 if p==hovered else 1.3,true)
		var tile:=int(decor.get(p,0)) if town else int(game.world().tile[p])
		if titles.has(p):
			tile=int(sites[p].tile) if town else 14
		if not town and camps.get(str(p),{}).has("hall"):
			tile=14 if charters.has(str(p)) else 37
			titles[p]=settlement_names.get(str(p),"Свой лагерь")
		if tile>0:
			var tint:=Color.WHITE if visible.has(p) else Color("#65747a")
			var scale_factor:=1.16 if town and titles.has(p) else 1.0
			if tile in [8,9]:
				scale_factor=0.82+(p%5)*0.055
				tint*=Color("#ffe6aa") if p%4==0 else Color("#c9faff")
				if p%3==0:
					sprite(tile,at+Vector2(-0.4,-0.23)*radius,0.64,tint.darkened(0.18))
			draw_set_transform(at+Vector2(0.08,0.32)*radius,0,Vector2(1,0.4))
			draw_circle(Vector2.ZERO,radius*0.68,Color("#101b2880"),true,-1,true)
			draw_set_transform(Vector2.ZERO)
			sprite(tile,at,scale_factor,tint)
		if not town and visible.has(p) and camps.has(str(p)):
			draw_camp_marker(at)
		if p==caravan_cell and visible.has(p):
			draw_circle(at+Vector2(radius*0.45,-radius*0.48),5,Color("#dfac60"),true,-1,true)
		var cache_key:="%d/%d" % [int(game.state.p),p] if town else "%d/-1" % p
		if visible.has(p) and caches.has(cache_key):
			var badge:=at+Vector2(-radius*0.52,radius*0.35)
			draw_rect(Rect2(badge-Vector2(4,3),Vector2(8,6)),Color("#c39058"))
			draw_line(badge-Vector2(4,1),badge+Vector2(4,-1),Color("#684725"),1.0)
	if town and visible.has(resident_cell):
		draw_resident(center(resident_cell),resident_cell==game.position())
	if player_town and visible.has(TownLayout.OWN_HOUSING) and not game.state.get("households",{}).get(str(game.state.p),{}).is_empty():
		draw_resident(center(TownLayout.OWN_HOUSING)+Vector2(-radius*0.52,0),TownLayout.OWN_HOUSING==game.position())
	if game.state.has("hotseat"):
		var other: Dictionary=game.state.hotseat.other
		var same_map: bool=other.local<0 if not town else other.local>=0 and other.p==game.state.p and not player_town and not other.get("charters",{}).has(str(other.p))
		var cell:=int(other.local if town else other.p)
		if same_map and visible.has(cell):
			var at:=center(cell)
			if cell==game.position(): at.x-=radius*0.56
			sprite(23,at,0.82,Color("#88dbff"))
	var hero:=center(game.position())+hero_walk_delta
	draw_circle(hero+Vector2(0,radius*0.35),radius*0.43,Color("#10171299"))
	draw_arc(hero+Vector2(0,radius*0.30),radius*0.43,0,TAU,32,Color("#e9c97bcc"),1.4,true)
	hero.y-=lift
	draw_set_transform(hero,lean,Vector2(facing,1))
	sprite(23,Vector2.ZERO,1.06)
	draw_set_transform(Vector2.ZERO)
	if hovered>=0 and adjacent.has(hovered):
		draw_circle(center(hovered),radius*0.1,Color("#fff0c8"))
	var label_cells: Array[int]=[]
	for p in drawn:
		if visible.has(p):
			label_cells.append(p)
	draw_landmark_labels(titles,label_cells,hero)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#b28a50"),false,2)
	draw_rect(Rect2(Vector2.ZERO,size).grow(-4),Color("#deb26a88"),false,1)
	for corner in [Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]:
		var x:=Vector2.RIGHT if corner.x==0 else Vector2.LEFT
		var y:=Vector2.DOWN if corner.y==0 else Vector2.UP
		var cap:=PackedVector2Array([corner,corner+x*31,corner+x*12+y*9,corner+(x+y)*14,corner+y*12+x*9,corner+y*31])
		draw_colored_polygon(cap,Color("#b08449"))
		draw_line(corner+x*22,corner+y*22,Color("#ffdb91"),1.4,true)
		draw_circle(corner+(x+y)*6,3.8,Color("#472e25"),true,-1,true)
		draw_circle(corner+(x+y)*5.5,2.1,Color("#f2c77a"),true,-1,true)

func draw_ground_detail(at: Vector2, cell: int, color: Color, town: bool, road: bool):
	var rim:=outline(at,0.93)
	draw_polyline(PackedVector2Array([rim[4],rim[5],rim[0]]),color.lightened(0.13),1.0,true)
	draw_polyline(PackedVector2Array([rim[1],rim[2],rim[3]]),color.darkened(0.19),1.0,true)
	if road:
		return
	var water: bool=not town and int(game.world().land[cell])==4
	for i in 3:
		var noise:=posmod(cell*59+i*37,97)
		var offset:=Vector2(posmod(noise*19,31)-15,posmod(noise*7,23)-11)*radius/25.0
		var mark:=Vector2(8,0) if water else Vector2(3,-1)
		draw_line(at+offset,at+offset+mark,color.lightened(0.20 if water else 0.13),1.0,true)

func draw_town_routes(visible: Dictionary, memory: Dictionary, player_town: bool):
	for route in TownLayout.OWN_ROUTES if player_town else TownLayout.ROUTES:
		for i in range(1,route.size()):
			var from: int=route[i-1]
			var to: int=route[i]
			if not (visible.has(from) or memory.has(str(from))) or not (visible.has(to) or memory.has(str(to))):
				continue
			var lit:=visible.has(from) and visible.has(to)
			var color:=Color("#bc9a6c") if lit else Color("#46504a")
			var start:=center(from)
			var end:=center(to)
			draw_line(start,end,Color("#40382a") if lit else Color("#293234"),radius*0.49,true)
			draw_line(start,end,color,radius*0.36,true)
			draw_circle(start,radius*0.18,color,true,-1,true)
			draw_circle(end,radius*0.18,color,true,-1,true)

func draw_resident(at: Vector2, sharing_cell: bool):
	if sharing_cell:
		at+=Vector2(radius*0.64,-radius*0.19)
	draw_circle(at+Vector2(0,radius*0.12),radius*0.41,Color("#58452c"),true,-1,true)
	sprite(24+int(game.state.region)%6,at,0.9)
	var bubble:=at+Vector2(radius*0.41,-radius*0.76)
	draw_circle(bubble,7,Color("#253a3a"),true,-1,true)
	draw_arc(bubble,7,0,TAU,20,Color("#f0c974"),1.0,true)
	for x in [-3,0,3]:
		draw_circle(bubble+Vector2(x,0),0.9,Color("#ffe6a2"),true,-1,true)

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
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		route_cancelled.emit()
		accept_event()
		return
	if event is InputEventMouseMotion:
		var next_hover:=hit_cell(event.position)
		if next_hover!=hovered:
			hovered=next_hover
			tooltip_text=""
			if game and game.inside() and Exploration.visible(game).has(hovered):
				tooltip_text="Житель" if hovered==TownLayout.resident_cell(game) and not TownLayout.owned(game) and not Residents.is_away(game) else str(TownLayout.sites(game).get(hovered,{}).get("name",""))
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
var lean:=0.0
var facing:=1.0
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
		lean=0.0
		moving=false
	queue_redraw()

func travel(old:int):
	if reduced_motion:
		shift=Vector2.ZERO
		hero_walk_delta=Vector2.ZERO
		lift=0.0
		lean=0.0
		moving=false
		queue_redraw()
		return
	moving=true
	var current: int=game.position()
	var camera_offset:=camera_anchor(current)-camera_anchor(old)
	var walk_offset:=plane(old)-plane(current)
	if not is_zero_approx(walk_offset.x):
		facing=1.0 if walk_offset.x<0 else -1.0
	var frame:=func(t:float):
		var remaining:=1.0-smoothstep(0.0,1.0,t)
		shift=camera_offset*remaining
		hero_walk_delta=walk_offset*remaining
		lift=sin(t*TAU)*sin(t*TAU)*radius*0.13
		lean=facing*(sin(t*PI)*0.08+sin(t*TAU)*0.075)
		queue_redraw()
	frame.call(0.0)
	travel_tween=create_tween()
	travel_tween.tween_method(frame,0.0,1.0,0.32)
	travel_tween.tween_callback(func(): moving=false)
