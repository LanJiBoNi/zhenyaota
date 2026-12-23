extends Control
## 标题界面：月夜镇妖塔主视觉 + 游戏名 + 开始/继续/退出

var params: Dictionary = {}
var _t := 0.0
var _tower_glow := 0.0
var deck_btn: PixelButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UIKit.put_bg(self, "bg/title_bg.png")
	bg.z_index = -10
	# 右侧主角立绘
	var hero := UIKit.put_tex(self, "chars/hero_title.png", Vector2(1330, 250), Vector2(512, 768))
	hero.z_index = -6
	hero.modulate = Color(0.96, 0.97, 1.0, 1.0)
	# 左侧压暗渐变，衬托标题
	var grad := _Grad.new()
	grad.position = Vector2.ZERO
	grad.size = Vector2(1100, 1080)
	grad.z_index = -5
	add_child(grad)
	_build_title()
	_build_buttons()
	set_process(true)


func _build_title() -> void:
	# 主标题「镇妖塔」：大号点阵 + 多层描边 + 铜色渐变条
	var holder := _TitleArt.new()
	holder.position = Vector2(120, 190)
	holder.size = Vector2(900, 330)
	add_child(holder)
	# 副标题
	var sub := UIKit.mk_label("像素修仙 · 卡牌登塔", 30, UIColor_gold(), true)
	sub.position = Vector2(160, 540)
	add_child(sub)
	var tag := UIKit.mk_label("镇妖塔中 · 五行相克 · 一剑镇妖", 24, UIKit.C["text_dim"], true)
	tag.position = Vector2(160, 590)
	add_child(tag)
	# 底部版本信息
	var ver := UIKit.mk_label("试炼版 · 全新重构", 20, Color(0.72, 0.65, 0.55, 0.8), true)
	ver.position = Vector2(164, 1010)
	add_child(ver)


func UIColor_gold() -> Color:
	return UIKit.C["gold"]


func _build_buttons() -> void:
	var y := 680.0
	var b1 := UIKit.make_button("开始修行", Vector2(380, 86), 34, "gold")
	b1.position = Vector2(160, y)
	b1.pressed.connect(_on_start)
	add_child(b1)

	var b2 := UIKit.make_button("继续修行", Vector2(380, 78), 30, "copper")
	b2.position = Vector2(160, y + 108)
	b2.disabled = not G.has_save()
	b2.pressed.connect(_on_continue)
	add_child(b2)

	var b3 := UIKit.make_button("退出", Vector2(380, 70), 28, "dark")
	b3.position = Vector2(160, y + 208)
	b3.pressed.connect(func(): get_tree().quit())
	add_child(b3)

	deck_btn = b3


func _on_start() -> void:
	G.new_run()
	G.main.goto("map")


func _on_continue() -> void:
	if G.load_run():
		G.main.goto("map")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# 缓慢飘动的星点与塔身灵光
	for i in 14:
		var x := fmod(120.0 + i * 137.0 + _t * (6.0 + i % 3 * 3.0), 1260.0)
		var y := 120.0 + fmod(i * 67.0 + sin(_t * 0.6 + i) * 8.0, 420.0)
		var a := 0.25 + 0.25 * sin(_t * 1.4 + i * 1.7)
		draw_rect(Rect2(x, y, 3, 3), Color(0.9, 0.85, 0.7, a))
	# 塔尖灵光（title_bg 中的塔身约在 x=1235）
	var pulse := 0.5 + 0.5 * sin(_t * 1.2)
	draw_circle(Vector2(1235, 230), 70.0 + pulse * 10.0, Color(0.95, 0.75, 0.45, 0.05 + pulse * 0.04))
	draw_circle(Vector2(1235, 230), 26.0 + pulse * 4.0, Color(1.0, 0.85, 0.55, 0.08 + pulse * 0.07))


## 左侧暗角渐变
class _Grad extends Control:
	func _draw() -> void:
		var steps := 60
		for i in steps:
			var x0: float = size.x * float(i) / steps
			var x1: float = size.x * float(i + 1) / steps
			var a := 0.80 * pow(1.0 - float(i) / steps, 1.6)
			draw_rect(Rect2(x0, 0, x1 - x0, size.y), Color(0.04, 0.03, 0.05, a))


## 大标题字形：铜色渐变 + 深色外描边 + 投影 + 装饰线
class _TitleArt extends Control:
	func _draw() -> void:
		var f: Font = UIKit.font
		var fs := 190
		var txt := "镇妖塔"
		var total := 0.0
		var adv := 200.0
		# 背景装饰：横向铜线 + 菱形
		draw_rect(Rect2(10, 40, size.x - 40, 6), Color(0.35, 0.22, 0.12, 0.8))
		draw_rect(Rect2(10, 52, size.x - 40, 3), Color(0.55, 0.36, 0.2, 0.7))
		draw_rect(Rect2(10, 250, size.x - 40, 6), Color(0.35, 0.22, 0.12, 0.8))
		draw_rect(Rect2(10, 264, size.x - 40, 3), Color(0.55, 0.36, 0.2, 0.7))
		for i in 3:
			var ox := 30.0 + i * adv
			# 投影
			for o in [Vector2(10, 12), Vector2(8, 10), Vector2(6, 8), Vector2(4, 6)]:
				draw_string(f, Vector2(ox, 222) + o, txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.03, 0.02, 0.03, 0.75))
			# 外描边
			for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5), Vector2(-4, -4), Vector2(4, 4), Vector2(-4, 4), Vector2(4, -4)]:
				draw_string(f, Vector2(ox, 220) + d, txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.10, 0.06, 0.04, 1.0))
			# 主体
			draw_string(f, Vector2(ox, 220), txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("e8b060"))
			# 上半高光
			draw_string(f, Vector2(ox, 218), txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.98, 0.86, 0.60, 0.28))
		# 标题两端铜饰
		for p in [Vector2(6, 180), Vector2(3 * adv + 20, 150)]:
			draw_rect(Rect2(p, Vector2(18, 18)), Color("b5733c"))
			draw_rect(Rect2(p + Vector2(4, 4), Vector2(10, 10)), Color("2a1a12"))