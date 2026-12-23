extends Control
## 怨念志：幻境图鉴（数据驱动，从 enemies.json + 跨局击杀数读）

var params: Dictionary = {}
var _t := 0.0
var _rows: Array = []
var _hover := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/title_bg.png")
	bg.z_index = -10
	bg.modulate = Color(0.62, 0.60, 0.66, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.045, 0.78)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)
	_rows = G.codex_rows()
	var back := UIKit.make_button("返回", Vector2(220, 72), 28, "dark")
	back.position = Vector2(60, 964)
	back.pressed.connect(func(): G.main.goto("title"))
	add_child(back)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _cell_rect(i: int) -> Rect2:
	var col := i % 4
	var row := int(i / 4)
	return Rect2(112 + col * 428, 176 + row * 384, 396, 352)


## 按「·」分段贪心折行：段不拆开，避免把词切成两半
func _wrap_segments(txt: String, fs: int, max_w: float) -> Array:
	var segs: Array = []
	for s in txt.split("·"):
		var t := str(s).strip_edges()
		if t != "":
			segs.append(t)
	var lines: Array = []
	var cur := ""
	for i in segs.size():
		var piece: String = str(segs[i]) + (" ·" if i < segs.size() - 1 else "")
		var trial := (cur + (" " if cur != "" else "") + piece).strip_edges()
		if cur != "" and UIKit.text_size(trial, fs).x > max_w:
			lines.append(cur)
			cur = piece.strip_edges()
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	return lines


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = -1
		for i in _rows.size():
			if _cell_rect(i).has_point(event.position):
				_hover = i
		queue_redraw()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		G.main.goto("title")


func _draw() -> void:
	# 顶栏
	draw_rect(Rect2(0, 0, 1920, 132), Color(0.035, 0.03, 0.04, 0.86))
	draw_rect(Rect2(0, 129, 1920, 3), UIKit.C["copper_lo"])
	UIKit.draw_text(self, "怨念志", Vector2(60, 78), 46, UIKit.C["gold"])
	UIKit.draw_text(self, "· 幻境里散不掉的，都是没放下的", Vector2(238, 78), 26, UIKit.C["text_dim"])
	var total := 0
	for r in _rows:
		total += int(r["kills"])
	var kt := "已记录击杀 %d 次　·　灵气回收 %d 枚" % [total, G.spirit_total()]
	var kw: float = UIKit.text_size(kt, 24).x
	UIKit.draw_text(self, kt, Vector2(1860 - kw, 78), 24, Color(0.80, 0.68, 0.50, 0.95))

	for i in _rows.size():
		_draw_cell(i, _rows[i])

	UIKit.draw_text_c(self, "同一只怨念，换个门路看它就是另一种灵气 —— 这张表就是一境的地图。", Vector2(960, 1042), 22, Color(0.62, 0.56, 0.48, 0.9))


func _draw_cell(i: int, row: Dictionary) -> void:
	var r := _cell_rect(i)
	var hot := _hover == i
	var rank := str(row["rank"])
	var accent: Color = UIKit.C["copper_hi"]
	if rank == "boss":
		accent = Color("d06a52")
	elif rank == "elite":
		accent = Color("c8a04a")
	elif rank == "memory":
		accent = G.SPIRIT_COLORS["wood"]
	# 投影 + 面板
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0.01, 0.008, 0.012, 0.45))
	UIKit.draw_panel(self, r, {"fill": Color("241a15") if not hot else Color("2e211a"), "pad": 3, "corner": true, "alpha": 0.97, "corner_orn": true})
	draw_rect(Rect2(r.position.x + 8, r.position.y + 4, r.size.x - 16, 3), accent)
	# 立绘框（左）
	var fr := Rect2(r.position.x + 14, r.position.y + 22, 132, 208)
	draw_rect(fr, Color(0.055, 0.045, 0.05, 0.95))
	draw_rect(fr, accent.darkened(0.35), false, 1.5)
	var spr := str(row["sprite"])
	if spr != "":
		var tex: Texture2D = UIKit.tex("enemies/%s" % spr)
		if tex:
			var tw := float(tex.get_width())
			var th := float(tex.get_height())
			var s: float = minf((fr.size.x - 10.0) / tw, (fr.size.y - 10.0) / th)
			var w := tw * s
			var h := th * s
			var wob := sin(_t * 1.4 + float(i)) * 2.0
			draw_texture_rect(tex, Rect2(fr.get_center().x - w * 0.5, fr.end.y - 6.0 - h + wob, w, h), false)
	# 名称 + 称号
	var nx := fr.end.x + 14.0
	var val_w: float = r.end.x - (nx + 44.0) - 16.0
	UIKit.draw_text(self, str(row["name"]), Vector2(nx, r.position.y + 46), 30, Color("f4dca8"))
	var ttl := UIKit.wrap_text(str(row["title"]), 18, val_w)
	UIKit.draw_text(self, ttl.split("\n")[0], Vector2(nx, r.position.y + 74), 18, Color(0.70, 0.62, 0.50, 0.92))
	var y := r.position.y + 104.0
	# 怨念类型 / 对应路：标签在左，值按宽度折行，绝不越出卡面
	for pair in [["怨念", str(row["grudge"])], ["门路", str(row["path"])]]:
		UIKit.draw_text(self, str(pair[0]), Vector2(nx, y), 18, Color(0.66, 0.58, 0.46, 0.95))
		var lns2 := UIKit.wrap_text(str(pair[1]), 21, val_w).split("\n")
		for k in lns2.size():
			UIKit.draw_text(self, lns2[k], Vector2(nx + 44.0, y + k * 24.0), 21, Color("efd9b0"))
		y += 26.0 + float(maxi(0, lns2.size() - 1)) * 24.0
	# 回收灵气（菱石 + 名）
	var rk := str(row["recycle"])
	var rc: Color = G.SPIRIT_COLORS.get(rk, UIKit.C["gold"])
	var rn: String = G.SPIRIT_SHORT.get(rk, rk)
	var cpos := Vector2(nx + 52, y + 2.0)
	draw_colored_polygon(PackedVector2Array([cpos + Vector2(0, -9), cpos + Vector2(9, 0), cpos + Vector2(0, 9), cpos + Vector2(-9, 0)]), rc)
	UIKit.draw_text(self, "%s 灵气" % rn, Vector2(nx + 68, y + 9.0), 21, rc.lightened(0.2))
	# 战斗表现（按「·」分段折行，避免断词）
	var play := str(row["play"])
	var lines := _wrap_segments(play, 20, float(r.size.x) - 40.0)
	for k in mini(lines.size(), 2):
		UIKit.draw_text(self, lines[k], Vector2(fr.position.x, r.position.y + 252 + k * 24), 20, UIKit.C["text"])
	# 击杀次数（右下角铜签）
	var kills := int(row["kills"])
	var ktxt := "已击杀 %d 次" % kills if kills > 0 else "未曾交手"
	var kw: float = UIKit.text_size(ktxt, 19).x
	var kr := Rect2(r.end.x - kw - 34, r.end.y - 44, kw + 22, 30)
	draw_rect(kr, Color(0.10, 0.075, 0.06, 0.95))
	draw_rect(kr, accent.darkened(0.2), false, 1.0)
	UIKit.draw_text(self, ktxt, Vector2(kr.position.x + 11, kr.position.y + 21), 19, Color("ffe6b0") if kills > 0 else Color(0.55, 0.50, 0.44, 0.95))
	# 品阶标（右上）
	var tag := "岛主" if rank == "boss" else ("精英" if rank == "elite" else ("记忆" if rank == "memory" else "小怪"))
	var tw2: float = UIKit.text_size(tag, 17).x
	draw_rect(Rect2(r.end.x - tw2 - 20, r.position.y + 12, tw2 + 12, 24), Color(0.10, 0.075, 0.06, 0.92))
	UIKit.draw_text(self, tag, Vector2(r.end.x - tw2 - 14, r.position.y + 29), 17, accent.lightened(0.15))
