extends Node
## 统一像素风格工具箱（autoload: UIKit）
## 铜色国风 · 48 色 · 1 逻辑像素 = 3 屏幕像素

const C := {
	"ink": Color("1a1210"),
	"ink2": Color("241914"),
	"ink3": Color("0f0a09"),
	"copper_dark": Color("6e3d1f"),
	"copper": Color("b5733c"),
	"copper_hi": Color("e09a55"),
	"copper_lo": Color("8a4a26"),
	"gold": Color("e8c56a"),
	"text": Color("f0d9a8"),
	"text_dim": Color("b39a72"),
	"parch": Color("d9b98c"),
	"parch_dark": Color("a67c50"),
	"parch_ink": Color("2a1c12"),
	"hp": Color("c8452a"),
	"hp_hi": Color("f08a4a"),
	"shield": Color("5a8fb8"),
	"shield_hi": Color("8fc4e8"),
	"energy": Color("9b4a6e"),
	"energy_hi": Color("d87a9e"),
	"stamina": Color("b8622e"),
	"stamina_hi": Color("e8a050"),
	"good": Color("86c96e"),
	"bad": Color("e05a4a"),
}

const ELEM_ICON := {
	"metal": "ic_metal", "wood": "ic_wood", "water": "ic_water",
	"fire": "ic_fire", "earth": "ic_earth", "none": "ic_qi",
}

var font: Font
var _tex_cache: Dictionary = {}
var _icon_cache: Dictionary = {}
var _elem_cache: Dictionary = {}


func _ready() -> void:
	font = load("res://assets/fonts/pixel_font.fnt")
	# 字库已覆盖 GB2312 全集（6985 字形），不再回退系统宋体，避免细字混排


func col(key: String) -> Color:
	return C[key]


func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load("res://assets/" + path)
	return _tex_cache[path]


func icon(name: String) -> Texture2D:
	# 图标在 _draw() 里被高频取用：按名缓存，避免每次拼字符串 + 查纹理
	if not _icon_cache.has(name):
		_icon_cache[name] = tex("icons/%s.png" % name)
	return _icon_cache[name]


func element_icon(elem: String) -> Texture2D:
	if not _elem_cache.has(elem):
		_elem_cache[elem] = icon(ELEM_ICON.get(elem, "ic_qi"))
	return _elem_cache[elem]


func mk_label(text: String, fsize: int, color: Color = C["text"], with_shadow: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	if with_shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func put_label(parent: Node, text: String, pos: Vector2, fsize: int, color: Color = C["text"], with_shadow: bool = true) -> Label:
	var l := mk_label(text, fsize, color, with_shadow)
	l.position = pos
	parent.add_child(l)
	return l


func centering_label(parent: Node, text: String, rect: Rect2, fsize: int, color: Color = C["text"], with_shadow: bool = true) -> Label:
	var l := mk_label(text, fsize, color, with_shadow)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func put_tex(parent: Node, path: String, pos: Vector2, size: Vector2 = Vector2.ZERO) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex(path)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = pos
	if size != Vector2.ZERO:
		tr.size = size
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
	parent.add_child(tr)
	return tr


func put_icon(parent: Node, name: String, pos: Vector2, size: float = 48.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = icon(name)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = pos
	tr.size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	parent.add_child(tr)
	return tr


## 全屏底图
func put_bg(parent: Node, path: String) -> TextureRect:
	var tr := put_tex(parent, path, Vector2.ZERO, Vector2(1920, 1080))
	return tr


# ---------- 绘制工具 ----------
func text_size(text: String, fsize: int) -> Vector2:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)


func draw_text(ci: CanvasItem, text: String, pos: Vector2, fsize: int, color: Color, shadow: bool = true, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	if shadow:
		ci.draw_string(font, pos + Vector2(2, 2), text, align, width, fsize, Color(0, 0, 0, 0.72))
	ci.draw_string(font, pos, text, align, width, fsize, color)


func draw_text_c(ci: CanvasItem, text: String, center: Vector2, fsize: int, color: Color, shadow: bool = true) -> void:
	var sz := text_size(text, fsize)
	var asc := font.get_ascent(fsize)
	var desc := font.get_descent(fsize)
	var base := Vector2(center.x - sz.x * 0.5, center.y + (asc - desc) * 0.5)
	draw_text(ci, text, base, fsize, color, shadow)


func wrap_text(text: String, fsize: int, max_w: float) -> String:
	## 逐字换行（中文没有空格断点）
	var out := ""
	var line := ""
	for ch in text:
		if ch == "\n":
			out += line + "\n"
			line = ""
			continue
		var test := line + ch
		# 避头点：句末标点不单独起新行
		if ch in "。，、；：？！）》」』】…·.,;:?!)":
			line = test
		elif text_size(test, fsize).x > max_w and line != "":
			out += line + "\n"
			line = ch
		else:
			line = test
	out += line
	return out


## 铜色面板（像素直角 + 四角回纹）
func draw_panel(ci: CanvasItem, rect: Rect2, opts: Dictionary = {}) -> void:
	var fill: Color = opts.get("fill", C["ink2"])
	var border: Color = opts.get("border", C["copper"])
	var dark: Color = opts.get("dark", C["ink3"])
	var hi: Color = opts.get("hi", C["copper_hi"])
	var pad := int(opts.get("pad", 4))
	var corner: bool = opts.get("corner", true)
	var alpha: float = opts.get("alpha", 1.0)
	var f2 := fill
	f2.a *= alpha
	# 外描边 + 铜边 + 内描边 + 填充
	ci.draw_rect(rect, Color(dark.r, dark.g, dark.b, alpha))
	var r1 := rect.grow(-pad)
	ci.draw_rect(r1, border)
	# 顶部/左侧高光，底部/右侧阴影（2px 细铜边）
	ci.draw_rect(Rect2(r1.position, Vector2(r1.size.x, 2)), hi)
	ci.draw_rect(Rect2(r1.position, Vector2(2, r1.size.y)), hi.lerp(border, 0.45))
	ci.draw_rect(Rect2(r1.position + Vector2(0, r1.size.y - 3), Vector2(r1.size.x, 3)), border.darkened(0.5))
	ci.draw_rect(Rect2(r1.position + Vector2(r1.size.x - 3, 0), Vector2(3, r1.size.y)), border.darkened(0.5))
	var r2 := rect.grow(-(pad + 3))
	ci.draw_rect(r2, dark)
	var rf := r2.grow(-3)
	ci.draw_rect(rf, f2)
	# 内层质感：顶部微亮 + 底部微暗（暗棕底层次）
	ci.draw_rect(Rect2(rf.position, Vector2(rf.size.x, 2)), Color(1.0, 0.92, 0.8, 0.055 * alpha))
	ci.draw_rect(Rect2(rf.position + Vector2(0, rf.size.y - 18), Vector2(rf.size.x, 18)), Color(0.0, 0.0, 0.0, 0.12 * alpha))
	ci.draw_rect(Rect2(rf.position + Vector2(0, rf.size.y - 4), Vector2(rf.size.x, 4)), Color(0.0, 0.0, 0.0, 0.20 * alpha))
	# 内细线
	ci.draw_rect(Rect2(rf.position + Vector2(2, 2), rf.size - Vector2(4, 4)), Color(hi.r, hi.g, hi.b, 0.16 * alpha), false, 1.0)
	if corner and rf.size.x > 60 and rf.size.y > 60:
		# 四角角花：回纹 L 形双线 + 铆钉
		var L := 16.0
		var b := 4.0
		var c_hi := Color(hi.r, hi.g, hi.b, alpha)
		var c_mid := Color(border.r, border.g, border.b, alpha)
		var c_in := Color(dark.r, dark.g, dark.b, alpha)
		for cc in [[rf.position + Vector2(b, b), 1.0, 1.0],
				[Vector2(rf.end.x - b, rf.position.y + b), -1.0, 1.0],
				[Vector2(rf.position.x + b, rf.end.y - b), 1.0, -1.0],
				[rf.end - Vector2(b, b), -1.0, -1.0]]:
			var p: Vector2 = cc[0]
			var sx: float = cc[1]
			var sy: float = cc[2]
			# 外 L
			ci.draw_rect(Rect2(minf(p.x, p.x + sx * L), minf(p.y, p.y + sy * 2), L, 2), c_hi)
			ci.draw_rect(Rect2(minf(p.x, p.x + sx * 2), minf(p.y, p.y + sy * L), 2, L), c_mid)
			# 内 L（短）
			ci.draw_rect(Rect2(minf(p.x + sx * 6, p.x + sx * (6 + L - 8)), minf(p.y + sy * 6, p.y + sy * 8), L - 8, 2), c_mid)
			ci.draw_rect(Rect2(minf(p.x + sx * 6, p.x + sx * 8), minf(p.y + sy * 6, p.y + sy * (6 + L - 8)), 2, L - 8), c_mid)
			# 铆钉
			ci.draw_rect(Rect2(p.x - (0 if sx > 0 else 6), p.y - (0 if sy > 0 else 6), 6, 6), c_in)
			ci.draw_rect(Rect2(p.x - (0 if sx > 0 else 6) + 1, p.y - (0 if sy > 0 else 6) + 1, 4, 4), c_hi)


## 像素进度条
func draw_bar(ci: CanvasItem, rect: Rect2, ratio: float, c_lo: Color, c_hi: Color, bg: Color = Color("2a1c18")) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	ci.draw_rect(rect.grow(3), C["ink3"])
	ci.draw_rect(rect, bg)
	var inner := rect.grow(-3)
	if ratio > 0.0:
		var w := inner.size.x * ratio
		w = maxf(3.0, w)
		ci.draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), c_lo)
		ci.draw_rect(Rect2(inner.position, Vector2(w, maxf(3.0, inner.size.y * 0.4))), c_hi)
		ci.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 3), Vector2(w, 3)), c_lo.darkened(0.3))


## 状态小徽记（方形彩色边 + 单字 + 层数）
func draw_status_chip(ci: CanvasItem, rect: Rect2, key: String, val: int) -> void:
	var c: Color = G.STATUS_COLORS.get(key, C["gold"])
	ci.draw_rect(rect.grow(2), C["ink3"])
	ci.draw_rect(rect, c.darkened(0.55))
	ci.draw_rect(rect.grow(-3), c.darkened(0.3))
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), c)
	var nm: String = G.STATUS_NAMES.get(key, key)
	var ch: String = nm.substr(0, 1)
	draw_text_c(ci, ch, rect.get_center() + Vector2(0, -2), int(rect.size.y * 0.56), Color("fff0d8"))
	if val > 1 or key == "strength":
		draw_text_c(ci, str(val), rect.get_center() + Vector2(rect.size.x * 0.30, rect.size.y * 0.26), 16, Color("fff0d8"))


# ---------- 通用界面片段 ----------
func make_button(text: String, size: Vector2 = Vector2(340, 76), fsize: int = 30, style: String = "copper") -> PixelButton:
	var b := PixelButton.new()
	b.text = text
	b.size = size
	b.font_size = fsize
	b.style = style
	b.custom_minimum_size = size
	return b


## 顶部标题条（各功能界面通用）
func draw_screen_header(ci: CanvasItem, title: String, subtitle: String = "") -> void:
	# 顶部暗色压条
	ci.draw_rect(Rect2(0, 0, 1920, 130), Color(0.04, 0.03, 0.04, 0.72))
	ci.draw_rect(Rect2(0, 126, 1920, 3), C["copper_lo"])
	ci.draw_rect(Rect2(0, 129, 1920, 3), C["ink3"])
	draw_text_c(ci, title, Vector2(960, 56), 54, C["gold"])
	if subtitle != "":
		draw_text_c(ci, subtitle, Vector2(960, 104), 22, C["text_dim"])
		# 副标题两侧铜饰短线
		var sw: float = text_size(subtitle, 22).x
		var x0: float = 960.0 - sw * 0.5 - 30.0
		var x1: float = 960.0 + sw * 0.5 + 30.0
		ci.draw_rect(Rect2(x0 - 96, 103, 84, 2), Color(C["copper"].r, C["copper"].g, C["copper"].b, 0.75))
		ci.draw_rect(Rect2(x1 + 12, 103, 84, 2), Color(C["copper"].r, C["copper"].g, C["copper"].b, 0.75))
		ci.draw_rect(Rect2(x0 - 12, 99, 8, 8), C["copper_hi"])
		ci.draw_rect(Rect2(x1 + 4, 99, 8, 8), C["copper_hi"])


## 全屏半透明暗幕 + 面板
func make_overlay(parent: Node) -> Control:
	var ov := Control.new()
	ov.position = Vector2.ZERO
	ov.size = Vector2(1920, 1080)
	ov.z_index = 50
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.72)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(dim)
	parent.add_child(ov)
	return ov