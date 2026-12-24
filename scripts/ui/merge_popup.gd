class_name MergePopup
extends Control
## 合卡弹窗：选 2~3 张牌 → 预览产物（主词条 / 层数 / 副标志）→ 确认

signal merged(result)
signal closed

const COLS := 6
const SCALE := 0.74
const PAGE_SIZE := 12
const PX := 1310.0     # 预览栏左边界
const PW := 556.0      # 预览栏宽

var entries: Array = []
var picked_idx: Array = []
var page := 0
var _ui: Control
var _cards: Array = []
var _preview: CardView = null
var _confirm: PixelButton = null
var _tooltip: CardTooltip
var _toast: Label


func setup(p_entries: Array) -> MergePopup:
	entries = p_entries
	return self


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	z_index = 45
	_ui = Control.new()
	_ui.position = Vector2.ZERO
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_tooltip = CardTooltip.new()
	add_child(_tooltip)
	_rebuild()


func _rebuild() -> void:
	for ch in _ui.get_children():
		ch.queue_free()
	_cards.clear()
	_preview = null
	_confirm = null
	var pages: int = maxi(1, int(ceil(float(entries.size()) / PAGE_SIZE)))
	page = clampi(page, 0, pages - 1)
	var start := page * PAGE_SIZE
	var grid_w: float = COLS * CardView.W * SCALE + (COLS - 1) * 16.0
	var x0: float = 84.0
	var y0 := 168.0
	for k in PAGE_SIZE:
		var gi := start + k
		if gi >= entries.size():
			break
		var real_idx := gi
		var cv := CardView.new()
		cv.set_entry(entries[real_idx])
		cv.hover_scale = false
		cv.scale = Vector2(SCALE, SCALE)
		cv.position = Vector2(x0 + (k % COLS) * (CardView.W * SCALE + 16.0), y0 + (k / COLS) * (CardView.H * SCALE + 14.0))
		cv.clicked.connect(_on_card_clicked.bind(real_idx))
		cv.hovered.connect(_on_hover)
		_ui.add_child(cv)
		_cards.append(cv)
		# 选中序号 / 边框
		var mark := _Mark.new()
		mark.position = cv.position
		mark.size = Vector2(CardView.W * SCALE, CardView.H * SCALE)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(mark)
		mark.set_meta("idx", real_idx)
	# 右侧预览栏
	_build_preview()
	# 按钮
	var close_b := UIKit.make_button("关 闭", Vector2(200, 64), 28, "dark")
	close_b.position = Vector2(1660, 40)
	close_b.pressed.connect(_on_close)
	_ui.add_child(close_b)
	if pages > 1:
		var prev_b := UIKit.make_button("上一页", Vector2(180, 58), 24, "dark")
		prev_b.position = Vector2(x0, 1006)
		prev_b.pressed.connect(func(): page -= 1; _rebuild())
		_ui.add_child(prev_b)
		var next_b := UIKit.make_button("下一页", Vector2(180, 58), 24, "dark")
		next_b.position = Vector2(x0 + grid_w - 180.0, 1006)
		next_b.pressed.connect(func(): page += 1; _rebuild())
		_ui.add_child(next_b)
	_refresh_marks()
	queue_redraw()


func _build_preview() -> void:
	var pv: Dictionary = G.merge_preview(picked_idx)
	var px := PX
	var py := 196.0
	var ok := bool(pv["ok"])
	# 预览卡（有结果时画真卡，卡面即最终效果）
	if ok:
		G.cards["__merge_preview"] = _preview_def(pv)
		var cv := CardView.new()
		cv.set_entry({"id": "__merge_preview", "up": false})
		cv.hover_scale = false
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.scale = Vector2(1.34, 1.34)
		cv.position = Vector2(px + 20, py + 6)
		_ui.add_child(cv)
		_preview = cv
	# 按钮
	var by := 900.0
	var btn := UIKit.make_button("合 卡", Vector2(300, 76), 32, "gold" if ok else "dark")
	btn.position = Vector2(px + 12, by)
	btn.disabled = not ok
	btn.pressed.connect(_on_confirm)
	_ui.add_child(btn)
	_confirm = btn
	var clr := UIKit.make_button("清 空", Vector2(150, 76), 26, "dark")
	clr.position = Vector2(px + 330, by)
	clr.pressed.connect(func():
		picked_idx.clear()
		_rebuild())
	_ui.add_child(clr)


func _preview_def(pv: Dictionary) -> Dictionary:
	var base: String = str(G.MERGE_BASE.get(str(pv["elem"]), "merge_torn"))
	var d: Dictionary = (G.cards[base] as Dictionary).duplicate(true)
	d["id"] = "__merge_preview"
	d["name"] = str(pv["name"])
	d["effects"] = (pv["effects"] as Array).duplicate(true)
	d["pierce"] = bool(pv["pierce"])
	d["merge_desc"] = str(pv["desc"])
	d["desc"] = str(pv["desc"])
	return d


func _refresh_marks() -> void:
	for ch in _ui.get_children():
		if ch is _Mark:
			var idx: int = int(ch.get_meta("idx", -1))
			var pos: int = picked_idx.find(idx)
			ch.order_no = pos + 1
			ch.queue_redraw()


func _on_card_clicked(_cv, real_idx: int) -> void:
	var pos := picked_idx.find(real_idx)
	if pos >= 0:
		picked_idx.remove_at(pos)
	elif picked_idx.size() >= G.MERGE_MAX_PICK:
		_toast_msg("最多选 %d 张" % G.MERGE_MAX_PICK)
		return
	else:
		picked_idx.append(real_idx)
	_rebuild()


func _on_confirm() -> void:
	var pv: Dictionary = G.merge_preview(picked_idx)
	if not bool(pv["ok"]):
		_toast_msg(str(pv["reason"]))
		return
	var res: Dictionary = G.do_merge(picked_idx)
	if res.has("id"):
		merged.emit(res)
		queue_free()


func _on_hover(cv, on: bool) -> void:
	if on:
		_tooltip.show_card(cv.entry, "点击选为素材 · 第一张决定产物的主词条")
		var tx: float = clampf(cv.position.x + CardView.W * 0.5 - CardTooltip.W * 0.5, 20.0, 1920.0 - CardTooltip.W - 20.0)
		var ty: float = clampf(cv.position.y - _tooltip._h - 10.0, 10.0, 1080.0 - _tooltip._h - 10.0)
		_tooltip.position = Vector2(tx, ty)
	else:
		_tooltip.hide_card()


func _toast_msg(t: String) -> void:
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	_toast = UIKit.mk_label(t, 24, Color("ffb27a"))
	_toast.position = Vector2(960 - UIKit.text_size(t, 24).x * 0.5, 92)
	_toast.z_index = 50
	add_child(_toast)


func _on_close() -> void:
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.036, 0.030, 0.038, 0.99))
	for i in 8:
		var a: float = 0.055 * float(8 - i) / 8.0 * 8.0
		draw_rect(Rect2(i * 34, i * 22, 1920 - i * 68, 1080 - i * 44), Color(0, 0, 0, a * 0.09), false, 34.0)
	draw_rect(Rect2(0, 0, 1920, 6), Color("c98a4a"))
	draw_rect(Rect2(0, 6, 1920, 2), Color("2a1c14"))
	UIKit.draw_text_c(self, "合 卡", Vector2(960, 54), 50, UIKit.C["gold"])
	UIKit.draw_text_c(self, "选 2~3 张 · 第一张定主词条 · 同属性添层 · 副标志最多一枚", Vector2(960, 96), 24, UIKit.C["text_dim"])
	# 右侧预览栏框
	var pv: Dictionary = G.merge_preview(picked_idx)
	var pr := Rect2(PX, 130, PW, 900)
	UIKit.draw_panel(self, pr, {"fill": Color("241a15"), "alpha": 0.97})
	UIKit.draw_text(self, "产 物", Vector2(pr.position.x + 24, pr.position.y + 40), 26, Color("c8a878"))
	if bool(pv["ok"]):
		var ty := pr.position.y + CardView.H * 1.34 + 94.0
		UIKit.draw_text(self, "主词条 · %s" % str(pv["tag"]), Vector2(pr.position.x + 24, ty), 24, Color("ffe0a0"))
		UIKit.draw_text(self, "层数 · %d 层" % int(pv["layers"]), Vector2(pr.position.x + 24, ty + 36), 24, Color("ffe0a0"))
		var st := str(pv["side_text"])
		UIKit.draw_text(self, "副标志 · " + (st if st != "" else "无"), Vector2(pr.position.x + 24, ty + 72), 22, Color("9fd8c8"))
		UIKit.draw_text(self, "素材 %d / 3" % picked_idx.size(), Vector2(pr.position.x + 24, ty + 116), 20, UIKit.C["text_dim"])
	else:
		UIKit.draw_text(self, str(pv["reason"]) if str(pv["reason"]) != "" else "尚未选牌", Vector2(pr.position.x + 24, pr.position.y + 300), 24, UIKit.C["text_dim"])
		UIKit.draw_text(self, "第一张决定主词条：", Vector2(pr.position.x + 24, pr.position.y + 356), 20, Color("c8a878"))
		var tags := ["无 → 物理撕裂", "火 → 火灼烧", "水 → 水冰封", "木 → 木中毒", "土 → 土沉坠", "金 → 金淬锋"]
		var yy := pr.position.y + 392.0
		for t in tags:
			UIKit.draw_text(self, t, Vector2(pr.position.x + 34, yy), 20, UIKit.C["text_dim"])
			yy += 30.0
		UIKit.draw_text(self, "同属性素材：层数 +1", Vector2(pr.position.x + 24, yy + 14), 20, Color("c8a878"))
		UIKit.draw_text(self, "相生素材：回 1 点主资源", Vector2(pr.position.x + 24, yy + 44), 20, Color("c8a878"))
		UIKit.draw_text(self, "相克素材：对冲无视护盾", Vector2(pr.position.x + 24, yy + 74), 20, Color("c8a878"))
		UIKit.draw_text(self, "丹药素材：回血 / 回灵 / 去负面", Vector2(pr.position.x + 24, yy + 104), 20, Color("c8a878"))


## 卡面上的选中标记：金框 + 序号角标
class _Mark extends Control:
	var order_no := 0

	func _draw() -> void:
		if order_no <= 0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.82, 0.45, 0.20))
		draw_rect(Rect2(Vector2.ZERO, size), Color("ffd27a"), false, 4.0)
		var badge := Rect2(size.x - 46, -6, 46, 40)
		draw_rect(badge, Color("2a1a12"))
		draw_rect(badge, Color("ffd27a"), false, 2.0)
		UIKit.draw_text_c(self, str(order_no), badge.get_center() + Vector2(0, -1), 24, Color("ffe8b0"))
