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
var _mem := ""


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

	var tip := UIKit.mk_label("锁扣上压着一道旧符，隐约透出灵光。", 28, UIKit.C["text"])
	tip.position = Vector2(0, 52)
	tip.size = Vector2(1000, 40)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(tip)

	_art = _ChestArt.new()
	_art.position = Vector2(285, 120)
	_art.size = Vector2(430, 340)
	_panel.add_child(_art)
	_art.set_meta("opened", false)

	_open_btn = UIKit.make_button("开启宝箱", Vector2(380, 86), 34, "gold")
	_open_btn.position = Vector2(310, 492)
	_open_btn.pressed.connect(_on_open)
	_panel.add_child(_open_btn)

	_leave_btn = UIKit.make_button("不开了，转身离开", Vector2(300, 60), 24, "dark")
	_leave_btn.position = Vector2(350, 606)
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
	# 记忆碎片：木灵气的唯一来源（青绿灵光）
	_mem = G.memory_fragment(2)
	# 结果展示
	var list := _RewardList.new()
	list.gold = _gold
	list.relic = G.relics[_relic_id] if _relic_id != "" else {}
	list.card = G.card_def(_card_id) if _card_id != "" else {}
	list.mem = _mem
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
	UIKit.draw_screen_header(self, "宝箱", "第 %d 岛 · 尘封遗物" % G.floor_no)


class _ChestArt extends Control:
	var _t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var cx := size.x * 0.5
		var pulse := 0.5 + 0.5 * sin(_t * 2.2)
		# 灵光（多层圆环柔光）
		draw_circle(Vector2(cx, size.y * 0.5), 150.0 + pulse * 8.0, Color(0.95, 0.72, 0.36, 0.05 + pulse * 0.03))
		draw_circle(Vector2(cx, size.y * 0.5), 118.0, Color(0.98, 0.80, 0.45, 0.06 + pulse * 0.05))
		# 接地阴影
		_ellipse(Vector2(cx, size.y - 26), Vector2(150, 22), Color(0.02, 0.015, 0.02, 0.62))
		_ellipse(Vector2(cx, size.y - 26), Vector2(110, 13), Color(0.01, 0.008, 0.01, 0.55))
		var tex := UIKit.tex("ui/chest_sprite.png")
		if tex:
			var tw: float = tex.get_width()
			var th: float = tex.get_height()
			var s: float = minf((size.x - 20.0) / tw, (size.y - 36.0) / th)
			var w: float = tw * s
			var h: float = th * s
			var bob := sin(_t * 1.6) * 3.0
			draw_texture_rect(tex, Rect2(cx - w * 0.5, size.y - 22.0 - h + bob, w, h), false)
		# 星芒
		for k in 4:
			var a: float = 0.35 + 0.65 * maxf(0.0, sin(_t * 2.4 + k * 1.7))
			var p := Vector2(cx - 130 + k * 86, 34 + (k % 2) * 30)
			var r: float = 4.0 + 3.0 * a
			draw_rect(Rect2(p.x - r, p.y - 1.5, r * 2, 3), Color(1.0, 0.92, 0.66, a))
			draw_rect(Rect2(p.x - 1.5, p.y - r, 3, r * 2), Color(1.0, 0.92, 0.66, a))
	func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
		draw_colored_polygon(pts, col)


class _RewardList extends Control:
	var gold := 0
	var relic: Dictionary = {}
	var card: Dictionary = {}
	var mem := ""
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
			draw_texture_rect(UIKit.icon("ic_card"), Rect2(170, y - 26, 48, 48), false)
			UIKit.draw_text(self, "卡牌「%s」" % card["name"], Vector2(238, y + 12), 34, UIKit.C["text"])
			UIKit.draw_text(self, "已收入牌组", Vector2(238, y + 48), 22, UIKit.C["text_dim"])
			y += 108.0
		if mem != "":
			# 青绿灵光：木灵气
			var mc: Color = G.SPIRIT_COLORS["wood"]
			draw_rect(Rect2(162, y - 30, 54, 54), mc.darkened(0.65))
			draw_colored_polygon(PackedVector2Array([
				Vector2(189, y - 26), Vector2(207, y - 4), Vector2(189, y + 18), Vector2(171, y - 4)]), mc)
			UIKit.draw_text(self, mem, Vector2(238, y + 6), 32, mc.lightened(0.25))
			UIKit.draw_text(self, "遗憾与思念凝成的碎片 · 木灵气只从记忆里出", Vector2(238, y + 42), 22, UIKit.C["text_dim"])


func test_open() -> void:
	_on_open()

func test_continue() -> void:
	_leave_now()