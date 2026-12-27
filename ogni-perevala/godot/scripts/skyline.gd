extends Control

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var w:=size.x
	var h:=size.y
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
