extends Control

const CLICK_SOUND: AudioStream = preload("res://assets/audio/ui_click.wav")
const CREDITS_ICON_SCRIPT: Script = preload("res://scripts/credits_icon.gd")
const Localizer := preload("res://scripts/localization.gd")
const PaintedMenu := preload("res://scripts/painted_menu.gd")
const SettingsView := preload("res://scripts/settings_view.gd")

const BACKDROP := Color("262e09")
const CREAM := Color("eee9b1")
const CREAM_HOVER := Color("ffc68a")
const OCHRE_FOCUS := Color("ffad69")
const OCHRE_PRESSED := Color("f18a47")
const GOLD := Color("e9b869")
const ORANGE := Color("d96d2c")
const GOLD_BORDER := Color("e9b869")
const INK_PANEL := Color(0.13, 0.16, 0.055, 0.82)
const INK_PRESSED := Color(0.43, 0.22, 0.075, 0.90)

const SETTINGS_PATH := "user://settings.cfg"
const DISPLAY_MODES := ["windowed", "borderless", "fullscreen"]
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const OPTION_TEXTS := ["Start Game", "Continue Game", "Chapters", "Settings", "Exit"]
const CHAPTER_TEXTS := ["Chapter 1", "Chapter 2", "Chapter 3", "Chapter 4"]
const OPTION_HEIGHT := 66.0
const CHAPTER_OPTION_HEIGHT := 42.0
const CHAPTER_FONT_SIZE := 28
const MENU_SEPARATION := 10
const CHAPTER_SEPARATION := 4
const CLICK_REPEAT_GUARD_MSEC := 75

var _background: ColorRect
var _menu: VBoxContainer
var _chapter_list: VBoxContainer
var _credits: TextureButton
var _cover_font: Font
var _option_buttons: Array[Button] = []
var _chapter_buttons: Array[Button] = []
var _click_players: Array[AudioStreamPlayer] = []
var _button_tweens: Dictionary = {}
var _menu_layout_tween: Tween
var _next_click_player := 0
var _last_click_msec := -1000
var _click_count := 0
var _sound_started_count := 0
var _last_clicked := ""
var _is_quitting := false
var _chapters_expanded := false

# State exposed to the ported PaintedMenu / SettingsView helpers.
var canvas: Control
var overlay: Control
var current_menu := ""
var menu_origin := "title"
var run_active := false
var world: Node
var settings_data := {
	"master": 0.8,
	"music": 0.7,
	"effects": 0.75,
	"display_mode": "windowed",
	"resolution": 0,
	"mute": false,
	"language": "zh_CN",
}


func _ready() -> void:
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	get_tree().auto_accept_quit = false
	canvas = self
	Localizer.initialize()
	Localizer.set_language(str(settings_data.language))
	_setup_inputs()
	theme = _build_theme()
	_build_audio()
	_load_settings()
	_cover_font = Localizer.cover_option_font()

	_build_background()
	_build_menu()
	_build_credits()
	_play_intro()
	resized.connect(_on_root_resized)

	if not _option_buttons.is_empty():
		_option_buttons[0].call_deferred("grab_focus")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_quit_game()


func _build_background() -> void:
	_background = ColorRect.new()
	_background.name = "Background"
	_background.color = BACKDROP
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.anchor_left = 1.0
	_menu.anchor_right = 1.0
	_menu.anchor_top = 0.0
	_menu.anchor_bottom = 0.0
	_menu.offset_left = -342.0
	_menu.offset_right = -44.0
	_menu.add_theme_constant_override("separation", MENU_SEPARATION)
	add_child(_menu)

	for source_text in OPTION_TEXTS:
		var button := _create_option_button(
			source_text,
			OPTION_HEIGHT,
			42,
			24.0,
			8.0,
			source_text in ["Chapters", "Settings", "Exit"]
		)
		_menu.add_child(button)
		_option_buttons.append(button)
		if source_text == "Chapters":
			_build_chapter_list()

	_update_button_pivot(_option_buttons[0])
	_update_button_pivot(_option_buttons[-1])
	_option_buttons[0].focus_neighbor_top = NodePath("../../Credits")
	_option_buttons[0].focus_previous = NodePath("../../Credits")
	_option_buttons[-1].focus_neighbor_bottom = NodePath("../../Credits")
	_option_buttons[-1].focus_next = NodePath("../../Credits")
	_update_menu_focus_neighbors()
	_layout_menu(false)


func _build_chapter_list() -> void:
	_chapter_list = VBoxContainer.new()
	_chapter_list.name = "ChapterList"
	_chapter_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_list.add_theme_constant_override("separation", CHAPTER_SEPARATION)
	_chapter_list.visible = false
	_menu.add_child(_chapter_list)

	for source_text in CHAPTER_TEXTS:
		var button := _create_option_button(
			source_text,
			CHAPTER_OPTION_HEIGHT,
			CHAPTER_FONT_SIZE,
			52.0,
			4.0,
			source_text == "Chapter 3"
		)
		_chapter_list.add_child(button)
		_chapter_buttons.append(button)

	_chapter_buttons[0].focus_neighbor_top = NodePath("../../Chapters")
	_chapter_buttons[-1].focus_neighbor_bottom = NodePath("../../Settings")


func _create_option_button(
	source_text: String,
	minimum_height: float,
	font_size: int,
	left_indent: float,
	vertical_padding: float,
	navigation_enabled: bool
) -> Button:
	var button := Button.new()
	button.name = source_text.replace(" ", "")
	button.text = tr(source_text)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0.0, minimum_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("source_text", source_text)
	button.set_meta("navigation_enabled", navigation_enabled)
	_style_option(button, font_size, left_indent, vertical_padding)
	button.resized.connect(_update_button_pivot.bind(button))
	button.mouse_entered.connect(_on_option_hover_changed.bind(button, true))
	button.mouse_exited.connect(_on_option_hover_changed.bind(button, false))
	button.focus_entered.connect(_on_option_focus_changed.bind(button, true))
	button.focus_exited.connect(_on_option_focus_changed.bind(button, false))
	button.pressed.connect(_on_option_pressed.bind(button))
	return button


func _style_option(
	button: Button,
	font_size: int = 42,
	left_indent: float = 24.0,
	vertical_padding: float = 8.0
) -> void:
	button.add_theme_font_override("font", _cover_font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_focus_color", OCHRE_FOCUS)
	button.add_theme_color_override("font_hover_color", CREAM_HOVER)
	button.add_theme_color_override("font_pressed_color", OCHRE_PRESSED)
	button.add_theme_color_override("font_hover_pressed_color", OCHRE_PRESSED)
	button.add_theme_color_override("font_disabled_color", Color("999b77"))
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		button.add_theme_stylebox_override(
			String(state),
			_option_stylebox(state, left_indent, vertical_padding)
		)


func _option_stylebox(
	state: StringName,
	left_indent: float = 24.0,
	vertical_padding: float = 8.0
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.content_margin_left = left_indent
	box.content_margin_right = 18.0
	box.content_margin_top = vertical_padding
	box.content_margin_bottom = vertical_padding
	box.border_width_left = 4
	box.border_width_bottom = 1
	box.corner_radius_top_left = 5
	box.corner_radius_top_right = 2
	box.corner_radius_bottom_left = 2
	box.corner_radius_bottom_right = 10
	box.anti_aliasing = true

	match state:
		&"hover":
			box.bg_color = INK_PANEL
			box.border_color = GOLD_BORDER
			box.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
			box.shadow_size = 8
			box.shadow_offset = Vector2(0.0, 4.0)
		&"focus":
			box.bg_color = INK_PANEL
			box.border_color = OCHRE_FOCUS
			box.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
			box.shadow_size = 7
			box.shadow_offset = Vector2(0.0, 3.0)
		&"pressed", &"hover_pressed":
			box.bg_color = INK_PRESSED
			box.border_color = OCHRE_PRESSED
			box.content_margin_top = vertical_padding + 2.0
			box.content_margin_bottom = maxf(0.0, vertical_padding - 2.0)
			box.shadow_color = Color(0.0, 0.0, 0.0, 0.18)
			box.shadow_size = 4
			box.shadow_offset = Vector2(0.0, 2.0)
		&"disabled":
			box.bg_color = Color(0.12, 0.14, 0.06, 0.20)
			box.border_color = Color(0.65, 0.66, 0.40, 0.10)
		_:
			box.bg_color = Color(0.06, 0.075, 0.025, 0.04)
			box.border_color = Color(0.86, 0.82, 0.50, 0.12)
	return box


func _on_root_resized() -> void:
	if is_instance_valid(_menu):
		_layout_menu(false)


func _layout_menu(animated: bool) -> void:
	var top_level_count := OPTION_TEXTS.size()
	var outer_gaps := top_level_count - 1 + (1 if _chapters_expanded else 0)
	var content_height := float(top_level_count) * OPTION_HEIGHT + float(outer_gaps) * float(MENU_SEPARATION)
	if _chapters_expanded:
		var chapter_count := CHAPTER_TEXTS.size()
		content_height += float(chapter_count) * CHAPTER_OPTION_HEIGHT
		content_height += float(chapter_count - 1) * float(CHAPTER_SEPARATION)

	var target_top := maxf(24.0, round((get_viewport_rect().size.y - content_height) * 0.5))
	var target_bottom := target_top + content_height
	if _menu_layout_tween != null and _menu_layout_tween.is_valid():
		_menu_layout_tween.kill()
	if not animated or not is_inside_tree():
		_menu.offset_top = target_top
		_menu.offset_bottom = target_bottom
		_menu_layout_tween = null
		return

	_menu_layout_tween = create_tween()
	_menu_layout_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_menu_layout_tween.set_parallel(true)
	_menu_layout_tween.tween_property(_menu, "offset_top", target_top, 0.18)
	_menu_layout_tween.tween_property(_menu, "offset_bottom", target_bottom, 0.18)


func _update_menu_focus_neighbors() -> void:
	var chapters_button := _menu.get_node("Chapters") as Button
	var settings_button := _menu.get_node("Settings") as Button
	if _chapters_expanded:
		chapters_button.focus_neighbor_bottom = NodePath("../ChapterList/Chapter1")
		settings_button.focus_neighbor_top = NodePath("../ChapterList/Chapter4")
	else:
		chapters_button.focus_neighbor_bottom = NodePath("../Settings")
		settings_button.focus_neighbor_top = NodePath("../Chapters")


func _set_chapters_expanded(expanded: bool, animated: bool = true) -> void:
	_chapters_expanded = expanded
	_chapter_list.visible = expanded
	_update_menu_focus_neighbors()
	_layout_menu(animated)


func _build_credits() -> void:
	_credits = CREDITS_ICON_SCRIPT.new() as TextureButton
	_credits.name = "Credits"
	_credits.anchor_left = 1.0
	_credits.anchor_right = 1.0
	_credits.anchor_top = 1.0
	_credits.anchor_bottom = 1.0
	_credits.offset_left = -103.0
	_credits.offset_top = -126.0
	_credits.offset_right = -24.0
	_credits.offset_bottom = -25.0
	_credits.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_credits.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_credits.focus_mode = Control.FOCUS_ALL
	_credits.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_credits.focus_neighbor_top = NodePath("../Menu/Exit")
	_credits.focus_next = NodePath("../Menu/StartGame")
	_credits.focus_previous = NodePath("../Menu/Exit")
	_credits.set_meta("navigation_enabled", false)
	_credits.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var caption := Label.new()
	caption.name = "Caption"
	caption.visible = false
	caption.offset_left = -115.0
	caption.offset_top = -37.0
	caption.offset_right = 78.0
	caption.offset_bottom = -3.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.text = tr("Credits")
	caption.set_meta("source_text", "Credits")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption.add_theme_font_override("font", _cover_font)
	caption.add_theme_font_size_override("font_size", 20)
	caption.add_theme_color_override("font_color", CREAM_HOVER)
	caption.add_theme_color_override("font_outline_color", Color("29301b"))
	caption.add_theme_constant_override("outline_size", 5)
	_credits.add_child(caption)

	add_child(_credits)
	_credits.pressed.connect(_on_credits_pressed)


func _build_audio() -> void:
	for index in 3:
		var player := AudioStreamPlayer.new()
		player.name = "ClickAudio%d" % (index + 1)
		player.stream = CLICK_SOUND
		add_child(player)
		_click_players.append(player)


func _setup_inputs() -> void:
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	for key in [KEY_ESCAPE]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event("pause", event):
			InputMap.action_add_event("pause", event)


func _build_theme() -> Theme:
	var result := Theme.new()
	result.default_font = Localizer.body_font()
	result.default_font_size = 22
	result.set_color("font_color", "Label", CREAM)
	result.set_color("font_color", "Button", CREAM)
	result.set_color("font_hover_color", "Button", Color.WHITE)
	result.set_color("font_pressed_color", "Button", GOLD)
	result.set_color("font_disabled_color", "Button", Color("747852"))
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.25, 0.3, 0.13, 0.4) if style_name == "normal" else Color(0.37, 0.4, 0.21, 0.8)
		if style_name == "disabled":
			box.bg_color = Color(0.2, 0.23, 0.1, 0.25)
		box.border_color = GOLD if style_name in ["hover", "focus"] else Color(0.65, 0.66, 0.4, 0.18)
		box.border_width_bottom = 2
		box.content_margin_left = 22
		box.content_margin_right = 22
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		box.corner_radius_top_left = 4
		box.corner_radius_bottom_right = 4
		result.set_stylebox(style_name, "Button", box)
	result.set_type_variation("CoverOption", "Button")
	var paper := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		result.set_stylebox(state_name, "CoverOption", paper)
	result.set_font("font", "CoverOption", Localizer.cover_option_font())
	result.set_font_size("font_size", "CoverOption", 42)
	result.set_color("font_color", "CoverOption", Color("eee9b1"))
	result.set_color("font_focus_color", "CoverOption", Color("ffad69"))
	result.set_color("font_hover_color", "CoverOption", Color("ffc68a"))
	result.set_color("font_pressed_color", "CoverOption", Color("f18a47"))
	result.set_color("font_hover_pressed_color", "CoverOption", Color("f18a47"))
	result.set_color("font_disabled_color", "CoverOption", Color("999b77"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("303820")
	panel.border_color = Color("7d8354")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(30)
	result.set_stylebox("panel", "PanelContainer", panel)
	return result


func _label(text: String, font_size: int = 22, color: Color = CREAM) -> Label:
	var label := Label.new()
	label.text = tr(text)
	label.set_meta("source_text", text)
	label.set_meta("heading", font_size >= 28)
	label.add_theme_font_override("font", Localizer.title_font() if font_size >= 28 else Localizer.body_font())
	label.theme = theme
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = tr(text)
	button.set_meta("source_text", text)
	button.custom_minimum_size = Vector2(0, 54)
	button.theme = theme
	button.pressed.connect(
		func():
			_play_click()
			action.call()
	)
	return button


func _clear_overlay() -> void:
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()
		overlay = null
	current_menu = ""


func _settings(origin: String) -> void:
	menu_origin = origin
	SettingsView.build(self, origin)


func _pause() -> void:
	_clear_overlay()


func _controls(origin: String = "pause") -> void:
	var box: VBoxContainer = PaintedMenu.reading_column(self, "Controls", "controls")
	overlay.set_meta("controls_origin", origin)
	_add_wrapped(
		box,
		"A / D or Arrow Keys   —   Move\nHold Shift   —   Girl's running stride\nSpace   —   Girl jumps; robot cannot jump\nTab   —   Switch companion\nE   —   Interact / install a fragment\nHold E near robot   —   Wake / wind for 2 seconds\nF   —   Follow / wait after installing the first fragment\nQ   —   Play / stop after installing the second fragment\nR   —   Recover both companions safely\nM   —   View the original map\nEsc   —   Pause",
		22
	)
	_add_wrapped(
		box,
		"B   —   Open the music box     /     Left click   —   Advance dialogue",
		22
	)
	_add_wrapped(
		box,
		"Stand on the robot to reach higher ledges. Recovery keeps permanent progress. After the tutorial, press E as the girl on the right-hand path to enter the Eco-Park.",
		18
	)
	box.add_child(_button("Back", func(): _close_controls(origin)))
	PaintedMenu.reading_lettering(box)


func _close_controls(origin: String) -> void:
	if origin == "settings":
		_settings(menu_origin)
	elif origin == "title":
		_settings("title")
	else:
		_pause()


func _add_wrapped(box: VBoxContainer, text: String, size: int = 21) -> Label:
	var label := _label(text, size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 550
	box.add_child(label)
	return label


func _slider(box: VBoxContainer, title: String, key: String) -> void:
	var row := HBoxContainer.new()
	var label := _label(title, 20)
	label.custom_minimum_size.x = 230
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.01
	slider.value = float(settings_data[key])
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.x = 300
	row.add_child(slider)
	var value := _label("%d%%" % int(slider.value * 100), 18)
	value.custom_minimum_size.x = 55
	row.add_child(value)
	slider.value_changed.connect(
		func(v: float):
			settings_data[key] = v
			value.text = "%d%%" % int(v * 100)
			_apply_settings()
			_save_settings()
	)
	box.add_child(row)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		for key in settings_data:
			settings_data[key] = config.get_value("settings", key, settings_data[key])
	if not config.has_section_key("settings", "display_mode"):
		settings_data.display_mode = "fullscreen" if config.get_value("settings", "fullscreen", false) else "windowed"
	if not DISPLAY_MODES.has(settings_data.display_mode):
		settings_data.display_mode = "windowed"
	settings_data.resolution = clampi(int(settings_data.resolution), 0, WINDOW_SIZES.size() - 1)
	_apply_settings()
	Localizer.set_language(str(settings_data.language))
	theme = _build_theme()
	_apply_display()


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if settings_data.display_mode == "fullscreen":
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	window.borderless = settings_data.display_mode == "borderless"
	window.size = WINDOW_SIZES[settings_data.resolution]


func _apply_settings() -> void:
	var level := maxf(
		float(settings_data.master) * float(settings_data.effects) * float(not bool(settings_data.mute)),
		0.0001
	)
	var effects_db := linear_to_db(level)
	for player in _click_players:
		player.volume_db = effects_db


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in settings_data:
		config.set_value("settings", key, settings_data[key])
	config.save(SETTINGS_PATH)


func _set_language(code: String) -> void:
	settings_data.language = "zh_CN" if code.begins_with("zh") else "en"
	Localizer.set_language(str(settings_data.language))
	theme = _build_theme()
	_save_settings()
	_refresh_title_ui()
	if current_menu == "settings":
		_settings(menu_origin)
	elif current_menu == "controls":
		_controls(str(overlay.get_meta("controls_origin", "settings")))


func _refresh_title_ui() -> void:
	_cover_font = Localizer.cover_option_font()
	for button in _option_buttons:
		_refresh_option_button(button)
	for button in _chapter_buttons:
		_refresh_option_button(button)
	var caption := _credits.get_node("Caption") as Label
	var caption_source := str(caption.get_meta("source_text", "Credits"))
	caption.text = tr(caption_source)
	caption.add_theme_font_override("font", _cover_font)
	_credits.accessibility_name = tr("Credits")


func _refresh_option_button(button: Button) -> void:
	button.text = tr(str(button.get_meta("source_text", "")))
	button.add_theme_font_override("font", _cover_font)


func _play_intro() -> void:
	for index in _option_buttons.size():
		var button := _option_buttons[index]
		button.modulate.a = 0.0
		var button_tween := create_tween()
		button_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		button_tween.tween_interval(0.16 + index * 0.055)
		button_tween.tween_property(button, "modulate:a", 1.0, 0.30)

	var credits_tween := create_tween()
	credits_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	credits_tween.tween_interval(0.42)
	credits_tween.tween_property(_credits, "modulate:a", 1.0, 0.32)


func _update_button_pivot(button: Button) -> void:
	button.pivot_offset = button.size * 0.5


func _on_option_hover_changed(button: Button, _hovered: bool) -> void:
	_animate_button_scale(button, _option_rest_scale(button), 0.14)


func _on_option_focus_changed(button: Button, _focused: bool) -> void:
	_animate_button_scale(button, _option_rest_scale(button), 0.14)


func _option_rest_scale(button: Button) -> Vector2:
	var emphasis := button.has_focus() or button.is_hovered()
	return Vector2.ONE * (1.012 if emphasis else 1.0)


func _kill_button_tween(instance_id: int) -> void:
	if _button_tweens.has(instance_id):
		var previous = _button_tweens.get(instance_id)
		if previous != null:
			previous.kill()
		_button_tweens.erase(instance_id)


func _animate_button_scale(button: Button, target: Vector2, duration: float) -> void:
	var instance_id := button.get_instance_id()
	_kill_button_tween(instance_id)
	button.pivot_offset = button.size * 0.5
	var tween := create_tween()
	_button_tweens[instance_id] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target, duration)


func _bounce_button(button: Button) -> void:
	var instance_id := button.get_instance_id()
	_kill_button_tween(instance_id)
	button.pivot_offset = button.size * 0.5
	var tween := create_tween()
	_button_tweens[instance_id] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * 0.972, 0.055)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", _option_rest_scale(button), 0.20)


func _on_option_pressed(button: Button) -> void:
	_last_clicked = str(button.name)
	_click_count += 1
	_play_click()
	_bounce_button(button)
	match button.name:
		&"Chapters":
			_set_chapters_expanded(not _chapters_expanded)
		&"Chapter3":
			_open_act3()
		&"Settings":
			_settings("title")
		&"Exit":
			_quit_game()


func _open_act3() -> void:
	get_tree().change_scene_to_file("res://scenes/act3_rule.tscn")


func _on_credits_pressed() -> void:
	_last_clicked = "Credits"
	_click_count += 1
	_play_click()
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_credits, "modulate", Color(1.0, 0.88, 0.68, 1.0), 0.05)
	tween.tween_property(_credits, "modulate", Color.WHITE, 0.18)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or current_menu.is_empty():
		return
	get_viewport().set_input_as_handled()
	if current_menu == "controls":
		_close_controls(str(overlay.get_meta("controls_origin", "settings")))
	else:
		_clear_overlay()


func _quit_game() -> void:
	if _is_quitting:
		return
	_is_quitting = true
	_save_settings()
	for player in _click_players:
		player.stop()
	await get_tree().create_timer(0.08, true).timeout
	get_tree().quit()


func _play_click() -> void:
	if _click_players.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - _last_click_msec < CLICK_REPEAT_GUARD_MSEC:
		return
	_last_click_msec = now
	var player := _click_players[_next_click_player]
	_next_click_player = (_next_click_player + 1) % _click_players.size()
	player.stop()
	player.play()
	_sound_started_count += 1


func _button_ui_state(button: Button) -> Dictionary:
	return {
		"name": str(button.name),
		"text": button.text,
		"disabled": button.disabled,
		"visible": button.is_visible_in_tree(),
		"focused": button.has_focus(),
		"navigation_enabled": bool(button.get_meta("navigation_enabled", false)),
		"rect": [
			button.global_position.x,
			button.global_position.y,
			button.size.x,
			button.size.y,
		],
	}


func get_ui_state() -> Dictionary:
	var buttons: Array[Dictionary] = []
	for button in _option_buttons:
		buttons.append(_button_ui_state(button))
	var chapter_buttons: Array[Dictionary] = []
	for button in _chapter_buttons:
		chapter_buttons.append(_button_ui_state(button))

	var active_audio_players := 0
	for player in _click_players:
		if player.playing:
			active_audio_players += 1

	return {
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "",
		"scene_instance_id": get_tree().current_scene.get_instance_id() if get_tree().current_scene != null else 0,
		"background": "",
		"background_color": "#" + _background.color.to_html(false),
		"logo": "",
		"logo_rect": [],
		"menu_rect": [
			_menu.global_position.x,
			_menu.global_position.y,
			_menu.size.x,
			_menu.size.y,
		],
		"credits_rect": [
			_credits.global_position.x,
			_credits.global_position.y,
			_credits.size.x,
			_credits.size.y,
		],
		"credits_caption_visible": _credits.get_node("Caption").visible,
		"buttons": buttons,
		"chapter_buttons": chapter_buttons,
		"chapters_expanded": _chapters_expanded,
		"navigation_enabled": true,
		"current_menu": current_menu,
		"overlay_active": is_instance_valid(overlay) and overlay.visible,
		"exit_uses_quit": true,
		"click_count": _click_count,
		"sound_started_count": _sound_started_count,
		"last_clicked": _last_clicked,
		"click_stream": CLICK_SOUND.resource_path,
		"click_stream_length": CLICK_SOUND.get_length(),
		"click_volume_db": _click_players[0].volume_db if not _click_players.is_empty() else -80.0,
		"active_audio_players": active_audio_players,
		"viewport_rect": [
			get_viewport_rect().position.x,
			get_viewport_rect().position.y,
			get_viewport_rect().size.x,
			get_viewport_rect().size.y,
		],
	}
