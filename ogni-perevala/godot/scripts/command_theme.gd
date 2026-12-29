extends RefCounted

const GOLD := Color("#d0ab66")

static func plate(background: Color, raised: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.set_border_width_all(1)
	style.border_width_bottom = 3 if raised else 1
	style.border_color = Color("#8f7349")
	style.set_corner_radius_all(3)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func decorate(button: Button):
	button.add_theme_stylebox_override("normal", plate(Color("#292720"), true))
	button.add_theme_stylebox_override("hover", plate(Color("#4b3b26"), true))
	button.add_theme_stylebox_override("pressed", plate(Color("#694820")))
	button.add_theme_stylebox_override("disabled", plate(Color("#1b201d")))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = GOLD
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(3)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", Color("#ffeac4"))

static func popup(menu: PopupMenu):
	menu.add_theme_stylebox_override("panel", plate(Color("#22231d")))
	menu.add_theme_stylebox_override("hover", plate(Color("#543d22")))
	menu.add_theme_color_override("font_color", Color("#ffeac4"))
	menu.add_theme_constant_override("v_separation", 13)

static func title_button(entry: Button, primary: bool):
	var base:=Color("#873823") if primary else Color("#1b3246")
	for mode in ["normal","hover","pressed"]:
		var fill:=base
		if mode=="hover": fill=base.lightened(0.13)
		if mode=="pressed": fill=base.darkened(0.20)
		var frame:=plate(fill,mode!="pressed")
		frame.border_color=Color("#efbd6c") if primary or mode=="hover" else Color("#927749")
		frame.corner_radius_top_left=12
		frame.corner_radius_bottom_right=12
		frame.shadow_color=Color("#080d1890")
		frame.shadow_size=3
		entry.add_theme_stylebox_override(mode,frame)
	entry.add_theme_font_size_override("font_size",19)
