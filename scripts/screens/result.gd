extends Control
## 结算界面：胜利 / 失败，可重开

var params: Dictionary = {}
var won := false
var _panel: PanelBox
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	won = bool(params.get("won", false))
	var bgtr := UIKit.put_bg(self, "bg/title_bg.png" if won else "bg/boss_bg.png")
	bgtr.z_index = -10
	if won:
		bgtr.modulate = Color(1.0, 0.97, 0.90, 1.0)
	else:
		bgtr.modulate = Color(0.52, 0.40, 0.44, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.035, 0.03, 0.34 if won else 0.64)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)

	_panel = PanelBox.new()
	_panel.position = Vector2(460, 190)
	_panel.size = Vector2(1000, 730)
	_panel.fill = Color("22160f") if won else Color("1a1214")
	_panel.border = Color("e0a050") if won else Color("7a3a34")
	add_child(_panel)

	# 结局大字
	var title := _Title.new()
	title.text = "拼回一片自己" if won else "幻境崩溃 · 再入"
	title.won = won
	title.position = Vector2(0, 34)
	title.size = Vector2(1000, 110)
	_panel.add_child(title)

	var sub_txt: String = "六座浮岛走尽，怨念散作微光 —— 你从这一重幻境里，拼回了自己的一片。" if won \
		else "止步于第 %d 岛 · %s。幻境崩溃，你会再进来的 —— 已回收的灵气不会散。" % [G.floor_no, G.floor_def()["name"]]
	var sub_fs := 26 if won else 24
	var sub := UIKit.mk_label(sub_txt, sub_fs, UIKit.C["text"] if won else Color("c09a98"))
	sub.position = Vector2(40, 146)
	sub.size = Vector2(920, 44)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(sub)

	# 角色 · 主修 · 天劫
	var who := UIKit.mk_label("%s · %s · 天劫 %d · 入第 %d 岛" % [G.hero_name, G.hero_title, G.asc, G.floor_no], 20, Color(0.78, 0.66, 0.52, 0.95))
	who.position = Vector2(60, 186)
	who.size = Vector2(880, 30)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(who)
	# 解锁提示
	if won and G.last_unlock != "":
		var uc: Dictionary = G.char_def(G.last_unlock)
		var unl := UIKit.mk_label("新角色「%s」已解锁 · 可回标题择人" % uc["name"], 22, Color("ffe0a0"))
		unl.position = Vector2(60, 682)
		unl.size = Vector2(880, 26)
		unl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_panel.add_child(unl)

	# 数据面板
	var stats := _Stats.new()
	stats.won = won
	stats.position = Vector2(90, 218)
	stats.size = Vector2(820, 300)
	_panel.add_child(stats)

	# 灵气回收条（六岛走完 / 半途崩溃都给出已回收存量）
	var band := _SpiritBand.new()
	band.won = won
	band.position = Vector2(60, 528)
	band.size = Vector2(880, 46)
	_panel.add_child(band)

	var again := UIKit.make_button("再入幻境" if not won else "再走一境", Vector2(340, 84), 32, "gold")
	again.position = Vector2(120, 588)
	again.pressed.connect(func():
		if G.run_lost and not G.island_snapshot.is_empty():
			# 死亡回溯：回本岛起点，气血/牌库/灵石复位，已回收灵气保留
			G.rewind_island()
			G.main.goto("map")
			return
		G.new_run(G.char_id, G.asc)
		G.main.goto("map"))
	_panel.add_child(again)

	var to_title := UIKit.make_button("返回标题", Vector2(300, 84), 30, "dark")
	to_title.position = Vector2(580, 588)
	to_title.pressed.connect(func(): G.main.goto("title"))
	_panel.add_child(to_title)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# 先画氛围光，再画顶栏（顶栏压条不会被氛围光染色）
	if won:
		# 金色天光：自顶部中心发散的柔光束
		var cx := 960.0
		for i in 7:
			var a := -0.72 + i * 0.24 + sin(_t * 0.6 + i) * 0.02
			var sp: float = 0.16 + 0.03 * sin(_t * 1.1 + i * 1.3)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx + (i - 3) * 40.0, 0),
				Vector2(cx + (i - 3) * 40.0 + 26.0, 0),
				Vector2(cx + sin(a) * 1400.0 + 180.0, 1080),
				Vector2(cx + sin(a) * 1400.0 - 180.0, 1080)]),
				Color(1.0, 0.85, 0.5, sp * 0.34))
		# 飘落金屑
		for k in 26:
			var ph: float = fmod(_t * (0.06 + (k % 5) * 0.012) + k * 0.137, 1.0)
			var x: float = fmod(k * 337.0 + sin(_t * 0.7 + k) * 30.0, 1920.0)
			var y: float = 1080.0 - ph * 1140.0
			var s: float = 3.0 + (k % 3) * 2.0
			var al: float = 0.55 * (0.4 + 0.6 * sin(ph * PI))
			draw_rect(Rect2(x, y, s, s), Color(1.0, 0.88, 0.56, al))
		# 金色暗角光晕
		draw_rect(Rect2(0, 1020, 1920, 60), Color(0.95, 0.7, 0.35, 0.10 + 0.04 * sin(_t * 1.6)))
	else:
		# 失败：暗红血月氛围 + 边缘暗角
		var pulse := 0.5 + 0.5 * sin(_t * 1.3)
		draw_circle(Vector2(960, -240), 520.0, Color(0.72, 0.16, 0.14, 0.14 + pulse * 0.06))
		draw_circle(Vector2(960, -240), 420.0, Color(0.85, 0.22, 0.16, 0.08 + pulse * 0.04))
		for i in 12:
			var h: float = 10.0 + i * 8.0
			draw_rect(Rect2(0, 1080 - h, 1920, h), Color(0.02, 0.01, 0.015, 0.045 * i))
		for k in 16:
			var ph2: float = fmod(_t * (0.05 + (k % 4) * 0.012) + k * 0.211, 1.0)
			var x2: float = fmod(k * 419.0 + sin(_t * 0.5 + k) * 26.0, 1920.0)
			var y2: float = 1080.0 - ph2 * 1100.0
			draw_rect(Rect2(x2, y2, 4, 4), Color(0.55, 0.32, 0.30, 0.35 * (0.4 + 0.6 * sin(ph2 * PI))))
	UIKit.draw_screen_header(self, "一境已尽" if won else "幻境崩溃", "第 %d 岛 · %s" % [G.floor_no, G.floor_def()["name"]])


## 灵气回收条：五行存量 + 木系来源注记
class _SpiritBand extends Control:
	var won := true
	func _draw() -> void:
		var accent: Color = UIKit.C["copper_hi"] if won else Color("8a4a3c")
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": Color("261a15") if won else Color("1d1516"), "pad": 3, "corner": false, "alpha": 0.92, "corner_orn": false})
		UIKit.draw_text(self, "灵气回收", Vector2(18, 30), 24, accent)
		var x := 132.0
		var total := 0
		for k in G.SPIRIT_ORDER:
			var v := int(G.spirit.get(k, 0))
			total += v
			var col: Color = G.SPIRIT_COLORS[k]
			var r := Rect2(x, 8, 104, 30)
			draw_rect(r.grow(1), Color(0.02, 0.014, 0.018, 0.8))
			draw_rect(r, col.darkened(0.62))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), col.darkened(0.1))
			# 菱形灵石
			var c := Vector2(r.position.x + 18, r.position.y + 15)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(9, 0), c + Vector2(0, 9), c + Vector2(-9, 0)]), col)
			UIKit.draw_text(self, G.SPIRIT_SHORT[k], Vector2(r.position.x + 32, r.position.y + 24), 22, Color("fff0d8"))
			UIKit.draw_text_c(self, str(v), Vector2(r.end.x - 20, r.position.y + 16), 24, Color("fff0d8") if v > 0 else Color(0.55, 0.5, 0.45, 0.9))
			x += 110.0
		var tip := "共 %d 枚" % total
		if total == 0:
			tip = "尚无"
		UIKit.draw_text(self, tip, Vector2(x + 6, 30), 20, Color(0.72, 0.64, 0.52, 0.95))


class _Title extends Control:
	var text := ""
	var won := false
	func _draw() -> void:
		var col: Color = Color("ffdf8a") if won else Color("d0503e")
		UIKit.draw_text_c(self, text, Vector2(size.x * 0.5 + 2, 54), 66, Color(0.06, 0.04, 0.03, 0.85))
		UIKit.draw_text_c(self, text, Vector2(size.x * 0.5, 52), 66, col)
		# 标题下铜饰分隔线
		var half := 190.0
		var y := 96.0
		draw_rect(Rect2(size.x * 0.5 - half, y, half - 14, 3), Color("d08a48") if won else Color("8a4038"))
		draw_rect(Rect2(size.x * 0.5 + 14, y, half - 14, 3), Color("d08a48") if won else Color("8a4038"))
		draw_rect(Rect2(size.x * 0.5 - 7, y - 4, 14, 11), Color("ffd98a") if won else Color("b0503e"))


class _Stats extends Control:
	var won := true
	func _draw() -> void:
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": Color("2a1c18") if won else Color("201618"), "pad": 4, "corner": false, "alpha": 0.95, "corner_orn": true})
		var accent: Color = UIKit.C["copper_hi"] if won else Color("8a4a3c")
		# —— 左列：气血 / 灵石 ——
		UIKit.draw_text(self, "气血", Vector2(44, 56), 24, accent)
		var hp_r := Rect2(120, 34, 250, 30)
		UIKit.draw_bar(self, hp_r, float(G.hp) / float(max(1, G.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		UIKit.draw_text_c(self, "%d / %d" % [G.hp, G.max_hp], hp_r.get_center() + Vector2(0, -1), 20, Color("fff0d8"))
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(44, 90, 42, 42), false)
		UIKit.draw_text(self, "灵石 %d" % G.gold, Vector2(98, 122), 30, UIKit.C["gold"])
		UIKit.draw_text(self, "牌组 %d 张" % G.deck.size(), Vector2(44, 186), 24, UIKit.C["text"])
		# —— 左列下半：兵器（带剩余次数）——
		UIKit.draw_text(self, "兵器", Vector2(44, 226), 22, accent)
		if G.weapon_items.is_empty():
			UIKit.draw_text(self, "空手而行", Vector2(120, 226), 22, UIKit.C["text_dim"])
		else:
			var wx := 44.0
			for wv in G.weapon_items:
				var wd: Dictionary = G.weapon_def(str(wv["id"]))
				draw_rect(Rect2(wx - 4, 236, 96, 48), Color(0.10, 0.075, 0.06, 0.9))
				draw_texture_rect(UIKit.icon(str(wd["icon"])), Rect2(wx, 240, 40, 40), false)
				UIKit.draw_text(self, str(wd["name"]), Vector2(wx + 44, 260), 20, UIKit.C["text"])
				UIKit.draw_text(self, "%d 次" % int(wv.get("uses", 0)), Vector2(wx + 44, 282), 18, Color("9c8a6a"))
				wx += 130.0
		# 中线
		draw_rect(Rect2(410, 26, 2, size.y - 52), Color(accent.r, accent.g, accent.b, 0.35))
		# —— 右列：法宝陈列 ——
		UIKit.draw_text(self, "法宝 %d 件" % G.relic_ids.size(), Vector2(440, 50), 24, accent)
		if G.relic_ids.is_empty():
			UIKit.draw_text(self, "两袖清风，未携法宝", Vector2(440, 106), 24, UIKit.C["text_dim"])
		else:
			var cols := 4
			var cell_w: float = (size.x - 440.0 - 30.0) / cols
			for k in mini(G.relic_ids.size(), 8):
				var r: Dictionary = G.relics[G.relic_ids[k]]
				var cx: float = 440.0 + (k % cols) * cell_w + cell_w * 0.5
				var cy: float = 88.0 + int(k / cols) * 100.0
				draw_texture_rect(UIKit.icon(r["icon"]), Rect2(cx - 24, cy, 48, 48), false)
				var nm2: String = str(r.get("short", r["name"]))
				var fs2 := 21
				while fs2 > 13 and UIKit.text_size(nm2, fs2).x > cell_w - 6.0:
					fs2 -= 1
				UIKit.draw_text_c(self, nm2, Vector2(cx, cy + 72), fs2, UIKit.C["text_dim"])
			if G.relic_ids.size() > 8:
				UIKit.draw_text(self, "…等 %d 件" % G.relic_ids.size(), Vector2(440, size.y - 14), 20, UIKit.C["text_dim"])


func test_again() -> void:
	if G.run_lost and not G.island_snapshot.is_empty():
		G.rewind_island()
		G.main.goto("map")
		return
	G.new_run(G.char_id, G.asc)
	G.main.goto("map")