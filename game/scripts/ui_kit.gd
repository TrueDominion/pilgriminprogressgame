class_name UiKit
## Direction C interface pieces (built by tools/build_ui_c.py into assets/ui/kit_c/):
## oak button plates, the parchment panel and the HUD plaque as 9-slices at 1 art px per
## view px; icons and touch controls at 2 art px per view px (drawn at 0.5 scale).

const DIR := "res://assets/ui/kit_c/"
const INK := Color("241a38")
const PARCHMENT := Color("f4ead5")
const GOLD := Color("ffd98a")


static func tex(name: String) -> Texture2D:
	var path := DIR + name + ".png"
	return load(path) if ResourceLoader.exists(path) else null


static func nine(name: String, margin: Vector4, content: Vector4) -> StyleBox:
	## margin and content are (left, top, right, bottom).
	var t := tex(name)
	if t == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


static func style_button(b: Button) -> void:
	## Oak plate; lit gold plate on hover, focus and press. Text in parchment, gold when lit.
	var plate := nine("plate", Vector4(7, 7, 7, 7), Vector4(10, 3, 10, 4))
	var lit := nine("plate_on", Vector4(7, 7, 7, 7), Vector4(10, 3, 10, 4))
	if plate == null or lit == null:
		return
	b.add_theme_stylebox_override("normal", plate)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.add_theme_stylebox_override("disabled", plate)
	b.add_theme_color_override("font_color", PARCHMENT)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_hover_pressed_color", GOLD)
	b.add_theme_color_override("font_outline_color", Color("1a1214"))
	b.add_theme_constant_override("outline_size", 2)


static func parchment() -> StyleBox:
	## Torn-edged parchment for dialogue and the pause card.
	return nine("parchment", Vector4(8, 8, 8, 8), Vector4(10, 7, 10, 7))


static func sprite(name: String) -> TextureRect:
	## A 2x-density icon drawn at half scale (its size is in view px).
	var r := TextureRect.new()
	r.texture = tex(name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if r.texture:
		r.custom_minimum_size = r.texture.get_size() * 0.5
		r.size = r.custom_minimum_size
	return r
