extends TextureRect

const ITEMS = preload("res://assets/items.json")
const ATLAS = preload("res://assets/items.svg")

func _init(id: String):
	custom_minimum_size = Vector2(48,48)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in ITEMS.data.size():
		if ITEMS.data[index].id == id:
			var icon := AtlasTexture.new()
			icon.atlas = ATLAS
			icon.region = Rect2((index % 7) * 64, floori(float(index) / 7.0) * 64, 64, 64)
			texture = icon
			return
