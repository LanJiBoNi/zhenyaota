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
	# 左侧压暗渐变，衬托标题（右侧人物已融入主视觉）
	var grad := _Grad.new()
	grad.position = Vector2.ZERO
	grad.size = Vector2(1080, 1080)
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
	var sub := UIKit.mk_label("像素修仙 · 卡牌入幻境", 30, UIColor_gold(), true)
	sub.position = Vector2(160, 540)
	add_child(sub)
	var tag := UIKit.mk_label("六岛浮空 · 五行相克 · 一念入局", 24, UIKit.C["text_dim"], true)
	tag.position = Vector2(160, 590)
	add_child(tag)
	# 底部版本信息
	var ver := UIKit.mk_label("卷一 · 幻境初开", 20, Color(0.72, 0.65, 0.55, 0.8), true)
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

	# 怨念志入口（图鉴）
	var b4 := UIKit.make_button("怨念志", Vector2(240, 70), 28, "copper")
	b4.position = Vector2(576, y + 208)
	b4.pressed.connect(func(): G.main.goto("codex"))
	add_child(b4)

	# 道基入口（局外升级）
	var b5 := UIKit.make_button("道 基", Vector2(240, 70), 28, "gold")
	b5.position = Vector2(856, y + 208)
	b5.pressed.connect(func(): G.main.goto("meta"))
	add_child(b5)

	deck_btn = b3


func _on_start() -> void:
	G.main.goto("charselect")


func _on_continue() -> void:
	if G.load_run():
		G.main.goto("map")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# 缓慢飘动的星点与塔身灵光
	for i in 9:
		var x := fmod(120.0 + i * 121.0 + _t * (5.0 + i % 3 * 2.0), 1100.0)
		var y := 120.0 + fmod(i * 61.0 + sin(_t * 0.6 + i) * 8.0, 380.0)
		var a := 0.14 + 0.18 * sin(_t * 1.2 + i * 1.7)
		draw_rect(Rect2(x, y, 3, 3), Color(0.9, 0.85, 0.7, maxf(a, 0.04)))
	# 塔顶灵光（主视觉中的塔尖约在 (1210,150)）
	var pulse := 0.5 + 0.5 * sin(_t * 1.2)
	draw_circle(Vector2(1210, 168), 26.0 + pulse * 6.0, Color(0.95, 0.75, 0.45, 0.022 + pulse * 0.016))
	draw_circle(Vector2(1210, 168), 10.0 + pulse * 2.0, Color(1.0, 0.88, 0.58, 0.05 + pulse * 0.04))


## 左侧暗角渐变
class _Grad extends Control:
	func _draw() -> void:
		var steps := 60
		for i in steps:
			var x0: float = size.x * float(i) / steps
			var x1: float = size.x * float(i + 1) / steps
			var a := 0.86 * pow(1.0 - float(i) / steps, 1.5)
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