extends Control
## 宝箱：开启获得灵石、法宝与卡牌

var params: Dictionary = {}
var _opened := false
var _panel: PanelBox
var _open_btn: PixelButton
var _leave_btn: PixelButton
var _art: Control
var _rewards: Array = []   # [{icon, text, sub}]
var _relic_id := ""
var _card_id := ""
var _gold := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bgtr := UIKit.put_bg(self, "bg/chest_bg.png")
	bgtr.z_index = -10
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.04, 0.6)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	_panel = PanelBox.new()
	_panel.position = Vector2(460, 190)
	_panel.size = Vector2(1000, 760)
	_panel.fill = Color("221713")
	add_child(_panel)

	var tip := UIKit.mk_label("尘封已久的铜箱，锁扣上还留着一道旧符。", 28, UIKit.C["text"])
	tip.position = Vector2(0, 56)
	tip.size = Vector2(1000, 40)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(tip)

	_art = _ChestArt.new()
	_art.position = Vector2(290, 120)
	_art.size = Vector2(280, 230)
	_art.scale = Vector2(1.45, 1.45)
	_panel.add_child(_art)

	_open_btn = UIKit.make_button("开启宝箱", Vector2(360, 86), 34, "gold")
	_open_btn.position = Vector2(320, 470)
	_open_btn.pressed.connect(_on_open)
	_panel.add_child(_open_btn)

	_leave_btn = UIKit.make_button("不开了，转身离开", Vector2(340, 66), 24, "dark")
	_leave_btn.position = Vector2(330, 584)
	_leave_btn.pressed.connect(_leave_now)
	_panel.add_child(_leave_btn)
	queue_redraw()


func _on_open() -> void:
	if _opened:
		return
	_opened = true
	_open_btn.visible = false
	if _leave_btn != null:
		_leave_btn.visible = false
	_art.visible = false
	# 奖励
	_gold = G.rng.randi_range(28, 42)
	G.gold += _gold
	_relic_id = G.random_relic()
	if _relic_id != "":
		G.add_relic(_relic_id)
	_card_id = G.random_card_id(["common", "uncommon", "rare"])
	if _card_id != "":
		G.add_card(_card_id)
	# 结果展示
	var list := _RewardList.new()
	list.gold = _gold
	list.relic = G.relics[_relic_id] if _relic_id != "" else {}
	list.card = G.card_def(_card_id) if _card_id != "" else {}
	list.position = Vector2(80, 110)
	list.size = Vector2(840, 470)
	_panel.add_child(list)
	var cont := UIKit.make_button("收下前行", Vector2(320, 78), 30, "gold")
	cont.position = Vector2(340, 620)
	cont.pressed.connect(_leave_now)
	_panel.add_child(cont)
	queue_redraw()


func _leave_now() -> void:
	G.finish_node()
	G.main.goto("map")


func _draw() -> void:
	UIKit.draw_screen_header(self, "宝箱", "尘封已久的铜箱，锁扣上还留着一道旧符")


class _ChestArt extends Control:
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var cx := size.x * 0.5
		# 光晕
		var pulse := 0.5 + 0.5 * sin(t * 2.2)
		draw_circle(Vector2(cx, 130), 110.0, Color(0.95, 0.72, 0.36, 0.05 + pulse * 0.05))
		# 铜箱（像素块拼装）
		var base_y := 96.0
		draw_rect(Rect2(cx - 92, base_y + 34, 184, 96), Color("24160f"))
		draw_rect(Rect2(cx - 86, base_y + 40, 172, 84), Color("7a4423"))
		draw_rect(Rect2(cx - 86, base_y + 40, 172, 8), Color("c07a3e"))
		draw_rect(Rect2(cx - 86, base_y + 112, 172, 12), Color("4a2816"))
		# 箱盖
		draw_rect(Rect2(cx - 98, base_y, 196, 44), Color("1d120e"))
		draw_rect(Rect2(cx - 92, base_y + 6, 184, 32), Color("9a5a2c"))
		draw_rect(Rect2(cx - 92, base_y + 6, 184, 8), Color("e0a050"))
		draw_rect(Rect2(cx - 98, base_y + 38, 196, 8), Color("3a2014"))
		# 铜箍
		for bx in [cx - 70, cx + 46]:
			draw_rect(Rect2(bx, base_y, 24, 136), Color("5a3218"))
			draw_rect(Rect2(bx + 3, base_y + 4, 18, 6), Color("d08a48"))
			draw_rect(Rect2(bx + 3, base_y + 46, 18, 78), Color("b5733c"))
			draw_rect(Rect2(bx + 6, base_y + 54, 6, 62), Color("e0a050"))
		# 锁扣
		draw_rect(Rect2(cx - 20, base_y + 34, 40, 44), Color("2a1a12"))
		draw_rect(Rect2(cx - 14, base_y + 40, 28, 32), Color("e0b04a"))
		draw_rect(Rect2(cx - 6, base_y + 50, 12, 14), Color("3a2412"))
		# 闪光
		for k in 5:
			var a := 0.5 + 0.5 * sin(t * 3.0 + k * 1.9)
			var p := Vector2(cx - 80 + k * 40, base_y - 14 - (k % 2) * 12)
			draw_rect(Rect2(p, Vector2(6, 6)), Color(1.0, 0.9, 0.6, a * 0.8))


class _RewardList extends Control:
	var gold := 0
	var relic: Dictionary = {}
	var card: Dictionary = {}
	func _draw() -> void:
		UIKit.draw_text_c(self, "—— 宝 箱 开 启 ——", Vector2(size.x * 0.5, 36), 32, UIKit.C["gold"])
		var y := 112.0
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(170, y - 26, 48, 48), false)
		UIKit.draw_text(self, "灵石 +%d" % gold, Vector2(238, y + 12), 34, UIKit.C["text"])
		y += 78.0
		if not relic.is_empty():
			draw_texture_rect(UIKit.icon(relic["icon"]), Rect2(170, y - 26, 48, 48), false)
			UIKit.draw_text(self, "法宝「%s」" % relic["name"], Vector2(238, y + 12), 34, UIKit.C["text"])
			UIKit.draw_text(self, relic["desc"], Vector2(238, y + 48), 22, UIKit.C["text_dim"])
			y += 108.0
		if not card.is_empty():
			draw_texture_rect(UIKit.icon("ic_talisman"), Rect2(170, y - 26, 48, 48), false)
			UIKit.draw_text(self, "卡牌「%s」" % card["name"], Vector2(238, y + 12), 34, UIKit.C["text"])
			UIKit.draw_text(self, "已收入牌组", Vector2(238, y + 48), 22, UIKit.C["text_dim"])


func test_open() -> void:
	_on_open()

func test_continue() -> void:
	_leave_now()