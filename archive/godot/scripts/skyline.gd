extends Control

var village:=true
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var w:=size.x
	var h:=size.y
	if not village:
		var corners:=PackedVector2Array([Vector2.ZERO,Vector2(w,0),size,Vector2(0,h)])
		draw_polygon(corners,PackedColorArray([Color("#20374b"),Color("#0e1929"),Color("#122233"),Color("#1c2936")]))
		for edge in [5,9]:
			draw_rect(Rect2(Vector2.ZERO,size).grow(-edge),Color("#cba36866"),false,1)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#182e33"))
	draw_circle(Vector2(w*0.78,h*0.27),h*0.10,Color("#52625a"),true,-1,true)
	draw_circle(Vector2(w*0.78,h*0.27),h*0.085,Color("#c1ac79"),true,-1,true)
	for j in 3:
		var poly:=PackedVector2Array([Vector2(0,h)])
		for i in 65:
			var x:=w*i/64
			var peak:=absf(sin(i*0.17+j*1.9))*0.16+absf(sin(i*0.47+j))*0.05
			poly.append(Vector2(x,h*(0.6+j*0.105-peak)))
		poly.append(Vector2(w,h))
		draw_colored_polygon(poly,[Color("#41554e"),Color("#30463e"),Color("#203630")][j])
	for i in 7:
		var x:=w*(0.65+i*0.037)
		var y:=h*(0.73+sin(i*1.7)*0.035)
		draw_circle(Vector2(x,y),2.1,Color("#dca969"))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 42:
		var star:=Vector2(fmod(i*157.3,w),fmod(i*i*13.7,h*0.36))
		draw_circle(star,1,Color("#ffe6b478"))
	if not village: return
	for item in [[8,.58,.82,.22],[8,.66,.77,.24],[16,.73,.71,.29],[14,.82,.77,.34],[15,.89,.81,.21],[8,.97,.86,.36],[8,.61,.92,.3],[23,.53,.9,.16]]:
		var extent:=Vector2(.89,1)*h*float(item[3])
		var id:=int(item[0])
		draw_texture_rect_region(preload("res://assets/atlas.png"),Rect2(Vector2(w*item[1],h*item[2])-extent*Vector2(.5,1),extent),Rect2((id%8)*32,floori(id/8.0)*36,32,36))
	for inset in [5,9]:
		draw_rect(Rect2(Vector2.ZERO,size).grow(-inset),Color("#bd9c6599"),false,1)
