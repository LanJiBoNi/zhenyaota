extends Control
## 地图界面：八层妖塔的登山路径，每层选择一处节点前往

const FLOOR_Y := [930.0, 824.0, 718.0, 612.0, 506.0, 400.0, 294.0, 188.0]
const FLOOR_X := [480.0, 760.0, 1090.0, 1340.0, 1120.0, 820.0, 560.0, 960.0]
const NODE_GAP := 124.0
const NODE_R := 44.0

var params: Dictionary = {}
var _t := 0.0
var _hover := ""
var _nodes: Array = []   # [{kind, floor, pos:Vector2, state}]
var _top_ui: _MapTop
var deck_popup: DeckPopup = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/map_bg.png")
	bg.z_index = -10
	# 暗幕让路径更清楚
	var dim := ColorRect.new()
	dim.z_index = -9
	dim.color = Color(0.03, 0.03, 0.05, 0.34)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_build_nodes()
	_top_ui = _MapTop.new()
	_top_ui.scr = self
	_top_ui.position = Vector2.ZERO
	_top_ui.size = Vector2(1920, 120)
	_top_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_ui.z_index = 5
	add_child(_top_ui)
	set_process(true)


func _build_nodes() -> void:
	_nodes.clear()
	for f in range(1, 9):
		var fd: Dictionary = G.floor_def(f)
		var kinds: Array = fd["nodes"]
		var cx: float = FLOOR_X[f - 1]
		var cy: float = FLOOR_Y[f - 1]
		var n := kinds.size()
		for i in n:
			var off: float = (float(i) - float(n - 1) * 0.5) * NODE_GAP
			var state := "future"
			if f < G.floor_no:
				state = "passed"
			elif f == G.floor_no:
				state = "current"
			_nodes.append({"kind": kinds[i], "floor": f, "pos": Vector2(cx + off, cy), "state": state})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# 路径虚线
	for f in range(0, 7):
		var a := Vector2(FLOOR_X[f], FLOOR_Y[f])
		var b := Vector2(FLOOR_X[f + 1], FLOOR_Y[f + 1])
		draw_dashed_line(a, b, Color(0.72, 0.45, 0.25, 0.5), 4.0, 14.0)
	# 层号
	for f in range(1, 9):
		var passed: bool = f < G.floor_no
		var cur: bool = f == G.floor_no
		var c := Color("e8c56a") if cur else (Color(0.6, 0.55, 0.48, 0.55) if not passed else Color(0.55, 0.5, 0.42, 0.42))
		var label := "第%d层" % f
		UIKit.draw_text(self, label, Vector2(56, FLOOR_Y[f - 1] + 8), 26, c)
		# 层名
		UIKit.draw_text(self, G.floor_def(f)["name"], Vector2(150, FLOOR_Y[f - 1] + 8), 22, c.darkened(0.1))
		draw_rect(Rect2(48, FLOOR_Y[f - 1] - 24, 6, 48), c.darkened(0.2))
	# 节点
	for nd in _nodes:
		_draw_node(nd)
	# 底部提示
	var fd: Dictionary = G.floor_def()
	if G.floor_no >= 8:
		UIKit.draw_text_c(self, "塔主殿就在眼前，击败塔主便可得道", Vector2(960, 1046), 26, UIKit.C["text"])
	else:
		UIKit.draw_text_c(self, "第 %d 层 · %s　　择一处前往" % [G.floor_no, fd["name"]], Vector2(960, 1046), 26, UIKit.C["gold"])


func _draw_node(nd: Dictionary) -> void:
	var p: Vector2 = nd["pos"]
	var state: String = nd["state"]
	var kind: String = nd["kind"]
	var hovered: bool = _hover == _key(nd) and state == "current"
	var alpha := 1.0
	if state == "future":
		alpha = 0.48
	elif state == "passed":
		alpha = 0.34
	# 当前层光晕
	if state == "current":
		var pulse := 0.5 + 0.5 * sin(_t * 3.2 + nd["floor"])
		draw_circle(p, NODE_R + 14.0 + pulse * 8.0, Color(0.95, 0.72, 0.36, 0.10 + pulse * 0.10))
		draw_arc(p, NODE_R + 4.0, 0, TAU, 40, Color(0.95, 0.8, 0.5, 0.55 + pulse * 0.35), 3.0)
	# 底座
	draw_circle(p + Vector2(0, 4), NODE_R + 4.0, Color(0.02, 0.015, 0.02, 0.55 * alpha + 0.2))
	draw_circle(p, NODE_R, Color(0.05, 0.035, 0.04, alpha))
	draw_arc(p, NODE_R, 0, TAU, 40, Color(0.11, 0.07, 0.06, alpha), 7.0)
	var ring := Color("e09a55") if (hovered or state == "current") else UIKit.C["copper"]
	draw_arc(p, NODE_R - 2.0, 0, TAU, 40, Color(ring.r, ring.g, ring.b, alpha), 5.0)
	draw_circle(p, NODE_R - 8.0, Color(0.11, 0.08, 0.075, alpha))
	draw_arc(p, NODE_R - 8.0, 0, TAU, 40, Color(0.32, 0.2, 0.13, alpha), 3.0)
	# 图标
	var ic_name: String = G.NODE_ICONS[kind]
	var ic := UIKit.icon(ic_name)
	if kind == "boss":
		draw_texture_rect(ic, Rect2(p - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 1, 1, alpha))
	else:
		draw_texture_rect(ic, Rect2(p - Vector2(26, 26), Vector2(52, 52)), false, Color(1, 1, 1, alpha))
	# 已通过：金色对勾菱形
	if state == "passed":
		var cp := p + Vector2(30, -30)
		draw_rect(Rect2(cp - Vector2(9, 9), Vector2(18, 18)), Color(0.5, 0.42, 0.28, 0.85))
		UIKit.draw_text_c(self, "过", cp, 16, Color(0.16, 0.12, 0.08))
	# 名称
	var nm: String = G.NODE_NAMES[kind]
	var ncol: Color = Color("ffe0a0") if state == "current" else Color(0.8, 0.76, 0.68, alpha + 0.15)
	UIKit.draw_text_c(self, nm, p + Vector2(0, NODE_R + 22), 24, ncol)
	# 悬停说明
	if hovered:
		var desc: String = G.NODE_DESC[kind]
		var w: float = UIKit.text_size(desc, 22).x + 44.0
		var r := Rect2(p.x - w * 0.5, p.y - NODE_R - 62, w, 44)
		UIKit.draw_panel(self, r, {"fill": UIKit.C["ink2"], "alpha": 0.95, "pad": 3, "corner": false})
		UIKit.draw_text_c(self, desc, r.get_center(), 22, UIKit.C["text"])


func _key(nd: Dictionary) -> String:
	return "%d_%s" % [nd["floor"], nd["kind"]]


func _node_at(mp: Vector2) -> Dictionary:
	for nd in _nodes:
		if nd["state"] == "current" and mp.distance_to(nd["pos"]) <= NODE_R + 8.0:
			return nd
	return {}


func _gui_input(event: InputEvent) -> void:
	if deck_popup != null:
		return
	if event is InputEventMouseMotion:
		var nd := _node_at(event.position)
		_hover = _key(nd) if not nd.is_empty() else ""
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var nd2 := _node_at(event.position)
		if not nd2.is_empty():
			pick_node(nd2["kind"])


func pick_node(kind: String) -> void:
	if deck_popup != null:
		return
	G.choose_node(kind)
	match kind:
		"battle", "elite", "boss":
			G.main.goto("battle")
		"event":
			G.main.goto("event")
		"shop":
			G.main.goto("shop")
		"rest":
			G.main.goto("rest")
		"chest":
			G.main.goto("chest")


func open_deck() -> void:
	if deck_popup != null:
		return
	deck_popup = DeckPopup.new().setup(G.deck, "牌组", false)
	deck_popup.closed.connect(func(): deck_popup = null)
	add_child(deck_popup)


# 自动跑测用：优先选择指定类型
func test_pick(prefer: Array) -> bool:
	for want in prefer:
		for nd in _nodes:
			if nd["state"] == "current" and nd["kind"] == want:
				pick_node(nd["kind"])
				return true
	return false


class _MapTop extends Control:
	var scr
	func _draw() -> void:
		# 顶部压条
		draw_rect(Rect2(0, 0, 1920, 116), Color(0.035, 0.03, 0.04, 0.82))
		draw_rect(Rect2(0, 112, 1920, 3), UIKit.C["copper_lo"])
		draw_rect(Rect2(0, 115, 1920, 3), UIKit.C["ink3"])
		# 标题
		UIKit.draw_text(self, "镇妖塔", Vector2(52, 78), 46, UIKit.C["gold"])
		UIKit.draw_text(self, "· 山道图", Vector2(230, 78), 30, UIKit.C["text_dim"])
		# 气血
		var hp_r := Rect2(560, 38, 260, 28)
		UIKit.draw_bar(self, hp_r, float(G.hp) / float(max(1, G.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		UIKit.draw_text_c(self, "气血 %d / %d" % [G.hp, G.max_hp], hp_r.get_center() + Vector2(0, -1), 18, Color("fff0d8"))
		# 灵石
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(860, 34, 36, 36), false)
		UIKit.draw_text(self, "%d" % G.gold, Vector2(902, 64), 30, UIKit.C["gold"])
		# 法宝
		var rx := 1010.0
		for id in G.relic_ids:
			var r: Dictionary = G.relics[id]
			draw_texture_rect(UIKit.icon(r["icon"]), Rect2(rx, 34, 40, 40), false)
			rx += 46.0
		# 牌组按钮
		var bx := 1620.0
		var br := Rect2(bx, 30, 210, 60)
		var hovered: bool = br.has_point(get_local_mouse_position())
		UIKit.draw_panel(self, br, {"fill": Color("241914") if not hovered else Color("34221a"), "pad": 3, "corner": false})
		UIKit.draw_text_c(self, "牌组 %d" % G.deck.size(), br.get_center(), 26, UIKit.C["text"])
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Rect2(1620, 30, 210, 60).has_point(event.position):
				scr.open_deck()
		elif event is InputEventMouseMotion:
			queue_redraw()