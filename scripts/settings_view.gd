extends RefCounted

const PaintedMenu := preload("res://scripts/painted_menu.gd")
const ART := "res://assets/art/settings/"
const LETTERING: Font = preload("res://assets/fonts/Xiaolai-Regular.ttf")


static func apply_lettering(page: Control) -> void:
	for item in page.find_children("*", "Control", true, false):
		if item is Label or item is BaseButton:
			item.add_theme_font_override("font", LETTERING)
		if item is OptionButton:
			var popup: PopupMenu = item.get_popup()
			var popup_theme := Theme.new()
			popup_theme.set_font("font", "PopupMenu", LETTERING)
			popup_theme.set_font_size("font_size", "PopupMenu", 22)
			popup.theme = popup_theme


static func skin(name: String, margin: float = 0.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(ART + "ui_" + name + ".svg")
	box.set_content_margin_all(margin)
	return box


static func choice(
	app: Node,
	parent: VBoxContainer,
	caption: String,
	id: String,
	options: Array,
	selected: int,
	callback: Callable
) -> OptionButton:
	var row := HBoxContainer.new()
	var label: Label = app._label(caption, 22)
	label.custom_minimum_size.x = 202
	row.add_child(label)
	var field := OptionButton.new()
	field.name = id
	field.custom_minimum_size = Vector2(322, 46)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var background := skin("field", 9)
	for state in ["normal", "hover", "pressed", "disabled"]:
		field.add_theme_stylebox_override(state, background)
	field.add_theme_icon_override(
		"arrow",
		ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	)
	for item in options:
		field.add_item(app.tr(item))
	field.select(selected)
	field.item_selected.connect(callback)
	row.add_child(field)
	parent.add_child(row)
	return field


static func build(app: Node, origin: String) -> void:
	var controls := PaintedMenu.reading_column(app, "Game Settings", "settings", "设置")
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 14)

	var language := choice(
		app,
		controls,
		"Language",
		"LanguageOption",
		["English", "简体中文"],
		int(app.Localizer.is_chinese()),
		func(index: int): app._set_language("zh_CN" if index == 1 else "en")
	)
	var mode := choice(
		app,
		controls,
		"Display mode",
		"DisplayModeOption",
		["Windowed", "Borderless window", "Fullscreen"],
		app.DISPLAY_MODES.find(app.settings_data.display_mode),
		func(index: int):
			app.settings_data.display_mode = app.DISPLAY_MODES[index]
			app._apply_display()
			app._save_settings()
	)
	var sizes := choice(
		app,
		controls,
		"Resolution",
		"ResolutionOption",
		["1280 × 720", "1600 × 900", "1920 × 1080"],
		app.settings_data.resolution,
		func(index: int):
			app.settings_data.resolution = index
			app._apply_display()
			app._save_settings()
	)
	sizes.disabled = app.settings_data.display_mode == "fullscreen"
	mode.item_selected.connect(func(index: int): sizes.disabled = app.DISPLAY_MODES[index] == "fullscreen")

	for item in [["Master volume", "master"], ["Music", "music"], ["Sound effects", "effects"]]:
		app._slider(controls, item[0], item[1])
		var slider := controls.get_child(-1).get_child(1) as HSlider
		slider.add_theme_stylebox_override("slider", skin("track", 4))
		for style in ["grabber_area", "grabber_area_highlight"]:
			slider.add_theme_stylebox_override(style, skin("fill", 4))
		for icon in ["grabber", "grabber_highlight"]:
			slider.add_theme_icon_override(icon, load(ART + "ui_handle.svg"))

	var mute := CheckButton.new()
	mute.text = app.tr("Mute all audio")
	mute.button_pressed = app.settings_data.mute
	mute.toggled.connect(
		func(value: bool):
			app.settings_data.mute = value
			app._apply_settings()
			app._save_settings()
	)
	controls.add_child(mute)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	controls.add_child(actions)
	var back: Button = app._button(
		"Back",
		func():
			if origin == "pause":
				app._pause()
			else:
				app._clear_overlay()
	)
	for action in [app._button("Controls", func(): app._controls("settings")), back]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.add_theme_stylebox_override("normal", skin("button", 10))
		actions.add_child(action)

	for label in controls.find_children("*", "Label", true, false):
		label.add_theme_color_override("font_color", Color("394329"))
	mute.add_theme_color_override("font_color", Color("29351d"))
	apply_lettering(app.overlay)
	language.grab_focus()
