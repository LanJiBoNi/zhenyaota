class_name PixelButton
extends Button
## 铜色像素按钮：全部自绘，风格统一

var font_size := 30
var style := "copper"   # copper / dark / gold / ghost / danger
var _down := false


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL   # 键盘/手柄可聚焦（Tab 循环，Enter 确认）
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for n in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(n, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	button_down.connect(func(): _down = true; queue_redraw())
	button_up.connect(func(): _down = false; queue_redraw())


func set_label(t: String) -> void:
	text = t
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var disabled_now := disabled
	var hover := is_hovered() and not disabled_now
	var press := (_down or button_pressed) and not disabled_now
	var body := Color("b5733c")
	var hi := Color("e8a660")
	var lo := Color("7a4423")
	var txt := Color("2a160c")
	var border := Color("24140e")
	match style:
		"dark":
			body = Color("2a1c18"); hi = Color("6e3d1f"); lo = Color("150e0c"); txt = UIKit.C["text"]; border = Color("0d0807")
		"gold":
			body = Color("e0a64a"); hi = Color("ffe4a0"); lo = Color("a86a28"); txt = Color("2a160c")
		"ghost":
			body = Color("1a1418"); hi = Color("4a3a34"); lo = Color("0e0a0c"); txt = UIKit.C["text_dim"]; border = Color("2e2622")
		"danger":
			body = Color("a8402e"); hi = Color("e87a5a"); lo = Color("6e281e"); txt = Color("fff0d8")
		"green":
			body = Color("5f8a48"); hi = Color("9cc87a"); lo = Color("3c5c2e"); txt = Color("f4ffe8")
	if disabled_now:
		body = Color("3a3230"); hi = Color("4c4440"); lo = Color("262020"); txt = Color("7a7068")
	elif press:
		body = body.darkened(0.22); hi = body.lightened(0.1)
	elif hover:
		body = body.lightened(0.12); hi = hi.lightened(0.15)
	# 悬停外发光（三层柔光）
	if hover and not disabled_now:
		var gc: Color = hi if style != "dark" and style != "ghost" else Color("e09a55")
		draw_rect(Rect2(-5, -5, w + 10, h + 4), Color(gc.r, gc.g, gc.b, 0.16))
		draw_rect(Rect2(-2, -2, w + 4, h - 1), Color(gc.r, gc.g, gc.b, 0.26))

	var oy := 3.0 if press else 0.0
	if not press:
		# 底部厚度阴影
		draw_rect(Rect2(0, 6, w, h - 6), Color(0.02, 0.01, 0.02, 0.55))
		draw_rect(Rect2(4, h - 2, w - 8, 2), Color(0.02, 0.01, 0.02, 0.5))
	# 外框
	draw_rect(Rect2(0, oy, w, h - 6), border)
	# 主体
	var r := Rect2(3, oy + 3, w - 6, h - 12)
	draw_rect(r, body)
	# 斜面高光/阴影
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), hi)
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), hi.lerp(body, 0.45))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), lo)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 0), Vector2(3, r.size.y)), lo.lerp(body, 0.5))
	# 内描边
	draw_rect(Rect2(r.position + Vector2(6, 6), r.size - Vector2(12, 12)), body.darkened(0.12), false, 2.0)
	# 四角铆钉
	var riv_col := hi
	for cp in [Vector2(8, 8 + oy), Vector2(w - 14, 8 + oy), Vector2(8, h - 20 + oy), Vector2(w - 14, h - 20 + oy)]:
		draw_rect(Rect2(cp, Vector2(6, 6)), riv_col.darkened(0.15))
		draw_rect(Rect2(cp + Vector2(0, 3), Vector2(6, 3)), lo)
	# 文本
	var t := text
	var fs := font_size
	var sz := UIKit.text_size(t, fs)
	var base := Vector2((w - sz.x) * 0.5, oy + (h - 6 - (UIKit.font.get_ascent(fs) + UIKit.font.get_descent(fs))) * 0.5 + UIKit.font.get_ascent(fs) + 1)
	if style == "dark" or style == "ghost":
		draw_string(UIKit.font, base + Vector2(2, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
	draw_string(UIKit.font, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, txt)
	# 键盘焦点环（Tab / 手柄光标）
	if has_focus():
		var fc := Color("ffe4a0")
		draw_rect(Rect2(-6, -6, w + 12, h + 4), Color(fc.r, fc.g, fc.b, 0.16))
		draw_rect(Rect2(-3, -3, w + 6, h - 2), fc, false, 2.0)
		draw_rect(Rect2(-3, -3, 10, 3), Color("fff6d8"))
		draw_rect(Rect2(w - 7, -3, 10, 3), Color("fff6d8"))