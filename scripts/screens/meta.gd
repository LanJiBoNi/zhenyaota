extends Control
## 道基：丹田为根的修行分支图。六脉各分三重，以道行淬炼，永久生效，身死不散。

var _t := 0.0
var _hover := -1
var _msg := ""
var _msg_t := 0.0
var _back: PixelButton
var _nodes: Array = []          # [{id, vein, tier, rect, name}]

const C := Vector2(960, 512)          # 丹田（中心）
const NODE := 124.0                    # 节点外框边长
const ART := 768.0
const RADII: Array = [540.0, 690.0, 840.0]
const VEINS: Array = ["gengu", "lingtai", "nangzhong", "cangjing", "bingxia", "fayuan"]
const ANGLES_L: Array = [202.0, 180.0, 158.0]
const ANGLES_R: Array = [-22.0, 0.0, 22.0]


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
	_layout()
	set_process(true)


func _layout() -> void:
	_nodes.clear()
	for m in G.META_DEFS:
		var vein := str(m["vein"])
		var vi := VEINS.find(vein)
		var tier := int(m["tier"]) - 1
		var side := 0 if vi < 3 else 1
		var k := vi % 3
		var ang := float((ANGLES_L if side == 0 else ANGLES_R)[k])
		var p: Vector2 = C + Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang))) * float(RADII[tier])
		var r := Rect2(p - Vector2(NODE, NODE) * 0.5, Vector2(NODE, NODE))
		_nodes.append({"id": str(m["id"]), "vein": vein, "tier": int(m["tier"]), "rect": r, "center": p})


func _process(delta: float) -> void:
	_t += delta
	if _msg_t > 0.0:
		_msg_t = maxf(0.0, _msg_t - delta)
	queue_redraw()


func _node_at(p: Vector2) -> int:
	for i in _nodes.size():
		var r: Rect2 = _nodes[i]["rect"]
		if r.grow(10.0).has_point(p):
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
			_buy(str(_nodes[i]["id"]))
			accept_event()


func _buy(id: String) -> void:
	var m: Dictionary = G.meta_def(id)
	if m.is_empty():
		return
	if not G.meta_req_ok(id):
		_toast("需先淬其根：「%s」" % G.meta_req_name(id))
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
func _pixel_trail(pts: Array, col: Color, size: float) -> void:
	# 像素线：路径采样逐段插值到 8px 网格，按格子填硬边方块，不画抗锯齿描边
	var g := 8.0
	var seen := {}
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / 2.0)))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			var cx := int(floor(p.x / g))
			var cy := int(floor(p.y / g))
			var key := "%d,%d" % [cx, cy]
			if seen.has(key):
				continue
			seen[key] = true
			var center := Vector2(cx, cy) * g + Vector2(g, g) * 0.5
			draw_rect(Rect2(center - Vector2(size, size) * 0.5, Vector2(size, size)), col)


func _vein_nodes(vein: String) -> Array:
	var out: Array = []
	for n in _nodes:
		if str(n["vein"]) == vein:
			out.append(n)
	out.sort_custom(func(a, b): return int(a["tier"]) < int(b["tier"]))
	return out


func _draw() -> void:
	# ---- 丹田周围的黑色晕散：让作品方框融进夜色，不读作贴图边界 ----
	for k in 34:
		var rr := 372.0 + float(k) * 6.0
		var aa := 0.055 * (1.0 - float(k) / 34.0)
		draw_circle(C, rr, Color(0.02, 0.018, 0.03, aa))

	# ---- 六脉先画，再从丹田身后穿出 ----
	for v in VEINS:
		_draw_vein(v)

	# ---- 丹田大作：铜框卷轴 ----
	var art_rect := Rect2(C - Vector2(ART, ART) * 0.5, Vector2(ART, ART))
	var frame := art_rect.grow(16.0)
	draw_rect(frame.grow(6), Color(0.02, 0.015, 0.012, 0.96))
	draw_rect(frame, Color("120c0a"))
	draw_texture_rect(UIKit.tex("ui/meta_dantian.png"), art_rect, false)
	draw_rect(frame, UIKit.C["copper_dark"], false, 4.0)
	draw_rect(frame.grow(-8), Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.45), false, 2.0)
	for cx in [frame.position.x - 2.0, frame.end.x - 14.0]:
		for cy in [frame.position.y - 2.0, frame.end.y - 14.0]:
			draw_rect(Rect2(cx, cy, 16, 16), UIKit.C["copper"])
			draw_rect(Rect2(cx + 5, cy + 5, 6, 6), UIKit.C["gold"])
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	draw_circle(Vector2(C.x, C.y + 92), 96.0 + pulse * 10.0, Color(0.95, 0.72, 0.32, 0.05 + pulse * 0.04))

	# ---- 标题、道行、总重 ----
	UIKit.draw_text_c(self, "道 基", Vector2(960, 58), 52, UIKit.C["gold"])
	UIKit.draw_text_c(self, "丹田为根 · 支脉为道 · 以道行淬之", Vector2(960, 93), 20, UIKit.C["text_dim"])
	var plate := Rect2(56, 44, 300, 74)
	draw_rect(plate.grow(2), UIKit.C["ink3"])
	draw_rect(plate, Color("241914"))
	draw_rect(plate, UIKit.C["gold"], false, 2.0)
	UIKit.draw_text(self, "道行", Vector2(plate.position.x + 22, plate.position.y + 46), 28, UIKit.C["text_dim"])
	UIKit.draw_text_c(self, str(G.dao), Vector2(plate.position.x + 224, plate.position.y + 38), 38, UIKit.C["gold"])
	var tp := Rect2(1530, 44, 330, 74)
	draw_rect(tp.grow(2), UIKit.C["ink3"])
	draw_rect(tp, Color("241914"))
	draw_rect(tp, UIKit.C["copper_dark"], false, 2.0)
	UIKit.draw_text(self, "道基重数", Vector2(tp.position.x + 20, tp.position.y + 46), 24, UIKit.C["text_dim"])
	UIKit.draw_text_c(self, "%d/%d" % [G.meta_total(), G.meta_total_max()], Vector2(tp.position.x + 190, tp.position.y + 38), 26, UIKit.C["text"])

	# ---- 节点 ----
	for i in _nodes.size():
		_draw_node(i)

	# ---- 底部释义条 ----
	_draw_info()

	if _msg_t > 0.0:
		UIKit.draw_text_c(self, _msg, Vector2(960, 946), 30, Color(1.0, 0.86, 0.5, minf(1.0, _msg_t * 1.4)))


func _arc(a: Vector2, b: Vector2, bow: float) -> Array:
	var mid: Vector2 = (a + b) * 0.5
	var d: Vector2 = (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	if n.dot(mid - C) < 0.0:
		n = -n
	var ctrl: Vector2 = mid + n * bow
	var pts: Array = []
	for k in 49:
		var t := float(k) / 48.0
		var u := 1.0 - t
		pts.append(a * u * u + ctrl * 2.0 * u * t + b * t * t)
	return pts


func _draw_vein(vein: String) -> void:
	var ns := _vein_nodes(vein)
	if ns.size() < 3:
		return
	var hover := false
	for n in ns:
		if _hover >= 0 and str(_nodes[_hover]["id"]) == str(n["id"]):
			hover = true
	# 三段像素线：丹田→一重→二重→三重，逐段按等级点亮
	var prev: Vector2 = C
	var bows: Array = [26.0, 20.0, 16.0]
	for t in 3:
		var to: Vector2 = ns[t]["center"]
		var pts := _arc(prev, to, float(bows[t]))
		_pixel_trail(pts, Color(0.03, 0.02, 0.02, 0.9), 8.0)
		_pixel_trail(pts, UIKit.C["copper_dark"], 7.0)
		var lit: int = G.meta_lv(str(ns[t]["id"]))
		if lit > 0:
			_pixel_trail(pts, UIKit.C["gold"] if hover else UIKit.C["copper"], 5.5)
		elif hover:
			_pixel_trail(pts, Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.45), 3.5)
		prev = to


func _draw_node(i: int) -> void:
	var n: Dictionary = _nodes[i]
	var id := str(n["id"])
	var m: Dictionary = G.meta_def(id)
	if m.is_empty():
		return
	var lv: int = G.meta_lv(id)
	var mx: int = int(m["max"])
	var tier := int(n["tier"])
	var r: Rect2 = n["rect"]
	var maxed := lv >= mx
	var hover := _hover == i
	var locked := not G.meta_req_ok(id)
	var edge: Color = UIKit.C["copper_dark"]
	if tier >= 2:
		edge = UIKit.C["copper"]
	if lv > 0:
		edge = UIKit.C["copper"]
	if maxed:
		edge = UIKit.C["gold"]
	if hover:
		edge = UIKit.C["gold"]
	# 光晕
	if hover or lv > 0:
		var pa := 0.10 + (0.08 * sin(_t * 4.0) if hover else 0.0)
		draw_rect(r.grow(9), Color(edge.r, edge.g, edge.b, pa))
	# 框体
	draw_rect(r.grow(4), Color(0.02, 0.015, 0.012, 0.95))
	draw_rect(r, Color("1c1310") if not hover else Color("2a1c15"))
	draw_rect(r.grow(-3), edge, false, 2.0)
	# 层级标记：二重加内框，三重加金线
	if tier >= 1:
		draw_rect(r.grow(-8), Color(edge.r, edge.g, edge.b, 0.32), false, 1.0)
	if tier >= 2:
		draw_rect(r.grow(-11), Color(UIKit.C["gold"].r, UIKit.C["gold"].g, UIKit.C["gold"].b, 0.30), false, 1.0)
	for cx in [r.position.x + 5.0, r.end.x - 12.0]:
		for cy in [r.position.y + 5.0, r.end.y - 12.0]:
			draw_rect(Rect2(cx, cy, 7, 7), edge.darkened(0.15))
	# 徽记（每个节点各一张彩图，缺图时退回本脉徽记）
	var icon := UIKit.tex("ui/meta_ic_%s.png" % id)
	if icon == null:
		icon = UIKit.tex("ui/meta_ic_%s.png" % str(n["vein"]))
	var es := 74.0
	var ec: Vector2 = Vector2(r.get_center().x, r.position.y + 8.0 + es * 0.5)
	if icon != null:
		var mod := 1.0
		if locked:
			mod = 0.48
		elif lv == 0:
			mod = 0.88
		draw_texture_rect(icon, Rect2(ec - Vector2(es, es) * 0.5, Vector2(es, es)), false, Color(mod, mod, mod, 1.0))
	if tier >= 1:
		draw_arc(ec, es * 0.56, 0.0, TAU, 28, Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.55), 1.5, true)
	if tier >= 2:
		draw_arc(ec, es * 0.64, 0.0, TAU, 30, Color(UIKit.C["gold"].r, UIKit.C["gold"].g, UIKit.C["gold"].b, 0.45), 1.2, true)
	# 名（压在一条暗色题签上，保证不与图标打架）
	draw_rect(Rect2(r.position.x + 4.0, r.end.y - 30.0, NODE - 8.0, 27.0), Color(0.03, 0.02, 0.015, 0.78))
	draw_rect(Rect2(r.position.x + 4.0, r.end.y - 30.0, NODE - 8.0, 27.0), Color(edge.r, edge.g, edge.b, 0.22), false, 1.0)
	var nm_col: Color = UIKit.C["text_dim"] if locked else (UIKit.C["gold"] if maxed else UIKit.C["text"])
	UIKit.draw_text_c(self, str(m["name"]), Vector2(r.get_center().x, r.end.y - 10), 23, nm_col)
	# 等级点阵
	var pw := 13.0
	var gap := 5.0
	var total := mx * pw + (mx - 1) * gap
	var px := r.get_center().x - total * 0.5
	for k in mx:
		var on := k < lv
		draw_rect(Rect2(px + k * (pw + gap), r.end.y + 7, pw, 8), UIKit.C["gold"] if on else Color("3a2b22"))
	# 花费 / 圆满 / 未启
	var cy := r.end.y + 40
	if locked:
		UIKit.draw_text_c(self, "未 启", Vector2(r.get_center().x, cy), 22, Color("7a6250"))
	elif maxed:
		UIKit.draw_text_c(self, "圆 满", Vector2(r.get_center().x, cy), 24, UIKit.C["gold"])
	else:
		var cost: int = G.meta_cost(id)
		var afford := G.dao >= cost
		UIKit.draw_text_c(self, "道行 %d" % cost, Vector2(r.get_center().x, cy), 24, UIKit.C["gold"] if afford else Color("8c6a55"))


func _draw_info() -> void:
	var box := Rect2(430, 964, 1060, 80)
	draw_rect(box.grow(2), UIKit.C["ink3"])
	draw_rect(box, Color("1c1411"))
	draw_rect(box, UIKit.C["copper_dark"], false, 2.0)
	var i := _hover
	if i < 0:
		UIKit.draw_text_c(self, "点选支脉节点 · 以道行淬炼根基（身死不散）", Vector2(box.get_center().x, box.position.y + 50), 26, UIKit.C["text_dim"])
		return
	var m: Dictionary = G.meta_def(str(_nodes[i]["id"]))
	if m.is_empty():
		return
	var id := str(m["id"])
	var lv: int = G.meta_lv(id)
	var mx: int = int(m["max"])
	var locked := not G.meta_req_ok(id)
	UIKit.draw_text(self, str(m["name"]), Vector2(box.position.x + 26, box.position.y + 52), 30, UIKit.C["gold"])
	UIKit.draw_text(self, "%s · 每重叠加" % str(m["desc"]), Vector2(box.position.x + 132, box.position.y + 36), 23, UIKit.C["text"])
	var sub := "当前 %d / %d 重" % [lv, mx]
	if locked:
		sub = "需先淬「%s」" % G.meta_req_name(id)
	UIKit.draw_text(self, sub, Vector2(box.position.x + 132, box.position.y + 66), 21, UIKit.C["text_dim"])
	var nx := box.position.x + 860
	if locked:
		UIKit.draw_text_c(self, "未 启", Vector2(nx + 92, box.position.y + 50), 26, Color("7a6250"))
	elif lv >= mx:
		UIKit.draw_text_c(self, "已至圆满", Vector2(nx + 92, box.position.y + 50), 26, UIKit.C["gold"])
	else:
		UIKit.draw_text_c(self, "道行 %d" % G.meta_cost(id), Vector2(nx + 92, box.position.y + 50), 26, UIKit.C["gold"])
