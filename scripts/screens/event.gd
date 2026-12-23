extends Control
## 奇遇事件：插画头图 + 铜框面板 + 文案 + 选项，选择后展示结果

var params: Dictionary = {}
var ev: Dictionary = {}
var _rows: Array = []
var _result_box: Control = null
var _panel: PanelBox
var _text_lbl: Label
var _picked := false

const BANNER := Rect2(440, 26, 1040, 312)   # 1000×300 图 + 边框


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ev = G.next_event()
	var bgtr := UIKit.put_bg(self, "bg/" + str(ev.get("bg", "event_bg.png")))
	bgtr.z_index = -10
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.035, 0.66)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	# 头图（像素化 AI 插画 + 铜边 + 底部渐暗压条 + 标题）
	var head := _Banner.new()
	head.title = ev["title"]
	head.position = BANNER.position
	head.size = BANNER.size
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)

	_panel = PanelBox.new()
	_panel.position = Vector2(330, 356)
	_panel.size = Vector2(1260, 664)
	_panel.fill = Color("221713")
	add_child(_panel)

	# 文案
	var wtxt: String = UIKit.wrap_text(ev["text"], 30, 1020.0)
	_text_lbl = UIKit.mk_label(wtxt, 30, UIKit.C["text"], true)
	_text_lbl.position = Vector2(120, 56)
	_text_lbl.size = Vector2(1020, 130)
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_text_lbl)

	# 选项
	var opts: Array = ev["options"]
	var row_h := 110.0
	var gap := 22.0
	var total_h: float = opts.size() * row_h + maxf(0.0, opts.size() - 1) * gap
	var oy: float = 200.0
	for i in opts.size():
		var row := _OptionRow.new()
		row.opt = opts[i]
		row.index = i
		row.position = Vector2(190, oy + i * (row_h + gap))
		row.size = Vector2(880, row_h)
		row.disabled = G.gold < int(opts[i].get("need_gold", 0))
		row.picked.connect(_on_pick)
		_panel.add_child(row)
		_rows.append(row)
	queue_redraw()


func _on_pick(i: int) -> void:
	if _picked:
		return
	_picked = true
	var opt: Dictionary = ev["options"][i]
	var lines: Array = _apply_effect(opt["effect"])
	for r in _rows:
		r.queue_free()
	_rows.clear()
	_text_lbl.visible = false
	var box := _ResultBox.new()
	box.lines = lines
	box.position = Vector2(180, 110)
	box.size = Vector2(900, 400)
	_panel.add_child(box)
	_result_box = box
	var cont := UIKit.make_button("继续前行", Vector2(320, 78), 30, "gold")
	cont.position = Vector2(470, 540)
	cont.pressed.connect(func():
		G.finish_node()
		G.main.goto("map"))
	_panel.add_child(cont)
	queue_redraw()


func _apply_effect(eff: Dictionary) -> Array:
	var lines: Array = []
	if eff.has("gold"):
		var gv := int(eff["gold"])
		G.gold = maxi(0, G.gold + gv)
		lines.append(("灵石 +%d" if gv >= 0 else "灵石 %d") % gv)
	if eff.has("max_hp"):
		var mv := int(eff["max_hp"])
		G.max_hp += mv
		lines.append("最大气血 +%d" % mv)
	if eff.has("hp"):
		var hv := int(eff["hp"])
		if hv >= 0:
			var got := G.heal(hv)
			lines.append("气血 +%d" % got)
		else:
			G.hp = maxi(1, G.hp + hv)
			lines.append("气血 %d" % hv)
			G.changed.emit()
	if eff.has("add_card"):
		G.add_card(eff["add_card"])
		var c: Dictionary = G.card_def(eff["add_card"])
		lines.append("获得卡牌「%s」" % c["name"])
	if eff.has("upgrade_random"):
		var before: Array = G.deck.duplicate(true)
		var ok: bool = G.random_upgrade()
		if ok:
			var up_id := ""
			for k in G.deck.size():
				if G.deck[k]["up"] and not before[k]["up"]:
					up_id = G.deck[k]["id"]
			if up_id != "":
				lines.append("「%s」悟道升级为「%s·悟」" % [G.card_def(up_id)["name"], G.card_def(up_id)["name"]])
			else:
				lines.append("牌意通明，一张牌获得提升")
		else:
			lines.append("牌组已臻圆满，无牌可悟")
	if eff.has("add_weapon"):
		var wid := str(eff["add_weapon"])
		if wid == "random" or wid == "":
			wid = G.random_weapon()
		if wid != "" and G.add_weapon(wid):
			lines.append("获得兵器「%s」" % str(G.weapon_def(wid)["name"]))
		elif wid != "":
			lines.append("兵匣已满，兵器留在了原处")
	if eff.has("refill_weapons"):
		G.refill_weapons()
		lines.append("兵器尽数归匣，次数复满")
	if eff.has("memory_fragment"):
		var n := int(eff["memory_fragment"])
		lines.append(G.memory_fragment(n if n > 0 else 2))
	if lines.is_empty():
		lines.append("风过无痕，什么也没有发生。")
	return lines


func test_choose(i: int = 0) -> void:
	if i < _rows.size() and not _rows[i].disabled:
		_on_pick(i)

func test_continue() -> void:
	if _picked:
		G.finish_node()
		G.main.goto("map")


class _Banner extends Control:
	var title := ""
	func _draw() -> void:
		# 外框暗影 + 铜框
		draw_rect(Rect2(6, 8, size.x, size.y), Color(0.01, 0.008, 0.012, 0.7))
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": Color("120d0c"), "pad": 4, "corner": true, "alpha": 1.0})
		var inner := Rect2(4, 4, size.x - 8, size.y - 8)
		var tex := UIKit.tex("ui/event_head.png")
		if tex:
			# 居中裁切填充
			var s: float = maxf(inner.size.x / tex.get_width(), inner.size.y / tex.get_height())
			var sw: float = inner.size.x / s
			var sh: float = inner.size.y / s
			var src := Rect2((tex.get_width() - sw) * 0.5, (tex.get_height() - sh) * 0.5, sw, sh)
			draw_texture_rect_region(tex, inner, src)
		# 底部渐暗压条
		for i in 14:
			var h: float = 110.0 - i * 6.0
			draw_rect(Rect2(inner.position.x, inner.end.y - h, inner.size.x, 6.0), Color(0.04, 0.03, 0.03, 0.07 + i * 0.055))
		draw_rect(Rect2(inner.position.x, inner.end.y - 4, inner.size.x, 4), UIKit.C["copper_lo"])
		# 标题（带暗影）
		var tc := Color("ffe2a6")
		UIKit.draw_text_c(self, title, Vector2(size.x * 0.5 + 2, size.y - 50), 44, Color(0.05, 0.03, 0.03, 0.92))
		UIKit.draw_text_c(self, title, Vector2(size.x * 0.5, size.y - 52), 44, tc)
		# 标题两侧小铜钉
		var tw: float = UIKit.text_size(title, 44).x
		draw_rect(Rect2(size.x * 0.5 - tw * 0.5 - 34, size.y - 56, 10, 10), UIKit.C["copper_hi"])
		draw_rect(Rect2(size.x * 0.5 + tw * 0.5 + 24, size.y - 56, 10, 10), UIKit.C["copper_hi"])
		# 角饰
		for c in [Vector2(10, 10), Vector2(size.x - 10, 10), Vector2(10, size.y - 10), Vector2(size.x - 10, size.y - 10)]:
			draw_rect(Rect2(c.x - 3, c.y - 3, 6, 6), UIKit.C["copper_hi"])


class _OptionRow extends Control:
	signal picked(index)
	var opt: Dictionary = {}
	var index := 0
	var disabled := false
	var _hover := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func():
			_hover = true
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not disabled else Control.CURSOR_FORBIDDEN
			queue_redraw())
		mouse_exited.connect(func():
			_hover = false
			queue_redraw())

	func _process(delta: float) -> void:
		if _hover and not disabled:
			_t += delta
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not disabled:
				picked.emit(index)

	func _draw() -> void:
		var hot: bool = _hover and not disabled
		var fill: Color = Color("3b261a") if hot else Color("261a14")
		var border: Color = UIKit.C["copper_hi"] if hot else (UIKit.C["copper_lo"] if not disabled else Color("3a3028"))
		if disabled:
			fill = Color("1a1614")
		if hot:
			# 外发光
			draw_rect(Rect2(-4, -4, size.x + 8, size.y + 8), Color(0.96, 0.74, 0.38, 0.10 + 0.05 * sin(_t * 5.0)))
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": fill, "border": border, "pad": 3, "corner": false,
			"hi": Color("ffd98a") if hot else (UIKit.C["copper_hi"] if not disabled else Color("4a4038")), "alpha": 0.98})
		# 序号徽牌（方形金漆牌）
		var cy := size.y * 0.5 - 2
		var cx := 36.0
		var dcol: Color = Color("ffd98a") if hot else (UIKit.C["gold"] if not disabled else Color("5a5048"))
		draw_rect(Rect2(cx - 16, cy - 16, 32, 32), UIKit.C["ink3"])
		draw_rect(Rect2(cx - 14, cy - 14, 28, 28), dcol.darkened(0.25) if not disabled else Color("3a3430"))
		draw_rect(Rect2(cx - 14, cy - 14, 28, 28), dcol, false, 2.0)
		UIKit.draw_text_c(self, str(index + 1), Vector2(cx, cy), 22, Color("2a160c") if not disabled else Color("8a8078"), false)
		var col: Color = (Color("fff0c8") if hot else UIKit.C["text"]) if not disabled else Color("6a5e52")
		var lx: float = 66.0 + (6.0 if hot else 0.0)
		UIKit.draw_text(self, opt["label"], Vector2(lx, cy - 2), 30, col)
		var hint: String = opt.get("hint", "")
		if disabled:
			hint += "（灵石不足）"
		UIKit.draw_text(self, hint, Vector2(lx + 2, cy + 30), 20, (Color("f0c080") if hot else UIKit.C["text_dim"]) if not disabled else Color("8a5548"))
		# 右侧箭头（多边形，避免字号字形发虚）
		var ax: float = size.x - 44.0
		var ac: Color = Color("ffd98a") if hot else (Color(0.82, 0.5, 0.28, 0.6) if not disabled else Color(0.4, 0.36, 0.33, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(ax - 6, cy - 10), Vector2(ax + 8, cy), Vector2(ax - 6, cy + 10), Vector2(ax - 2, cy)]), ac)


class _ResultBox extends Control:
	var lines: Array = []
	func _draw() -> void:
		var y := 54.0
		UIKit.draw_text_c(self, "—— 缘 法 已 定 ——", Vector2(size.x * 0.5, y), 30, UIKit.C["gold"])
		# 分隔短线
		draw_rect(Rect2(size.x * 0.5 - 120, y + 20, 240, 2), Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.7))
		y += 82.0
		for ln in lines:
			UIKit.draw_text_c(self, str(ln), Vector2(size.x * 0.5 + 1, y + 1), 32, Color(0.05, 0.03, 0.03, 0.8))
			UIKit.draw_text_c(self, str(ln), Vector2(size.x * 0.5, y), 32, Color("ffe6b0"))
			y += 54.0