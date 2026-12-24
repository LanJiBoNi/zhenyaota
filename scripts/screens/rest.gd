extends Control
## 洞府：调息回血 或 淬炼升级一张牌

var params: Dictionary = {}
var _panel: PanelBox
var _opts: Array = []
var _done := false
var _popup: DeckPopup = null
var _merge: MergePopup = null
var _result_text := ""
var _cont_btn: PixelButton
var _skip_btn: PixelButton
var _tip: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bgtr := UIKit.put_bg(self, "bg/rest_bg.png")
	bgtr.z_index = -10
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.04, 0.58)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	_panel = PanelBox.new()
	_panel.position = Vector2(400, 236)
	_panel.size = Vector2(1120, 636)
	_panel.fill = Color("221713")
	add_child(_panel)

	var tip := UIKit.mk_label("烛火摇影，云床尚温，可暂歇一时。", 30, UIKit.C["text"])
	tip.position = Vector2(0, 52)
	tip.size = Vector2(1120, 44)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(tip)
	var tip_line := ColorRect.new()
	tip_line.color = Color("6a4630")
	tip_line.position = Vector2(430, 108)
	tip_line.size = Vector2(260, 3)
	tip_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(tip_line)

	var heal_n := int(G.max_hp * 0.2)
	var o1 := _BigOpt.new()
	o1.title = "调息"
	o1.desc = "回复 20%% 气血（+%d）%s" % [mini(heal_n, G.max_hp - G.hp), ("\n并打磨兵器各 1 次" if not G.weapon_items.is_empty() else "")]
	o1.icon_name = "ic_r_pill"
	o1.position = Vector2(30, 160)
	o1.size = Vector2(340, 300)
	o1.pressed.connect(_on_rest)
	_panel.add_child(o1)
	_opts.append(o1)

	var up_cnt: int = G.upgradable_indices().size()
	var o2 := _BigOpt.new()
	o2.title = "淬炼"
	o2.desc = "升级一张牌（可悟 %d 张）" % up_cnt
	o2.icon_name = "ic_forge"
	o2.position = Vector2(390, 160)
	o2.size = Vector2(340, 300)
	o2.disabled = up_cnt == 0
	o2.pressed.connect(_on_upgrade)
	_panel.add_child(o2)
	_opts.append(o2)

	# 合卡：选 2~3 张，第一张定主词条
	var o3 := _BigOpt.new()
	o3.title = "合卡"
	var can_merge: bool = G.deck.size() >= G.MERGE_MIN_PICK
	o3.desc = "熔 2~3 张牌为一枚产物\n第一张定词条" if can_merge else "牌组不足 %d 张" % G.MERGE_MIN_PICK
	o3.icon_name = "ic_formation"
	o3.position = Vector2(750, 160)
	o3.size = Vector2(340, 300)
	o3.disabled = not can_merge
	o3.pressed.connect(_on_merge)
	_panel.add_child(o3)
	_opts.append(o3)

	var skip := UIKit.make_button("不歇了，离开洞府", Vector2(380, 72), 26, "dark")
	skip.position = Vector2(370, 552)
	skip.pressed.connect(_leave)
	_panel.add_child(skip)
	_skip_btn = skip
	# 当前状态条
	var st := _Status.new()
	st.position = Vector2(0, 380)
	st.size = Vector2(1120, 180)
	st.visible = false
	st.z_index = 5
	_panel.add_child(st)
	set_meta("status", st)
	queue_redraw()


func _on_rest() -> void:
	if _done:
		return
	_done = true
	var got: int = G.heal(int(G.max_hp * 0.2))
	var wfix := _tend_weapons()
	for o in _opts:
		o.queue_free()
	_opts.clear()
	_show_result("调息完毕，气血 +%d" % got if got > 0 else "调息完毕，气血已满", "静坐一夜，气息渐稳。" if wfix == 0 else "静坐一夜，气息渐稳；顺手打磨了 %d 件兵器。" % wfix)


func _tend_weapons() -> int:
	## 调息时顺手打磨兵器：每把 +1 次（不超上限）
	var n := 0
	for w in G.weapon_items:
		var mx := int(G.weapon_def(str(w["id"]))["uses"])
		if int(w["uses"]) < mx:
			w["uses"] = int(w["uses"]) + 1
			n += 1
		elif int(w.get("plus", 0)) < G.quench_cap():
			# 耐久已满：转为淬炼，该兵器伤害 +1（上限 3）
			w["plus"] = int(w.get("plus", 0)) + 1
			n += 1
	G.changed.emit()
	return n


func _on_upgrade() -> void:
	if _done or _popup != null or _merge != null:
		return
	_popup = DeckPopup.new().setup(G.deck, "淬炼", true, "选择一张牌 · 被选中的牌将悟道升级")
	_popup.filter_upgradable = true
	_popup.picked.connect(_on_upgrade_picked)
	_popup.closed.connect(func(): _popup = null)
	add_child(_popup)


func _on_merge() -> void:
	if _done or _merge != null or _popup != null:
		return
	_merge = MergePopup.new().setup(G.deck)
	_merge.merged.connect(_on_merged)
	_merge.closed.connect(func(): _merge = null)
	add_child(_merge)


func _on_merged(res: Dictionary) -> void:
	_done = true
	_merge = null
	var nm := str(res.get("name", "合卡产物"))
	var side := str(res.get("side_text", ""))
	for o in _opts:
		if is_instance_valid(o):
			o.queue_free()
	_opts.clear()
	_show_result("合出一枚「%s」" % nm,
		"主词条 %s · %d 层%s" % [str(res.get("tag", "")), int(res.get("layers", 1)),
		("　" + side) if side != "" and side != "无副标志" else "　无副标志"])


func _on_upgrade_picked(idx: int) -> void:
	_done = true
	var nm: String = G.card_def(G.deck[idx]["id"])["name"]
	G.upgrade_card_at(idx)
	for o in _opts:
		if is_instance_valid(o):
			o.queue_free()
	_opts.clear()
	_show_result("「%s」悟道升级！" % nm, "牌中灵光流转，一瞬通明。")


func _show_result(line1: String, line2: String) -> void:
	_result_text = line1
	var panel: PanelBox = _panel
	var r1 := UIKit.mk_label(line1, 40, UIKit.C["gold"])
	r1.position = Vector2(0, 200)
	r1.size = Vector2(1120, 56)
	r1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(r1)
	var r2 := UIKit.mk_label(line2, 26, UIKit.C["text_dim"])
	r2.position = Vector2(0, 266)
	r2.size = Vector2(1120, 40)
	r2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(r2)
	_cont_btn = UIKit.make_button("继续前行", Vector2(320, 78), 30, "gold")
	_cont_btn.position = Vector2(400, 540)
	_cont_btn.pressed.connect(_leave)
	panel.add_child(_cont_btn)
	if _skip_btn != null:
		_skip_btn.visible = false
	var st: _Status = get_meta("status")
	if st != null:
		st.visible = true
	queue_redraw()


func _leave() -> void:
	G.finish_node()
	G.main.goto("map")


func _draw() -> void:
	UIKit.draw_screen_header(self, "打坐", "第 %d 岛 · 静室" % G.floor_no)


func test_rest() -> void:
	_on_rest()

func test_upgrade() -> void:
	_on_upgrade()

func test_upgrade_pick(idx: int = -1) -> void:
	if idx < 0:
		var ups: Array = G.upgradable_indices()
		if ups.is_empty():
			return
		idx = ups[0]
	if _popup != null:
		_popup._on_card_clicked(null, idx)
		_popup = null

func test_continue() -> void:
	_leave()


func test_merge_open() -> void:
	_on_merge()


func test_merge_pick(idxs: Array) -> void:
	if _merge == null:
		return
	for i in idxs:
		_merge._on_card_clicked(null, int(i))


func test_merge_confirm() -> void:
	if _merge == null:
		return
	_merge._on_confirm()


class _BigOpt extends Control:
	signal pressed
	var title := ""
	var desc := ""
	var icon_name := "ic_pill"
	var disabled := false
	var _hover := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if disabled:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			pressed.emit()

	func _draw() -> void:
		var active: bool = _hover and not disabled
		var fill: Color = Color("38241c") if active else Color("241914")
		var border: Color = UIKit.C["copper_hi"] if active else (UIKit.C["copper"] if not disabled else Color("3a3028"))
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": fill, "border": border, "pad": 4, "alpha": 0.97})
		var ic := UIKit.icon(icon_name)
		draw_texture_rect(ic, Rect2(size.x * 0.5 - 36, 30, 72, 72), false, Color(1, 1, 1, 1.0 if not disabled else 0.4))
		UIKit.draw_text_c(self, title, Vector2(size.x * 0.5, 156), 40, UIKit.C["gold"] if not disabled else Color("6a5e52"))
		var wd: String = UIKit.wrap_text(desc, 22, 320.0)
		var lines := wd.split("\n")
		var y := 196.0
		for ln in lines.slice(0, 2):
			UIKit.draw_text_c(self, ln, Vector2(size.x * 0.5, y), 22, UIKit.C["text_dim"] if not disabled else Color("6a5e52"))
			y += 28.0


class _Status extends Control:
	func _draw() -> void:
		var hp_r := Rect2(266, 40, 320, 28)
		UIKit.draw_bar(self, hp_r, float(G.hp) / float(max(1, G.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		UIKit.draw_text_c(self, "气血 %d / %d" % [G.hp, G.max_hp], hp_r.get_center() + Vector2(0, -1), 18, Color("fff0d8"))
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(620, 36, 36, 36), false)
		UIKit.draw_text(self, "%d" % G.gold, Vector2(662, 64), 26, UIKit.C["gold"])