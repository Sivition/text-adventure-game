extends PanelContainer

const CommandTheme = preload("res://scripts/command_theme.gd")
var artwork := TextureRect.new()

func _init(id: String):
	var frame:=CommandTheme.plate(Color("#181814"))
	frame.content_margin_left=5
	frame.content_margin_right=5
	frame.content_margin_top=5
	frame.content_margin_bottom=5
	add_theme_stylebox_override("panel",frame)
	size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	artwork.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.mouse_filter=Control.MOUSE_FILTER_IGNORE
	artwork.texture=load("res://assets/portraits-v2/%s.jpg" % id)
	add_child(artwork)

func fit(wide: bool):
	artwork.custom_minimum_size=Vector2(268,334) if wide else Vector2(158,194)
