extends Control

const STORY_PATH := "res://data/act3/story.json"
const TITLE_SCENE := "res://scenes/title.tscn"
const FONT: Font = preload("res://assets/fonts/FZQingKBYSJW-R.TTF")
const CLICK_SOUND: AudioStream = preload("res://assets/audio/ui_click.wav")

const COLOR_BACKDROP := Color("10150a")
const COLOR_CREAM := Color("f3eccf")
const COLOR_MUTED_CREAM := Color("d4c69c")
const COLOR_GOLD := Color("e0ad62")
const COLOR_GOLD_SOFT := Color("bfa16a")
const COLOR_INK := Color("302719")
const COLOR_BROWN := Color("6f5133")
const COLOR_PAPER := Color("f3e6c2")
const COLOR_PAPER_LIGHT := Color("f9efd2")
const COLOR_PAPER_BORDER := Color("967346")
const COLOR_RED_INK := Color("9f2c23")
const COLOR_WOOD := Color("5c3c24")
const COLOR_WOOD_HOVER := Color("744a2b")
const COLOR_WOOD_PRESSED := Color("482d1b")
const COLOR_DARK_PANEL := Color(0.045, 0.065, 0.028, 0.94)
const COLOR_DARK_BUTTON := Color("3b3422")
const COLOR_DARK_BUTTON_HOVER := Color("54472c")
const COLOR_DARK_BUTTON_PRESSED := Color("2b2619")

var _story: Dictionary = {}
var _plaques_by_id: Dictionary = {}
var _scene_id := ""
var _mode := ""
var _dialogue_lines: Array = []
var _dialogue_index := 0
var _dialogue_finish_action: Callable
var _dialogue_finish_label := ""
var _inspected: Dictionary = {}
var _current_plaque_id := ""
var _document_index := 0
var _player_choice: Dictionary = {}

var _backdrop: ColorRect
var _background: TextureRect
var _hand: TextureRect
var _header_panel: PanelContainer
var _header_chapter: Label
var _header_scene: Label
var _home_button: Button

var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _dialogue_text: Label
var _dialogue_button: Button

var _explore_panel: PanelContainer
var _explore_hint: Label
var _plaque_row: HBoxContainer
var _plaque_buttons: Dictionary = {}

var _plaque_scrim: ColorRect
var _plaque_modal: PanelContainer
var _plaque_title: Label
var _plaque_subtitle: Label
var _plaque_body: RichTextLabel
var _plaque_close: Button

var _desk_panel: PanelContainer
var _doc_title: Label
var _doc_subtitle: Label
var _doc_counter: Label
var _doc_body: RichTextLabel
var _doc_footer: HBoxContainer
var _doc_next: Button
var _choice_panel: PanelContainer
var _choice_prompt: Label
var _choice_row: HBoxContainer
var _choice_buttons: Array[Button] = []

var _ink_panel: PanelContainer
var _ink_title: Label
var _ink_choice_caption: Label
var _ink_player_choice: Label
var _ink_result_prefix: Label
var _ink_fixed_text: Label
var _ink_result_hint: Label
var _ink_next: Button

var _ending_scrim: ColorRect
var _ending_panel: PanelContainer
var _ending_heading: Label
var _ending_statement: Label
var _ending_note: Label
var _replay_button: Button
var _ending_home_button: Button

var _click_audio: AudioStreamPlayer


func _ready() -> void:
	name = "Act3Rule"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_story = _load_story()
	for plaque in _story.get("lane", {}).get("plaques", []):
		_plaques_by_id[str(plaque.get("id", ""))] = plaque
	theme = _build_theme()
	_build_stage()
	_build_header()
	_build_dialogue_panel()
	_build_explore_panel()
	_build_plaque_modal()
	_build_desk_panel()
	_build_choice_panel()
	_build_ink_panel()
	_build_ending()
	_build_hand()
	move_child(_hand, _background.get_index() + 1)
	_build_audio()
	_enter_arrival()


func _load_story() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
	if parsed is Dictionary:
		return parsed
	push_error("无法读取第三幕剧情文件：%s" % STORY_PATH)
	return {}


func _build_theme() -> Theme:
	var result := Theme.new()
	result.default_font = FONT
	result.default_font_size = 26
	result.set_font("normal_font", "RichTextLabel", FONT)
	result.set_font_size("normal_font_size", "RichTextLabel", 28)
	result.set_color("default_color", "RichTextLabel", COLOR_INK)
	return result


func _build_stage() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = COLOR_BACKDROP
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(_backdrop)

	_background = TextureRect.new()
	_background.name = "Background"
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(_background)


func _build_header() -> void:
	_header_panel = PanelContainer.new()
	_header_panel.name = "ChapterHeader"
	_header_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(Color(0.035, 0.05, 0.02, 0.78), Color(0.84, 0.65, 0.34, 0.52), 1, 12, 16)
	)
	_set_anchor_rect(_header_panel, 0.025, 0.025, 0.43, 0.125)
	add_child(_header_panel)
	var header_box := HBoxContainer.new()
	header_box.add_theme_constant_override("separation", 18)
	_header_panel.add_child(header_box)
	_header_chapter = _make_label("", 25, COLOR_GOLD)
	_header_scene = _make_label("", 25, COLOR_CREAM)
	header_box.add_child(_header_chapter)
	var divider := ColorRect.new()
	divider.color = Color(0.88, 0.78, 0.52, 0.30)
	divider.custom_minimum_size = Vector2(1, 34)
	header_box.add_child(divider)
	header_box.add_child(_header_scene)

	_home_button = _make_button("返回主标题", COLOR_DARK_BUTTON, COLOR_DARK_BUTTON_HOVER, COLOR_DARK_BUTTON_PRESSED, 22)
	_home_button.name = "HomeButton"
	_set_anchor_rect(_home_button, 0.845, 0.032, 0.975, 0.105)
	add_child(_home_button)
	_home_button.pressed.connect(_on_home_pressed)


func _build_dialogue_panel() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.name = "DialoguePanel"
	_dialogue_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(COLOR_DARK_PANEL, Color(0.89, 0.67, 0.34, 0.72), 2, 18, 26)
	)
	_set_anchor_rect(_dialogue_panel, 0.095, 0.675, 0.905, 0.958)
	add_child(_dialogue_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	_dialogue_panel.add_child(box)
	_speaker_label = _make_label("", 25, COLOR_GOLD)
	box.add_child(_speaker_label)
	_dialogue_text = _make_label("", 31, COLOR_CREAM)
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_text.custom_minimum_size = Vector2(0, 90)
	box.add_child(_dialogue_text)
	var footer := HBoxContainer.new()
	box.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_dialogue_button = _make_button("继续 ▸", COLOR_WOOD, COLOR_WOOD_HOVER, COLOR_WOOD_PRESSED, 25)
	_dialogue_button.name = "DialogueButton"
	_dialogue_button.custom_minimum_size = Vector2(260, 54)
	footer.add_child(_dialogue_button)
	_dialogue_button.pressed.connect(_on_dialogue_button_pressed)
	_dialogue_panel.visible = false


func _build_explore_panel() -> void:
	_explore_panel = PanelContainer.new()
	_explore_panel.name = "PlaqueExplorePanel"
	_explore_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(COLOR_DARK_PANEL, Color(0.89, 0.67, 0.34, 0.66), 2, 18, 24)
	)
	_set_anchor_rect(_explore_panel, 0.075, 0.675, 0.925, 0.952)
	add_child(_explore_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_explore_panel.add_child(box)
	_explore_hint = _make_label("", 27, COLOR_CREAM)
	_explore_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_explore_hint)
	_plaque_row = HBoxContainer.new()
	_plaque_row.add_theme_constant_override("separation", 18)
	_plaque_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_plaque_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_plaque_row)
	for plaque in _story.get("lane", {}).get("plaques", []):
		var id := str(plaque.get("id", ""))
		var button := _make_button(str(plaque.get("button", id)), COLOR_WOOD, COLOR_WOOD_HOVER, COLOR_WOOD_PRESSED, 29)
		button.name = "Plaque_" + id
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 92)
		button.pressed.connect(_on_plaque_button_pressed.bind(id))
		_plaque_row.add_child(button)
		_plaque_buttons[id] = button
	_update_plaque_buttons()
	_explore_panel.visible = false


func _build_plaque_modal() -> void:
	_plaque_scrim = ColorRect.new()
	_plaque_scrim.name = "PlaqueScrim"
	_plaque_scrim.color = Color(0.025, 0.035, 0.015, 0.60)
	_plaque_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_add_full_rect(_plaque_scrim)
	_plaque_scrim.visible = false

	_plaque_modal = PanelContainer.new()
	_plaque_modal.name = "PlaqueModal"
	_plaque_modal.add_theme_stylebox_override(
		"panel",
		_panel_style(COLOR_PAPER, COLOR_PAPER_BORDER, 3, 18, 38, Color(0, 0, 0, 0.34), 18)
	)
	_set_anchor_rect(_plaque_modal, 0.205, 0.135, 0.795, 0.84)
	add_child(_plaque_modal)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_plaque_modal.add_child(box)
	_plaque_title = _make_label("", 42, COLOR_INK)
	box.add_child(_plaque_title)
	_plaque_subtitle = _make_label("", 24, COLOR_BROWN)
	box.add_child(_plaque_subtitle)
	var divider := ColorRect.new()
	divider.color = Color(0.46, 0.33, 0.18, 0.30)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)
	_plaque_body = _make_rich_text("", 31)
	_plaque_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_plaque_body)
	var footer := HBoxContainer.new()
	box.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_plaque_close = _make_button("收起木牌 ▸", COLOR_WOOD, COLOR_WOOD_HOVER, COLOR_WOOD_PRESSED, 25)
	_plaque_close.name = "ClosePlaqueButton"
	_plaque_close.custom_minimum_size = Vector2(250, 56)
	footer.add_child(_plaque_close)
	_plaque_close.pressed.connect(_on_plaque_close_pressed)
	_plaque_modal.visible = false


func _build_desk_panel() -> void:
	_desk_panel = PanelContainer.new()
	_desk_panel.name = "DeskDocumentPanel"
	_desk_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(COLOR_PAPER_LIGHT, COLOR_PAPER_BORDER, 3, 16, 32, Color(0, 0, 0, 0.38), 18)
	)
	_set_anchor_rect(_desk_panel, 0.065, 0.105, 0.605, 0.895)
	add_child(_desk_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_desk_panel.add_child(box)
	var heading_row := HBoxContainer.new()
	heading_row.add_theme_constant_override("separation", 14)
	box.add_child(heading_row)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_box.add_theme_constant_override("separation", 0)
	heading_row.add_child(heading_box)
	_doc_title = _make_label("", 39, COLOR_INK)
	heading_box.add_child(_doc_title)
	_doc_subtitle = _make_label("", 23, COLOR_BROWN)
	heading_box.add_child(_doc_subtitle)
	_doc_counter = _make_label("", 22, COLOR_BROWN)
	_doc_counter.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	heading_row.add_child(_doc_counter)
	var divider := ColorRect.new()
	divider.color = Color(0.46, 0.33, 0.18, 0.28)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)
	_doc_body = _make_rich_text("", 29)
	_doc_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_doc_body)
	_doc_footer = HBoxContainer.new()
	box.add_child(_doc_footer)
	var hint := _make_label("朱字为今夜校记", 20, Color("8f5b45"))
	_doc_footer.add_child(hint)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doc_footer.add_child(spacer)
	_doc_next = _make_button("翻到下一篇 ▸", COLOR_WOOD, COLOR_WOOD_HOVER, COLOR_WOOD_PRESSED, 24)
	_doc_next.name = "NextDocumentButton"
	_doc_next.custom_minimum_size = Vector2(270, 54)
	_doc_footer.add_child(_doc_next)
	_doc_next.pressed.connect(_on_doc_next_pressed)
	_desk_panel.visible = false


func _build_choice_panel() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.name = "ChoicePanel"
	_choice_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(Color("f4dfbb"), COLOR_RED_INK, 3, 16, 22, Color(0.24, 0.05, 0.03, 0.28), 14)
	)
	_set_anchor_rect(_choice_panel, 0.075, 0.615, 0.595, 0.96)
	add_child(_choice_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_choice_panel.add_child(box)
	_choice_prompt = _make_label("", 25, COLOR_RED_INK)
	_choice_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_prompt.custom_minimum_size = Vector2(0, 82)
	box.add_child(_choice_prompt)
	_choice_row = HBoxContainer.new()
	_choice_row.add_theme_constant_override("separation", 14)
	_choice_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_choice_row)
	var choices: Array = _story.get("desk", {}).get("choices", [])
	for index in choices.size():
		var choice: Dictionary = choices[index]
		var button := _make_button(
			"%s\n%s" % [str(choice.get("label", "")), str(choice.get("text", ""))],
			Color("762a23"),
			Color("94372c"),
			Color("5c1d18"),
			25
		)
		button.name = "Choice_%s" % str(choice.get("id", str(index)))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 118)
		button.pressed.connect(_on_choice_selected.bind(index))
		_choice_row.add_child(button)
		_choice_buttons.append(button)
	_choice_panel.visible = false


func _build_ink_panel() -> void:
	_ink_panel = PanelContainer.new()
	_ink_panel.name = "MemoryInkPanel"
	_ink_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(Color("f2e4c0"), COLOR_RED_INK, 3, 18, 34, Color(0, 0, 0, 0.40), 18)
	)
	_set_anchor_rect(_ink_panel, 0.065, 0.09, 0.615, 0.89)
	add_child(_ink_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_ink_panel.add_child(box)
	_ink_title = _make_label("", 42, COLOR_RED_INK)
	box.add_child(_ink_title)
	var divider := ColorRect.new()
	divider.color = Color(0.55, 0.19, 0.14, 0.36)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)
	_ink_choice_caption = _make_label("", 24, COLOR_BROWN)
	box.add_child(_ink_choice_caption)
	_ink_player_choice = _make_label("", 30, Color("304b58"))
	_ink_player_choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_ink_player_choice)
	_ink_result_prefix = _make_label("", 26, COLOR_RED_INK)
	_ink_result_prefix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_result_prefix.custom_minimum_size = Vector2(0, 78)
	box.add_child(_ink_result_prefix)
	_ink_fixed_text = _make_label("", 37, COLOR_INK)
	_ink_fixed_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_fixed_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ink_fixed_text.custom_minimum_size = Vector2(0, 165)
	box.add_child(_ink_fixed_text)
	_ink_result_hint = _make_label("", 24, COLOR_BROWN)
	_ink_result_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_ink_result_hint)
	var footer := HBoxContainer.new()
	box.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_ink_next = _make_button("看着墨迹干去 ▸", COLOR_RED_INK, Color("b83b2f"), Color("7d211b"), 25)
	_ink_next.name = "InkNextButton"
	_ink_next.custom_minimum_size = Vector2(300, 56)
	footer.add_child(_ink_next)
	_ink_next.pressed.connect(_on_ink_next_pressed)
	_ink_next.visible = false
	_ink_panel.visible = false


func _build_ending() -> void:
	_ending_scrim = ColorRect.new()
	_ending_scrim.name = "EndingScrim"
	_ending_scrim.color = Color(0.025, 0.035, 0.015, 0.80)
	_ending_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_add_full_rect(_ending_scrim)
	_ending_scrim.visible = false

	_ending_panel = PanelContainer.new()
	_ending_panel.name = "EndingPanel"
	_ending_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(Color(0.07, 0.095, 0.043, 0.97), Color(0.88, 0.68, 0.38, 0.76), 2, 20, 48, Color(0, 0, 0, 0.35), 22)
	)
	_set_anchor_rect(_ending_panel, 0.16, 0.10, 0.84, 0.90)
	add_child(_ending_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	_ending_panel.add_child(box)
	_ending_heading = _make_label("", 35, COLOR_GOLD)
	_ending_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ending_heading)
	var divider := ColorRect.new()
	divider.color = Color(0.89, 0.67, 0.34, 0.44)
	divider.custom_minimum_size = Vector2(0, 2)
	box.add_child(divider)
	_ending_statement = _make_label("", 45, COLOR_CREAM)
	_ending_statement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_statement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ending_statement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_statement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ending_statement.custom_minimum_size = Vector2(0, 150)
	box.add_child(_ending_statement)
	_ending_note = _make_label("", 23, COLOR_MUTED_CREAM)
	_ending_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_ending_note)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 24)
	box.add_child(actions)
	_replay_button = _make_button("再观此幕", COLOR_WOOD, COLOR_WOOD_HOVER, COLOR_WOOD_PRESSED, 27)
	_replay_button.custom_minimum_size = Vector2(250, 62)
	actions.add_child(_replay_button)
	_replay_button.pressed.connect(_on_replay_pressed)
	_ending_home_button = _make_button("返回主标题", COLOR_DARK_BUTTON, COLOR_DARK_BUTTON_HOVER, COLOR_DARK_BUTTON_PRESSED, 27)
	_ending_home_button.custom_minimum_size = Vector2(250, 62)
	actions.add_child(_ending_home_button)
	_ending_home_button.pressed.connect(_on_home_pressed)
	_ending_panel.visible = false


func _build_hand() -> void:
	_hand = TextureRect.new()
	_hand.name = "MemoryHand"
	var hand_path := str(_story.get("desk", {}).get("hand", ""))
	if not hand_path.is_empty():
		_hand.texture = load(hand_path)
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.anchor_left = 1.0
	_hand.anchor_right = 1.0
	_hand.anchor_top = 1.0
	_hand.anchor_bottom = 1.0
	_hand.offset_left = -780.0
	_hand.offset_top = -780.0
	_hand.offset_right = 0.0
	_hand.offset_bottom = 0.0
	add_child(_hand)
	_hand.resized.connect(_update_hand_pivot)
	_hand.visible = false


func _build_audio() -> void:
	_click_audio = AudioStreamPlayer.new()
	_click_audio.name = "ClickAudio"
	_click_audio.stream = CLICK_SOUND
	_click_audio.volume_db = -12.0
	add_child(_click_audio)


func _panel_style(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int,
	padding: int,
	shadow_color: Color = Color(0, 0, 0, 0),
	shadow_size: int = 0
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.anti_aliasing = true
	if shadow_size > 0:
		box.shadow_color = shadow_color
		box.shadow_size = shadow_size
		box.shadow_offset = Vector2(0, 8)
	return box


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_rich_text(text: String, font_size: int) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = false
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("normal_font", FONT)
	label.add_theme_font_override("bold_font", FONT)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.add_theme_color_override("default_color", COLOR_INK)
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(
	text: String,
	bg: Color,
	hover: Color,
	pressed: Color,
	font_size: int
) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", COLOR_CREAM)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color("ffe2a8"))
	button.add_theme_color_override("font_pressed_color", Color("f7d6a4"))
	button.add_theme_color_override("font_hover_pressed_color", Color("f7d6a4"))
	for state in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.border_color = COLOR_GOLD if state == &"focus" else Color(0.90, 0.73, 0.43, 0.45)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		box.content_margin_left = 22.0
		box.content_margin_right = 22.0
		box.content_margin_top = 8.0
		box.content_margin_bottom = 8.0
		box.anti_aliasing = true
		match state:
			&"hover":
				box.bg_color = hover
			&"pressed", &"hover_pressed":
				box.bg_color = pressed
			&"focus":
				box.bg_color = hover
				box.shadow_color = Color(0, 0, 0, 0.24)
				box.shadow_size = 7
			&"disabled":
				box.bg_color = bg.darkened(0.25)
			_:
				box.bg_color = bg
		button.add_theme_stylebox_override(String(state), box)
	return button


func _add_full_rect(control: Control) -> void:
	add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _set_anchor_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _update_hand_pivot() -> void:
	_hand.pivot_offset = _hand.size * 0.5


func _play_click() -> void:
	if _click_audio != null:
		_click_audio.stop()
		_click_audio.play()


func _set_header(scene_title: String) -> void:
	_header_chapter.text = str(_story.get("chapter", "第三幕 · 治世"))
	_header_scene.text = scene_title


func _set_background(path: String, show_hand: bool) -> void:
	_background.texture = load(path) as Texture2D
	_background.modulate.a = 0.35
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_background, "modulate:a", 1.0, 0.36)
	_hand.visible = show_hand


func _hide_content_panels() -> void:
	if is_instance_valid(_dialogue_panel):
		_dialogue_panel.visible = false
	if is_instance_valid(_explore_panel):
		_explore_panel.visible = false
	if is_instance_valid(_plaque_scrim):
		_plaque_scrim.visible = false
	if is_instance_valid(_plaque_modal):
		_plaque_modal.visible = false
	if is_instance_valid(_desk_panel):
		_desk_panel.visible = false
	if is_instance_valid(_choice_panel):
		_choice_panel.visible = false
	if is_instance_valid(_ink_panel):
		_ink_panel.visible = false
	if is_instance_valid(_ending_scrim):
		_ending_scrim.visible = false
	if is_instance_valid(_ending_panel):
		_ending_panel.visible = false


func _enter_arrival() -> void:
	_scene_id = "arrival"
	_inspected.clear()
	_current_plaque_id = ""
	_document_index = 0
	_player_choice.clear()
	_update_plaque_buttons()
	var data: Dictionary = _story.get("arrival", {})
	_set_header(str(data.get("title", "一 · 山间迎候")))
	_set_background(str(data.get("background", "")), false)
	_hide_content_panels()
	_start_dialogue(
		data.get("lines", []),
		func(): _enter_lane(),
		str(data.get("finish_label", "继续 ▸"))
	)


func _enter_lane() -> void:
	_scene_id = "lane"
	_inspected.clear()
	_current_plaque_id = ""
	_update_plaque_buttons()
	var data: Dictionary = _story.get("lane", {})
	_set_header(str(data.get("title", "二 · 牌前问法")))
	_set_background(str(data.get("background", "")), false)
	_hide_content_panels()
	_start_dialogue(
		data.get("intro", []),
		func(): _show_explore(),
		str(data.get("intro_finish_label", "环顾村巷 ▸"))
	)


func _show_explore() -> void:
	_dialogue_panel.visible = false
	_explore_panel.visible = true
	_mode = "explore"
	_update_explore_hint()
	var first_unread: Button = null
	for id in _plaque_buttons:
		if not _inspected.has(id):
			first_unread = _plaque_buttons[id]
			break
	if first_unread != null:
		first_unread.call_deferred("grab_focus")


func _update_explore_hint() -> void:
	var lane: Dictionary = _story.get("lane", {})
	var hint := str(lane.get("explore_hint", ""))
	if not _inspected.is_empty():
		hint += "　已阅 %d / %d" % [_inspected.size(), _plaques_by_id.size()]
	_explore_hint.text = hint


func _update_plaque_buttons() -> void:
	for id in _plaque_buttons:
		var button: Button = _plaque_buttons[id]
		var base := str(_plaques_by_id.get(id, {}).get("button", id))
		button.text = base + ("　✓ 已阅" if _inspected.has(id) else "")


func _on_plaque_button_pressed(id: String) -> void:
	if _mode != "explore":
		return
	_play_click()
	_open_plaque(id)


func _open_plaque(id: String) -> void:
	var data: Dictionary = _plaques_by_id.get(id, {})
	if data.is_empty():
		return
	_current_plaque_id = id
	_plaque_title.text = str(data.get("title", ""))
	_plaque_subtitle.text = str(data.get("subtitle", ""))
	_plaque_body.text = str(data.get("body", ""))
	_explore_panel.visible = false
	_plaque_scrim.visible = true
	_plaque_modal.visible = true
	_mode = "modal"
	_plaque_close.call_deferred("grab_focus")


func _on_plaque_close_pressed() -> void:
	if _mode != "modal":
		return
	_play_click()
	_inspected[_current_plaque_id] = true
	_plaque_scrim.visible = false
	_plaque_modal.visible = false
	_update_plaque_buttons()
	if _inspected.size() >= _plaques_by_id.size():
		_mode = "busy"
		_explore_panel.visible = false
		_start_farmer_dialogue()
	else:
		_mode = "explore"
		_explore_panel.visible = true
		_update_explore_hint()
		for id in _plaque_buttons:
			if not _inspected.has(id):
				_plaque_buttons[id].call_deferred("grab_focus")
				break


func _start_farmer_dialogue() -> void:
	var lane: Dictionary = _story.get("lane", {})
	_start_dialogue(
		lane.get("after_inspect", []),
		func(): _enter_desk(),
		str(lane.get("finish_label", "回官署批牍 ▸"))
	)


func _enter_desk() -> void:
	_scene_id = "desk"
	_document_index = 0
	_player_choice.clear()
	var data: Dictionary = _story.get("desk", {})
	_set_header(str(data.get("title", "三 · 灯下阅牍")))
	_set_background(str(data.get("background", "")), true)
	_hide_content_panels()
	_reset_hand_pose(-7.0)
	_start_dialogue(
		data.get("intro", []),
		func(): _open_documents(),
		str(data.get("intro_finish_label", "提笔阅牍 ▸"))
	)


func _open_documents() -> void:
	_dialogue_panel.visible = false
	_desk_panel.visible = true
	_choice_panel.visible = false
	_show_document(0)


func _show_document(index: int) -> void:
	var documents: Array = _story.get("desk", {}).get("documents", [])
	if index < 0 or index >= documents.size():
		return
	_document_index = index
	var document: Dictionary = documents[index]
	_doc_title.text = str(document.get("title", ""))
	_doc_subtitle.text = str(document.get("subtitle", ""))
	_doc_body.text = str(document.get("body", ""))
	_doc_counter.text = "公文 %d / %d" % [index + 1, documents.size()]
	if index < documents.size() - 1:
		_desk_panel.anchor_bottom = 0.895
		_doc_footer.visible = true
		_choice_panel.visible = false
		_doc_next.visible = true
		_doc_next.text = str(document.get("next_label", "翻到下一篇 ▸"))
		_mode = "documents"
		_doc_next.call_deferred("grab_focus")
	else:
		_desk_panel.anchor_bottom = 0.595
		_doc_footer.visible = false
		_doc_next.visible = false
		_show_choices()


func _show_choices() -> void:
	var desk: Dictionary = _story.get("desk", {})
	_choice_prompt.text = str(desk.get("final_prompt", ""))
	_choice_panel.visible = true
	_mode = "choice"
	if not _choice_buttons.is_empty():
		_choice_buttons[0].call_deferred("grab_focus")


func _on_doc_next_pressed() -> void:
	if _mode != "documents":
		return
	_play_click()
	_show_document(_document_index + 1)


func _on_choice_selected(index: int) -> void:
	if _mode != "choice":
		return
	var choices: Array = _story.get("desk", {}).get("choices", [])
	if index < 0 or index >= choices.size():
		return
	_play_click()
	_player_choice = (choices[index] as Dictionary).duplicate(true)
	_enter_ink()


func _enter_ink() -> void:
	_scene_id = "ink"
	_mode = "ink_reveal"
	var ink: Dictionary = _story.get("ink", {})
	_set_header(str(ink.get("title", "四 · 墨不由己")))
	_hide_content_panels()
	_hand.visible = true
	_ink_panel.visible = true
	_ink_title.text = str(ink.get("title", "四 · 墨不由己"))
	_ink_choice_caption.text = str(ink.get("choice_prefix", "你方才选择"))
	_ink_player_choice.text = "%s\n%s" % [
		str(_player_choice.get("label", "")),
		str(_player_choice.get("text", "")),
	]
	_ink_result_prefix.text = str(ink.get("result_prefix", ""))
	_ink_fixed_text.text = str(ink.get("fixed_text", ""))
	_ink_fixed_text.modulate = Color(1, 1, 1, 0)
	_ink_fixed_text.visible = false
	_ink_result_hint.text = str(ink.get("result_hint", ""))
	_ink_result_hint.modulate = Color(1, 1, 1, 0)
	_ink_result_hint.visible = false
	_ink_next.visible = false
	_animate_memory_hand()
	await get_tree().create_timer(0.9).timeout
	if _scene_id == "ink" and _mode == "ink_reveal":
		_reveal_ink_result()


func _reset_hand_pose(angle_degrees: float) -> void:
	_hand.pivot_offset = _hand.size * 0.5
	_hand.rotation = deg_to_rad(angle_degrees)
	_hand.scale = Vector2.ONE
	_hand.modulate = Color.WHITE


func _animate_memory_hand() -> void:
	_reset_hand_pose(-7.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_hand, "rotation", deg_to_rad(-1.2), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_hand, "scale", Vector2(1.025, 1.025), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _reveal_ink_result() -> void:
	_ink_fixed_text.visible = true
	_ink_result_hint.visible = true
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_ink_fixed_text, "modulate:a", 1.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_ink_result_hint, "modulate:a", 1.0, 0.48).set_delay(0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var ink: Dictionary = _story.get("ink", {})
	_ink_next.text = str(ink.get("finish_label", "看着墨迹干去 ▸"))
	_ink_next.visible = true
	_mode = "ink_result"
	_ink_next.call_deferred("grab_focus")


func _on_ink_next_pressed() -> void:
	if _mode != "ink_result":
		return
	_play_click()
	_ink_panel.visible = false
	_hand.visible = false
	_start_reflection()


func _start_reflection() -> void:
	var ink: Dictionary = _story.get("ink", {})
	_start_dialogue(
		ink.get("reflection", []),
		func(): _show_ending(),
		"抬眼 ▸"
	)


func _show_ending() -> void:
	_scene_id = "ending"
	_mode = "ending"
	_hand.visible = false
	_hide_content_panels()
	var ink: Dictionary = _story.get("ink", {})
	_set_header("终 · " + str(ink.get("theme_title", "第一层思想转变")))
	_ending_heading.text = "%s　·　%s" % [
		str(_story.get("chapter", "第三幕 · 治世")),
		str(ink.get("theme_title", "第一层思想转变")),
	]
	_ending_statement.text = str(ink.get("theme_statement", ""))
	_ending_note.text = str(ink.get("historical_note", ""))
	_ending_scrim.visible = true
	_ending_panel.visible = true
	_replay_button.call_deferred("grab_focus")


func _start_dialogue(lines: Array, finish_action: Callable, finish_label: String) -> void:
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_finish_action = finish_action
	_dialogue_finish_label = finish_label
	_mode = "dialogue"
	_dialogue_panel.visible = true
	_render_dialogue_line()


func _render_dialogue_line() -> void:
	if _dialogue_lines.is_empty():
		return
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	var speaker := str(line.get("speaker", ""))
	var tone := str(line.get("tone", ""))
	_speaker_label.text = speaker
	if tone == "inner":
		_speaker_label.add_theme_color_override("font_color", COLOR_GOLD)
		_dialogue_text.add_theme_color_override("font_color", Color("f5e8bd"))
	elif speaker == "旁白":
		_speaker_label.add_theme_color_override("font_color", COLOR_MUTED_CREAM)
		_dialogue_text.add_theme_color_override("font_color", COLOR_CREAM)
	else:
		_speaker_label.add_theme_color_override("font_color", COLOR_GOLD)
		_dialogue_text.add_theme_color_override("font_color", COLOR_CREAM)
	_dialogue_text.text = str(line.get("text", ""))
	if _dialogue_index >= _dialogue_lines.size() - 1:
		_dialogue_button.text = _dialogue_finish_label
	else:
		_dialogue_button.text = "继续 ▸"


func _on_dialogue_button_pressed() -> void:
	_play_click()
	_advance_dialogue()


func _advance_dialogue() -> void:
	if _mode != "dialogue":
		return
	if _dialogue_index < _dialogue_lines.size() - 1:
		_dialogue_index += 1
		_render_dialogue_line()
		return
	var action := _dialogue_finish_action
	_mode = "busy"
	_dialogue_panel.visible = false
	if action.is_valid():
		action.call()


func _on_home_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _on_replay_pressed() -> void:
	_play_click()
	_enter_arrival()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	if key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_home_pressed()
		return
	if _mode == "dialogue" and key_event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_play_click()
		_advance_dialogue()
	elif _mode == "choice":
		if key_event.keycode == KEY_1:
			get_viewport().set_input_as_handled()
			_on_choice_selected(0)
		elif key_event.keycode == KEY_2:
			get_viewport().set_input_as_handled()
			_on_choice_selected(1)
	elif _mode == "explore":
		if key_event.keycode == KEY_1:
			_on_plaque_button_pressed("chen")
		elif key_event.keycode == KEY_2:
			_on_plaque_button_pressed("zhou")
		elif key_event.keycode == KEY_3:
			_on_plaque_button_pressed("lin")


func get_act_state() -> Dictionary:
	var inspected_ids: Array[String] = []
	for id in _inspected:
		inspected_ids.append(str(id))
	inspected_ids.sort()
	var ink: Dictionary = _story.get("ink", {})
	return {
		"scene": _scene_id,
		"mode": _mode,
		"header": _header_scene.text,
		"dialogue_index": _dialogue_index,
		"dialogue_count": _dialogue_lines.size(),
		"inspected": inspected_ids,
		"document_index": _document_index,
		"player_choice": str(_player_choice.get("id", "")),
		"player_choice_label": str(_player_choice.get("label", "")),
		"fixed_text": str(ink.get("fixed_text", "")),
		"hand_visible": _hand.visible,
		"desk_visible": _desk_panel.visible,
		"choice_visible": _choice_panel.visible,
		"ink_visible": _ink_panel.visible,
		"ending_visible": _ending_panel.visible,
	}
