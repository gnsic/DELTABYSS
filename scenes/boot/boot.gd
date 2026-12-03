extends Control
## Temporary boot screen (milestone M0).
## Shows the build label so a tester on a phone can confirm which build is
## running (main or a PR preview). Replaced by the real title screen in M1.

const BG_COLOR := Color(0.02, 0.02, 0.05)
const FG_COLOR := Color(0.92, 0.92, 0.98)
const DIM_COLOR := Color(0.55, 0.55, 0.7)

var _marker: ColorRect
var _time := 0.0


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_add_label("DELTABYSS", 40, FG_COLOR, 150)
	_add_label("Altyapı testi — oyun henüz yapım aşamasında", 14, DIM_COLOR, 210)
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	_add_label("Derleme: " + version, 12, DIM_COLOR, 400)
	_add_label("Platform: %s · Ekran: %dx%d" % [OS.get_name(), 640, 480], 12, DIM_COLOR, 420)
	_add_label("Resmî değildir · Toby Fox ile bağlantısı yoktur", 10, DIM_COLOR, 450)

	# A small spinning square proves the main loop is running.
	_marker = ColorRect.new()
	_marker.color = FG_COLOR
	_marker.size = Vector2(16, 16)
	_marker.pivot_offset = Vector2(8, 8)
	_marker.position = Vector2(312, 290)
	add_child(_marker)


func _process(delta: float) -> void:
	_time += delta
	_marker.rotation = _time * 2.0


func _add_label(text: String, font_size: int, color: Color, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.position = Vector2(0, y)
	label.size = Vector2(640, font_size + 8)
	add_child(label)
	return label
