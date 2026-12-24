extends Control
const HERO_POS := Vector2(-32, 46)   # 战斗立绘落点（右移一行≈4px 后的位置）
## 战斗界面：按定稿锚点布局（铜色像素国风）
## 顶栏铬件 + 左侧主角 + 中右敌人 + 右侧回合/操作列 + 底栏（左法宝轨 / 中手牌扇面 / 右双球）

const HAND_CARD_W := 252.0
const HAND_CARD_H := 354.0
const HAND_CENTER := Vector2(1010, 872)
const HAND_SPAN := 1080.0       # 手牌整排允许的最大宽度
const HAND_LIMIT := 10
const HAND_GAP := 26.0         # 悬停时邻卡让位距离
const HAND_GAP_SEL := 36.0     # 选中/拖拽时让位距离

var params: Dictionary = {}
var logic: BattleLogic
var sel_idx := -1
var drag_idx := -1
var drag_start := Vector2.ZERO
var dragging := false
var busy := false
var _time := 0.0
var _ended_handled := false
var hover_idx := -1
var _hover_lock := false
var _rack_hover_lock := false
var _floats: Array = []
var _base_rects: Array = []

var hand_root: Control
var fx_root: Control
var hero_rect: TextureRect
var enemy_rect: TextureRect
var hud: _Hud
var orbs: _Orbs
var plaque: _EnemyPlaque
var intent_view: _Intent
var rack: _Rack
var rack_plate: TextureRect
var hand_count_view: Control
var hand_views: Array = []
var end_btn: PixelButton
var draw_lbl: Label
var discard_lbl: Label
var turn_lbl: Label
var floor_lbl: Label
var enemy_box := Rect2(960, 260, 520, 420)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var enemy_id: String = G.pending_enemy if G.pending_enemy != "" else "funang"
	logic = BattleLogic.new()
	logic.setup(G.deck, G.hp, G.max_hp, G.base_energy, G.relic_ids, enemy_id)
	_build_scene()
	# 开战
	var ev: Array = logic.begin()
	_sync_state()
	rebuild_hand()
	_play_events(ev, true)
	set_process(true)


func _build_scene() -> void:
	# 1. 底图
	var bgtr := UIKit.put_bg(self, "bg/battle_bg.png")
	bgtr.z_index = -10
	# 2. 主角（按所选角色取立绘）
	# 立绘落点：改这一个常量即可整体挪位（当前比原位置右移一行≈4px，避免剑被左边界切）
	hero_rect = UIKit.put_tex(self, G.hero_sprite, HERO_POS, Vector2(768, 1152))
	hero_rect.z_index = -6
	# 3. 敌人
	var sprite_path: String = "enemies/%s" % logic.enemy_def["sprite"]
	var etex: Texture2D = UIKit.tex(sprite_path)
	var is_boss: bool = logic.enemy_rank == "boss"
	var target_h := 560.0 if is_boss else 420.0
	var escale := target_h / float(etex.get_height())
	var target_w: float = roundf(float(etex.get_width()) * escale / 4.0) * 4.0
	# 宽度上限：普通怪 600、塔主 520，避免挤压右侧栏与意图面板
	var max_w := 520.0 if is_boss else 600.0
	if target_w > max_w:
		var k := max_w / target_w
		target_h = floorf(target_h * k / 4.0) * 4.0
		target_w = roundf(target_w * k / 4.0) * 4.0
	enemy_box = Rect2(1215.0 - target_w * 0.5, 650.0 - target_h, target_w, target_h)
	enemy_rect = TextureRect.new()
	enemy_rect.texture = etex
	enemy_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	enemy_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_rect.stretch_mode = TextureRect.STRETCH_SCALE
	enemy_rect.position = enemy_box.position
	enemy_rect.size = enemy_box.size
	enemy_rect.z_index = -5
	add_child(enemy_rect)
	enemy_rect.size = enemy_box.size
	enemy_rect.position = enemy_box.position
	# 敌人脚下暗影
	var shadow := _Shadow.new()
	shadow.position = Vector2(1215 - target_w * 0.42, 650 - 18)
	shadow.size = Vector2(target_w * 0.84, 40)
	shadow.z_index = -7
	add_child(shadow)

	# 4. 顶栏铬件 + HUD
	var top := UIKit.put_tex(self, "ui/top_chrome.png", Vector2.ZERO, Vector2(1920, 132))
	top.z_index = 5
	hud = _Hud.new()
	hud.scr = self
	hud.position = Vector2.ZERO
	hud.size = Vector2(1920, 132)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.z_index = 6
	add_child(hud)

	# 5. 回合牌 + 层名
	turn_lbl = UIKit.mk_label("第 1 回合", 30, UIKit.C["text"])
	turn_lbl.position = Vector2(1432, 34)
	turn_lbl.size = Vector2(212, 44)
	turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turn_lbl.z_index = 7
	add_child(turn_lbl)
	var fd: Dictionary = G.floor_def()
	floor_lbl = UIKit.mk_label("%d / %d 岛 · %s" % [G.floor_no, G.ISLAND_COUNT, fd["name"]], 20, Color("d8c49a"))
	floor_lbl.position = Vector2(1436, 86)
	floor_lbl.z_index = 7
	add_child(floor_lbl)

	# 6. 右侧操作列
	var rc := UIKit.put_tex(self, "ui/part_rightcol_3x.png", Vector2(1548, 114), Vector2(372, 282))
	rc.z_index = 5
	end_btn = UIKit.make_button("结束回合", Vector2(300, 92), 34, "copper")
	end_btn.position = Vector2(1565, 128)
	end_btn.z_index = 8
	end_btn.pressed.connect(_on_end_turn)
	add_child(end_btn)
	draw_lbl = UIKit.centering_label(self, "抽牌 0", Rect2(1565, 236, 300, 48), 26, UIKit.C["text_dim"])
	draw_lbl.z_index = 8
	discard_lbl = UIKit.centering_label(self, "弃牌 0", Rect2(1565, 298, 300, 48), 26, UIKit.C["text_dim"])
	discard_lbl.z_index = 8

	# 7. 底栏（暗幕 + 铜沿 + 台座）+ 左右托板
	var bottom := _BottomBar.new()
	bottom.position = Vector2.ZERO
	bottom.size = Vector2(1920, 1080)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.z_index = 4
	add_child(bottom)
	rack_plate = UIKit.put_tex(self, "ui/bb_rack_plate_3x.png", Vector2(0, 681), Vector2(478, 399))
	rack_plate.z_index = 5
	var orb_plate := UIKit.put_tex(self, "ui/bb_orb_plate_3x.png", Vector2(1545, 681), Vector2(372, 399))
	orb_plate.z_index = 5
	rack = _Rack.new()
	rack.scr = self
	rack.position = Vector2.ZERO
	rack.size = Vector2(1920, 1080)
	rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rack.z_index = 6
	add_child(rack)
	orbs = _Orbs.new()
	orbs.scr = self
	orbs.position = Vector2.ZERO
	orbs.size = Vector2(1920, 1080)
	orbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orbs.z_index = 7
	add_child(orbs)

	# 8. 敌人名牌 + 意图
	plaque = _EnemyPlaque.new()
	plaque.scr = self
	plaque.position = Vector2(1075, 604)
	plaque.size = Vector2(360, 190)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.z_index = 6
	add_child(plaque)
	intent_view = _Intent.new()
	intent_view.scr = self
	# 意图面板摆放：怪头顶有空间就浮在头顶，怪太高就改到怪的左侧，避免盖住脸
	var ipos := Vector2(1215 - 130, enemy_box.position.y - 118)
	if enemy_box.position.y < 258.0:
		ipos = Vector2(maxf(enemy_box.position.x - 272.0, 744.0), 214.0)
	intent_view.position = ipos
	intent_view.size = Vector2(260, 64)
	intent_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intent_view.z_index = 6
	add_child(intent_view)

	# 9. 手牌层 + 特效层
	hand_root = Control.new()
	hand_root.position = Vector2.ZERO
	hand_root.size = Vector2(1920, 1080)
	hand_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_root.z_index = 10
	add_child(hand_root)
	hand_count_view = _HandCount.new()
	hand_count_view.scr = self
	hand_count_view.position = Vector2.ZERO
	hand_count_view.size = Vector2(1920, 1080)
	hand_count_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_count_view.z_index = 40
	add_child(hand_count_view)
	fx_root = Control.new()
	fx_root.position = Vector2.ZERO
	fx_root.size = Vector2(1920, 1080)
	fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_root.z_index = 30
	add_child(fx_root)
	var hint := _Hint.new()
	hint.scr = self
	hint.position = Vector2.ZERO
	hint.size = Vector2(1920, 1080)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.z_index = 16
	add_child(hint)


# ================= 手牌 =================
func rebuild_hand() -> void:
	for cv in hand_views:
		if is_instance_valid(cv):
			cv.queue_free()
	hand_views.clear()
	sel_idx = -1
	hover_idx = -1
	_base_rects.clear()
	for i in logic.hand.size():
		var cv := CardView.new()
		var entry: Dictionary = logic.hand[i]
		cv.set_entry({"id": entry["id"], "up": entry.get("up", false)})
		cv.cost_override = logic.card_cost_now(entry)
		cv.hover_scale = false  # 手牌悬停抬升由 _layout_hand 统一处理
		cv.set_playable(logic.can_play(i))
		cv.clicked.connect(_on_card_clicked)
		hand_root.add_child(cv)
		hand_views.append(cv)
	_layout_hand()


## 手牌布局：≤7 张扇面展开；≥8 张进入叠藏（书脊式，只露左侧名称条与费用）
func _layout_hand() -> void:
	var n: int = hand_views.size()
	if n == 0:
		_base_rects.clear()
		return
	var W := HAND_CARD_W
	var H := HAND_CARD_H
	# ---- 每张的横向间距 ----
	var step: float
	var tilt := 2.2
	var spine := false
	match n:
		1, 2, 3, 4, 5:
			step = 204.0
		6:
			step = 196.0
		7:
			step = 186.0
		8:
			step = 64.0
		9:
			step = 60.0
		_:
			step = 58.0
	if n >= 8:
		spine = true
		tilt = 0.0
	# 整排不得超出手牌区
	if n > 1:
		step = minf(step, (HAND_SPAN - W) / float(n - 1))
	# ---- 让位计算 ----
	var shift := 0.0
	var focus := -1
	if drag_idx >= 0:
		focus = drag_idx
		shift = HAND_GAP_SEL * 1.5
	elif sel_idx >= 0:
		focus = sel_idx
		shift = HAND_GAP_SEL
	elif hover_idx >= 0:
		focus = hover_idx
		shift = HAND_GAP
	_base_rects.clear()
	for i in n:
		var cv: CardView = hand_views[i]
		var c := float(i) - float(n - 1) * 0.5
		var x: float = HAND_CENTER.x + c * step
		if focus >= 0 and i != focus:
			x += shift if i > focus else -shift
		var y: float = HAND_CENTER.y + absf(c) * absf(c) * 2.0 * (0.0 if spine else 1.0)
		_base_rects.append(Rect2(x - W * 0.5, y - H * 0.5, W, H))
		var s := 1.0
		if i == drag_idx:
			s = 1.12
		elif i == sel_idx:
			y -= 74.0
			s = 1.12
		elif i == hover_idx:
			y -= 54.0 if spine else 46.0
			s = 1.12
		cv.pivot_offset = Vector2(W * 0.5, H * 0.5)
		cv.scale = Vector2(s, s)
		cv.position = Vector2(x - W * 0.5, y - H * 0.5)
		cv.rotation = deg_to_rad(c * tilt)
		cv.set_spine(spine and i != focus and i != n - 1)
		# 叠压时只露一条：把可见宽度传给卡面，文字按可见宽度重排左对齐
		if spine and i != focus and i != n - 1:
			cv.reveal = W
		elif i == focus or i == n - 1:
			cv.reveal = W
		else:
			cv.reveal = minf(step, W)
		cv.set_selected(i == sel_idx)
		cv.set_playable(logic.can_play(i))
		cv.z_index = 0
	# ---- 叠放顺序：悬停/选中/拖拽置顶 ----
	for i in n:
		hand_root.move_child(hand_views[i], i)
	if hover_idx >= 0 and hover_idx < n and drag_idx < 0 and not dragging:
		hand_views[hover_idx].z_index = 20
		hand_root.move_child(hand_views[hover_idx], n - 1)
	if sel_idx >= 0 and sel_idx < n:
		hand_views[sel_idx].z_index = 24
		hand_root.move_child(hand_views[sel_idx], n - 1)
	if drag_idx >= 0 and drag_idx < n:
		hand_views[drag_idx].z_index = 30
		hand_root.move_child(hand_views[drag_idx], n - 1)


## 用鼠标位置判定悬停（避免卡片抬升后 enter/exit 反复横跳）
func _update_hover() -> void:
	if _hover_lock:
		return
	var nh := -1
	if not busy and not logic.over and drag_idx < 0 and not dragging:
		var mp := get_global_mouse_position()
		for i in _base_rects.size():
			if (_base_rects[i] as Rect2).grow(4).has_point(mp):
				nh = i
	if nh != hover_idx:
		hover_idx = nh
		_layout_hand()


## 自动跑测用：锁定/解除手牌悬停（窗口在屏幕外，真实鼠标不可用）
func test_hover(i: int) -> void:
	_hover_lock = i >= 0
	hover_idx = i
	_layout_hand()


func _hand_index(cv) -> int:
	for i in hand_views.size():
		if hand_views[i] == cv:
			return i
	return -1


func _try_weapon_click(mp: Vector2) -> bool:
	var n := G.weapon_items.size()
	if n == 0 or rack == null:
		return false
	for i in n:
		if rack.wep_rect(i, n).has_point(mp):
			use_weapon(i)
			return true
	return false


func _update_rack_hover() -> void:
	if rack == null or _rack_hover_lock:
		return
	var mp := get_global_mouse_position()
	var hr := -1
	var hw := -1
	var n := mini(G.relic_ids.size(), 6)
	for i in n:
		if rack.relic_rect(i, n).has_point(mp):
			hr = i
	for i in G.weapon_items.size():
		if rack.wep_rect(i, G.weapon_items.size()).has_point(mp):
			hw = i
	if hr != rack.hover_relic or hw != rack.hover_wep:
		rack.hover_relic = hr
		rack.hover_wep = hw
		rack.queue_redraw()


func _on_card_clicked(cv) -> void:
	if busy or logic.over:
		return
	var idx := _hand_index(cv)
	if idx < 0:
		return
	if not logic.can_play(idx):
		var card_ref: Dictionary = logic.hand[idx]
		var msg := "灵力不足"
		if logic.cost_res(card_ref) == "rou":
			msg = "肉体不足" if int(logic.stamina_max) > 0 else "无肉身 · 丹术不施"
		_float_text(msg, cv.global_position + Vector2(50, -10), UIKit.C["bad"], 26)
		_shake(cv, 6.0)
		return
	if sel_idx == idx:
		sel_idx = -1
	else:
		sel_idx = idx
		drag_idx = idx
		drag_start = get_global_mouse_position()
		dragging = false
	_layout_hand()


func _input(event: InputEvent) -> void:
	if busy or logic.over or drag_idx < 0 or drag_idx >= hand_views.size():
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if not dragging and get_global_mouse_position().distance_to(drag_start) > 16.0:
			dragging = true
		if dragging:
			var cv: CardView = hand_views[drag_idx]
			var mp: Vector2 = get_global_mouse_position()
			cv.z_index = 20
			cv.rotation = 0.0
			cv.position = mp - Vector2(HAND_CARD_W * 0.5, HAND_CARD_H * 0.5)
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if dragging:
			var mp: Vector2 = get_global_mouse_position()
			var idx := drag_idx
			drag_idx = -1
			dragging = false
			if mp.y < 780.0:
				_play_index(idx)
			else:
				sel_idx = -1
				_layout_hand()
		else:
			drag_idx = -1


func _unhandled_input(event: InputEvent) -> void:
	if busy or logic.over:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var mp: Vector2 = get_global_mouse_position()
		if _try_weapon_click(mp):
			return
		if sel_idx >= 0 and mp.y < 720.0:
			_play_index(sel_idx)
		elif sel_idx >= 0 and mp.y >= 720.0 and mp.y < 760.0:
			sel_idx = -1
			_layout_hand()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if sel_idx >= 0:
			sel_idx = -1
			_layout_hand()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			var idx := k - KEY_1
			if idx < logic.hand.size():
				_play_index(idx)
		elif k == KEY_0:
			if 9 < logic.hand.size():
				_play_index(9)
		elif k == KEY_E:
			_on_end_turn()


func _play_index(idx: int) -> void:
	if busy or logic.over or idx < 0 or idx >= logic.hand.size():
		return
	if not logic.can_play(idx):
		sel_idx = -1
		_layout_hand()
		return
	busy = true
	var cv: CardView = hand_views[idx]
	var cast_pos: Vector2 = cv.position + Vector2(84, 60)
	var card_entry: Dictionary = logic.hand[idx]
	var ev: Array = logic.play_card(idx)
	sel_idx = -1
	rebuild_hand()
	_sync_state()
	await _play_events(ev, false, cast_pos)
	_sync_state()
	refresh_all()
	busy = false
	if logic.over:
		_on_battle_end()


func test_fill_hand(n: int) -> void:
	## 自动跑测用：把手牌调整为 n 张（牌不够时补造）
	var guard := 0
	while logic.hand.size() < n and guard < 60:
		guard += 1
		if logic.draw_pile.is_empty() and logic.discard_pile.is_empty():
			if G.deck.is_empty():
				break
			var cid: String = str(G.deck[guard % G.deck.size()]["id"])
			logic.draw_pile.append({"id": cid, "up": false, "cost": int(G.card_def(cid)["cost"])})
		logic._draw_one([])
	if logic.hand.size() > n:
		logic.hand.resize(n)
	rebuild_hand()
	refresh_all()


## 自动跑测用：手牌满时再抽一张，验证「手牌已满」提示
func test_draw_overflow() -> void:
	var ev: Array = []
	logic._draw_one(ev)
	print("[OVERFLOW] hand=%d warned=%s ev=%s" % [logic.hand.size(), str(logic._warned_full), str(ev)])
	_play_events(ev, true)


## 发动武器（消耗 1 次）
func use_weapon(idx: int) -> void:
	if busy or logic.over:
		return
	var n := G.weapon_items.size()
	if idx < 0 or idx >= n:
		return
	if not logic.can_use_weapon(idx):
		var rc: Rect2 = rack.wep_rect(idx, n)
		_float_text("已 用 尽", rc.get_center() + Vector2(0, -30), UIKit.C["bad"], 24)
		_shake(rack, 3.0)
		return
	sel_idx = -1
	drag_idx = -1
	_layout_hand()
	busy = true
	var rc2: Rect2 = rack.wep_rect(idx, n)
	var ev: Array = logic.use_weapon(idx)
	rack.queue_redraw()
	await _play_events(ev, false, rc2.get_center() + Vector2(0, -40))
	_sync_state()
	refresh_all()
	rack.queue_redraw()
	busy = false
	if logic.over:
		_on_battle_end()


## 自动跑测用：直接发动第 idx 把武器
func test_use_weapon(idx: int) -> void:
	await use_weapon(idx)


func test_rack_hover(wep: int, relic: int = -1) -> void:
	_rack_hover_lock = wep >= 0 or relic >= 0
	rack.hover_wep = wep
	rack.hover_relic = relic
	rack.queue_redraw()


func _on_end_turn() -> void:
	if busy or logic.over:
		return
	busy = true
	sel_idx = -1
	drag_idx = -1
	dragging = false
	rebuild_hand()
	refresh_all()
	var ev: Array = logic.end_turn()
	await _play_events(ev)
	_sync_state()
	rebuild_hand()
	refresh_all()
	busy = false
	if logic.over:
		_on_battle_end()


func _on_battle_end() -> void:
	if _ended_handled:
		return
	_ended_handled = true
	busy = true
	await _wait(0.9)
	if logic.won:
		G.hp = maxi(1, logic.hp)
		# 灵气回收：入账 + 怨念志击杀计数
		if G.pending_spirit.size() > 0:
			G.gain_spirit(G.pending_spirit)
		var ph: int = G.relic_sum("post_battle_heal")
		if ph > 0:
			G.heal(ph)
		if G.pending_kind == "boss":
			G.finish_node()
			G.main.goto("result", {"won": true})
		else:
			G.main.goto("reward")
	else:
		# P5 重置即叙事：死亡不是失败重来，是幻境崩溃后再入本岛
		G.hp = 0
		G.run_over = true
		G.run_lost = true
		G.clear_save()
		G.register_defeat()
		G.main.goto("result", {"won": false})


# ================= 事件播放 =================
func _play_events(ev: Array, instant: bool = false, cast_pos: Vector2 = Vector2.ZERO) -> void:
	for e in ev:
		var t: String = e["type"]
		match t:
			"card_played":
				var cpos := cast_pos if cast_pos != Vector2.ZERO else Vector2(960, 860)
				_float_text(str(e["name"]), cpos + Vector2(0, -40), G.ELEMENT_COLORS.get(e["element"], UIKit.C["text"]), 30)
				await _wait(0.16)
			"hit":
				var pos := Vector2(1215, 430) if e["target"] == "enemy" else Vector2(330, 420)
				_fx_hit(e)
				await _wait(0.24)
			"dot":
				var pos2 := Vector2(1215, 400) if e["target"] == "enemy" else Vector2(330, 400)
				var sname: String = G.STATUS_NAMES[e["status"]]
				_float_text("%s -%d" % [sname, int(e["amount"])], pos2, G.STATUS_COLORS[e["status"]], 34)
				_flash_target(e["target"], G.STATUS_COLORS[e["status"]])
				await _wait(0.26)
			"block":
				var p3 := Vector2(1215, 380) if e["target"] == "enemy" else Vector2(300, 360)
				_float_text("护盾 +%d" % int(e["amount"]), p3, UIKit.C["shield_hi"], 30)
				await _wait(0.16)
			"heal":
				_float_text("回复 +%d" % int(e["amount"]), Vector2(300, 360), UIKit.C["good"], 32)
				await _wait(0.2)
			"status":
				var p4 := Vector2(1215, 350) if e["target"] == "enemy" else Vector2(300, 330)
				var nm: String = G.STATUS_NAMES[e["status"]]
				var col: Color = G.STATUS_COLORS[e["status"]]
				_float_text("%s %+d" % [nm, int(e["value"])], p4, col, 32)
				_flash_target(e["target"], col)
				await _wait(0.18)
			"enemy_move":
				_float_text("敌方：" + str(e["name"]), Vector2(1215, 300), Color("ffd9a0"), 34)
				await _wait(0.2)
			"phase2":
				_float_text(str(e["text"]), Vector2(960, 300), Color("ff9a7a"), 44)
				_flash_target("enemy", Color("9fd8ff"))
				await _wait(0.6)
			"death":
				await _wait(0.3)
			"hand_full":
				_float_text("手牌已满", Vector2(1010, 706), Color("f0c890"), 30)
				await _wait(0.2)
			"weapon_use":
				_float_text(str(e["name"]), Vector2(300, 700), Color("ffd9a0"), 30)
				rack.queue_redraw()
				await _wait(0.28)
			"new_turn":
				await _wait(0.15)
			"thorns":
				var tp := Vector2(1215, 360) if e["target"] == "enemy" else Vector2(330, 380)
				_float_text("荆棘 -%d" % int(e["amount"]), tp, Color("cc6a52"), 30)
				_flash_target(e["target"], Color("cc6a52"))
				await _wait(0.2)
			"summon":
				_float_text("%s 现身" % str(e["name"]), Vector2(1215, 340), Color("b8a0d8"), 34)
				plaque.queue_redraw()
				await _wait(0.34)
			"minion_hit":
				_float_text("妖仆 -%d" % int(e["amount"]), Vector2(1215, 380), Color("b8a0d8"), 28)
				await _wait(0.16)
			"cleanse":
				_float_text(str(e["text"]), Vector2(1215, 330), Color("8ad8c0"), 32)
				await _wait(0.28)
			"absorb":
				_float_text("五行吸收 +%d" % int(e["amount"]), Vector2(1215, 340), Color("7ad8b0"), 34)
				await _wait(0.28)
			"discard":
				await _wait(0.12)
			"energy", "stamina", "draw", "status_decay", "info":
				pass
		if instant:
			pass
	_sync_state()
	refresh_all()


func _wait(sec: float) -> void:
	if OS.has_environment("ZYT_FAST"):
		await get_tree().process_frame
		return
	await get_tree().create_timer(sec).timeout


func _fx_hit(e: Dictionary) -> void:
	var is_enemy: bool = e["target"] == "enemy"
	var base := Vector2(1215, 420) if is_enemy else Vector2(300, 400)
	if e.get("blocked", 0) > 0:
		_float_text("格挡 %d" % int(e["blocked"]), base + Vector2(-40, -40), UIKit.C["shield_hi"], 26)
	if int(e["amount"]) > 0 or e.get("blocked", 0) == 0:
		var col := Color("ffe4a0") if not is_enemy else Color("ffb090")
		var size := 56 if is_enemy else 50
		if e.get("crit", false):
			_float_text("克制!", base + Vector2(40, -70), Color("ffd24a"), 32)
			size = 66
		elif e.get("broken", false):
			_float_text("破甲!", base + Vector2(40, -66), Color("e8c56a"), 28)
		_float_text("-%d" % int(e["amount"]), base + Vector2(randf_range(-26, 26), randf_range(-14, 14)), col, size)
	_flash_target("enemy" if is_enemy else "player", Color(1, 1, 1))
	if is_enemy:
		_lunge(hero_rect, 34.0)
		_shake(enemy_rect, 10.0)
	else:
		_shake(self, 6.0)
		_flash_vignette()


func _float_text(t: String, pos: Vector2, color: Color, fsize: int = 32) -> void:
	var f := _Float.new()
	var l := UIKit.mk_label(t, fsize, color, true)
	f.add_child(l)
	var sz := UIKit.text_size(t, fsize)
	# 同一位置连续飘字时错开（己方向上、敌方向下），避免叠字糊成一团
	var bx := pos.x - sz.x * 0.5
	var by := pos.y - sz.y * 0.5
	var dir := 1.0 if pos.x > 900.0 else -1.0
	var off := 0.0
	for _i in 5:
		var hit := false
		for it in _floats:
			var n0 = it["n"]
			if not is_instance_valid(n0):
				continue
			var oh: float = float(it.get("h", 30.0))
			if absf(float(it["y"]) - (by + off)) < (oh + sz.y) * 0.5 - 6.0 and absf(n0.position.x - bx) < maxf(sz.x, n0.size.x) * 0.55:
				hit = true
				break
		if not hit:
			break
		off += (sz.y + 6.0) * dir
	f.size = sz
	f.position = Vector2(bx, by + off)
	f.z_index = 60
	fx_root.add_child(f)
	_floats.append({"n": f, "t": 0.0, "y": f.position.y, "h": sz.y})


## 飘字由战斗界面统一驱动（上浮 + 淡出 + 回收）
func _tick_floats(delta: float) -> void:
	if _floats.is_empty():
		return
	var keep: Array = []
	for it in _floats:
		var n = it["n"]
		if not is_instance_valid(n):
			continue
		var tt: float = float(it["t"]) + delta
		it["t"] = tt
		var k: float = clampf(tt / 0.7, 0.0, 1.0)
		n.position.y = float(it["y"]) - 54.0 * (1.0 - pow(1.0 - k, 2.0))
		var a := 1.0
		if tt > 0.35:
			a = clampf(1.0 - (tt - 0.35) / 0.55, 0.0, 1.0)
		n.modulate.a = a
		if tt >= 1.0:
			n.queue_free()
		else:
			keep.append(it)
	_floats = keep


func _flash_target(target: String, c: Color) -> void:
	var node: Node = enemy_rect if target == "enemy" else hero_rect
	if node == null or not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "modulate", c, 0.06)
	tw.tween_property(node, "modulate", Color.WHITE, 0.18)


func _shake(node: Node, amp: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var base: Vector2 = node.position
	var tw := node.create_tween()
	for i in 3:
		tw.tween_property(node, "position", base + Vector2(amp if i % 2 == 0 else -amp, 0), 0.04)
	tw.tween_property(node, "position", base, 0.04)


func _lunge(node: Node, dist: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var base: Vector2 = node.position
	var tw := node.create_tween()
	tw.tween_property(node, "position", base + Vector2(dist, -4), 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position", base, 0.16).set_ease(Tween.EASE_IN)


func _flash_vignette() -> void:
	var v := _Vignette.new()
	v.position = Vector2.ZERO
	v.size = Vector2(1920, 1080)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.z_index = 40
	add_child(v)
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 0.0, 0.35)
	tw.tween_callback(v.queue_free)


# ================= 状态刷新 =================
func _sync_state() -> void:
	G.hp = logic.hp


func refresh_all() -> void:
	if hud: hud.queue_redraw()
	if plaque: plaque.queue_redraw()
	if intent_view: intent_view.queue_redraw_and_layout()
	if orbs: orbs.queue_redraw()
	if rack: rack.queue_redraw()
	turn_lbl.text = "第 %d 回合" % logic.turn
	draw_lbl.text = "抽牌 %d" % logic.draw_pile.size()
	discard_lbl.text = "弃牌 %d" % logic.discard_pile.size()
	for i in hand_views.size():
		if is_instance_valid(hand_views[i]):
			hand_views[i].set_playable(not busy and logic.can_play(i))
	_layout_hand()


func _process(delta: float) -> void:
	_time += delta
	_update_hover()
	_update_rack_hover()
	_tick_floats(delta)
	if intent_view:
		intent_view.queue_redraw()
	if hand_count_view:
		hand_count_view.queue_redraw()
	queue_redraw()


func _draw() -> void:
	pass


## 手牌计数（底栏右下角，铜色细字，不抢视觉）
class _HandCount extends Control:
	var scr
	func _draw() -> void:
		if scr == null or scr.logic == null:
			return
		var n: int = scr.logic.hand.size()
		var full: bool = n >= scr.HAND_LIMIT
		var cnt := "手牌 %d / %d" % [n, scr.HAND_LIMIT]
		var w: float = UIKit.text_size(cnt, 18).x
		var x: float = 1530.0 - w
		var col: Color = Color("d59a55") if full else Color("8c7047")
		UIKit.draw_text(self, cnt, Vector2(x, 1068), 18, col)


class _Float extends Control:
	## 飘字容器（动画由战斗界面 _tick_floats 驱动）
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


class _Hint extends Control:
	var scr
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if scr.sel_idx >= 0 and not scr.busy and not scr.logic.over:
			var a := 0.55 + 0.35 * sin(scr._time * 5.0)
			UIKit.draw_text_c(self, "点击敌人或上方区域出牌 · 右键取消", Vector2(975, 748), 24, Color(1.0, 0.88, 0.6, a))
		if scr.dragging:
			UIKit.draw_text_c(self, "拖至敌人或此处出牌", Vector2(975, 500), 32, Color(1.0, 0.88, 0.6, 0.9))


# ================= 内部绘制控件 =================
class _Shadow extends Control:
	func _draw() -> void:
		# 接地软影：像素椭圆两层
		for k in 2:
			var pts := PackedVector2Array()
			var rx: float = size.x * 0.5 * (1.0 - k * 0.22)
			var ry: float = size.y * 0.5 * (1.0 - k * 0.3)
			var c := size * 0.5
			for i in 22:
				var ang := TAU * float(i) / 22.0
				pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
			draw_colored_polygon(pts, Color(0, 0, 0, 0.42 if k == 0 else 0.5))


class _BottomBar extends Control:
	func _draw() -> void:
		# 540 以下渐进暗幕（平滑过渡到底部，避免横向硬切边）
		var steps := 90
		for i in steps:
			var t := float(i) / float(steps - 1)
			var y := 540.0 + float(i) * 6.0
			var a := 0.88 * pow(t, 1.35)
			draw_rect(Rect2(0, y, 1920, 7), Color(0.035, 0.03, 0.045, a))
		# 暗幕最低处补一层淡铜色压边，让底栏收口
		draw_rect(Rect2(0, 1074, 1920, 6), Color(0.05, 0.035, 0.03, 0.9))
		# 台座（手牌下方铜沿）
		var ledge := Rect2(476, 1004, 1072, 76)
		draw_rect(Rect2(ledge.position.x, ledge.position.y - 4, ledge.size.x, 4), UIKit.C["ink3"])
		draw_rect(ledge, Color(0.09, 0.07, 0.085, 0.96))
		draw_rect(Rect2(ledge.position.x, ledge.position.y, ledge.size.x, 6), UIKit.C["copper_lo"])
		draw_rect(Rect2(ledge.position.x, ledge.position.y, ledge.size.x, 2), UIKit.C["copper_hi"])
		draw_rect(Rect2(ledge.position.x, ledge.end.y - 4, ledge.size.x, 4), UIKit.C["ink3"])
		# 台座两端立柱
		for lx in [ledge.position.x - 12, ledge.end.x - 24]:
			draw_rect(Rect2(lx, 976, 36, 108), UIKit.C["ink3"])
			draw_rect(Rect2(lx + 3, 980, 30, 100), UIKit.C["copper_lo"])
			draw_rect(Rect2(lx + 8, 986, 20, 12), UIKit.C["copper_hi"])
			draw_rect(Rect2(lx + 8, 1004, 20, 66), Color("241914"))
		# 台座上的回纹小格
		for k in 9:
			var gx := 520.0 + k * 112.0
			draw_rect(Rect2(gx, 1028, 84, 4), Color("3a241a"))
			draw_rect(Rect2(gx, 1042, 84, 4), Color("2a1a14"))


class _Hud extends Control:
	var scr
	func _draw() -> void:
		var lg = scr.logic
		# 铭牌：主角名 + 称号 + 被动
		UIKit.draw_text_c(self, G.hero_name, Vector2(196, 58), 36, Color("f4dca8"))
		UIKit.draw_text_c(self, G.hero_title, Vector2(292, 68), 20, UIKit.C["text_dim"])
		UIKit.draw_text_c(self, "· %s ·" % G.char_passive_name, Vector2(196, 100), 18, Color(0.80, 0.68, 0.50, 0.92))
		# 气血条（数值徽章右对齐，右侧留 12px）
		var hp_r := Rect2(348, 40, 250, 26)
		UIKit.draw_bar(self, hp_r, float(lg.hp) / float(max(1, lg.max_hp)), UIKit.C["hp"], UIKit.C["hp_hi"])
		var hp_txt := "%d / %d" % [lg.hp, lg.max_hp]
		var hp_tw: float = UIKit.text_size(hp_txt, 18).x
		draw_rect(Rect2(hp_r.end.x - hp_tw - 20.0, hp_r.position.y + 4, hp_tw + 14.0, 18), Color(0.10, 0.03, 0.02, 0.42))
		UIKit.draw_text(self, hp_txt, Vector2(hp_r.end.x - 12.0 - hp_tw, hp_r.position.y + 19), 18, Color("fff0d8"))
		# 肉体条（原「体力」，L1 正名）
		var st_r := Rect2(348, 76, 250, 26)
		var st_ratio := 1.0 if lg.stamina_max <= 0 else float(lg.stamina) / float(lg.stamina_max)
		UIKit.draw_bar(self, st_r, st_ratio, UIKit.C["stamina"], UIKit.C["stamina_hi"])
		var st_lbl := "肉体 %d / %d" % [lg.stamina, lg.stamina_max]
		if lg.stamina_max <= 0:
			st_lbl = "肉体 — 无肉身"
		UIKit.draw_text_c(self, st_lbl, st_r.get_center() + Vector2(0, -1), 18, Color("fff0d8"))
		# 灵力（独立小底座）
		_chip_base(Rect2(610, 44, 152, 38), Color("3a2242"))
		draw_texture_rect(UIKit.icon("ic_qi"), Rect2(618, 48, 30, 30), false)
		UIKit.draw_text(self, "灵力 %d/%d" % [lg.energy, lg.energy_max], Vector2(652, 70), 22, Color("e8d4f0"))
		# 护盾（独立小底座）
		_chip_base(Rect2(772, 44, 128, 38), Color("22333f"))
		draw_texture_rect(UIKit.icon("ic_shield"), Rect2(780, 48, 30, 30), false)
		var bcol: Color = UIKit.C["shield_hi"] if lg.block > 0 else UIKit.C["text_dim"]
		UIKit.draw_text(self, "护盾 %d" % lg.block, Vector2(814, 70), 22, bcol)
		# 玩家状态徽记（第一排最多 4 枚，其余落到第二排，不压气血条）
		var keys := ["strength", "charge", "edge", "soul", "burn", "poison", "weak", "break", "thorns", "elem_boost"]
		var slot_i := 0
		for key in keys:
			var v: int = int(lg.status.get(key, 0))
			if v > 0:
				var cx2 := 1000.0 + float(slot_i % 4) * 44.0
				var cy2 := 47.0 if slot_i < 4 else 92.0
				UIKit.draw_status_chip(self, Rect2(cx2, cy2, 38, 38), key, v)
				slot_i += 1
		# 丹修：药力 / 丹毒（接在状态之后）
		var dx := 1000.0 + float(slot_i % 4) * 44.0
		var dy := 47.0 if slot_i < 4 else 92.0
		if int(lg.power) > 0:
			UIKit.draw_status_chip(self, Rect2(dx, dy, 38, 38), "power", int(lg.power))
			slot_i += 1
			dx += 44.0
		if int(lg.toxin) > 0:
			if slot_i >= 4 and dy < 92.0:
				dy = 92.0
				dx = 1000.0
			UIKit.draw_status_chip(self, Rect2(dx, dy, 38, 38), "toxin", int(lg.toxin))
			dx += 44.0
		# 受制（拖拽）：文字提示放第二排右端
		if int(lg.drag_pen) > 0:
			UIKit.draw_text(self, "受制 · 少抽 %d" % int(lg.drag_pen), Vector2(1200, 120), 18, Color("d88a5a"))
		# 天劫印记
		if G.asc > 1:
			var lbl := "天劫 %d" % G.asc
			var lw: float = UIKit.text_size(lbl, 18).x
			draw_rect(Rect2(1180, 58, lw + 20, 28), Color(0.08, 0.05, 0.05, 0.85))
			draw_rect(Rect2(1180, 58, lw + 20, 28), UIKit.C["copper_lo"], false, 1.0)
			UIKit.draw_text(self, lbl, Vector2(1190, 62), 18, Color("d88a5a"))
		# 当前敌人属性克制的提示点：显示敌人五行
		# （敌人五行显示在其名牌处）

	func _chip_base(r: Rect2, tint: Color) -> void:
		# 小底座：外描边 + 深底 + 顶部铜线与色带
		draw_rect(r.grow(2), Color(0.02, 0.014, 0.018, 0.85))
		draw_rect(r, Color(0.055, 0.042, 0.05, 0.92))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), tint.lightened(0.1))
		draw_rect(Rect2(r.position, Vector2(3, r.size.y)), tint.darkened(0.2))
		draw_rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), Color(0.02, 0.014, 0.018, 0.7))


class _Orbs extends Control:
	var scr
	func _draw() -> void:
		var lg = scr.logic
		# 紫球：灵力
		var pc := Vector2(1817, 877)
		UIKit.draw_text_c(self, "灵力", pc + Vector2(0, -14), 22, Color("f6e6ee"))
		UIKit.draw_text_c(self, "%d/%d" % [lg.energy, lg.energy_max], pc + Vector2(0, 14), 26, Color("ffe0ea"))
		# 橙球：肉体
		var oc := Vector2(1675, 959)
		UIKit.draw_text_c(self, "肉体", oc + Vector2(0, -14), 22, Color("fbead2"))
		UIKit.draw_text_c(self, "%d/%d" % [lg.stamina, lg.stamina_max], oc + Vector2(0, 14), 26, Color("fff0d0"))


## 左下双层陈列架：后排法宝（微弧略高） + 前排武器（略低偏左，压住后排）
class _Rack extends Control:
	const RELIC_W := 76.0
	const RELIC_H := 102.0
	const RELIC_STEP := 64.0
	const RELIC_X := 52.0
	const RELIC_Y := 796.0
	const WEP_W := 104.0
	const WEP_H := 130.0
	const WEP_STEP := 134.0
	const WEP_X := 46.0
	const WEP_Y := 902.0

	var scr
	var hover_relic := -1
	var hover_wep := -1
	var pressed_wep := -1

	func relic_rect(i: int, n: int) -> Rect2:
		var c := float(i) - float(n - 1) * 0.5
		var x := RELIC_X + float(i) * RELIC_STEP
		var y := RELIC_Y + absf(c) * 2.4
		return Rect2(x, y, RELIC_W, RELIC_H)

	func wep_rect(i: int, n: int) -> Rect2:
		var c := float(i) - float(n - 1) * 0.5
		var x := WEP_X + float(i) * WEP_STEP
		var y := WEP_Y + absf(c) * 2.0
		return Rect2(x, y, WEP_W, WEP_H)

	func relic_tag(r: Dictionary) -> String:
		var v := int(r.get("value", 0))
		match str(r.get("hook", "")):
			"attack_flat": return "攻 +%d" % v
			"start_block": return "盾 +%d" % v
			"energy": return "灵 +%d" % v
			"post_battle_heal": return "疗 +%d" % v
			"attack_burn": return "灼 +%d" % v
			"max_hp": return "血 +%d" % v
		return "+%d" % v

	func wep_tag(wd: Dictionary) -> String:
		var dmg := int(wd.get("damage", 0))
		var hits := int(wd.get("hits", 0))
		if dmg <= 0:
			for e in wd.get("effects", []):
				if str(e["kind"]) == "block":
					return "盾 %d" % int(e["value"])
				if str(e["kind"]) == "draw":
					return "抽 %d" % int(e["value"])
			return "辅助"
		return ("伤 %d×%d" % [dmg, hits]) if hits > 1 else ("伤 %d" % dmg)

	func _plank(x: float, y: float, w: float) -> void:
		draw_rect(Rect2(x, y, w, 9), Color("0b0806"))
		draw_rect(Rect2(x, y + 2, w, 7), Color("2a1d15"))
		draw_rect(Rect2(x, y, w, 2), UIKit.C["copper_hi"])
		draw_rect(Rect2(x, y, w, 9), UIKit.C["copper_lo"], false, 1.0)

	func _draw() -> void:
		var ids: Array = G.relic_ids
		var n := mini(ids.size(), 6)
		var wis: Array = G.weapon_items
		var empty := (n == 0 and wis.is_empty())
		if scr != null and scr.rack_plate != null:
			scr.rack_plate.visible = not empty
		if empty:
			# ---- 小体量空态：架体 + 空槽 + 一句话 ----
			var box := Rect2(56, 852, 268, 128)
			draw_rect(box, Color(0.06, 0.045, 0.04, 0.62))
			_dash_rect(box, Color(0.42, 0.28, 0.18, 0.62))
			for i in 3:
				var sx := box.position.x + 22 + float(i) * 42.0
				var sl := Rect2(sx, box.position.y + 14, 30, 56)
				draw_rect(sl, Color(0.05, 0.035, 0.03, 0.55))
				_dash_rect(sl, Color(0.36, 0.24, 0.16, 0.5))
			draw_rect(Rect2(box.position.x + 8, box.position.y + 78, box.size.x - 16, 2), UIKit.C["copper_lo"])
			UIKit.draw_text_c(self, "法宝 · 兵器", Vector2(box.position.x + box.size.x * 0.5, box.position.y + 88), 16, Color("a4794a"))
			UIKit.draw_text_c(self, "途中自得", Vector2(box.position.x + box.size.x * 0.5, box.position.y + 108), 15, Color("7a6042"))
			return
		# ---- 架体：两层托板（先画，卡压其上）----
		var rn := maxi(n, 3)
		_plank(RELIC_X - 8, RELIC_Y + RELIC_H - 6, RELIC_W + RELIC_STEP * float(rn - 1) + 16)
		var wn := maxi(wis.size(), 1)
		_plank(WEP_X - 8, WEP_Y + WEP_H - 6, WEP_W + WEP_STEP * float(wn - 1) + 16)
		# ---- 后排：法宝 ----
		for i in n:
			var r: Dictionary = G.relics[ids[i]]
			var rc := relic_rect(i, n)
			var hot := (hover_relic == i)
			var outer := rc.grow(2) if hot else rc
			draw_rect(outer.grow(2), Color("0b0806"))
			draw_rect(outer, UIKit.C["copper_lo"])
			draw_rect(Rect2(outer.position.x, outer.position.y, outer.size.x, 3), UIKit.C["copper_hi"])
			draw_rect(outer.grow(-4), Color("1b1310"))
			draw_rect(outer.grow(-7), Color("241a15"))
			draw_texture_rect(UIKit.icon(r["icon"]), Rect2(rc.position.x + 18, rc.position.y + 4, 40, 40), false)
			var nm: String = str(r.get("short", r["name"]))
			UIKit.draw_text_c(self, nm, Vector2(rc.position.x + RELIC_W * 0.5, rc.position.y + 50), 15, UIKit.C["text"] if not hot else UIKit.C["gold"])
			UIKit.draw_text_c(self, relic_tag(r), Vector2(rc.position.x + RELIC_W * 0.5, rc.position.y + 68), 14, Color("c8934e"))
		if ids.size() > 6:
			UIKit.draw_text_c(self, "+%d" % (ids.size() - 6), Vector2(RELIC_X + 6 * RELIC_STEP + 14, RELIC_Y + 50), 18, UIKit.C["gold"])
		if ids.is_empty():
			# 小体量空态：虚线空槽 + 一句话
			for i in 3:
				var sx := RELIC_X + i * 26.0
				var slot := Rect2(sx, RELIC_Y + 6, 22, 96)
				draw_rect(slot, Color(0.07, 0.05, 0.045, 0.5))
				_dash_rect(slot, Color(0.42, 0.28, 0.18, 0.5))
			UIKit.draw_text(self, "法宝 · 途中自得", Vector2(RELIC_X + 96, RELIC_Y + 40), 15, Color("8c7046"))
			UIKit.draw_text(self, "空", Vector2(RELIC_X + 96, RELIC_Y + 64), 15, Color("6b5638"))

		# ---- 前排：武器 ----
		if wis.is_empty():
			var slot2 := Rect2(WEP_X, WEP_Y, WEP_W, WEP_H)
			draw_rect(slot2, Color(0.07, 0.05, 0.045, 0.55))
			_dash_rect(slot2, Color(0.42, 0.28, 0.18, 0.55))
			UIKit.draw_text_c(self, "武 器", Vector2(WEP_X + WEP_W * 0.5, WEP_Y + 56), 16, Color("8c7046"))
			UIKit.draw_text_c(self, "空 位", Vector2(WEP_X + WEP_W * 0.5, WEP_Y + 84), 14, Color("6b5638"))
		for i in wis.size():
			var item: Dictionary = wis[i]
			var wd: Dictionary = G.weapon_def(str(item["id"]))
			if wd.is_empty():
				continue
			var rc2 := wep_rect(i, wis.size())
			var hot2 := (hover_wep == i)
			var uses := int(item["uses"])
			var ecol: Color = G.ELEMENT_COLORS.get(str(wd.get("element", "none")), UIKit.C["text"])
			# 底板
			draw_rect(rc2.grow(3), Color("0b0806"))
			draw_rect(rc2, UIKit.C["copper_lo"] if uses > 0 else Color("3a2a1f"))
			draw_rect(Rect2(rc2.position.x, rc2.position.y, WEP_W, 3), ecol.darkened(0.2) if uses > 0 else Color("4a382a"))
			draw_rect(rc2.grow(-4), Color("1b1310"))
			draw_rect(rc2.grow(-7), Color("221812"))
			# 图窗
			var iw := Rect2(rc2.position.x + 26, rc2.position.y + 6, 52, 52)
			draw_rect(iw.grow(2), Color("0a0706"))
			draw_rect(iw, Color("120d0a"))
			draw_texture_rect(UIKit.icon(wd["icon"]), iw.grow(-6), false)
			# 名称
			UIKit.draw_text_c(self, str(wd["name"]), Vector2(rc2.position.x + WEP_W * 0.5, rc2.position.y + 74), 17, UIKit.C["text"] if uses > 0 else Color("8d7b66"))
			# 一行数值
			UIKit.draw_text_c(self, wep_tag(wd), Vector2(rc2.position.x + WEP_W * 0.5, rc2.position.y + 98), 15, ecol.lightened(0.15) if uses > 0 else Color("7a6a58"))
			# 次数角标
			var badge := Rect2(rc2.position.x + WEP_W - 30, rc2.position.y + 4, 24, 20)
			draw_rect(badge, Color("0a0706"))
			draw_rect(badge, ecol.darkened(0.3) if uses > 0 else Color("4a382a"), false, 2.0)
			UIKit.draw_text_c(self, str(uses), badge.position + badge.size * 0.5, 16, ecol.lightened(0.3) if uses > 0 else Color("7a6a58"))
			# 可用时的微光
			if uses > 0 and hot2:
				draw_rect(rc2.grow(1), UIKit.C["gold"], false, 2.0)
			if uses <= 0:
				draw_rect(rc2.grow(-4), Color(0, 0, 0, 0.45))

		# ---- 悬停说明 ----
		var tip := ""
		if hover_wep >= 0 and hover_wep < wis.size():
			var wd2: Dictionary = G.weapon_def(str(wis[hover_wep]["id"]))
			tip = "%s · %s ｜ %s ｜ 余 %d 次" % [str(wd2["name"]), G.ELEMENT_NAMES.get(str(wd2.get("element", "none")), "无"), str(wd2["desc"]), int(wis[hover_wep]["uses"])]
		elif hover_relic >= 0 and hover_relic < n:
			var r2: Dictionary = G.relics[ids[hover_relic]]
			tip = "%s ｜ %s" % [str(r2["name"]), str(r2["desc"])]
		if tip != "":
			var tw2: float = UIKit.text_size(tip, 16).x
			var box := Rect2(44, 742, tw2 + 32, 40)
			draw_rect(box.grow(2), Color("0b0806"))
			draw_rect(box, Color(0.09, 0.065, 0.055, 0.96))
			draw_rect(box, UIKit.C["copper_lo"], false, 2.0)
			UIKit.draw_text(self, tip, Vector2(box.position.x + 16, box.position.y + 22), 16, Color("e8d2a8"))

	func _dash_rect(r: Rect2, c: Color) -> void:
		var dash := 6.0
		var x := r.position.x
		while x < r.position.x + r.size.x:
			draw_rect(Rect2(x, r.position.y, mini(dash, r.position.x + r.size.x - x), 2), c)
			draw_rect(Rect2(x, r.position.y + r.size.y - 2, mini(dash, r.position.x + r.size.x - x), 2), c)
			x += dash * 2
		var y := r.position.y
		while y < r.position.y + r.size.y:
			draw_rect(Rect2(r.position.x, y, 2, mini(dash, r.position.y + r.size.y - y)), c)
			draw_rect(Rect2(r.position.x + r.size.x - 2, y, 2, mini(dash, r.position.y + r.size.y - y)), c)
			y += dash * 2


class _EnemyPlaque extends Control:
	var scr
	func _draw() -> void:
		var lg = scr.logic
		# 名牌底板贴图（opaque 区在 local (14,2)-(313,48)）
		draw_texture_rect(UIKit.tex("ui/part_enemy_3x.png"), Rect2(Vector2.ZERO, Vector2(330, 96)), false)
		var rank_tag: String = ""
		match lg.enemy_rank:
			"elite": rank_tag = "[精英] "
			"boss": rank_tag = "[岛主] "
			_: rank_tag = ""
		var nm: String = rank_tag + lg.enemy_name
		# 元素图标加菱形衬底，避免小图标糊成一个点
		draw_rect(Rect2(20, 8, 38, 38), Color(0.055, 0.042, 0.038, 0.95))
		draw_rect(Rect2(20, 8, 38, 38), Color(0.62, 0.42, 0.24, 0.85), false, 1.0)
		draw_texture_rect(UIKit.element_icon(lg.enemy_element), Rect2(24, 12, 30, 30), false)
		# 名称带投影，压在亮底上也清楚
		_shadow_text_c(nm, Vector2(176, 30), 26, Color("f4dca8"))
		# 血条
		var hr := Rect2(36, 64, 290, 24)
		UIKit.draw_bar(self, hr, float(lg.enemy_hp) / float(max(1, lg.enemy_max_hp)), Color("b03a2a"), Color("e86a4a"))
		var hp_txt := "%d / %d" % [lg.enemy_hp, lg.enemy_max_hp]
		_shadow_text_c(hp_txt, hr.get_center() + Vector2(0, -1), 18, Color("fff4e2"))
		# 名牌下沿铜线，收住这块牌
		draw_rect(Rect2(16, 45, 296, 2), Color(0.70, 0.46, 0.24, 0.55))
		# 护盾徽记
		if lg.enemy_block > 0:
			draw_rect(Rect2(332, 62, 84, 28), UIKit.C["ink3"])
			draw_rect(Rect2(334, 64, 80, 24), Color("263a4a"))
			draw_rect(Rect2(334, 64, 80, 24), UIKit.C["shield"], false, 2.0)
			UIKit.draw_text_c(self, "盾 %d" % lg.enemy_block, Vector2(374, 76), 18, UIKit.C["shield_hi"])
		# 状态 + 机制徽记（同一排，状态芯片后接机制标签）
		var x := 36.0
		for key in ["strength", "burn", "poison", "weak", "break"]:
			var v: int = int(lg.enemy_status.get(key, 0))
			if v > 0:
				UIKit.draw_status_chip(self, Rect2(x, 92, 38, 38), key, v)
				x += 46.0
		var mx := maxf(x, 36.0)
		var by := 92.0
		if lg.enemy_thorns > 0:
			mx = _badge(mx, by, "荆棘 %d" % int(lg.enemy_thorns), Color("cc6a52"))
		if int(lg.minion_hp) > 0:
			mx = _badge(mx, by, "%s %d/%d" % [str(lg.minion_name), int(lg.minion_hp), int(lg.minion_max)], Color("b8a0d8"))
		if lg.affix_id != "":
			mx = _badge(mx, by, str(G.affix_name(lg.affix_id)), UIKit.C["gold"])

	func _shadow_text_c(t: String, pos: Vector2, fs: int, col: Color) -> void:
		## 四向投影的居中文字，压在亮色/彩色底上仍清晰
		var sh := Color(0.02, 0.012, 0.012, 0.88)
		for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
			UIKit.draw_text_c(self, t, pos + d, fs, sh)
		UIKit.draw_text_c(self, t, pos, fs, col)

	func _badge(x: float, y: float, s: String, col: Color) -> float:
		var w0: float = UIKit.text_size(s, 17).x + 16.0
		draw_rect(Rect2(x, y, w0, 26), Color(0.09, 0.065, 0.055, 0.92))
		draw_rect(Rect2(x, y, w0, 26), col.darkened(0.25), false, 1.0)
		draw_rect(Rect2(x, y, w0, 2), col)
		UIKit.draw_text(self, s, Vector2(x + 8, y + 19), 17, col.lightened(0.18))
		return x + w0 + 8.0


class _Intent extends Control:
	var scr
	var last_w := 150.0

	func _parts() -> Array:
		# 每项: {kind: "icon"/"text", v: ..., col: Color, fs: int}
		var lg = scr.logic
		var it: Dictionary = lg.intent()
		var mv: Dictionary = it["move"]
		var out: Array = []
		if int(mv.get("dmg", 0)) > 0:
			out.append({"kind": "icon", "v": "ic_intent_atk"})
			var txt := str(int(mv["dmg"]))
			if int(mv.get("hits", 1)) > 1:
				txt += "×%d" % int(mv["hits"])
			out.append({"kind": "text", "v": txt, "col": Color("ff9a78"), "fs": 28})
			out.append({"kind": "tag", "v": "攻击", "col": Color("d8a890")})
		if int(mv.get("block", 0)) > 0:
			out.append({"kind": "icon", "v": "ic_intent_def"})
			out.append({"kind": "text", "v": str(int(mv["block"])), "col": UIKit.C["shield_hi"], "fs": 26})
			out.append({"kind": "tag", "v": "护盾", "col": Color("9cc0d8")})
		if mv.has("status") and mv["kind"] in ["buff", "debuff", "defend_debuff", "defend"]:
			var key: String = mv["status"]
			if mv["kind"] == "buff":
				out.append({"kind": "icon", "v": "ic_intent_buff"})
				out.append({"kind": "text", "v": "力量+%d" % int(mv.get("value", 1)), "col": Color("ffb0a0"), "fs": 24})
				out.append({"kind": "tag", "v": "强化", "col": Color("e0a090")})
			else:
				out.append({"kind": "icon", "v": "ic_intent_debuff"})
				var val := int(mv.get("value", 1))
				var dtxt: String = ("力量 -%d" % val) if key == "weak" else ("%s %d" % [G.STATUS_NAMES[key], val])
				out.append({"kind": "text", "v": dtxt, "col": G.STATUS_COLORS[key].lightened(0.15), "fs": 24})
				out.append({"kind": "tag", "v": "削弱", "col": Color("c8a8d8")})
		if mv.has("summon"):
			out.append({"kind": "icon", "v": "ic_intent_buff"})
			out.append({"kind": "text", "v": "召妖仆", "col": Color("e0a890"), "fs": 24})
			out.append({"kind": "tag", "v": "召唤", "col": Color("d8b080")})
		if int(mv.get("taunt", 0)) > 0:
			out.append({"kind": "text", "v": "嘲讽", "col": Color("f0c070"), "fs": 22})
			out.append({"kind": "tag", "v": "迫战", "col": Color("c8a060")})
		if int(mv.get("stealth", 0)) > 0:
			out.append({"kind": "text", "v": "隐匿", "col": Color("a8c8e8"), "fs": 22})
			out.append({"kind": "tag", "v": "闪避", "col": Color("8fb4d0")})
		return out

	func queue_redraw_and_layout() -> void:
		layout()
		queue_redraw()

	func layout() -> void:
		var w := 24.0
		for p in _parts():
			match p["kind"]:
				"icon": w += 36.0
				"text": w += UIKit.text_size(p["v"], p["fs"]).x + 8.0
				"tag": w += UIKit.text_size(p["v"], 18).x + 12.0
		w = maxf(w, 132.0)
		last_w = w
		size.x = w
		size.y = 106.0 if _mech_text() != "" else 66.0
		position.x = 1215.0 - w * 0.5

	func _mech_text() -> String:
		var lg = scr.logic
		var parts: Array = []
		if lg.affix_id != "":
			parts.append(str(G.affix_name(lg.affix_id)))
		for m in lg.enemy_mech:
			var nm := str(G.mech_name(m))
			if nm != "" and not parts.has(nm):
				parts.append(nm)
		if lg.stealth > 0:
			parts.append("隐匿")
		if lg.taunt > 0:
			parts.append("嘲讽")
		return " · ".join(parts)

	func _draw() -> void:
		var w: float = last_w
		var mt := _mech_text()
		var y0 := 40.0
		if mt == "":
			y0 = 0.0
		else:
			var tw0: float = UIKit.text_size(mt, 17).x
			var bw0: float = minf(maxf(tw0 + 28.0, 152.0), 640.0)
			var bx0: float = w * 0.5 - bw0 * 0.5
			draw_rect(Rect2(bx0, 0, bw0, 32), Color(0.055, 0.04, 0.035, 0.95))
			draw_rect(Rect2(bx0, 0, bw0, 32), UIKit.C["copper_lo"], false, 1.0)
			draw_rect(Rect2(bx0, 0, bw0, 2), UIKit.C["copper_hi"])
			UIKit.draw_text_c(self, mt, Vector2(w * 0.5, 16), 17, Color("d8a45e"))
		var h := 66.0
		var r := Rect2(0, y0, w, h)
		# 阴影 + 铜框
		draw_rect(Rect2(3, y0 + 5, w, h), Color(0, 0, 0, 0.4))
		draw_rect(r.grow(3), UIKit.C["ink3"])
		draw_rect(r, UIKit.C["copper_lo"])
		draw_rect(Rect2(0, y0, w, 3), UIKit.C["copper_hi"])
		draw_rect(r.grow(-4), Color("1b1310"))
		draw_rect(r.grow(-6), Color("241a15"))
		# 顶部小标：敌方意图
		UIKit.draw_text_c(self, "意 图", Vector2(w * 0.5, y0 + 10), 16, Color(0.72, 0.58, 0.42, 0.95))
		var x := 12.0
		var pulse := 0.75 + 0.25 * sin(scr._time * 4.0)
		var parts: Array = _parts()
		var idx := 0
		for p in parts:
			match p["kind"]:
				"icon":
					draw_texture_rect(UIKit.icon(p["v"]), Rect2(x, y0 + 24, 32, 32), false)
					x += 36.0
				"text":
					var col: Color = p["col"]
					if idx == 1 and int(scr.logic.intent()["move"].get("dmg", 0)) > 0:
						col = col.lerp(Color("ffe0c8"), pulse * 0.35)
					UIKit.draw_text(self, p["v"], Vector2(x, y0 + 52), p["fs"], col)
					x += UIKit.text_size(p["v"], p["fs"]).x + 8.0
				"tag":
					UIKit.draw_text(self, p["v"], Vector2(x, y0 + 46), 18, p["col"])
					x += UIKit.text_size(p["v"], 18).x + 12.0
			idx += 1


class _Vignette extends Control:
	func _draw() -> void:
		for i in 5:
			var a := 0.10 - i * 0.018
			draw_rect(Rect2(i * 6, i * 6, size.x - i * 12, size.y - i * 12), Color(0.9, 0.15, 0.1, a), false, 10.0)