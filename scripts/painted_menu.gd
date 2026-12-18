extends RefCounted

const CANVAS := Vector2(1920, 1080)
const INK := Color("974a29")
const PAPER := Color("f0f1d7")
const CARD := Color("f8f6df")
const CARD_BORDER := Color("c7cb9d")
const HANDWRITING: Font = preload("res://assets/fonts/FZQingKBYSJW-R.TTF")
const HEADING_SIZE := Vector2(760, 162)
const PANEL_SIZE := Vector2(1040, 747)
const HEADING_GAP := 18.0
const HEADING_INSET := 30.0


static func place(control: Control, area: Rect2) -> void:
	control.anchor_left = area.position.x / CANVAS.x
	control.anchor_top = area.position.y / CANVAS.y
	control.anchor_right = area.end.x / CANVAS.x
	control.anchor_bottom = area.end.y / CANVAS.y
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0


static func page(app: Node, id: String, _state: Dictionary) -> Control:
	app._clear_overlay()
	app.current_menu = id
	var sheet := ColorRect.new()
	sheet.name = "PaintedMenu"
	sheet.color = PAPER
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.theme = app.theme
	app.canvas.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.overlay = sheet
	return sheet


static func heading(app: Node, sheet: Control, caption: String) -> void:
	var title: Label = app._label(caption, 56, INK)
	title.add_theme_font_override("font", HANDWRITING)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sheet.add_child(title)
	var top := (CANVAS.y - (HEADING_SIZE.y + HEADING_GAP + PANEL_SIZE.y)) * 0.5
	var left := (CANVAS.x - PANEL_SIZE.x) * 0.5 + HEADING_INSET
	place(title, Rect2(left, top, HEADING_SIZE.x, HEADING_SIZE.y))


static func reading_column(app: Node, title: String, id: String) -> VBoxContainer:
	var sheet := page(app, id, {})
	heading(app, sheet, title)
	var panel := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = CARD
	paper.border_color = CARD_BORDER
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(12)
	paper.set_content_margin_all(22)
	paper.shadow_color = Color(0.15, 0.18, 0.07, 0.12)
	paper.shadow_size = 12
	paper.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", paper)
	sheet.add_child(panel)
	var top := (CANVAS.y - (HEADING_SIZE.y + HEADING_GAP + PANEL_SIZE.y)) * 0.5 + HEADING_SIZE.y + HEADING_GAP
	var left := (CANVAS.x - PANEL_SIZE.x) * 0.5
	place(panel, Rect2(left, top, PANEL_SIZE.x, PANEL_SIZE.y))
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
