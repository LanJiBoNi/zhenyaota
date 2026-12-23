extends Control
## 洞府：调息回血 或 淬炼升级一张牌

var params: Dictionary = {}
var _panel: PanelBox
var _opts: Array = []
var _done := false
var _popup: DeckPopup = null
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
	_panel.position = Vector2(400, 210)
	_panel.size = Vector2(1120, 700)
	_panel.fill = Color("221713")
	add_child(_panel)

	var tip := UIKit.mk_label("塔中静室，烛火摇影，可暂歇一时。", 30, UIKit.C["text"])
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

	var heal_n := int(G.max_hp * 0.3)
	var o1 := _BigOpt.new()
	o1.title = "调息"
	o1.desc = "回复 30%% 气血（+%d）" % mini(heal_n, G.max_hp - G.hp)
	o1.icon_name = "ic_pill"
	o1.position = Vector2(150, 170)
	o1.size = Vector2(380, 260)
	o1.pressed.connect(_on_rest)
	_panel.add_child(o1)
	_opts.append(o1)

	var up_cnt: int = G.upgradable_indices().size()
	var o2 := _BigOpt.new()
	o2.title = "淬炼"
	o2.desc = "升级一张牌（可悟 %d 张）" % up_cnt
	o2.icon_name = "ic_talisman"
	o2.position = Vector2(590, 170)
	o2.size = Vector2(380, 260)
	o2.disabled = up_cnt == 0
	o2.pressed.connect(_on_upgrade)
	_panel.add_child(o2)
	_opts.append(o2)

	var skip := UIKit.make_button("不歇了，离开洞府", Vector2(380, 72), 26, "dark")
	skip.position = Vector2(370, 520)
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
	var got: int = G.heal(int(G.max_hp * 0.3))
	for o in _opts:
		o.queue_free()
	_opts.clear()
	_show_result("调息完毕，气血 +%d" % got, "静坐一夜，气息渐稳。")


func _on_upgrade() -> void:
	if _done or _popup != null:
		return
	_popup = DeckPopup.new().setup(G.deck, "淬炼", true, "选择一张牌 · 被选中的牌将悟道升级")
	_popup.filter_upgradable = true
	_popup.picked.connect(_on_upgrade_picked)
	_popup.closed.connect(func(): _popup = null)
	add_child(_popup)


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
	UIKit.draw_screen_header(self, "洞府", "第 %d 层 · 静室" % G.floor_no)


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
		draw_texture_rect(ic, Rect2(size.x * 0.5 - 40, 34, 80, 80), false, Color(1, 1, 1, 1.0 if not disabled else 0.4))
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