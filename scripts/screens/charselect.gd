extends Control
## 角色选择：两位剑修立绘 + 简介 / 被动 / 初始牌组 + 天劫选择

const CW := 400.0
const CH := 600.0
const FY := 200.0
const FX := [150.0]
## 缩略格：2 列 × 3 行，贴在信息板左侧
const THUMB := {"x": 580.0, "y": 200.0, "w": 200.0, "h": 190.0, "gap_x": 10.0, "gap_y": 10.0, "cols": 2}

var params: Dictionary = {}
var sel_id := "xueyi"
var asc_sel := 1
var _frames: Array = []
var _big: _Frame = null
var _asc_btns: Array = []
var _toast_lbl: Label
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/title_bg.png")
	bg.z_index = -10
	bg.modulate = Color(0.86, 0.86, 0.90, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.035, 0.70)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)
	sel_id = G.char_id if G.char_unlocked(G.char_id) else "xueyi"
	if not G.char_unlocked("xueyi"):
		sel_id = G.char_order[0]
	asc_sel = 1
	_build_frames()
	_build_asc()
	_build_buttons()
	set_process(true)


func _build_frames() -> void:
	# 大立绘：只画当前选中者
	_big = _Frame.new()
	_big.scr = self
	_big.cid = sel_id
	_big.position = Vector2(FX[0], FY)
	_big.size = Vector2(CW, CH)
	add_child(_big)
	_frames.append(_big)
	# 缩略格：六人在此切换
	var cols: int = int(THUMB["cols"])
	for i in G.char_order.size():
		var id: String = G.char_order[i]
		var f := _Frame.new()
		f.scr = self
		f.cid = id
		f.mini = true
		f.position = Vector2(
			float(THUMB["x"]) + float(i % cols) * (float(THUMB["w"]) + float(THUMB["gap_x"])),
			float(THUMB["y"]) + float(i / cols) * (float(THUMB["h"]) + float(THUMB["gap_y"])))
		f.size = Vector2(float(THUMB["w"]), float(THUMB["h"]))
		add_child(f)
		_frames.append(f)


func _build_asc() -> void:
	for i in G.ASC_MAX:
		var b := UIKit.make_button(str(i + 1), Vector2(58, 58), 26, "copper")
		b.position = Vector2(1122 + i * 66, 802)
		b.pressed.connect(_on_asc.bind(i + 1))
		add_child(b)
		_asc_btns.append(b)
	_refresh_asc()


func _refresh_asc() -> void:
	for i in _asc_btns.size():
		var lv := i + 1
		var b: PixelButton = _asc_btns[i]
		var unlocked := lv <= G.asc_max
		b.style = "gold" if lv == asc_sel else ("copper" if unlocked else "dark")
		b.text = str(lv) if unlocked else "锁"
		b.font_size = 26 if unlocked else 20
		b.queue_redraw()


func _build_buttons() -> void:
	var enter := UIKit.make_button("入 幻 境", Vector2(360, 92), 36, "gold")
	enter.position = Vector2(1050, 928)
	enter.pressed.connect(_on_enter)
	add_child(enter)
	var back := UIKit.make_button("返回", Vector2(280, 92), 30, "dark")
	back.position = Vector2(1434, 928)
	back.pressed.connect(func(): G.main.goto("title"))
	add_child(back)


func _on_asc(lv: int) -> void:
	if lv > G.asc_max:
		_toast("天劫 %d 尚未开启 · 通关天劫 %d 后解锁" % [lv, lv - 1])
		return
	asc_sel = lv
	_refresh_asc()


func _on_pick(id: String) -> void:
	if not G.char_unlocked(id):
		_toast("此角色尚未解锁 · 走完一境即可启用")
		return
	sel_id = id
	if _big != null:
		_big.cid = id
		_big.queue_redraw()
	for f in _frames:
		f.queue_redraw()
	queue_redraw()


func _on_enter() -> void:
	G.new_run(sel_id, asc_sel)
	G.main.goto("map")


func _toast(t: String) -> void:
	if _toast_lbl != null and is_instance_valid(_toast_lbl):
		_toast_lbl.queue_free()
	_toast_lbl = UIKit.mk_label(t, 24, Color("ffd9a0"))
	_toast_lbl.position = Vector2(960 - UIKit.text_size(t, 24).x * 0.5, 164)
	_toast_lbl.z_index = 40
	add_child(_toast_lbl)
	var tw := _toast_lbl.create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_toast_lbl.queue_free)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			G.main.goto("title")
			accept_event()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_enter()
			accept_event()
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_step_char(-1)
			accept_event()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_step_char(1)
			accept_event()


func _step_char(d: int) -> void:
	var i: int = maxi(0, G.char_order.find(sel_id))
	var n := G.char_order.size()
	for k in n:
		i = (i + d + n) % n
		if G.char_unlocked(G.char_order[i]):
			_on_pick(G.char_order[i])
			return


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	UIKit.draw_screen_header(self, "择 人 入 幻 境", "一夜霜风 · 六岛浮空 · 只待一人")
	var c: Dictionary = G.char_def(sel_id)
	# ---- 右侧信息板 ----
	var pr := Rect2(1050, FY, 740, CH)
	UIKit.draw_panel(self, pr, {"fill": Color("241a15"), "alpha": 0.97})
	var x := pr.position.x + 44.0
	var y := pr.position.y
	UIKit.draw_text(self, c["name"], Vector2(x, y + 84), 54, UIKit.C["gold"])
	var nw: float = UIKit.text_size(c["name"], 54).x
	UIKit.draw_text(self, c["title"], Vector2(x + nw + 16, y + 82), 24, UIKit.C["text_dim"])
	UIKit.draw_text(self, c["style"], Vector2(x, y + 124), 24, Color("9fd8c8"))
	# 分隔线 + 铆钉
	draw_rect(Rect2(x, y + 144, pr.size.x - 88, 2), Color(UIKit.C["copper"].r, UIKit.C["copper"].g, UIKit.C["copper"].b, 0.7))
	draw_rect(Rect2(x - 4, y + 140, 8, 8), UIKit.C["copper_hi"])
	draw_rect(Rect2(x + pr.size.x - 92, y + 140, 8, 8), UIKit.C["copper_hi"])
	# 简介
	var intro: String = UIKit.wrap_text(c["intro"], 24, 640.0)
	var iy := y + 192.0
	for ln in intro.split("\n"):
		UIKit.draw_text(self, ln, Vector2(x, iy), 24, UIKit.C["text"])
		iy += 34.0
	# 被动
	var py := maxf(iy + 18.0, y + 300.0)
	UIKit.draw_text(self, "被 动", Vector2(x, py), 20, Color("c8a878"))
	UIKit.draw_text(self, c["passive"]["name"], Vector2(x + 76, py), 26, Color("ffe0a0"))
	var pdesc: String = UIKit.wrap_text(c["passive"]["desc"], 20, 600.0)
	var py2 := py + 34.0
	for ln in pdesc.split("\n"):
		UIKit.draw_text(self, ln, Vector2(x + 4, py2), 20, UIKit.C["text_dim"])
		py2 += 28.0
	# 初始牌组
	var dy := y + 430.0
	UIKit.draw_text(self, "初始牌组 · %d 张" % (c["deck"] as Array).size(), Vector2(x, dy), 22, Color("c8a878"))
	var cnt := {}
	var order: Array = []
	for cid in c["deck"]:
		if not cnt.has(cid):
			cnt[cid] = 0
			order.append(cid)
		cnt[cid] += 1
	var cx := x
	var cy := dy + 20.0
	for cid2 in order:
		var nm: String = G.card_def(cid2)["name"]
		var label := "%s ×%d" % [nm, cnt[cid2]]
		var w: float = UIKit.text_size(label, 20).x + 26.0
		if cx + w > pr.end.x - 44:
			cx = x
			cy += 42.0
		var chip := Rect2(cx, cy, w, 34)
		draw_rect(chip.grow(2), UIKit.C["ink3"])
		draw_rect(chip, Color("2e211a"))
		draw_rect(Rect2(chip.position, Vector2(chip.size.x, 2)), Color("6e4326"))
		UIKit.draw_text(self, label, Vector2(cx + 13, cy + 25), 20, UIKit.C["text"])
		cx += w + 10.0
	UIKit.draw_text(self, c["deck_note"], Vector2(x, y + CH - 34), 20, Color(0.66, 0.56, 0.46, 0.95))
	# ---- 天劫标题 + 说明 ----
	var asc_lbl := Rect2(1050, 802, 60, 58)
	UIKit.draw_text_c(self, "天劫", asc_lbl.get_center() + Vector2(0, -1), 24, UIKit.C["gold"])
	var desc: String
	if asc_sel == 1:
		desc = "基准难度 · 妖物气血与攻击保持原状"
	else:
		desc = "妖物气血 +%d%% · 攻击 +%d%%" % [
			int(round((asc_sel - 1) * G.ASC_HP_STEP * 100)),
			int(round((asc_sel - 1) * G.ASC_ATK_STEP * 100))]
	UIKit.draw_text(self, desc, Vector2(1050, 872), 20, UIKit.C["text_dim"])
	# ---- 天劫特殊限制（本层生效的额外规则，一行铜字）----
	var asc_old := G.asc
	G.asc = asc_sel
	var rules: Array = G.asc_rules()
	G.asc = asc_old
	if rules.size() > 1:
		var extra: Array = rules.slice(1)
		UIKit.draw_text(self, "· " + " · ".join(extra), Vector2(1050, 898), 19, Color("c8934e"))
	# ---- 左下进度 ----
	UIKit.draw_text(self, "已通关 %d 次 · 最远 %d 岛 · 角色 %d / %d" % [G.clears, G.best_floor, G.unlocked_chars.size(), G.char_order.size()],
		Vector2(150, 862), 22, Color(0.74, 0.64, 0.52, 0.95))
	UIKit.draw_text(self, "← → 切换角色 · Esc 返回 · Enter 入幻境", Vector2(150, 904), 20, Color(0.62, 0.54, 0.46, 0.85))


## 单个角色立绘框
class _Frame extends Control:
	var scr
	var cid := ""
	var mini := false
	var _hover := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func():
			_hover = true
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			queue_redraw())
		mouse_exited.connect(func():
			_hover = false
			queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			scr._on_pick(cid)
			accept_event()

	func _draw() -> void:
		var c: Dictionary = G.char_def(cid)
		var selected: bool = scr.sel_id == cid
		var unlocked: bool = G.char_unlocked(cid)
		var t: float = scr._t
		if mini:
			_draw_mini(c, selected, unlocked, t)
			return
		# 选中光晕
		if selected:
			var a := 0.24 + 0.10 * sin(t * 3.2)
			draw_rect(Rect2(-10, -10, size.x + 20, size.y + 20), Color(1.0, 0.82, 0.45, a))
			draw_rect(Rect2(-6, -6, size.x + 12, size.y + 12), Color(1.0, 0.86, 0.52, a * 0.6))
		elif _hover:
			draw_rect(Rect2(-6, -6, size.x + 12, size.y + 12), Color(0.85, 0.62, 0.34, 0.16))
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {
			"fill": Color("1c1411"),
			"border": UIKit.C["gold"] if selected else UIKit.C["copper"],
			"alpha": 0.97,
		})
		# 立绘（等比，底部对齐）
		var art := Rect2(14, 14, size.x - 28, size.y - 100)
		var tex: Texture2D = UIKit.tex(c["sprite"])
		var ah := art.size.y
		var aw: float = ah * float(tex.get_width()) / float(tex.get_height())
		var ax: float = art.position.x + (art.size.x - aw) * 0.5
		draw_texture_rect(tex, Rect2(ax, art.position.y, aw, ah), false)
		if not unlocked:
			draw_rect(Rect2(ax, art.position.y, aw, ah), Color(0.03, 0.025, 0.03, 0.62))
		# 底线（立绘底座光带）
		draw_rect(Rect2(ax + aw * 0.16, art.end.y - 3, aw * 0.68, 3), Color(0.95, 0.72, 0.38, 0.35 if unlocked else 0.16))
		# 名牌
		var nr := Rect2(14, size.y - 82, size.x - 28, 68)
		draw_rect(nr, Color(0.06, 0.045, 0.05, 0.92))
		draw_rect(Rect2(nr.position, Vector2(nr.size.x, 2)), UIKit.C["copper_hi"] if selected else UIKit.C["copper_lo"])
		var nm: String = c["name"] if unlocked else "？ ？"
		UIKit.draw_text_c(self, nm, Vector2(size.x * 0.5, nr.position.y + 24), 34, UIKit.C["gold"] if unlocked else UIKit.C["text_dim"])
		UIKit.draw_text_c(self, "%s · %s" % [c["title"], c["style"]] if unlocked else "未解锁", Vector2(size.x * 0.5, nr.position.y + 50), 20, UIKit.C["text_dim"])
		if selected:
			pass
		# 未解锁遮罩：铜锁
		if not unlocked:
			var lc := Vector2(size.x * 0.5, size.y * 0.44)
			# 锁梁（半圆）
			draw_arc(lc + Vector2(0, -14), 15.0, PI, TAU, 14, Color("a8825a"), 6.0)
			# 锁体
			draw_rect(Rect2(lc.x - 22, lc.y - 12, 44, 36), Color("140e0b"))
			draw_rect(Rect2(lc.x - 20, lc.y - 10, 40, 32), Color("9a7444"))
			draw_rect(Rect2(lc.x - 20, lc.y - 10, 40, 3), Color("d8ac6e"))
			draw_rect(Rect2(lc.x - 3, lc.y + 1, 6, 14), Color("2a1a12"))
			UIKit.draw_text_c(self, "走完一境解锁", Vector2(size.x * 0.5, size.y * 0.44 + 58), 22, Color("e0c090"))

	func _draw_mini(c: Dictionary, selected: bool, unlocked: bool, t: float) -> void:
		if selected:
			var a := 0.26 + 0.10 * sin(t * 3.2)
			draw_rect(Rect2(-7, -7, size.x + 14, size.y + 14), Color(1.0, 0.82, 0.45, a))
			draw_rect(Rect2(-4, -4, size.x + 8, size.y + 8), Color(1.0, 0.86, 0.52, a * 0.6))
		elif _hover:
			draw_rect(Rect2(-4, -4, size.x + 8, size.y + 8), Color(0.85, 0.62, 0.34, 0.18))
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {
			"fill": Color("1c1411"),
			"border": UIKit.C["gold"] if selected else UIKit.C["copper"],
			"alpha": 0.97,
		})
		var art := Rect2(10, 10, size.x - 20, size.y - 52)
		var tex: Texture2D = UIKit.tex(c["sprite"])
		var ah := art.size.y
		var aw: float = ah * float(tex.get_width()) / float(tex.get_height())
		var ax: float = art.position.x + (art.size.x - aw) * 0.5
		draw_texture_rect(tex, Rect2(ax, art.position.y, aw, ah), false)
		if not unlocked:
			draw_rect(Rect2(ax, art.position.y, aw, ah), Color(0.03, 0.025, 0.03, 0.66))
		draw_rect(Rect2(ax + aw * 0.16, art.end.y - 2, aw * 0.68, 2), Color(0.95, 0.72, 0.38, 0.34 if unlocked else 0.16))
		var nr := Rect2(10, size.y - 40, size.x - 20, 32)
		draw_rect(nr, Color(0.06, 0.045, 0.05, 0.92))
		draw_rect(Rect2(nr.position, Vector2(nr.size.x, 2)), UIKit.C["copper_hi"] if selected else UIKit.C["copper_lo"])
		var nm: String = str(c["name"]) if unlocked else "？ ？"
		UIKit.draw_text_c(self, nm, Vector2(size.x * 0.5, nr.position.y + 23), 24,
			UIKit.C["gold"] if unlocked else UIKit.C["text_dim"])
		if selected:
			# 选中角标：右下铜点
			draw_rect(Rect2(size.x - 12, size.y - 12, 6, 6), UIKit.C["gold"])
		if not unlocked:
			var lc := Vector2(size.x * 0.5, art.position.y + art.size.y * 0.42)
			draw_arc(lc + Vector2(0, -10), 10.0, PI, TAU, 12, Color("a8825a"), 4.0)
			draw_rect(Rect2(lc.x - 15, lc.y - 9, 30, 24), Color("140e0b"))
			draw_rect(Rect2(lc.x - 13, lc.y - 7, 26, 20), Color("9a7444"))
			draw_rect(Rect2(lc.x - 2, lc.y + 1, 4, 10), Color("2a1a12"))
