extends RefCounted
class_name OasisLocalization

const FONT_PATH := "res://assets/fonts/FZQingKBYSJW-R.TTF"

static var initialized := false
static var fonts: Dictionary = {}


static func initialize() -> void:
	if initialized:
		return
	initialized = true
	var path := "res://data/localization/ui.json"
	if not FileAccess.file_exists(path):
		return
	var entries: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var translation := Translation.new()
	translation.locale = "zh_CN"
	for source in entries:
		translation.add_message(source, str(entries[source]))
	TranslationServer.add_translation(translation)


static func is_chinese() -> bool:
	return TranslationServer.get_locale().begins_with("zh")


static func set_language(locale: String) -> void:
	initialize()
	TranslationServer.set_locale("zh_CN" if locale.begins_with("zh") else "en")


static func _font() -> Font:
	if not fonts.has("default"):
		fonts["default"] = load(FONT_PATH)
	return fonts["default"]


static func body_font() -> Font:
	return _font()


static func title_font() -> Font:
	return _emboldened("title", 0.35)


static func cover_option_font() -> Font:
	return _emboldened("cover", 0.65)


static func _emboldened(key: String, amount: float) -> FontVariation:
	if not fonts.has(key):
		var font := FontVariation.new()
		font.base_font = _font()
		font.variation_embolden = amount
		fonts[key] = font
	return fonts[key]
