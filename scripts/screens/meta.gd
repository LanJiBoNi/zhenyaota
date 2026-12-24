extends Control
## 道基：局外永久升级（道行消耗）。从标题界面进入，死亡不丢。

var _t := 0.0
var _hover := -1
var _msg := ""
var _msg_t := 0.0
var _back: PixelButton
const ROW_H := 108.0
const ROW_GAP := 18.0
const ROW_X := 300.0
const ROW_W := 1320.0
const ROW_Y := 258.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/title_bg.png")
	bg.z_index = -10
	bg.modulate = Color(0.60, 0.58, 0.64, 1.0)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.045, 0.80)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)
	_back = UIKit.make_button("返回", Vector2(220, 72), 28, "dark")
	_back.position = Vector2(60, 964)
	_back.pressed.connect(func(): G.main.goto("title"))
	add_child(_back)
	mouse_entered.connect(func(): pass)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	if _msg_t > 0.0:
		_msg_t = maxf(0.0, _msg_t - delta)
	queue_redraw()


func _row_rect(i: int) -> Rect2:
	return Rect2(ROW_X, ROW_Y + i * (ROW_H + ROW_GAP), ROW_W, ROW_H)


func _row_at(p: Vector2) -> int:
	for i in G.META_DEFS.size():
		if _row_rect(i).has_point(p):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _row_at(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i := _row_at(event.position)
		if i >= 0:
			_buy(str(G.META_DEFS[i]["id"]))
			accept_event()


func _buy(id: String) -> void:
	var m: Dictionary = G.meta_def(id)
	if m.is_empty():
		return
	if G.meta_lv(id) >= int(m["max"]):
		_toast("「%s」已至圆满" % m["name"])
		return
	if not G.buy_meta(id):
		_toast("道行不足（需 %d）" % G.meta_cost(id))
		return
	_toast("「%s」提升至 %d 级" % [m["name"], G.meta_lv(id)])


func _toast(t: String) -> void:
	_msg = t
	_msg_t = 2.2
	queue_redraw()


func test_buy(id: String) -> void:
	_buy(id)


func _draw() -> void:
	# 标题
	UIKit.draw_text_c(self, "道 基", Vector2(960, 116), 62, UIKit.C["gold"])
	UIKit.draw_text_c(self, "幻境中身死，道行不散 · 以道行换根基，长存于此", Vector2(960, 172), 24, UIKit.C["text_dim"])
	# 道行余量
	var dr := Rect2(ROW_X + ROW_W - 360.0, 96, 360, 74)
	draw_rect(dr.grow(2), UIKit.C["ink3"])
	draw_rect(dr, Color("241914"))
	draw_rect(dr, UIKit.C["gold"], false, 2.0)
	UIKit.draw_text(self, "道行", Vector2(dr.position.x + 22, dr.position.y + 46), 30, UIKit.C["text_dim"])
	UIKit.draw_text_c(self, str(G.dao), Vector2(dr.position.x + 300, dr.position.y + 38), 40, UIKit.C["gold"])

	for i in G.META_DEFS.size():
		_draw_row(i)

	if _msg_t > 0.0:
		UIKit.draw_text_c(self, _msg, Vector2(960, 942), 30, Color(1.0, 0.86, 0.5, minf(1.0, _msg_t * 1.4)))


func _draw_row(i: int) -> void:
	var m: Dictionary = G.META_DEFS[i]
	var id := str(m["id"])
	var lv: int = G.meta_lv(id)
	var mx: int = int(m["max"])
	var r: Rect2 = _row_rect(i)
	var maxed := lv >= mx
	var hover := _hover == i
	var edge: Color = UIKit.C["copper"] if not maxed else UIKit.C["copper_dark"]
	if hover and not maxed:
		edge = UIKit.C["gold"]
	# 底板
	draw_rect(r.grow(3), UIKit.C["ink3"])
	draw_rect(r, Color("1e1512") if not hover else Color("271b16"))
	draw_rect(r.grow(-4), Color(edge.r, edge.g, edge.b, 0.55), false, 2.0)
	# 左：名 + 效果
	UIKit.draw_text(self, str(m["name"]), Vector2(r.position.x + 34, r.position.y + 52), 40, UIKit.C["text"] if not maxed else UIKit.C["text_dim"])
	UIKit.draw_text(self, str(m["desc"]), Vector2(r.position.x + 200, r.position.y + 50), 24, UIKit.C["text_dim"])
	# 等级点阵
	var dot_x := r.position.x + 200.0
	var dot_y := r.position.y + 74.0
	for k in mx:
		var on := k < lv
		var col: Color = UIKit.C["gold"] if on else Color("3a2b22")
		draw_rect(Rect2(dot_x + k * 34.0, dot_y, 26, 10), col)
	# 右：花费 / 圆满
	var bx := r.position.x + r.size.x - 300.0
	if maxed:
		UIKit.draw_text_c(self, "圆 满", Vector2(bx + 130, r.position.y + 50), 34, UIKit.C["gold"])
	else:
		var cost: int = G.meta_cost(id)
		var afford := G.dao >= cost
		UIKit.draw_text_c(self, "道行 %d" % cost, Vector2(bx + 130, r.position.y + 44), 30, UIKit.C["gold"] if afford else Color("8c6a55"))
		UIKit.draw_text_c(self, "点此提升", Vector2(bx + 130, r.position.y + 78), 22, UIKit.C["text_dim"] if afford else Color("6f5a4b"))
