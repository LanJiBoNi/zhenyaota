extends Control
## 奇遇事件：铜框面板 + 文案 + 选项，选择后展示结果

var params: Dictionary = {}
var ev: Dictionary = {}
var _rows: Array = []
var _result_box: Control = null
var _panel: PanelBox
var _text_lbl: Label
var _picked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ev = G.next_event()
	var bgtr := UIKit.put_bg(self, "bg/" + str(ev.get("bg", "event_bg.png")))
	bgtr.z_index = -10
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.035, 0.62)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	# 顶部标题
	var head := _Head.new()
	head.title = "奇遇"
	head.position = Vector2.ZERO
	head.size = Vector2(1920, 140)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)

	_panel = PanelBox.new()
	_panel.position = Vector2(330, 220)
	_panel.size = Vector2(1260, 720)
	_panel.fill = Color("221713")
	_panel.title = ev["title"]
	_panel.title_size = 42
	add_child(_panel)

	# 文案
	var wtxt: String = UIKit.wrap_text(ev["text"], 28, 1060.0)
	_text_lbl = UIKit.mk_label(wtxt, 28, UIKit.C["text"], true)
	_text_lbl.position = Vector2(100, 100)
	_text_lbl.size = Vector2(1060, 120)
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_text_lbl)

	# 选项
	var opts: Array = ev["options"]
	var total_h: float = opts.size() * 104.0
	var oy: float = 280.0 + (300.0 - total_h) * 0.5
	for i in opts.size():
		var row := _OptionRow.new()
		row.opt = opts[i]
		row.index = i
		row.position = Vector2(220, oy + i * 104.0)
		row.size = Vector2(820, 88)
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
	box.position = Vector2(180, 150)
	box.size = Vector2(900, 420)
	_panel.add_child(box)
	_result_box = box
	var cont := UIKit.make_button("继续前行", Vector2(320, 78), 30, "gold")
	cont.position = Vector2(470, 600)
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


class _Head extends Control:
	var title := ""
	func _draw() -> void:
		UIKit.draw_text_c(self, title, Vector2(960, 64), 50, UIKit.C["gold"])


class _OptionRow extends Control:
	signal picked(index)
	var opt: Dictionary = {}
	var index := 0
	var disabled := false
	var _hover := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not disabled:
				picked.emit(index)

	func _draw() -> void:
		var fill: Color = Color("34221a") if _hover and not disabled else Color("241914")
		var border: Color = UIKit.C["copper_hi"] if _hover and not disabled else (UIKit.C["copper_lo"] if not disabled else Color("3a3028"))
		if disabled:
			fill = Color("1a1614")
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": fill, "border": border, "pad": 3, "corner": false,
			"hi": UIKit.C["copper_hi"] if not disabled else Color("4a4038"), "alpha": 0.97})
		# 序号菱形
		var cy := size.y * 0.5 - 2
		draw_rect(Rect2(20, cy - 8, 16, 16), UIKit.C["gold"] if not disabled else Color("5a5048"))
		UIKit.draw_text(self, str(index + 1), Vector2(25, cy + 8), 16, Color("1a1210"))
		var col: Color = UIKit.C["text"] if not disabled else Color("6a5e52")
		UIKit.draw_text(self, opt["label"], Vector2(54, cy - 4), 30, col)
		var hint: String = opt.get("hint", "")
		if disabled:
			hint += "（灵石不足）"
		UIKit.draw_text(self, hint, Vector2(54, cy + 28), 20, UIKit.C["text_dim"] if not disabled else Color("7a5048"))


class _ResultBox extends Control:
	var lines: Array = []
	func _draw() -> void:
		var y := 60.0
		UIKit.draw_text_c(self, "—— 缘 法 已 定 ——", Vector2(size.x * 0.5, y), 30, UIKit.C["gold"])
		y += 70.0
		for ln in lines:
			UIKit.draw_text_c(self, str(ln), Vector2(size.x * 0.5, y), 32, UIKit.C["text"])
			y += 52.0