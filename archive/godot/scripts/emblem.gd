extends Control
var kind:String
func _init(id:String):
	kind=id
	custom_minimum_size=Vector2(32,32)
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():
	var c:=size/2
	draw_circle(c,15,Color("#112322"))
	draw_arc(c,14,0,TAU,32,Color("#c79d59"),1.4,true)
	var gold:=Color("#ffdb91")
	match kind:
		"Искать":
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-10),c+Vector2(-6,2),c+Vector2(6,2)]),Color("#77cde7"))
			draw_circle(c+Vector2(0,2),6,Color("#77cde7"),true,-1,true)
			draw_circle(c+Vector2(-2,3),1.6,Color.WHITE)
		"Пить":
			draw_arc(c+Vector2(0,-5),6,0,PI,20,gold,3,true)
			draw_line(c,c+Vector2(0,8),gold,2)
			draw_line(c+Vector2(-5,8),c+Vector2(5,8),gold,2)
		"Кипятить":
			draw_arc(c,8,0,PI,20,gold,3,true)
			draw_line(c-Vector2(9,0),c+Vector2(9,0),gold,2)
			for x in [-4,0,4]:
				draw_line(c+Vector2(x,-3),c+Vector2(x+2,-9),Color("#bde4da"),1.6,true)
		"Привал":
			draw_polyline(PackedVector2Array([c+Vector2(-10,7),c+Vector2(0,-9),c+Vector2(10,7),c+Vector2(-10,7)]),gold,2,true)
			draw_line(c+Vector2(0,-9),c+Vector2(0,7),gold,2)
		_:
			var id:=11 if kind=="Дрова" else 14
			draw_texture_rect_region(preload("res://assets/atlas.png"),Rect2(c-Vector2(13,15),Vector2(26,29)),Rect2((id%8)*32,36,32,36))
