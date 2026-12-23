class_name CardTooltip
extends Control
## 卡牌悬停说明面板：完整描述 + 类型/五行/克制提示

var entry: Dictionary = {}
var extra_line := ""
const W := 350.0
var _h := 200.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 80


func show_card(e: Dictionary, extra: String = "") -> void:
	entry = e
	extra_line = extra
	_layout_size()
	visible = true
	queue_redraw()


func hide_card() -> void:
	visible = false


func _layout_size() -> void:
	if entry.is_empty():
		return
	var cdef: Dictionary = G.card_def(entry["id"])
	var desc: String = G.card_desc(entry)
	var wrapped: String = UIKit.wrap_text(desc, 24, W - 44.0)
	var lines := wrapped.split("\n").size()
	var extra := 0
	if extra_line != "":
		extra = 32
	_h = 66.0 + 30.0 + lines * 30.0 + extra + 26.0
	size = Vector2(W, _h)


func _draw() -> void:
	if entry.is_empty():
		return
	var cdef: Dictionary = G.card_def(entry["id"])
	var elem: String = cdef["element"]
	var ecol: Color = G.ELEMENT_COLORS.get(elem, UIKit.C["text"])
	UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {
		"fill": UIKit.C["ink2"], "border": UIKit.C["copper"], "hi": UIKit.C["copper_hi"],
		"dark": UIKit.C["ink3"], "pad": 4, "corner": true, "alpha": 0.97,
	})
	# 标题
	UIKit.draw_text(self, G.card_display_name(entry), Vector2(24, 48), 30, UIKit.C["gold"])
	# 类型 / 五行 / 费用
	var type_name: String = G.TYPE_NAMES.get(cdef["type"], "")
	var info := "%s行 · %s牌 · 耗灵力 %d" % [G.ELEMENT_NAMES[elem], type_name, int(cdef["cost"])]
	UIKit.draw_text(self, info, Vector2(24, 82), 20, ecol.lightened(0.1))
	# 分割线
	draw_rect(Rect2(22, 92, W - 44, 2), UIKit.C["copper_lo"])
	# 描述
	var wrapped: String = UIKit.wrap_text(G.card_desc(entry), 24, W - 44.0)
	var ty := 128.0
	for ln in wrapped.split("\n"):
		UIKit.draw_text(self, ln, Vector2(24, ty), 24, UIKit.C["text"], false)
		ty += 30.0
	if extra_line != "":
		UIKit.draw_text(self, extra_line, Vector2(24, ty + 4), 20, UIKit.C["good"], false)