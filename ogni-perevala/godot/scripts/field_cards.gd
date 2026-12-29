extends RefCounted

const ThemeArt=preload("res://scripts/command_theme.gd")
const ItemIcon=preload("res://scripts/item_icon.gd")
const Atlas=preload("res://assets/atlas.png")
const ITEMS={2:"restPack",4:"purifier",5:"tonic",6:"filter",7:"wood",9:"berryDrink",10:"branch",11:"fiber",12:"stone",13:"herb",14:"berries",15:"ration",18:"berries",21:"torch",23:"scrap",24:"wood",26:"herb",33:"berries",34:"ration",35:"torch",38:"trap",39:"trap"}
const SPRITES={0:16,3:45,8:35,20:45,22:37,25:14,27:36,28:34,29:40,30:41,36:19,37:19}
const COLORS=["#263e53","#25493f","#543426"]

static func category(id:int) -> int:
	if id>=20 and id<=30: return 2
	if id in [5,7,10,11,12,13,14,15,18,38,39]: return 1
	return 0

static func decorate(tile:Button,id:int,allowed:bool):
	var color:=Color(COLORS[category(id)])
	var normal:=ThemeArt.plate(color,true)
	normal.border_color=color.lightened(0.26)
	normal.set_corner_radius_all(7)
	tile.add_theme_stylebox_override("normal",normal)
	tile.add_theme_stylebox_override("hover",ThemeArt.plate(color.lightened(0.12),true))
	tile.add_theme_stylebox_override("disabled",ThemeArt.plate(Color("#202b32")))
	tile.add_theme_color_override("font_disabled_color",Color("#a8b1b8"))
	tile.add_theme_font_size_override("font_size",15)
	tile.add_theme_constant_override("h_separation",7)
	tile.add_theme_constant_override("icon_max_width",40)
	tile.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if ITEMS.has(id):
		var item:=ItemIcon.new(ITEMS[id])
		tile.icon=item.texture
		item.free()
	else:
		var index:int=SPRITES.get(id,24+id%8)
		var icon:=AtlasTexture.new()
		icon.atlas=Atlas
		icon.region=Rect2(index%8*32,floori(index/8.0)*36,32,36)
		icon.filter_clip=true
		tile.icon=icon
	tile.disabled=not allowed
