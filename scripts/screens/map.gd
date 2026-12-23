extends Control
## 浮岛图：六座浮岛沿云路盘旋而上，每岛三个节点位（前两位三选一，第三位层底战）

const ISL_X := [560.0, 1000.0, 560.0, 1000.0, 560.0, 1000.0]
const ISL_Y := [896.0, 764.0, 632.0, 500.0, 368.0, 236.0]
const PLATE_W := 320.0
const PLATE_H := 70.0
const NODE_R := 44.0
const NODE_GAP := 172.0
const NODE_X0 := 250.0     # 第一个选项圆相对岛牌中心的偏移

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
	var dim := ColorRect.new()
	dim.z_index = -9
	dim.color = Color(0.03, 0.03, 0.05, 0.42)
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


## 只铺当前浮岛本节点位的可选项（三选一 / 第三位固定层底战）
func _build_nodes() -> void:
	_nodes.clear()
	var opts: Array = G.node_options()
	var n := opts.size()
	var cy: float = ISL_Y[clampi(G.floor_no - 1, 0, ISL_Y.size() - 1)]
	var cx: float = ISL_X[clampi(G.floor_no - 1, 0, ISL_X.size() - 1)]
	var base_x := cx + (NODE_X0 if cx < 960.0 else NODE_X0)
	for i in n:
		var px := base_x + (float(i) - float(n - 1) * 0.5) * NODE_GAP
		_nodes.append({"kind": opts[i], "floor": G.floor_no, "pos": Vector2(px, cy), "state": "current", "label_up": false})
	# 岛牌可能在左侧，第一个圆太靠左时整体右移避免压牌
	if not _nodes.is_empty() and _nodes[0]["pos"].x - NODE_R < cx + PLATE_W * 0.5 + 40.0:
		var shift: float = (cx + PLATE_W * 0.5 + 40.0 + NODE_R) - _nodes[0]["pos"].x
		for nd in _nodes:
			nd["pos"] = nd["pos"] + Vector2(shift, 0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	_draw_path()
	_draw_band()
	for i in range(1, G.ISLAND_COUNT + 1):
		_draw_island(i)
	for nd in _nodes:
		_draw_node(nd)
	# 底部提示
	var isl: Dictionary = G.island_def()
	var slot_txt := "第 %d 位 · 三选一" % G.slot if G.slot < G.SLOT_COUNT else "第 %d 位 · 层底战" % G.slot
	UIKit.draw_text_c(self, "第 %d 岛 · %s · %s　　方向键选 · Enter 进入" % [G.floor_no, isl["name"], slot_txt], Vector2(960, 1046), 26, UIKit.C["gold"])


## 岛与岛之间的云路虚线（从岛牌上沿牵到下一座岛牌下沿）
func _draw_path() -> void:
	for i in range(0, G.ISLAND_COUNT - 1):
		var a := Vector2(ISL_X[i], ISL_Y[i])
		var b := Vector2(ISL_X[i + 1], ISL_Y[i + 1])
		var dv := (b - a).normalized()
		var pad := PLATE_H * 0.5 + 34.0
		var col := Color(0.72, 0.45, 0.25, 0.55) if i + 1 < G.floor_no else Color(0.62, 0.42, 0.28, 0.32)
		draw_dashed_line(a + dv * pad, b - dv * pad, col, 4.0, 14.0)


## 当前岛的金色氛围带
func _draw_band() -> void:
	var cy: float = ISL_Y[clampi(G.floor_no - 1, 0, ISL_Y.size() - 1)]
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	for i in 6:
		var bh: float = 150.0 - i * 14.0
		draw_rect(Rect2(0, cy - bh * 0.5, 1740, bh), Color(0.95, 0.74, 0.42, 0.012 + pulse * 0.008))


func _draw_island(idx: int) -> void:
	var passed: bool = idx < G.floor_no
	var cur: bool = idx == G.floor_no
	var isl: Dictionary = G.island_def(idx)
	var cx: float = ISL_X[idx - 1]
	var cy: float = ISL_Y[idx - 1]
	var plate := Rect2(cx - PLATE_W * 0.5, cy - PLATE_H * 0.5, PLATE_W, PLATE_H)
	# 岛底投影（浮空感）
	draw_rect(Rect2(plate.position + Vector2(6, 10), Vector2(plate.size.x, plate.size.y)), Color(0.01, 0.008, 0.012, 0.35))
	# 岛下沿的碎石基座（浮岛底部收窄）
	var bx := plate.position.x + 22.0
	var bw := plate.size.x - 44.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx, plate.end.y), Vector2(bx + bw, plate.end.y),
		Vector2(bx + bw - 44.0, plate.end.y + 26.0), Vector2(bx + 52.0, plate.end.y + 26.0)]),
		Color(0.055, 0.04, 0.035, 0.9 if cur else 0.72))
	draw_rect(Rect2(bx + 52.0, plate.end.y + 24.0, bw - 96.0, 3), Color(0.30, 0.20, 0.14, 0.85))
	# 牌底
	if cur:
		draw_rect(plate.grow(4), Color(0.95, 0.72, 0.36, 0.16))
		draw_rect(plate, Color("2e1e14"))
		draw_rect(plate, Color("e0a050"), false, 2.0)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 3)), Color("ffd98a"))
	else:
		draw_rect(plate, Color(0.09, 0.065, 0.055, 0.86 if passed else 0.66))
		draw_rect(plate, Color(0.46, 0.32, 0.20, 0.8 if passed else 0.55), false, 1.0)
		draw_rect(Rect2(plate.position, Vector2(plate.size.x, 2)), Color(0.55, 0.38, 0.24, 0.7 if passed else 0.4))
	# 四角铜钉
	var nail: Color = Color("ffd98a") if cur else Color(0.50, 0.35, 0.22, 0.85 if passed else 0.5)
	for dx in [5.0, plate.size.x - 9.0]:
		for dy in [5.0, plate.size.y - 9.0]:
			draw_rect(Rect2(plate.position.x + dx, plate.position.y + dy, 4, 4), nail)
	# 岛号
	var num_txt := "%02d" % idx
	var num_col: Color = Color("ffd98a") if cur else (Color(0.78, 0.70, 0.56, 0.95) if passed else Color(0.55, 0.50, 0.42, 0.85))
	UIKit.draw_text(self, num_txt, Vector2(plate.position.x + 18.0, plate.position.y + 46.0), 38, num_col)
	draw_rect(Rect2(plate.position.x + 74.0, plate.position.y + 14.0, 2, 42), Color(0.55, 0.38, 0.24, 0.75))
	# 岛名 + 氛围
	var name_col: Color = Color("ffe2a0") if cur else (Color(0.80, 0.76, 0.66, 0.92) if passed else Color(0.66, 0.62, 0.54, 0.9))
	UIKit.draw_text(self, str(isl["name"]), Vector2(plate.position.x + 88.0, plate.position.y + 34.0), 28, name_col)
	UIKit.draw_text(self, str(isl["mood"]), Vector2(plate.position.x + 88.0, plate.position.y + 58.0), 17, Color(0.62, 0.54, 0.44, 0.92))
	# 节点位进度：三个小方格（过=实心金 / 当前=呼吸 / 未到=空）
	var px := plate.end.x - 78.0
	for s in range(1, G.SLOT_COUNT + 1):
		var r := Rect2(px + float(s - 1) * 24.0, plate.position.y + 26.0, 14, 14)
		var done: bool = passed or (cur and s < G.slot)
		var now: bool = cur and s == G.slot
		if done:
			draw_rect(r, Color(0.85, 0.68, 0.38, 0.95))
		elif now:
			var p := 0.5 + 0.5 * sin(_t * 3.4)
			draw_rect(r.grow(1), Color(0.95, 0.80, 0.45, 0.55 + p * 0.45))
			draw_rect(r, Color(0.22, 0.14, 0.10))
		else:
			draw_rect(r, Color(0.16, 0.11, 0.09, 0.9))
			draw_rect(r, Color(0.42, 0.30, 0.20, 0.7), false, 1.0)
	# 已通过的岛：盖“过”印
	if passed:
		var cp := Vector2(plate.end.x - 26.0, plate.position.y + 14.0)
		draw_rect(Rect2(cp - Vector2(11, 11), Vector2(22, 22)), Color("2a1c12"))
		draw_rect(Rect2(cp - Vector2(9, 9), Vector2(18, 18)), Color(0.85, 0.68, 0.38, 0.95))
		UIKit.draw_text_c(self, "过", cp, 16, Color(0.16, 0.12, 0.08))
	# 岛主岛：顶部加一枚“归墟”暗印
	if str(isl.get("slot3", "")) == "boss":
		var tw: float = UIKit.text_size("岛主", 16).x
		draw_rect(Rect2(plate.end.x - tw - 22.0, plate.position.y - 22.0, tw + 14.0, 20), Color(0.30, 0.10, 0.10, 0.9))
		UIKit.draw_text(self, "岛主", Vector2(plate.end.x - tw - 15.0, plate.position.y - 8.0), 16, Color("e8a090"))


func _draw_node(nd: Dictionary) -> void:
	var p: Vector2 = nd["pos"]
	var kind: String = nd["kind"]
	var hovered: bool = _hover == _key(nd)
	var radius: float = NODE_R + (8.0 if hovered else 5.0)
	var pulse := 0.5 + 0.5 * sin(_t * 3.2 + float(nd["floor"]) * 1.7)
	# 当前岛：常亮光晕
	draw_circle(p, radius + 10.0 + pulse * 8.0, Color(0.95, 0.72, 0.36, 0.10 + pulse * 0.10))
	draw_circle(p, radius + 6.0, Color(0.95, 0.75, 0.42, 0.14))
	draw_arc(p, radius + 4.0, 0, TAU, 44, Color(0.98, 0.84, 0.54, 0.55 + pulse * 0.3), 3.0)
	if hovered:
		draw_circle(p, radius + 12.0, Color(0.95, 0.75, 0.45, 0.16))
	if hovered and _kbd:
		draw_arc(p, radius + 16.0, 0, TAU, 52, Color(1.0, 0.90, 0.62, 0.95), 3.0)
		for i in 4:
			var ang: float = PI * 0.5 * float(i) + PI * 0.25
			var dv := Vector2(cos(ang), sin(ang))
			draw_line(p + dv * (radius + 20.0), p + dv * (radius + 28.0), Color(1.0, 0.92, 0.68, 0.9), 3.0)
	# 底座
	draw_circle(p + Vector2(0, 4), radius + 4.0, Color(0.02, 0.015, 0.02, 0.6))
	draw_circle(p, radius, Color(0.085, 0.062, 0.055, 1.0))
	draw_arc(p, radius, 0, TAU, 44, Color(0.10, 0.065, 0.05, 1.0), 7.0)
	var ring: Color = Color("ffcf7a") if hovered else Color("c98a4a")
	draw_arc(p, radius - 2.0, 0, TAU, 44, ring, 5.5 if hovered else 4.5)
	draw_circle(p, radius - 8.0, Color(0.16, 0.115, 0.095, 1.0))
	draw_arc(p, radius - 8.0, 0, TAU, 44, Color(0.42, 0.27, 0.16, 1.0), 3.0)
	# 图标
	var ic := UIKit.icon(G.NODE_ICONS[kind])
	var isz: float = 60.0 if kind == "boss" else (58.0 if hovered else 56.0)
	draw_texture_rect(ic, Rect2(p - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false)
	# 名称（底衬不透明，避免被云路穿过）
	var nm: String = G.NODE_NAMES[kind]
	var ncol := Color("fff0c0") if hovered else Color("ffe6a8")
	var ly: float = p.y + radius + 24.0
	var lw: float = UIKit.text_size(nm, 24).x
	var bg_r := Rect2(p.x - lw * 0.5 - 9.0, ly - 15.0, lw + 18.0, 30.0)
	draw_rect(bg_r.grow(2), Color(0.02, 0.014, 0.018, 0.72))
	draw_rect(bg_r, Color(0.055, 0.038, 0.045, 0.95))
	draw_rect(Rect2(bg_r.position.x, bg_r.end.y - 2.0, bg_r.size.x, 2.0), Color(0.60, 0.40, 0.24, 0.55))
	UIKit.draw_text_c(self, nm, Vector2(p.x, ly + 1.0), 24, ncol)
	# 悬停说明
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
		var cur: Array = _nodes.duplicate()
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
			var i2 := clampi(_kbd_idx, 0, cur.size() - 1)
			_hover = _key(cur[i2])
			pick_node(cur[i2]["kind"])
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


func test_hover_idx(i: int) -> void:
	if i >= 0 and i < _nodes.size():
		_hover = _key(_nodes[i])
		_kbd = false
		queue_redraw()


class _MapTop extends Control:
	var scr
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 116), Color(0.035, 0.03, 0.04, 0.82))
		draw_rect(Rect2(0, 112, 1920, 3), UIKit.C["copper_lo"])
		draw_rect(Rect2(0, 115, 1920, 3), UIKit.C["ink3"])
		UIKit.draw_text(self, "镇妖塔", Vector2(52, 78), 46, UIKit.C["gold"])
		UIKit.draw_text(self, "· 浮岛图", Vector2(230, 78), 30, UIKit.C["text_dim"])
		# 气血
		var hp_r := Rect2(520, 38, 240, 28)
		UIKit.draw_bar(self, hp_r, float(G.hp) / float(max(1, G.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		UIKit.draw_text_c(self, "气血 %d / %d" % [G.hp, G.max_hp], hp_r.get_center() + Vector2(0, -1), 18, Color("fff0d8"))
		# 灵石
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(786, 34, 34, 34), false)
		UIKit.draw_text(self, "%d" % G.gold, Vector2(826, 64), 28, UIKit.C["gold"])
		# 法宝
		var rx := 910.0
		for id in G.relic_ids:
			var r: Dictionary = G.relics[id]
			draw_texture_rect(UIKit.icon(r["icon"]), Rect2(rx, 36, 36, 36), false)
			rx += 42.0
		# 灵气存量（五行菱石）
		var sx := 1310.0
		UIKit.draw_text(self, "灵气", Vector2(sx - 46, 62), 18, UIKit.C["text_dim"])
		for k in G.SPIRIT_ORDER:
			var v := int(G.spirit.get(k, 0))
			var col: Color = G.SPIRIT_COLORS[k]
			var c := Vector2(sx + 10.0, 54.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)]),
				col if v > 0 else Color(col.r, col.g, col.b, 0.28))
			UIKit.draw_text(self, str(v), Vector2(sx + 22.0, 62.0), 18, Color("fff0d8") if v > 0 else Color(0.5, 0.46, 0.4, 0.9))
			sx += 54.0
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
