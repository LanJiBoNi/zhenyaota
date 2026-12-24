extends Control
## 道基：丹田为根的修行分支图。以道行淬炼六条支脉，永久生效，身死不散。

var _t := 0.0
var _hover := -1
var _msg := ""
var _msg_t := 0.0
var _back: PixelButton

const C := Vector2(960, 512)          # 丹田（中心）
const NODE := 168.0                    # 节点外框边长
const ART := 768.0
## 六条支脉终点（左三右三），沿用 META_DEFS 的顺序
const ENDS: Array = [
	Vector2(318, 214), Vector2(258, 512), Vector2(318, 810),
	Vector2(1602, 214), Vector2(1662, 512), Vector2(1602, 810),
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/title_bg.png")
	bg.z_index = -10
	bg.modulate = Color(0.52, 0.50, 0.58, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.045, 0.86)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)
	_back = UIKit.make_button("返回", Vector2(220, 72), 28, "dark")
	_back.position = Vector2(60, 964)
	_back.pressed.connect(func(): G.main.goto("title"))
	add_child(_back)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	if _msg_t > 0.0:
		_msg_t = maxf(0.0, _msg_t - delta)
	queue_redraw()


func _node_rect(i: int) -> Rect2:
	var e: Vector2 = ENDS[i]
	return Rect2(e - Vector2(NODE, NODE) * 0.5, Vector2(NODE, NODE))


func _node_at(p: Vector2) -> int:
	for i in ENDS.size():
		if _node_rect(i).grow(12.0).has_point(p):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _node_at(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i := _node_at(event.position)
		if i >= 0:
			_buy(str(G.META_DEFS[i]["id"]))
			accept_event()


func _buy(id: String) -> void:
	var m: Dictionary = G.meta_def(id)
	if m.is_empty():
		return
	if G.meta_lv(id) >= int(m["max"]):
		_toast("「%s」已至圆满" % m["name"])
		return
	if not G.buy_meta(id):
		_toast("道行不足（需 %d）" % G.meta_cost(id))
		return
	_toast("「%s」淬至 %d 重" % [m["name"], G.meta_lv(id)])


func _toast(t: String) -> void:
	_msg = t
	_msg_t = 2.2
	queue_redraw()


func test_buy(id: String) -> void:
	_buy(id)


# ---- 绘制工具 ----
func _bez(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u + b * 2.0 * u * t + c * t * t


func _ctrl(i: int) -> Vector2:
	var e: Vector2 = ENDS[i]
	return C + Vector2((e.x - C.x) * 0.62, (e.y - C.y) * 0.20)


func _outline(pts: Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(p)
	draw_polyline(arr, col, w, true)


func _draw() -> void:
	# ---- 丹田周围的黑色晕散：让作品方框融进夜色，不读作贴图边界 ----
	for k in 34:
		var rr := 372.0 + float(k) * 6.0
		var aa := 0.055 * (1.0 - float(k) / 34.0)
		draw_circle(C, rr, Color(0.02, 0.018, 0.03, aa))

	# ---- 六条支脉先画，再从丹田身后穿出 ----
	for i in ENDS.size():
		_draw_branch(i)

	# ---- 丹田大作：装进一幅铜框卷轴，边界读作画框而不是贴图 ----
	var art_rect := Rect2(C - Vector2(ART, ART) * 0.5, Vector2(ART, ART))
	var frame := art_rect.grow(16.0)
	draw_rect(frame.grow(6), Color(0.02, 0.015, 0.012, 0.96))
	draw_rect(frame, Color("120c0a"))
	draw_texture_rect(UIKit.tex("ui/meta_dantian.png"), art_rect, false)
	# 画框：双层铜线 + 四角铜块
	draw_rect(frame, UIKit.C["copper_dark"], false, 4.0)
	draw_rect(frame.grow(-8), Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.45), false, 2.0)
	for cx in [frame.position.x - 2.0, frame.end.x - 14.0]:
		for cy in [frame.position.y - 2.0, frame.end.y - 14.0]:
			draw_rect(Rect2(cx, cy, 16, 16), UIKit.C["copper"])
			draw_rect(Rect2(cx + 5, cy + 5, 6, 6), UIKit.C["gold"])
	# 丹田光环（呼吸）
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	draw_circle(Vector2(C.x, C.y + 92), 96.0 + pulse * 10.0, Color(0.95, 0.72, 0.32, 0.05 + pulse * 0.04))

	# ---- 标题与道行 ----
	UIKit.draw_text_c(self, "道 基", Vector2(960, 66), 52, UIKit.C["gold"])
	UIKit.draw_text_c(self, "丹田为根 · 支脉为道 · 以道行淬之", Vector2(960, 102), 21, UIKit.C["text_dim"])
	var plate := Rect2(56, 44, 300, 74)
	draw_rect(plate.grow(2), UIKit.C["ink3"])
	draw_rect(plate, Color("241914"))
	draw_rect(plate, UIKit.C["gold"], false, 2.0)
	UIKit.draw_text(self, "道行", Vector2(plate.position.x + 22, plate.position.y + 46), 28, UIKit.C["text_dim"])
	UIKit.draw_text_c(self, str(G.dao), Vector2(plate.position.x + 224, plate.position.y + 38), 38, UIKit.C["gold"])

	# ---- 节点 ----
	for i in ENDS.size():
		_draw_node(i)

	# ---- 底部释义条 ----
	_draw_info()

	if _msg_t > 0.0:
		UIKit.draw_text_c(self, _msg, Vector2(960, 946), 30, Color(1.0, 0.86, 0.5, minf(1.0, _msg_t * 1.4)))


func _draw_branch(i: int) -> void:
	var e: Vector2 = ENDS[i]
	var ct := _ctrl(i)
	var lv: int = G.meta_lv(str(G.META_DEFS[i]["id"]))
	var hover := _hover == i
	var pts: Array = []
	var n := 26
	for k in n + 1:
		pts.append(_bez(C, ct, e, float(k) / float(n)))
	# 暗底 + 铜线（已淬炼的支脉点亮成金色）
	_outline(pts, Color(0.03, 0.02, 0.02, 0.9), 14.0)
	_outline(pts, UIKit.C["copper_dark"], 6.0)
	if lv > 0:
		var seg: Array = []
		var lit := clampf(0.35 + 0.12 * float(lv), 0.35, 0.85)
		for k in int(n * lit) + 1:
			seg.append(pts[k])
		_outline(seg, UIKit.C["gold"] if hover else UIKit.C["copper"], 3.0)
	elif hover:
		_outline(pts, Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.55), 3.0)


func _draw_node(i: int) -> void:
	var m: Dictionary = G.META_DEFS[i]
	var id := str(m["id"])
	var lv: int = G.meta_lv(id)
	var mx: int = int(m["max"])
	var r: Rect2 = _node_rect(i)
	var maxed := lv >= mx
	var hover := _hover == i
	var edge: Color = UIKit.C["copper_dark"]
	if lv > 0:
		edge = UIKit.C["copper"]
	if maxed:
		edge = UIKit.C["gold"]
	if hover:
		edge = UIKit.C["gold"]
	# 选中光晕
	if hover or lv > 0:
		var pa := 0.10 + (0.08 * sin(_t * 4.0) if hover else 0.0)
		draw_rect(r.grow(10), Color(edge.r, edge.g, edge.b, pa))
	# 框体：外深边 + 铜框 + 内墨底
	draw_rect(r.grow(4), Color(0.02, 0.015, 0.012, 0.95))
	draw_rect(r, Color("1c1310") if not hover else Color("2a1c15"))
	draw_rect(r.grow(-3), edge, false, 2.0)
	draw_rect(r.grow(-9), Color(edge.r, edge.g, edge.b, 0.35), false, 1.0)
	# 四角铜钉
	for cx in [r.position.x + 6.0, r.end.x - 14.0]:
		for cy in [r.position.y + 6.0, r.end.y - 14.0]:
			draw_rect(Rect2(cx, cy, 8, 8), edge.darkened(0.15))
	# 徽记
	var icon := UIKit.tex("ui/meta_ic_%s.png" % id)
	if icon != null:
		var ir := Rect2(Vector2(r.get_center().x - 54.0, r.position.y + 8.0), Vector2(108, 108))
		draw_texture_rect(icon, ir, false)
	# 名
	UIKit.draw_text_c(self, str(m["name"]), Vector2(r.get_center().x, r.end.y - 24), 30, UIKit.C["text"] if not maxed else UIKit.C["gold"])
	# 等级点阵（节点下方）
	var pw := 16.0
	var gap := 6.0
	var total := mx * pw + (mx - 1) * gap
	var px := r.get_center().x - total * 0.5
	for k in mx:
		var on := k < lv
		draw_rect(Rect2(px + k * (pw + gap), r.end.y + 8, pw, 9), UIKit.C["gold"] if on else Color("3a2b22"))
	# 花费 / 圆满
	var cy := r.end.y + 44
	if maxed:
		UIKit.draw_text_c(self, "圆 满", Vector2(r.get_center().x, cy), 26, UIKit.C["gold"])
	else:
		var cost: int = G.meta_cost(id)
		var afford := G.dao >= cost
		UIKit.draw_text_c(self, "道行 %d" % cost, Vector2(r.get_center().x, cy), 26, UIKit.C["gold"] if afford else Color("8c6a55"))


func _draw_info() -> void:
	var box := Rect2(430, 960, 1060, 84)
	draw_rect(box.grow(2), UIKit.C["ink3"])
	draw_rect(box, Color("1c1411"))
	draw_rect(box, UIKit.C["copper_dark"], false, 2.0)
	var i := _hover
	if i < 0:
		UIKit.draw_text_c(self, "点选支脉节点 · 以道行淬炼根基（身死不散）", Vector2(box.get_center().x, box.position.y + 52), 26, UIKit.C["text_dim"])
		return
	var m: Dictionary = G.META_DEFS[i]
	var lv: int = G.meta_lv(str(m["id"]))
	var mx: int = int(m["max"])
	UIKit.draw_text(self, str(m["name"]), Vector2(box.position.x + 26, box.position.y + 54), 32, UIKit.C["gold"])
	UIKit.draw_text(self, "%s · 每重叠加" % str(m["desc"]), Vector2(box.position.x + 140, box.position.y + 40), 24, UIKit.C["text"])
	UIKit.draw_text(self, "当前 %d / %d 重" % [lv, mx], Vector2(box.position.x + 140, box.position.y + 70), 22, UIKit.C["text_dim"])
	var nx := box.position.x + 850
	if lv >= mx:
		UIKit.draw_text_c(self, "已至圆满", Vector2(nx + 100, box.position.y + 52), 28, UIKit.C["gold"])
	else:
		UIKit.draw_text_c(self, "道行 %d" % G.meta_cost(str(m["id"])), Vector2(nx + 100, box.position.y + 52), 28, UIKit.C["gold"])
