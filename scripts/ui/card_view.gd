class_name CardView
extends Control
## 铜色像素卡牌：全部自绘，战斗手牌 / 奖励 / 牌组 / 商店通用

signal clicked(cv)
signal hovered(cv, on)

const W := 168.0
const H := 236.0

var entry: Dictionary = {}
var playable := true
var selected := false
var glow := false
var high_light := false
var price_text := ""
var compact := false
var hover_scale := true
var spine := false        # 叠藏态：左侧竖排「书脊」名称条
var cost_override := -1   # 运行时费用（天劫耗灵 +1 等）
const SPINE_W := 38.0
var _t := 0.0
var _scale_tw: Tween


func _init() -> void:
	size = Vector2(W, H)
	custom_minimum_size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)


func _on_enter() -> void:
	glow = true
	hovered.emit(self, true)
	queue_redraw()
	if hover_scale:
		pivot_offset = Vector2(W * 0.5, H * 0.5)
		_scale_to(1.07)
		z_index = 25
		set_process(true)


func _on_exit() -> void:
	glow = false
	hovered.emit(self, false)
	queue_redraw()
	if hover_scale:
		_scale_to(1.0)
		z_index = 0
		set_process(false)


func _scale_to(s: float) -> void:
	if _scale_tw != null and _scale_tw.is_valid():
		_scale_tw.kill()
	_scale_tw = create_tween()
	_scale_tw.tween_property(self, "scale", Vector2(s, s), 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	if glow:
		_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(self)
		accept_event()


func set_entry(e: Dictionary) -> void:
	entry = e
	queue_redraw()


func set_playable(v: bool) -> void:
	playable = v
	queue_redraw()


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()


func set_spine(v: bool) -> void:
	if spine != v:
		spine = v
		queue_redraw()


func _poly_chamfer(r: Rect2, cut: float) -> PackedVector2Array:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	return PackedVector2Array([
		Vector2(x + cut, y), Vector2(x + w - cut, y), Vector2(x + w, y + cut), Vector2(x + w, y + h - cut),
		Vector2(x + w - cut, y + h), Vector2(x + cut, y + h), Vector2(x, y + h - cut), Vector2(x, y + cut),
	])


func _draw() -> void:
	if entry.is_empty():
		return
	var cdef: Dictionary = G.card_def(entry["id"])
	var rarity: String = cdef["rarity"]
	var edge: Color = G.RARITY_COLORS.get(rarity, UIKit.C["copper"])
	if rarity == "basic":
		edge = UIKit.C["copper"]
	var elem: String = cdef["element"]
	var ecol: Color = G.ELEMENT_COLORS.get(elem, UIKit.C["text"])
	var is_potion := str(cdef.get("sub", "")) == "potion"
	var res := str(cdef.get("res", G.pay_res))
	var res_col: Color = Color("d09a62") if res == "rou" else Color("b08ad8")
	if is_potion:
		res_col = Color("6fae8a")
	var full := Rect2(0, 0, W, H)

	# 阴影
	draw_polygon(_poly_chamfer(Rect2(4, 10, W, H), 10), PackedColorArray([Color(0, 0, 0, 0.45)]))
	# 选中/悬停外发光
	if selected or high_light:
		draw_polyline(_closed(_poly_chamfer(Rect2(-3, -3, W + 6, H + 6), 12)), Color("ffe4a0") if selected else Color("e8c56a"), 3.0)
	elif glow and not spine:
		# 稀有度光晕（呼吸）
		var pa := 0.35 + 0.25 * sin(_t * 5.0)
		draw_polyline(_closed(_poly_chamfer(Rect2(-7, -7, W + 14, H + 14), 14)), Color(edge.r, edge.g, edge.b, pa * 0.45), 6.0)
		draw_polyline(_closed(_poly_chamfer(Rect2(-3, -3, W + 6, H + 6), 12)), edge.lightened(0.15), 3.0)
	# 外层深色描边
	draw_colored_polygon(_poly_chamfer(full, 10), UIKit.C["ink3"])
	# 铜色外框
	draw_colored_polygon(_poly_chamfer(Rect2(4, 4, W - 8, H - 8), 8), edge)
	# 框高光/阴影线
	draw_line(Vector2(12, 5), Vector2(W - 12, 5), UIKit.C["copper_hi"], 2.0)
	draw_line(Vector2(W - 5, 12), Vector2(W - 5, H - 12), edge.darkened(0.35), 2.0)
	draw_line(Vector2(12, H - 6), Vector2(W - 12, H - 6), edge.darkened(0.45), 2.0)
	# 内深色底
	draw_colored_polygon(_poly_chamfer(Rect2(8, 8, W - 16, H - 16), 6), UIKit.C["ink"])
	var body := Rect2(11, 11, W - 22, H - 22)
	draw_rect(body, UIKit.C["ink2"])

	# ---- 标题栏 ----
	var header := Rect2(12, 12, W - 24, 30)
	draw_rect(header, Color("1b1210"))
	draw_rect(Rect2(header.position.x, header.end.y - 2, header.size.x, 2), edge.darkened(0.2))
	var title: String = G.card_display_name(entry)
	var tcol: Color = Color("f4dfae") if not entry.get("up", false) else Color("ffe9a0")
	var tfs := 20
	# 名称过长时自动缩字号，避免顶到卡框
	while tfs > 13 and UIKit.text_size(title, tfs).x > header.size.x - 14:
		tfs -= 1
	UIKit.draw_text_c(self, title, Vector2(W * 0.5, header.position.y + 15), tfs, tcol)

	# ---- 卡面 ----
	var art_rect := Rect2(12, 44, 144, 90)
	draw_rect(art_rect.grow(3), UIKit.C["ink3"])
	var art_name: String = str(cdef["art"])
	var art_path: String = "cards/%s_px.png" % art_name
	if not ResourceLoader.exists("res://assets/" + art_path):
		art_path = "cards/%s.png" % art_name
	var tex: Texture2D = UIKit.tex(art_path)
	draw_texture_rect(tex, art_rect, false)
	draw_rect(art_rect, ecol.darkened(0.35), false, 2.0)
	# 像素卡面内压边：让卡面读作"嵌进框里的画面"，不是贴上去的贴纸
	draw_rect(art_rect.grow(-2), Color(0.02, 0.015, 0.01, 0.65), false, 1.0)
	if not playable:
		draw_rect(art_rect, Color(0.05, 0.04, 0.06, 0.55))
	# 名称条重绘一次（不透明底），确保不被卡面杂色压住
	draw_rect(header, Color("1b1210"))
	draw_rect(Rect2(header.position.x, header.end.y - 2, header.size.x, 2), edge.darkened(0.2))
	UIKit.draw_text_c(self, title, Vector2(W * 0.5, header.position.y + 15), tfs, tcol)

	# 元素小徽标（卡面右上）
	var eb := Rect2(art_rect.end.x - 30, art_rect.position.y + 4, 26, 26)
	draw_rect(eb, Color(0.06, 0.04, 0.05, 0.82))
	draw_rect(eb, ecol.darkened(0.2), false, 2.0)
	draw_texture_rect(UIKit.element_icon(elem), eb.grow(-3), false)
	# 丹药印记（卡面左下）：青绿小方章 + 丹字，一眼认出是丹药牌
	if is_potion:
		var seal := Rect2(art_rect.position.x + 4, art_rect.end.y - 26, 22, 22)
		draw_rect(seal.grow(1), Color(0.02, 0.03, 0.02, 0.9))
		draw_rect(seal, Color(0.16, 0.30, 0.24, 0.95))
		draw_rect(seal, Color("6fae8a"), false, 1.5)
		UIKit.draw_text_c(self, "丹", seal.get_center() + Vector2(0, 1), 16, Color("d8f0e2"))

	# ---- 文案区：墨底铜线（取代原来的米黄纸） ----
	var parch := Rect2(10, 138, 148, 88)
	draw_rect(Rect2(parch.position.x, parch.position.y - 2, parch.size.x, 4), UIKit.C["ink3"])
	draw_rect(parch, UIKit.C["ink2"])
	draw_rect(Rect2(parch.position, Vector2(parch.size.x, 3)), Color("2c1e17"))
	draw_rect(parch.grow(-2), Color(edge.r, edge.g, edge.b, 0.30), false, 1.0)
	draw_rect(Rect2(parch.position.x + 2, parch.end.y - 3, parch.size.x - 4, 1), Color(0.03, 0.02, 0.015, 0.95))
	# 描述文字
	var desc: String = G.card_desc(entry)
	var wrapped: String = UIKit.wrap_text(desc, 16, 148.0)
	var lines := wrapped.split("\n")
	var max_lines := 4
	if lines.size() > max_lines:
		lines = lines.slice(0, max_lines)
		lines[max_lines - 1] = lines[max_lines - 1].substr(0, maxi(0, lines[max_lines - 1].length() - 1)) + "…"
	var body_col: Color = Color("ffe9a0") if entry.get("up", false) else Color("ecd9b0")
	if not playable:
		body_col = Color("a9957a")
	# 文案按行数垂直居中，避免单行卡留一大片空墨底
	var ty := parch.position.y + (parch.size.y - 4.0 - (lines.size() - 1) * 18.0) * 0.5 + 8.0
	for ln in lines:
		var lw: float = UIKit.text_size(ln, 16).x
		draw_string(UIKit.font, Vector2((W - lw) * 0.5, ty), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, body_col)
		ty += 18.0
	if not playable:
		draw_rect(parch, Color(0.06, 0.045, 0.04, 0.42))

	# ---- 费用徽章（底色标资源：肉=土黄 / 灵=紫 / 丹=青绿） ----
	var cost := int(cdef["cost"]) if cost_override < 0 else cost_override
	var bc := Vector2(4, 4)
	var bs := 36.0
	var brect := Rect2(bc, Vector2(bs, bs))
	draw_colored_polygon(_poly_chamfer(brect.grow(3), 7), UIKit.C["ink3"])
	draw_colored_polygon(_poly_chamfer(brect, 6), res_col.darkened(0.45))
	draw_colored_polygon(_poly_chamfer(brect.grow(-4), 4), Color("140d0b"))
	var ccol: Color = res_col.lightened(0.25) if playable else UIKit.C["text_dim"]
	UIKit.draw_text_c(self, str(cost), brect.get_center() + Vector2(0, -6), 26, ccol)
	UIKit.draw_text_c(self, "肉" if res == "rou" else "灵", brect.get_center() + Vector2(0, 12), 13, res_col.lightened(0.05) if playable else UIKit.C["text_dim"])

	# 稀有度宝石（右下角）
	if rarity != "basic":
		var gem_c := Vector2(W - 14, H - 14)
		draw_rect(Rect2(gem_c - Vector2(5, 5), Vector2(10, 10)), edge.lightened(0.15))
		draw_rect(Rect2(gem_c - Vector2(2, 2), Vector2(4, 4)), Color("fff0c8"))

	# 已升级标记：左上角小星
	if entry.get("up", false):
		var sc := Vector2(W - 16, 22)
		draw_rect(Rect2(sc - Vector2(6, 6), Vector2(12, 12)), UIKit.C["gold"])
		draw_rect(Rect2(sc - Vector2(3, 3), Vector2(6, 6)), Color("fff4c8"))

	# 价格标牌（商店）：悬浮在卡框上方，不压卡面
	if price_text != "":
		var pr := Rect2(W * 0.5 - 44, -34, 88, 30)
		draw_rect(pr.grow(2), UIKit.C["ink3"])
		draw_rect(pr, Color("2a1c14"))
		draw_rect(pr, UIKit.C["gold"], false, 2.0)
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(pr.position.x + 6, pr.position.y + 5, 20, 20), false)
		UIKit.draw_text_c(self, price_text, Vector2(pr.position.x + 56, pr.position.y + 15), 20, UIKit.C["gold"])

	# ---- 叠藏书脊：只露左侧竖排名称 + 费用角标 ----
	if spine:
		var sw := SPINE_W
		# 外描边 + 卡体（左缘略亮，读作一叠卡的侧脊）
		draw_rect(Rect2(-2, -2, sw + 4, H + 5), Color("070505"))
		var base := Color("241814") if playable else Color("1a1310")
		draw_rect(Rect2(0, 0, sw, H), base)
		draw_rect(Rect2(0, 0, 5, H), Color("32221b") if playable else Color("241a16"))
		draw_rect(Rect2(0, 0, 2, H), Color("b8802f") if playable else Color("6b5334"))
		draw_rect(Rect2(sw - 3, 0, 3, H), Color("4a3325"))
		draw_rect(Rect2(sw - 1, 0, 1, H), edge)
		draw_rect(Rect2(0, 0, sw, 2), Color("6d4a2c"))
		draw_rect(Rect2(0, H - 2, sw, 2), Color("0a0706"))
		# 顶部元素色块 + 费用
		draw_rect(Rect2(3, 3, sw - 6, 27), ecol.darkened(0.5))
		draw_rect(Rect2(3, 3, sw - 6, 2), ecol.lightened(0.24))
		draw_rect(Rect2(3, 28, sw - 6, 1), ecol.darkened(0.62))
		UIKit.draw_text_c(self, str(cost), Vector2(sw * 0.5, 17), 26, res_col.lightened(0.42) if playable else UIKit.C["text_dim"])
		# 竖排名称
		var nm: String = G.card_display_name(entry)
		var ty2 := 56.0
		var tcol2: Color = Color("f7e6bd") if playable else Color("8d7b66")
		for ch in nm:
			if ty2 > H - 34:
				break
			UIKit.draw_text_c(self, ch, Vector2(sw * 0.5, ty2), 19, tcol2)
			ty2 += 22.0
		# 稀有度细标
		if rarity != "basic":
			draw_rect(Rect2(sw * 0.5 - 5, H - 30, 10, 10), Color("1a110c"))
			draw_rect(Rect2(sw * 0.5 - 5, H - 30, 10, 10), edge.lightened(0.15), false, 1.0)
		# 底部元素细线（节奏感）
		draw_rect(Rect2(5, H - 16, sw - 10, 3), ecol.darkened(0.12))
		draw_rect(Rect2(0, H - 3, sw, 3), Color("0a0706"))


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out