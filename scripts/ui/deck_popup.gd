class_name DeckPopup
extends Control
## 牌组弹窗：展示牌组 / 选择一张牌（升级、删除等）；支持排序、筛选、翻页

signal picked(index)
signal closed

const COLS := 6
const CARD_SCALE := 1.16
const PAGE_SIZE := 12

const SORTS := [["default", "默认"], ["cost", "费用"], ["type", "类型"], ["rarity", "稀有度"]]
const FILTERS := [["all", "全部"], ["attack", "攻击"], ["skill", "技能"], ["cultivate", "修行"]]
const SCHOOL_CHIPS := [["all", "全流派"], ["sword", "剑气"], ["guard", "护盾"], ["dot", "毒灼"], ["wu", "五行"], ["draw", "抽牌"], ["dan", "丹药"], ["hun", "魂术"], ["ti", "体术"], ["qi", "器术"], ["fa", "术法"], ["merge", "合卡"]]


# 流派筛选条：以 G.SCHOOL_NAMES / G.SCHOOL_ORDER 为唯一真源，末尾补合卡
func _school_chips() -> Array:
	var out: Array = [["all", "全流派"]]
	for s in G.SCHOOL_ORDER:
		out.append([s, G.SCHOOL_NAMES.get(s, s)])
	out.append(["merge", G.SCHOOL_NAMES.get("merge", "合卡")])
	return out

var entries: Array = []
var title_text := "牌组"
var selectable := false
var filter_upgradable := false
var subtitle := ""
var page := 0
var sort_key := "default"
var filter_key := "all"
var school_key := "all"
var _indices: Array = []
var _cards: Array = []
var _ui: Control
var _tooltip: CardTooltip


func setup(p_entries: Array, p_title: String, p_selectable: bool = false, p_subtitle: String = "") -> DeckPopup:
	entries = p_entries
	title_text = p_title
	selectable = p_selectable
	subtitle = p_subtitle
	return self


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	z_index = 40
	_ui = Control.new()
	_ui.position = Vector2.ZERO
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_tooltip = CardTooltip.new()
	add_child(_tooltip)
	_rebuild()


func _collect() -> void:
	var arr: Array = []
	for i in entries.size():
		var e: Dictionary = entries[i]
		if filter_upgradable and e.get("up", false):
			continue
		var cdef: Dictionary = G.card_def(e["id"])
		if filter_key != "all" and cdef["type"] != filter_key:
			continue
		if school_key != "all" and str(cdef.get("school", "wu")) != school_key:
			continue
		arr.append(i)
	var self_ref := self
	arr.sort_custom(func(a, b):
		var ca: Dictionary = G.card_def(entries[a]["id"])
		var cb: Dictionary = G.card_def(entries[b]["id"])
		match self_ref.sort_key:
			"cost":
				if int(ca["cost"]) != int(cb["cost"]):
					return int(ca["cost"]) < int(cb["cost"])
				return str(ca["name"]) < str(cb["name"])
			"type":
				var ta := _type_rank(ca["type"])
				var tb := _type_rank(cb["type"])
				if ta != tb:
					return ta < tb
				if int(ca["cost"]) != int(cb["cost"]):
					return int(ca["cost"]) < int(cb["cost"])
				return str(ca["name"]) < str(cb["name"])
			"rarity":
				var ra := _rar_rank(ca["rarity"])
				var rb := _rar_rank(cb["rarity"])
				if ra != rb:
					return ra < rb
				return str(ca["name"]) < str(cb["name"])
		return a < b)
	_indices = arr


func _type_rank(t: String) -> int:
	match t:
		"attack": return 0
		"skill": return 1
		_: return 2


func _rar_rank(r: String) -> int:
	match r:
		"basic": return 0
		"common": return 1
		"uncommon": return 2
		_: return 3


func _rebuild() -> void:
	for ch in _ui.get_children():
		ch.queue_free()
	_cards.clear()
	_collect()
	var pages: int = maxi(1, int(ceil(float(_indices.size()) / PAGE_SIZE)))
	page = clampi(page, 0, pages - 1)
	var start := page * PAGE_SIZE
	var grid_w: float = COLS * CardView.W * CARD_SCALE + (COLS - 1) * 18.0
	var x0: float = (1920.0 - grid_w) * 0.5
	var y0 := 210.0
	for k in PAGE_SIZE:
		var gi := start + k
		if gi >= _indices.size():
			break
		var real_idx: int = _indices[gi]
		var cv := CardView.new()
		cv.set_entry(entries[real_idx])
		cv.hover_scale = false
		if selectable and filter_upgradable and entries[real_idx].get("up", false):
			cv.set_playable(false)
		cv.scale = Vector2(CARD_SCALE, CARD_SCALE)
		cv.position = Vector2(x0 + (k % COLS) * (CardView.W * CARD_SCALE + 18.0), y0 + (k / COLS) * (CardView.H * CARD_SCALE + 14.0))
		cv.clicked.connect(_on_card_clicked.bind(real_idx))
		cv.hovered.connect(_on_hover)
		_ui.add_child(cv)
		_cards.append(cv)
	# 关闭按钮
	var close_b := UIKit.make_button("关 闭", Vector2(200, 64), 28, "dark")
	close_b.position = Vector2(1660, 40)
	close_b.pressed.connect(_on_close)
	_ui.add_child(close_b)
	# 排序 / 筛选 芯片（前方说明文字在 _draw 中绘制）
	var sx := x0 + 60.0
	for it in SORTS:
		var chip := _Chip.new()
		chip.text = it[1]
		chip.active = sort_key == it[0]
		chip.position = Vector2(sx, 122)
		chip.toggled.connect(func():
			if sort_key != it[0]:
				sort_key = it[0]
				page = 0
				_rebuild())
		_ui.add_child(chip)
		sx += 108.0
	var fx := x0 + grid_w - 62.0 - FILTERS.size() * 108.0 + 8.0
	for it in FILTERS:
		var chip2 := _Chip.new()
		chip2.text = it[1]
		chip2.active = filter_key == it[0]
		chip2.position = Vector2(fx, 122)
		chip2.toggled.connect(func():
			if filter_key != it[0]:
				filter_key = it[0]
				page = 0
				_rebuild())
		_ui.add_child(chip2)
		fx += 108.0
	# 流派筛选（第二行）
	var scx := x0 + 60.0
	for it in _school_chips():
		var chip3 := _Chip.new()
		chip3.text = it[1]
		chip3.active = school_key == it[0]
		chip3.position = Vector2(scx, 162)
		chip3.size = Vector2(92, 34)
		chip3.toggled.connect(func():
			if school_key != it[0]:
				school_key = it[0]
				page = 0
				_rebuild())
		_ui.add_child(chip3)
		scx += 98.0
	# 翻页
	if pages > 1:
		var prev_b := UIKit.make_button("上一页", Vector2(200, 62), 26, "dark")
		prev_b.position = Vector2(720, 968)
		prev_b.pressed.connect(func(): page -= 1; _rebuild())
		_ui.add_child(prev_b)
		var next_b := UIKit.make_button("下一页", Vector2(200, 62), 26, "dark")
		next_b.position = Vector2(1000, 968)
		next_b.pressed.connect(func(): page += 1; _rebuild())
		_ui.add_child(next_b)
	queue_redraw()


func _on_hover(cv, on: bool) -> void:
	if on:
		_tooltip.show_card(cv.entry, "点击选择此牌" if selectable else "")
		var tx: float = cv.position.x + CardView.W * 0.5 - CardTooltip.W * 0.5
		tx = clampf(tx, 20.0, 1920.0 - CardTooltip.W - 20.0)
		var ty: float = cv.position.y - _tooltip._h - 10.0
		if ty < 10.0:
			ty = clampf(cv.position.y + CardView.H + 10.0, 10.0, 1080.0 - _tooltip._h - 10.0)
		_tooltip.position = Vector2(tx, ty)
	else:
		_tooltip.hide_card()


func _on_card_clicked(_cv, real_idx: int) -> void:
	if selectable:
		picked.emit(real_idx)
		queue_free()


func _on_close() -> void:
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	# 深暗幕（不透明，彻底盖住背后的地图/战斗画面）
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.038, 0.030, 0.040))
	for i in 8:
		var a: float = 0.055 * float(8 - i) / 8.0 * 8.0
		draw_rect(Rect2(i * 34, i * 22, 1920 - i * 68, 1080 - i * 44), Color(0, 0, 0, a * 0.09), false, 34.0)
	draw_rect(Rect2(0, 0, 1920, 6), Color("c98a4a"))
	draw_rect(Rect2(0, 6, 1920, 2), Color("2a1c14"))
	UIKit.draw_text_c(self, title_text, Vector2(960, 50), 50, UIKit.C["gold"])
	var sub_line: String
	if subtitle != "":
		sub_line = subtitle
	else:
		sub_line = "共 %d 张牌" % entries.size()
	if filter_key != "all" or school_key != "all" or filter_upgradable:
		sub_line += "  ·  当前显示 %d 张" % _indices.size()
	UIKit.draw_text_c(self, sub_line, Vector2(960, 92), 24, UIKit.C["text_dim"])
	# 芯片行说明
	var grid_w: float = COLS * CardView.W * CARD_SCALE + (COLS - 1) * 18.0
	var x0: float = (1920.0 - grid_w) * 0.5
	UIKit.draw_text(self, "排序", Vector2(x0, 148), 22, UIKit.C["text_dim"])
	UIKit.draw_text(self, "筛选", Vector2(x0 + grid_w - 60.0 - FILTERS.size() * 108.0 - 54.0, 148), 22, UIKit.C["text_dim"])
	UIKit.draw_text(self, "流派", Vector2(x0, 176), 22, UIKit.C["text_dim"])
	# 底部分隔线
	draw_rect(Rect2(x0, 954, grid_w, 2), Color(0.78, 0.45, 0.24, 0.35))


class _Chip extends Control:
	signal toggled
	var text := ""
	var active := false
	var _hover := false

	func _init() -> void:
		size = Vector2(100, 36)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			toggled.emit()

	func _draw() -> void:
		var fill: Color = Color("8a4a22") if active else (Color("3a2418") if _hover else Color("241813"))
		var border: Color = Color("ffcf7a") if (active or _hover) else UIKit.C["copper"]
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": fill, "border": border, "pad": 2, "corner": false, "alpha": 0.98})
		UIKit.draw_text_c(self, text, Vector2(size.x * 0.5, size.y * 0.5 - 1), 22, Color("fff0c8") if active else (UIKit.C["text"] if _hover else UIKit.C["text_dim"]))
		if active:
			draw_rect(Rect2(8, size.y - 6, size.x - 16, 2), Color("ffe4a0"))