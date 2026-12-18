extends TextureButton

const INK := Color("40432c")
const PAPER := Color("e3dfaa")
const SAGE := Color("b6bd92")
const OCHRE := Color("d8894e")

const BACK := [
	Vector2(33, 51), Vector2(35, 43), Vector2(40, 39), Vector2(47, 36),
	Vector2(48, 32), Vector2(44, 28), Vector2(42, 22), Vector2(43, 14),
	Vector2(47, 9), Vector2(53, 7), Vector2(59, 8), Vector2(64, 13),
	Vector2(65, 19), Vector2(64, 25), Vector2(61, 29), Vector2(57, 32),
	Vector2(58, 36), Vector2(65, 38), Vector2(71, 43), Vector2(74, 52),
	Vector2(73, 58), Vector2(54, 59), Vector2(36, 58),
]

const FRONT := [
	Vector2(4, 64), Vector2(6, 54), Vector2(11, 49), Vector2(20, 45),
	Vector2(22, 42), Vector2(22, 39), Vector2(18, 36), Vector2(15, 30),
	Vector2(15, 22), Vector2(18, 17), Vector2(24, 14), Vector2(31, 15),
	Vector2(36, 18), Vector2(39, 24), Vector2(38, 31), Vector2(35, 36),
	Vector2(31, 39), Vector2(31, 43), Vector2(39, 46), Vector2(47, 51),
	Vector2(51, 60), Vector2(52, 67), Vector2(33, 69), Vector2(17, 68),
	Vector2(4, 67),
]


func _ready() -> void:
	mouse_entered.connect(_highlight)
	mouse_exited.connect(_highlight)
	focus_entered.connect(_highlight)
	focus_exited.connect(_highlight)
	_highlight()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		accessibility_name = tr("Credits")


func _highlight() -> void:
	$Caption.visible = is_hovered() or has_focus()
	accessibility_name = tr("Credits")
	queue_redraw()


func _draw() -> void:
	var active := is_hovered() or has_focus()
	var origin := (size - Vector2(79, 76)) * 0.5
	draw_set_transform(origin + Vector2.UP * (3 if active else 0))
	_inked_shape(PackedVector2Array(BACK), SAGE.lightened(0.1) if active else SAGE)
	draw_polyline(
		PackedVector2Array([Vector2(47, 37), Vector2(51, 43), Vector2(58, 37)]),
		INK,
		2.0,
		true
	)
	_inked_shape(PackedVector2Array(FRONT), PAPER.lightened(0.1) if active else PAPER)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(19, 46), Vector2(24, 48), Vector2(32, 44),
			Vector2(36, 46), Vector2(28, 52), Vector2(24, 58),
		]),
		OCHRE
	)
	draw_polyline(
		PackedVector2Array([Vector2(13, 59), Vector2(14, 56), Vector2(16, 54)]),
		INK,
		1.5,
		true
	)


func _inked_shape(outline: PackedVector2Array, paper: Color) -> void:
	draw_colored_polygon(outline, paper)
	outline.append(outline[0])
	draw_polyline(outline, INK, 2.4, true)
