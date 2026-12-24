class_name WindowChrome
extends Control
## 无边框窗口的自绘像素标题条：
## - 关闭系统默认 Win 边框，改用本控件的铜色像素条 + 最小化/最大化/关闭三枚按钮
## - 顶部 34px 整条可拖动窗口；双击整条 = 最大化/还原
## - 默认半透明，鼠标进入顶部条时亮起（不压画面）

const BAR_H := 34.0
const BTN_W := 32.0
const BTN_H := 24.0
const GAP := 6.0
const MARGIN_R := 12.0
const MARGIN_T := 6.0

var _drag := false
var _grab := Vector2i.ZERO
var _hot := -1
var _pressed := -1
var _in_bar := false
var _t := 0.0


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1920, BAR_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 900
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	mouse_entered.connect(_on_bar_enter)
	mouse_exited.connect(_on_bar_exit)


func _on_bar_enter() -> void:
	_in_bar = true
	queue_redraw()


func _on_bar_exit() -> void:
	_in_bar = false
	_hot = -1
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _hot >= 0 or _in_bar:
		queue_redraw()


func _btn_rect(i: int) -> Rect2:
	var x := 1920.0 - MARGIN_R - (3 - i) * (BTN_W + GAP)
	return Rect2(x, MARGIN_T, BTN_W, BTN_H)


func _btn_at(pos: Vector2) -> int:
	for i in range(3):
		if _btn_rect(i).has_point(pos):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var n := _btn_at(event.position)
		if n != _hot:
			_hot = n
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if n >= 0 else Control.CURSOR_ARROW
			queue_redraw()
		if _drag:
			DisplayServer.window_set_position(DisplayServer.mouse_get_position() - _grab)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var idx := _btn_at(event.position)
		if event.pressed:
			if idx >= 0:
				_pressed = idx
				queue_redraw()
			elif event.double_click:
				_toggle_max()
			else:
				_drag = true
				_grab = DisplayServer.mouse_get_position() - DisplayServer.window_get_position()
		else:
			if idx >= 0 and idx == _pressed:
				_activate(idx)
			_pressed = -1
			_drag = false
			queue_redraw()
		return


func _toggle_max() -> void:
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_MAXIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


func _activate(i: int) -> void:
	if i == 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	elif i == 1:
		_toggle_max()
	else:
		get_tree().quit()


func _draw() -> void:
	var a := 0.80 if not _in_bar else 1.0
	var base: Color = UIKit.C["ink3"]
	var edge: Color = UIKit.C["copper"]
	var glyph: Color = UIKit.C["text"]
	# 顶部整条：常态近乎隐形，只留极淡的墨底，避免压住主视觉
	var band := Color(base.r, base.g, base.b, 0.14 * a)
	draw_rect(Rect2(0, 0, 1920, BAR_H), band)
	# 左上角一小截铜色断线，读作"可拖窗"的把手
	draw_rect(Rect2(0, 1, 84, 1), Color(edge.r, edge.g, edge.b, 0.34 * a))
	# 三枚按钮共用一块不透明底板（铜框墨底），读作系统窗口控件而不是游戏 UI
	var r0 := _btn_rect(0)
	var plate := Rect2(r0.position.x - 7, 3, BTN_W * 3 + GAP * 2 + 14, BAR_H - 7)
	draw_rect(plate.grow(1), Color(0.02, 0.015, 0.012, 0.85 * a))
	draw_rect(plate, Color(base.r, base.g, base.b, 0.97 * a))
	draw_rect(plate, Color(edge.r, edge.g, edge.b, 0.85 * a), false, 1.0)
	draw_rect(Rect2(plate.position.x + 1, plate.position.y + 1, plate.size.x - 2, 1),
			Color(0.24, 0.15, 0.11, 0.9 * a))
	for i in range(3):
		var r := _btn_rect(i)
		var hot := (_hot == i)
		var down := (_pressed == i)
		if down:
			r.position.y += 1.0
		if hot:
			draw_rect(r, Color(edge.r, edge.g, edge.b, 0.26 * a))
			draw_rect(r, Color(edge.r, edge.g, edge.b, 0.45 * a), false, 1.0)
		var gc: Color = Color(glyph.r, glyph.g, glyph.b, (1.0 if hot else 0.78) * a)
		if i == 2:
			_glyph_close(r, Color(0.96, 0.58, 0.46, 1.0 * a) if hot else gc)
		elif i == 0:
			_glyph_min(r, gc)
		else:
			_glyph_max(r, gc)


func _glyph_min(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x + 10, r.position.y + 12, 12, 2), c)


func _glyph_max(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x + 10, r.position.y + 7, 12, 10), c, false, 1.0)
	draw_rect(Rect2(r.position.x + 10, r.position.y + 7, 12, 1), c)


func _glyph_close(r: Rect2, c: Color) -> void:
	var x := r.position.x + 11.0
	var y := r.position.y + 8.0
	for k in range(10):
		draw_rect(Rect2(x + k, y + k, 2, 2), c)
		draw_rect(Rect2(x + 9 - k, y + k, 2, 2), c)
