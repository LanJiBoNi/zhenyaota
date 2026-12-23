extends Control
## 结算界面：胜利 / 失败，可重开

var params: Dictionary = {}
var won := false
var _panel: PanelBox


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	won = bool(params.get("won", false))
	var bgtr := UIKit.put_bg(self, "bg/title_bg.png" if won else "bg/boss_bg.png")
	bgtr.z_index = -10
	if not won:
		bgtr.modulate = Color(0.62, 0.52, 0.56, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.04, 0.5 if won else 0.62)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	_panel = PanelBox.new()
	_panel.position = Vector2(460, 240)
	_panel.size = Vector2(1000, 620)
	_panel.fill = Color("1f1512")
	add_child(_panel)

	# 结局大字
	var title := _Title.new()
	title.text = "镇妖塔重归清静" if won else "道心破碎"
	title.won = won
	title.position = Vector2(0, 40)
	title.size = Vector2(1000, 110)
	_panel.add_child(title)

	var sub_txt: String = "八层妖塔尽数荡平，塔主伏诛，山下重见月明。" if won else "止步于第 %d 层 · %s。妖塔仍在，待你重整旗鼓。" % [G.floor_no, G.floor_def()["name"]]
	var sub := UIKit.mk_label(sub_txt, 26, UIKit.C["text_dim"])
	sub.position = Vector2(60, 150)
	sub.size = Vector2(880, 44)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(sub)

	# 数据面板
	var stats := _Stats.new()
	stats.position = Vector2(110, 220)
	stats.size = Vector2(780, 240)
	_panel.add_child(stats)

	var again := UIKit.make_button("再入妖塔", Vector2(340, 84), 32, "gold")
	again.position = Vector2(120, 500)
	again.pressed.connect(func():
		G.new_run()
		G.main.goto("map"))
	_panel.add_child(again)

	var to_title := UIKit.make_button("返回标题", Vector2(300, 84), 30, "dark")
	to_title.position = Vector2(560, 500)
	to_title.pressed.connect(func(): G.main.goto("title"))
	_panel.add_child(to_title)
	queue_redraw()


func _draw() -> void:
	UIKit.draw_screen_header(self, "功德圆满" if won else "身陨道消", "第 %d 层 · %s" % [G.floor_no, G.floor_def()["name"]])


class _Title extends Control:
	var text := ""
	var won := false
	func _draw() -> void:
		var col: Color = Color("ffd978") if won else Color("d05a48")
		UIKit.draw_text_c(self, text, Vector2(size.x * 0.5, 52), 68, col)


class _Stats extends Control:
	func _draw() -> void:
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": Color("2a1c18"), "pad": 4, "corner": false, "alpha": 0.95})
		# 左列：气血 / 灵石
		var hp_r := Rect2(48, 56, 280, 28)
		UIKit.draw_bar(self, hp_r, float(G.hp) / float(max(1, G.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		UIKit.draw_text_c(self, "气血 %d / %d" % [G.hp, G.max_hp], hp_r.get_center() + Vector2(0, -1), 18, Color("fff0d8"))
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(48, 110, 40, 40), false)
		UIKit.draw_text(self, "灵石 %d" % G.gold, Vector2(100, 140), 30, UIKit.C["gold"])
		# 右列：牌组 / 法宝
		UIKit.draw_text(self, "牌组 %d 张" % G.deck.size(), Vector2(430, 76), 30, UIKit.C["text"])
		UIKit.draw_text(self, "法宝 %d 件" % G.relic_ids.size(), Vector2(430, 140), 30, UIKit.C["text"])
		var rx := 430.0
		for id in G.relic_ids:
			var r: Dictionary = G.relics[id]
			draw_texture_rect(UIKit.icon(r["icon"]), Rect2(rx, 164, 40, 40), false)
			UIKit.draw_text(self, r.get("short", r["name"]), Vector2(rx + 46, 194), 22, UIKit.C["text_dim"])
			rx += 116.0


func test_again() -> void:
	G.new_run()
	G.main.goto("map")