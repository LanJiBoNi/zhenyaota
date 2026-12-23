extends Control
## 战斗奖励：灵石 +（精英法宝）+ 三选一卡牌 / 跳过

var params: Dictionary = {}
var _cards: Array = []
var _tooltip: CardTooltip
var gold_gain := 0
var relic_gained := ""
var _bg: ColorRect
var _done := false
var _skip_btn: PixelButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bgtr := UIKit.put_bg(self, "bg/battle_bg.png")
	bgtr.z_index = -10
	_bg = ColorRect.new()
	_bg.z_index = -9
	_bg.color = Color(0.03, 0.025, 0.035, 0.52)
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	# 左侧主角（像素立绘，与战斗界面同一套素材）
	var hero := UIKit.put_tex(self, G.hero_sprite, Vector2(-36, 46), Vector2(768, 1152))
	hero.z_index = -8
	hero.modulate = Color(0.96, 0.95, 0.96, 1.0)
	# 立绘右侧被贴图边界硬切 -> 只做很轻的右下角收边（避免出现暗色竖带）
	var se := SoftEdge.new()
	se.edge_color = Color(0.022, 0.019, 0.026)
	se.position = Vector2(0, 46)
	se.size = Vector2(736, 1034)
	se.right_x = -1.0
	se.right_end = -1.0
	se.bottom_y = 950.0
	se.bottom_end = 1034.0
	se.z_index = -7
	add_child(se)
	# 奖励结算
	gold_gain = G.rng.randi_range(12, 20) + G.floor_no * 2
	G.gold += gold_gain
	if G.pending_kind == "elite":
		relic_gained = G.random_relic()
		if relic_gained != "":
			G.add_relic(relic_gained)
	# 三选一
	var ids: Array = G.random_card_choices(3)
	_tooltip = CardTooltip.new()
	add_child(_tooltip)
	var n := ids.size()
	var x0: float = 960.0 - (n * CardView.W + (n - 1) * 40.0) * 0.5
	for i in n:
		var cv := CardView.new()
		cv.set_entry({"id": ids[i], "up": false})
		cv.position = Vector2(x0 + i * (CardView.W + 40.0), 392)
		cv.clicked.connect(_on_pick.bind(ids[i]))
		cv.hovered.connect(_on_hover)
		add_child(cv)
		_cards.append(cv)
	_skip_btn = UIKit.make_button("跳过奖励", Vector2(280, 74), 28, "dark")
	_skip_btn.position = Vector2(820, 716)
	_skip_btn.pressed.connect(_on_skip)
	add_child(_skip_btn)
	queue_redraw()


func _on_hover(cv, on: bool) -> void:
	if on:
		_tooltip.show_card(cv.entry, "点击收入牌组")
		_tooltip.position = Vector2(clampf(cv.position.x + 84 - CardTooltip.W * 0.5, 20, 1920 - CardTooltip.W - 20), cv.position.y - _tooltip._h - 12)
	else:
		_tooltip.hide_card()


func _on_pick(_cv, card_id: String) -> void:
	if _done:
		return
	_done = true
	G.add_card(card_id)
	_leave()


func _on_skip() -> void:
	if _done:
		return
	_done = true
	_leave()


func _leave() -> void:
	G.finish_node()
	G.main.goto("map")


func _draw() -> void:
	UIKit.draw_screen_header(self, "战斗胜利", "第 %d 层 · %s" % [G.floor_no, G.floor_def()["name"]])
	# 灵石
	var gx := 960.0 - 120.0
	if relic_gained != "":
		gx = 700.0
	UIKit.put_icon(self, "ic_artifact", Vector2(gx, 158), 44)
	UIKit.draw_text(self, "+%d 灵石" % gold_gain, Vector2(gx + 54, 194), 32, UIKit.C["gold"])
	if relic_gained != "":
		var r: Dictionary = G.relics[relic_gained]
		UIKit.put_icon(self, r["icon"], Vector2(gx + 300, 156), 48)
		UIKit.draw_text(self, "法宝：" + str(r["name"]), Vector2(gx + 356, 192), 30, UIKit.C["gold"])
		UIKit.draw_text(self, r["desc"], Vector2(gx + 356, 226), 22, UIKit.C["text_dim"])
	UIKit.draw_text_c(self, "择一张卡牌收入牌组", Vector2(960, 316), 30, UIKit.C["text"])


func test_pick(i: int = 0) -> void:
	if i >= 0 and i < _cards.size():
		_on_pick(_cards[i], _cards[i].entry["id"])