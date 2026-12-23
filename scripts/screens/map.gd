extends Control
## 地图界面：八层妖塔的登山路径，每层选择一处节点前往

const FLOOR_Y := [930.0, 824.0, 718.0, 612.0, 506.0, 400.0, 294.0, 188.0]
const FLOOR_X := [480.0, 760.0, 1060.0, 1400.0, 1080.0, 820.0, 540.0, 960.0]
const NODE_GAP := 152.0
const NODE_R := 44.0

var params: Dictionary = {}
var _t := 0.0
var _hover := ""
var _kbd := false
var _kbd_idx := 0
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
	# 标注冲突检测：若正下方 88px 内另有节点，则名称放到节点上方
	for nd in _nodes:
		var up := false
		for o in _nodes:
			if o == nd:
				continue
			var dy: float = o["pos"].y - nd["pos"].y
			if dy > 0.0 and dy < 88.0 and absf(o["pos"].x - nd["pos"].x) < 78.0:
				up = true
		nd["label_up"] = up


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# 路径虚线：只画在节点圆之间的空隙里，避免穿过节点名
	for f in range(0, 7):
		var a := Vector2(FLOOR_X[f], FLOOR_Y[f])
		var b := Vector2(FLOOR_X[f + 1], FLOOR_Y[f + 1])
		var dv := (b - a).normalized()
		var pad := NODE_R + 26.0
		draw_dashed_line(a + dv * pad, b - dv * pad, Color(0.72, 0.45, 0.25, 0.5), 4.0, 14.0)
	# 当前层氛围带（横向柔和金带）
	var cy: float = FLOOR_Y[G.floor_no - 1] if G.floor_no >= 1 and G.floor_no <= 8 else 930.0
	var band_pulse := 0.5 + 0.5 * sin(_t * 1.6)
	for i in 6:
		var bh: float = 128.0 - i * 12.0
		draw_rect(Rect2(0, cy - bh * 0.5, 1560, bh), Color(0.95, 0.74, 0.42, 0.012 + band_pulse * 0.008))
	# 层标：铜柱 + 铜牌（层号 + 层名），当前层高亮
	for f in range(1, 9):
		var passed: bool = f < G.floor_no
		var cur: bool = f == G.floor_no
		var fy: float = FLOOR_Y[f - 1]
		var fname: String = str(G.floor_def(f)["name"])
		var num_txt := "%02d" % f
		var nw_num: float = UIKit.text_size(num_txt, 30).x
		var nw_name: float = UIKit.text_size(fname, 22).x
		var plate_w: float = 22.0 + nw_num + 14.0 + nw_name + 20.0
		if plate_w < 176.0:
			plate_w = 176.0
		var plate := Rect2(40, fy - 25, plate_w, 50)
		# 铜柱（贴最左，串起八层）
		draw_rect(Rect2(22, fy - 25, 8, 50), Color(0.10, 0.07, 0.05, 0.95))
		draw_rect(Rect2(23, fy - 25, 3, 50), Color("c98a4a") if cur else Color(0.44, 0.30, 0.20, 0.85))
		# 牌底
		if cur:
			draw_rect(plate.grow(3), Color(0.95, 0.72, 0.36, 0.16))
			draw_rect(plate, Color("2e1e14"))
			draw_rect(plate, Color("e0a050"), false, 2.0)
			draw_rect(Rect2(plate.position, Vector2(plate.size.x, 3)), Color("ffd98a"))
		else:
			draw_rect(plate, Color(0.09, 0.065, 0.055, 0.82 if passed else 0.62))
			draw_rect(plate, Color(0.46, 0.32, 0.20, 0.75), false, 1.0)
		# 铜钉
		draw_rect(Rect2(plate.position.x + 5, plate.position.y + 5, 4, 4), Color("ffd98a") if cur else Color(0.50, 0.35, 0.22, 0.8))
		draw_rect(Rect2(plate.end.x - 9, plate.position.y + 5, 4, 4), Color("ffd98a") if cur else Color(0.50, 0.35, 0.22, 0.8))
		var c: Color = Color("ffe2a0") if cur else (Color(0.74, 0.70, 0.62, 0.9) if not passed else Color(0.54, 0.48, 0.40, 0.82))
		var ny: float = plate.position.y + 33.0
		UIKit.draw_text(self, num_txt, Vector2(plate.position.x + 20.0, ny), 30, Color("ffd98a") if cur else c.darkened(0.1))
		draw_rect(Rect2(plate.position.x + 24.0 + nw_num, plate.position.y + 12, 2, 26), Color(0.55, 0.38, 0.24, 0.7))
		UIKit.draw_text(self, fname, Vector2(plate.position.x + 38.0 + nw_num, ny - 2.0), 22, c)
		if cur:
			# 当前层：牌右侧菱形指示 + 呼吸光
			var pulse2 := 0.5 + 0.5 * sin(_t * 3.0)
			var fx: float = plate.end.x + 10.0
			draw_rect(Rect2(fx, fy - 5, 10, 10), Color(0.95, 0.85, 0.55, 0.65 + pulse2 * 0.35))
			draw_rect(Rect2(fx + 3, fy - 2, 4, 4), Color("3a2416"))
	# 节点
	for nd in _nodes:
		_draw_node(nd)
	# 底部提示
	var fd: Dictionary = G.floor_def()
	if G.floor_no >= 8:
		UIKit.draw_text_c(self, "塔主殿就在眼前，击败塔主便可得道", Vector2(960, 1046), 26, UIKit.C["text"])
	else:
		UIKit.draw_text_c(self, "第 %d 层 · %s　　择一处前往（方向键选 · Enter 进入）" % [G.floor_no, fd["name"]], Vector2(960, 1046), 26, UIKit.C["gold"])


func _draw_node(nd: Dictionary) -> void:
	var p: Vector2 = nd["pos"]
	var state: String = nd["state"]
	var kind: String = nd["kind"]
	var hovered: bool = _hover == _key(nd)
	var radius: float = NODE_R + (5.0 if hovered else 0.0)
	if state == "current" and hovered:
		radius = NODE_R + 8.0
	# 三态对比度：当前最亮，未到次之，已过带金印
	var alpha := 1.0
	var ring_col: Color = UIKit.C["copper"]
	var ic_tint := Color(1, 1, 1, 1)
	if state == "future":
		alpha = 0.92
		ring_col = Color(0.62, 0.42, 0.26)
		ic_tint = Color(0.86, 0.82, 0.76, 0.92)
	elif state == "passed":
		alpha = 0.86
		ring_col = Color(0.55, 0.42, 0.28)
		ic_tint = Color(0.82, 0.74, 0.6, 0.8)
	# 当前层光晕
	var pulse := 0.5 + 0.5 * sin(_t * 3.2 + nd["floor"])
	if state == "current":
		draw_circle(p, radius + 10.0 + pulse * 8.0, Color(0.95, 0.72, 0.36, 0.10 + pulse * 0.10))
		draw_circle(p, radius + 6.0, Color(0.95, 0.75, 0.42, 0.14))
		draw_arc(p, radius + 4.0, 0, TAU, 44, Color(0.98, 0.84, 0.54, 0.55 + pulse * 0.3), 3.0)
	elif hovered:
		draw_circle(p, radius + 8.0, Color(0.95, 0.75, 0.45, 0.16))
	if hovered and _kbd:
		# 键盘光标：外圈亮环 + 四角刻线
		draw_arc(p, radius + 12.0, 0, TAU, 52, Color(1.0, 0.90, 0.62, 0.95), 3.0)
		for i in 4:
			var ang: float = PI * 0.5 * float(i) + PI * 0.25
			var dv := Vector2(cos(ang), sin(ang))
			draw_line(p + dv * (radius + 16.0), p + dv * (radius + 24.0), Color(1.0, 0.92, 0.68, 0.9), 3.0)
	# 底座
	draw_circle(p + Vector2(0, 4), radius + 4.0, Color(0.02, 0.015, 0.02, 0.6))
	draw_circle(p, radius, Color(0.085, 0.062, 0.055, alpha))
	draw_arc(p, radius, 0, TAU, 44, Color(0.10, 0.065, 0.05, alpha), 7.0)
	var ring: Color = Color("ffcf7a") if (hovered or state == "current") else ring_col
	draw_arc(p, radius - 2.0, 0, TAU, 44, Color(ring.r, ring.g, ring.b, alpha), 5.5 if (hovered or state == "current") else 4.5)
	draw_circle(p, radius - 8.0, Color(0.16, 0.115, 0.095, alpha))
	draw_arc(p, radius - 8.0, 0, TAU, 44, Color(0.42, 0.27, 0.16, alpha), 3.0)
	# 图标
	var ic_name: String = G.NODE_ICONS[kind]
	var ic := UIKit.icon(ic_name)
	var isz: float = 60.0 if kind == "boss" else (58.0 if hovered else 56.0)
	draw_texture_rect(ic, Rect2(p - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, ic_tint)
	# 已通过：金色“过”印 + 暗化遮罩
	if state == "passed":
		var cp := p + Vector2(30, -30)
		draw_rect(Rect2(cp - Vector2(11, 11), Vector2(22, 22)), Color("2a1c12"))
		draw_rect(Rect2(cp - Vector2(9, 9), Vector2(18, 18)), Color(0.85, 0.68, 0.38, 0.95))
		UIKit.draw_text_c(self, "过", cp, 16, Color(0.16, 0.12, 0.08))
	# 名称
	var nm: String = G.NODE_NAMES[kind]
	var ncol: Color
	if state == "current":
		ncol = Color("ffe6a8")
	elif state == "future":
		ncol = Color(0.86, 0.82, 0.74, 0.95)
	else:
		ncol = Color(0.62, 0.56, 0.46, 0.95)
	if hovered:
		ncol = Color("fff0c0")
	var label_up: bool = nd.get("label_up", false)
	var ly: float = p.y - radius - 14.0 if label_up else p.y + radius + 24.0
	if true or label_up or state == "passed":
		# 名称底衬（不透明，保证不被路径虚线穿过）
		var lw: float = UIKit.text_size(nm, 24).x
		var bg_r := Rect2(p.x - lw * 0.5 - 9.0, ly - 15.0, lw + 18.0, 30.0)
		draw_rect(bg_r.grow(2), Color(0.02, 0.014, 0.018, 0.72))
		draw_rect(bg_r, Color(0.055, 0.038, 0.045, 0.95))
		draw_rect(Rect2(bg_r.position.x, bg_r.end.y - 2.0, bg_r.size.x, 2.0), Color(0.60, 0.40, 0.24, 0.55))
	UIKit.draw_text_c(self, nm, Vector2(p.x, ly + 1.0), 24, ncol)
	# 悬停说明：名称 + 描述
	if hovered:
		var desc: String = G.NODE_DESC[kind]
		var tw: float = UIKit.text_size(desc, 22).x
		var nw: float = UIKit.text_size(nm, 26).x
		var w: float = maxf(tw + 56.0, nw + 70.0)
		var r := Rect2(clampf(p.x - w * 0.5, 20.0, 1900.0 - w), p.y - radius - 106.0, w, 92.0)
		if r.position.y < 134.0:
			r.position.y = p.y + radius + 46.0
		draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0.01, 0.008, 0.01, 0.45))
		UIKit.draw_panel(self, r, {"fill": Color("2a1b15"), "alpha": 0.98, "pad": 3, "corner": false})
		draw_rect(Rect2(r.position.x + 12, r.position.y + 47, r.size.x - 24, 2), Color(0.75, 0.45, 0.26, 0.55))
		draw_rect(Rect2(r.position.x + 12, r.position.y + 6, 8, 8), UIKit.C["copper_hi"])
		UIKit.draw_text_c(self, nm, Vector2(r.position.x + w * 0.5, r.position.y + 26), 26, Color("ffe0a0"))
		UIKit.draw_text_c(self, desc, Vector2(r.position.x + w * 0.5, r.position.y + 69), 22, UIKit.C["text"])


func _key(nd: Dictionary) -> String:
	return "%d_%d" % [int(nd["pos"].x), int(nd["pos"].y)]


func _node_at(mp: Vector2) -> Dictionary:
	# hover 用：任意节点
	for nd in _nodes:
		if mp.distance_to(nd["pos"]) <= NODE_R + 10.0:
			return nd
	return {}


func _pickable_at(mp: Vector2) -> Dictionary:
	var nd := _node_at(mp)
	if not nd.is_empty() and nd["state"] == "current":
		return nd
	return {}


func _gui_input(event: InputEvent) -> void:
	if deck_popup != null:
		return
	if event is InputEventMouseMotion:
		var nd := _node_at(event.position)
		_hover = _key(nd) if not nd.is_empty() else ""
		_kbd = false
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (not nd.is_empty() and nd["state"] == "current") else Control.CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var nd2 := _pickable_at(event.position)
		if not nd2.is_empty():
			pick_node(nd2["kind"])
	elif event is InputEventKey and event.pressed and not event.echo:
		# 方向键在当前层节点间移动，Enter 进入
		var cur: Array = []
		for nd in _nodes:
			if nd["state"] == "current":
				cur.append(nd)
		if cur.is_empty():
			return
		var k: int = event.keycode
		if k in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S]:
			var d := -1 if k in [KEY_LEFT, KEY_UP, KEY_A, KEY_W] else 1
			_kbd_idx = wrapi(_kbd_idx + d, 0, cur.size())
			_kbd = true
			_hover = _key(cur[_kbd_idx])
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_kbd = true
			_hover = _key(cur[clampi(_kbd_idx, 0, cur.size() - 1)])
			pick_node(cur[clampi(_kbd_idx, 0, cur.size() - 1)]["kind"])
			get_viewport().set_input_as_handled()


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