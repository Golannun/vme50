extends RefCounted
class_name OasisLocalization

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


static func _font(filename: String) -> Font:
	if not fonts.has(filename):
		fonts[filename] = load("res://assets/fonts/" + filename)
		if filename == "Xiaolai-Regular.ttf":
			fonts[filename].fallbacks = [_font("SourceHanSansSC-Regular.otf")]
	return fonts[filename]


static func body_font() -> Font:
	if is_chinese():
		return _font("Xiaolai-Regular.ttf")
	var font := _weighted("Nunito.ttf", 500.0)
	font.fallbacks = [_font("Xiaolai-Regular.ttf")]
	return font


static func title_font() -> Font:
	if is_chinese():
		return _font("Xiaolai-Regular.ttf")
	var font := _weighted("Fredoka.ttf", 600.0)
	font.fallbacks = [_font("Xiaolai-Regular.ttf")]
	return font


static func cover_option_font() -> Font:
	if not is_chinese():
		return _weighted("Fredoka.ttf", 700.0)
	if not fonts.has("cover_zh"):
		var ink := FontVariation.new()
		ink.base_font = _font("Xiaolai-Regular.ttf")
		ink.variation_embolden = 0.65
		ink.fallbacks = [_font("SourceHanSansSC-Regular.otf")]
		fonts["cover_zh"] = ink
	return fonts["cover_zh"]


static func _weighted(filename: String, weight: float) -> FontVariation:
	var key := filename + str(weight)
	if not fonts.has(key):
		var font := FontVariation.new()
		font.base_font = _font(filename)
		var server := TextServerManager.get_primary_interface()
		font.variation_opentype = {
			server.name_to_tag("wght"): weight,
			server.name_to_tag("wdth"): 100.0,
		}
		fonts[key] = font
	return fonts[key]
