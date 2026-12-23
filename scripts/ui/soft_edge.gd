class_name SoftEdge
extends Control
## 立绘硬边柔化：用背景色渐变盖住贴图被裁切的直角边缘
## 用法：size = 立绘外框，right_x / bottom_y 为局部坐标的淡出起点

var edge_color := Color(0.028, 0.023, 0.030)
var right_x := -1.0
var right_end := -1.0
var bottom_y := -1.0
var bottom_end := -1.0
var steps := 52


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if right_x >= 0.0 and right_end > right_x:
		var w := (right_end - right_x) / float(steps)
		for i in steps:
			var a := float(i + 1) / float(steps)
			draw_rect(Rect2(right_x + w * float(i), 0, w + 1.0, size.y), Color(edge_color.r, edge_color.g, edge_color.b, a * a))
	if bottom_y >= 0.0 and bottom_end > bottom_y:
		var h := (bottom_end - bottom_y) / float(steps)
		for i in steps:
			var a := float(i + 1) / float(steps)
			draw_rect(Rect2(0, bottom_y + h * float(i), size.x, h + 1.0), Color(edge_color.r, edge_color.g, edge_color.b, a * a))
