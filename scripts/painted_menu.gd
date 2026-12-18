extends RefCounted

const ART := "res://assets/art/handdrawn_menu/"
const CANVAS := Vector2(1920, 1080)
const INK := Color("974a29")
const HANDWRITING: Font = preload("res://assets/fonts/Xiaolai-Regular.ttf")


static func place(control: Control, area: Rect2) -> void:
	control.anchor_left = area.position.x / CANVAS.x
	control.anchor_top = area.position.y / CANVAS.y
	control.anchor_right = area.end.x / CANVAS.x
	control.anchor_bottom = area.end.y / CANVAS.y
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0


static func picture(parent: Control, id: String, art: String, area: Rect2 = Rect2(0, 0, 1920, 1080)) -> TextureRect:
	var image := TextureRect.new()
	image.name = id
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.texture = load(ART + art + ".png")
	parent.add_child(image)
	place(image, area)
	return image


static func page(app: Node, id: String, _state: Dictionary) -> Control:
	app._clear_overlay()
	app.current_menu = id
	var sheet := Control.new()
	sheet.name = "PaintedMenu"
	sheet.theme = app.theme
	app.canvas.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.overlay = sheet
	if id == "pause" and not app.Localizer.is_chinese():
		picture(sheet, "OriginalComposition", "效果图")
	else:
		picture(sheet, "PaintedPaper", "底图")
		picture(sheet, "PaintedHand", "手")
	return sheet


static func heading(app: Node, sheet: Control, caption: String, art: String) -> void:
	if art == "设置" and not app.Localizer.is_chinese():
		picture(sheet, "OriginalSettingsHeading", art, Rect2(135, 50, 367, 159))
		return
	var start := 135
	if art == "操作说明":
		picture(sheet, "HelpSymbol", art, Rect2(125, 86, 90, 79))
		start = 252
	var title: Label = app._label(caption, 56, INK)
	title.add_theme_font_override("font", HANDWRITING)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sheet.add_child(title)
	place(title, Rect2(start, 40, 760, 162))


static func reading_column(app: Node, title: String, id: String, art: String) -> VBoxContainer:
	var sheet := page(app, id, {})
	heading(app, sheet, title, art)
	var panel := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("f1f0d9f5")
	paper.set_corner_radius_all(12)
	paper.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", paper)
	sheet.add_child(panel)
	place(panel, Rect2(105, 220, 1040, 747))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	return box


static func reading_lettering(body: Control) -> void:
	for child in body.find_children("*", "Control", true, false):
		if child is Label or child is Button:
			child.add_theme_font_override("font", HANDWRITING)
		if child is Label:
			child.add_theme_color_override("font_color", Color("394329"))
		if child is Button:
			child.add_theme_color_override("font_color", Color("29351d"))
