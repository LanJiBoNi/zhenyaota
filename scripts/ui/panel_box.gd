class_name PanelBox
extends Control
## 统一的铜框面板

var fill := Color("241914")
var border := Color("b5733c")
var hi := Color("e09a55")
var dark := Color("0f0a09")
var pad := 4
var alpha := 1.0
var corner := true
var title := ""
var title_size := 34


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(opts: Dictionary) -> PanelBox:
	for k in opts:
		set(k, opts[k])
	queue_redraw()
	return self


func _draw() -> void:
	UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {
		"fill": fill, "border": border, "hi": hi, "dark": dark, "pad": pad, "corner": corner, "alpha": alpha,
	})
	if title != "":
		var hh := 62.0
		draw_rect(Rect2(pad + 3, pad + 3, size.x - (pad + 3) * 2, hh), Color(0.06, 0.04, 0.04, 0.55))
		draw_rect(Rect2(pad + 3, pad + 3 + hh - 3, size.x - (pad + 3) * 2, 3), border.darkened(0.15))
		UIKit.draw_text_c(self, title, Vector2(size.x * 0.5, pad + 3 + hh * 0.5), title_size, UIKit.C["gold"])