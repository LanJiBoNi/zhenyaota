class_name DeckPopup
extends Control
## 牌组弹窗：展示牌组 / 选择一张牌（升级、删除等）

signal picked(index)
signal closed

const COLS := 8
const ROWS := 3
const PAGE_SIZE := 24

var entries: Array = []
var title_text := "牌组"
var selectable := false
var filter_upgradable := false
var subtitle := ""
var page := 0
var _cards: Array = []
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
	_tooltip = CardTooltip.new()
	add_child(_tooltip)
	_rebuild()


func _rebuild() -> void:
	for cv in _cards:
		if is_instance_valid(cv):
			cv.queue_free()
	_cards.clear()
	var indices: Array = []
	if filter_upgradable:
		for i in entries.size():
			if not entries[i].get("up", false):
				indices.append(i)
	else:
		for i in entries.size():
			indices.append(i)
	var pages: int = maxi(1, int(ceil(float(indices.size()) / PAGE_SIZE)))
	page = clampi(page, 0, pages - 1)
	var start := page * PAGE_SIZE
	var grid_w: float = COLS * CardView.W + (COLS - 1) * 16.0
	var x0: float = (1920.0 - grid_w) * 0.5
	var y0 := 190.0
	for k in PAGE_SIZE:
		var gi := start + k
		if gi >= indices.size():
			break
		var real_idx: int = indices[gi]
		var cv := CardView.new()
		cv.set_entry(entries[real_idx])
		var can_up: bool = not entries[real_idx].get("up", false)
		if selectable and filter_upgradable and not can_up:
			cv.playable = false
		cv.position = Vector2(x0 + (k % COLS) * (CardView.W + 16.0), y0 + (k / COLS) * (CardView.H + 14.0))
		cv.clicked.connect(_on_card_clicked.bind(real_idx))
		cv.hovered.connect(_on_hover)
		add_child(cv)
		_cards.append(cv)
	# 关闭按钮
	var close_b := UIKit.make_button("关闭", Vector2(220, 70), 28, "dark")
	close_b.position = Vector2(1640, 48)
	close_b.pressed.connect(_on_close)
	add_child(close_b)
	if pages > 1:
		var prev_b := UIKit.make_button("上一页", Vector2(200, 66), 26, "dark")
		prev_b.position = Vector2(700, 980)
		prev_b.pressed.connect(func(): page -= 1; _rebuild())
		add_child(prev_b)
		var next_b := UIKit.make_button("下一页", Vector2(200, 66), 26, "dark")
		next_b.position = Vector2(1020, 980)
		next_b.pressed.connect(func(): page += 1; _rebuild())
		add_child(next_b)
	queue_redraw()


func _on_hover(cv, on: bool) -> void:
	if on:
		_tooltip.show_card(cv.entry, "点击选择此牌" if selectable else "")
		var tx: float = cv.position.x + CardView.W * 0.5 - CardTooltip.W * 0.5
		tx = clampf(tx, 20.0, 1920.0 - CardTooltip.W - 20.0)
		var ty: float = cv.position.y - _tooltip._h - 10.0
		if ty < 10.0:
			ty = cv.position.y + CardView.H + 10.0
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
	# 实底遮罩（不依赖 ColorRect 透明度混合）
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.03, 0.024, 0.036, 0.90))
	UIKit.draw_text_c(self, title_text, Vector2(960, 76), 52, UIKit.C["gold"])
	if subtitle != "":
		UIKit.draw_text_c(self, subtitle, Vector2(960, 132), 24, UIKit.C["text_dim"])
	else:
		var cnt: int = entries.size()
		UIKit.draw_text_c(self, "共 %d 张牌 · 点击空白处不会关闭" % cnt, Vector2(960, 132), 24, UIKit.C["text_dim"])