extends Node
## 自动跑测：ZYT_AUTOTEST=1 时接管流程，自动走完一局并逐屏截图
## 环境变量：ZYT_SHOT=<截图输出目录>，ZYT_FAST=1 加速动画

const SHOT_WAIT := 0.45

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	G.clear_save()
	G.reset_progress()
	# ---------- 标题 ----------
	G.main.goto("title")
	await _wait(0.9)
	await G.main.shot("01_title.png")
	# 标题按钮悬停态
	await _hover_pos(Vector2(352, 720))
	await G.main.shot("01b_title_hover.png")
	await _hover_pos(Vector2(1880, 20))
	# ---------- 角色选择 ----------
	G.main.goto("charselect")
	await _wait(0.7)
	await G.main.shot("01c_charselect.png")
	await _hover_pos(Vector2(600 + 200, 500))
	await G.main.shot("01d_charselect_hover.png")
	G.main.current._on_pick("qingfeng")
	await _wait(0.25)
	await G.main.shot("01e_charselect_locked.png")
	G.main.current._on_pick("xueyi")
	await _hover_pos(Vector2(1880, 20))
	G.main.current._on_enter()
	await _await_screen(["map"])
	await _wait(0.8)
	await G.main.shot("02_map_f1.png")
	# 地图节点悬停态（第 1 层左侧战斗节点）
	await _hover_pos(Vector2(418, 930))
	await _wait(0.3)
	await G.main.shot("02b_map_hover.png")
	# 键盘光标：方向键选节点
	G.main.current._kbd = true
	G.main.current._kbd_idx = 0
	if G.main.current._nodes.size() > 0:
		G.main.current._hover = G.main.current._key(G.main.current._nodes[0])
		G.main.current.queue_redraw()
	await _wait(0.3)
	await G.main.shot("02c_map_keyboard.png")
	G.main.current._kbd = false
	await _hover_pos(Vector2(1880, 20))

	# ---------- 第 1 层：战斗 ----------
	await _map_pick(["battle"])
	await G.main.shot("03_battle.png")
	# 手牌叠藏：补满 10 张
	G.main.current.test_fill_hand(10)
	await _wait(0.35)
	await G.main.shot("03c1_battle_hand10.png")
	G.main.current.test_hover(4)
	await _wait(0.35)
	await G.main.shot("03c2_battle_hand10_hover.png")
	G.main.current.test_hover(-1)
	await _wait(0.25)
	G.main.current.test_draw_overflow()
	await _wait(0.3)
	await G.main.shot("03c4_battle_handfull.png")
	G.main.current.test_fill_hand(6)
	await _wait(0.3)
	await G.main.shot("03c3_battle_hand6.png")
	# ---- S3 满配：6 法宝 + 3 兵器 + 10 手牌 ----
	var bak_relics: Array = G.relic_ids.duplicate()
	var bak_weapons: Array = G.weapon_items.duplicate(true)
	G.debug_loadout()
	G.main.current.test_fill_hand(10)
	await _wait(0.45)
	await G.main.shot("03c_battle_full.png")
	await G.main.current.test_use_weapon(0)
	await _wait(0.5)
	await G.main.shot("03d_battle_weapon_use.png")
	G.main.current.test_rack_hover(1)
	await _wait(0.3)
	await G.main.shot("03d2_battle_rack_hover.png")
	G.main.current.test_rack_hover(-1)
	G.main.current.test_hover(4)
	await _wait(0.4)
	await G.main.shot("03e_battle_hand10_hover.png")
	G.main.current.test_hover(-1)
	# 键盘焦点环（Tab 可达）
	for c in G.main.current.get_children():
		if c is PixelButton:
			c.grab_focus()
			await _wait(0.3)
			await G.main.shot("03j_battle_focus.png")
			c.release_focus()
			break
	# 还原跑测注入的满配，避免污染后续商店/洞府/奇遇截图
	G.relic_ids = bak_relics
	G.weapon_items = bak_weapons
	G.main.current.rack.queue_redraw()
	await _auto_battle()
	await _await_screen(["reward", "result"])
	if G.main.current_name == "reward":
		await _wait(0.5)
		await G.main.shot("04_reward.png")
		G.main.current.test_pick(0)
		await _await_screen(["map"])
	print("[AUTO] after F1: floor=", G.floor_no, " screen=", G.main.current_name, " deck=", G.deck.size())

	# ---------- 第 2 层：奇遇 ----------
	await _map_pick(["event", "battle"])
	if G.main.current_name == "event":
		await _wait(0.4)
		await G.main.shot("05_event.png")
		G.main.current.test_choose(0)
		await _wait(0.5)
		await G.main.shot("05b_event_result.png")
		G.main.current.test_continue()
		await _await_screen(["map"])
	print("[AUTO] after F2: floor=", G.floor_no, " screen=", G.main.current_name, " hp=", G.hp)

	# ---------- 第 3 层：精英 ----------
	_test_boost_hp(130)
	await _map_pick(["elite", "battle"])
	await _wait(0.5)
	await G.main.shot("03b_battle_elite.png")
	await _auto_battle()
	await _await_screen(["reward", "result"])
	if G.main.current_name == "reward":
		await _wait(0.5)
		await G.main.shot("04b_reward_elite.png")
		G.main.current.test_pick(0)
		await _await_screen(["map"])
	print("[AUTO] after F3: floor=", G.floor_no, " screen=", G.main.current_name, " relics=", G.relic_ids.size())

	# ---------- 第 4 层：坊市 ----------
	await _map_pick(["shop", "rest", "event"])
	if G.main.current_name == "shop":
		await _wait(0.4)
		await G.main.shot("06_shop.png")
		G.main.current.test_buy_all()
		await _wait(0.4)
		await G.main.shot("06b_shop_bought.png")
		G.main.current._leave()
		await _await_screen(["map"])
	print("[AUTO] after F4: floor=", G.floor_no, " screen=", G.main.current_name, " gold=", G.gold)

	# ---------- 第 5 层：战斗 ----------
	_test_boost_hp(150)
	await _map_pick(["battle", "elite"])
	await _auto_battle()
	await _await_screen(["reward", "result"])
	if G.main.current_name == "reward":
		await _wait(0.4)
		G.main.current.test_pick(0)
		await _await_screen(["map"])
	print("[AUTO] after F5: floor=", G.floor_no, " screen=", G.main.current_name)

	# ---------- 第 6 层：奇遇 ----------
	await _map_pick(["event", "battle"])
	if G.main.current_name == "event":
		await _wait(0.4)
		await G.main.shot("05c_event2.png")
		G.main.current.test_choose(1)
		await _wait(0.5)
		G.main.current.test_continue()
		await _await_screen(["map"])
	print("[AUTO] after F6: floor=", G.floor_no, " screen=", G.main.current_name)

	# ---------- 第 7 层：洞府 ----------
	await _map_pick(["rest", "chest", "shop"])
	if G.main.current_name == "rest":
		await _wait(0.4)
		await G.main.shot("07_rest.png")
		G.main.current.test_rest()
		await _wait(0.5)
		await G.main.shot("07b_rest_result.png")
		G.main.current.test_continue()
		await _await_screen(["map"])
	print("[AUTO] after F7: floor=", G.floor_no, " screen=", G.main.current_name, " hp=", G.hp)

	# ---------- 第 8 层：塔主 ----------
	_test_boost_hp(190)
	# 结算面板要能看到兵器（带剩余次数）
	if G.weapon_items.is_empty():
		G.add_weapon("fei_jian_box")
		G.add_weapon("qu_yao_ling")
	await _map_pick(["boss"])
	await _wait(0.5)
	await G.main.shot("09_boss.png")
	await _auto_battle()
	await _await_screen(["result"])
	print("[AUTO] after boss: screen=", G.main.current_name, " won=", G.run_won)
	if G.main.current_name == "result":
		await _wait(0.5)
		await G.main.shot("10_result_win.png")
		G.main.current.test_again()
		await _await_screen(["map"])

	# ---------- 失败结算 ----------
	G.new_run()
	G.floor_no = 2
	G.choose_node("battle")
	G.pending_enemy = "shimo"
	G.hp = 5
	G.main.goto("battle")
	await _wait(0.8)
	await _auto_battle()
	await _await_screen(["result"])
	print("[AUTO] defeat test: screen=", G.main.current_name)
	if G.main.current_name == "result":
		await _wait(0.5)
		await G.main.shot("11_result_lose.png")

	# ---------- 画廊：宝箱 / 牌组弹窗 / tooltip / 洞府淬炼 ----------
	G.new_run()
	G.floor_no = 3
	G.pending_kind = "chest"
	G.main.goto("chest")
	await _wait(0.8)
	await G.main.shot("08_chest.png")
	G.main.current.test_open()
	await _wait(0.5)
	await G.main.shot("08b_chest_opened.png")
	G.main.current.test_continue()
	await _await_screen(["map"])

	# 地图牌组弹窗
	G.main.current.open_deck()
	await _wait(0.5)
	await G.main.shot("12_deck_popup.png")
	if G.main.current.deck_popup != null and G.main.current.deck_popup._cards.size() > 0:
		G.main.current.deck_popup._on_hover(G.main.current.deck_popup._cards[0], true)
		await _wait(0.3)
		await G.main.shot("12b_deck_tooltip.png")
		G.main.current.deck_popup._on_close()
		await _wait(0.3)

	# 牌组弹窗：流派筛选
	G.main.current.open_deck()
	await _wait(0.4)
	if G.main.current.deck_popup != null:
		G.main.current.deck_popup.school_key = "sword"
		G.main.current.deck_popup.page = 0
		G.main.current.deck_popup._rebuild()
		await _wait(0.4)
		await G.main.shot("12c_deck_school.png")
		G.main.current.deck_popup._on_close()
		await _wait(0.3)

	# 洞府淬炼
	G.floor_no = 4
	G.pending_kind = "rest"
	G.main.goto("rest")
	await _wait(0.8)
	G.main.current.test_upgrade()
	await _wait(0.5)
	await G.main.shot("07c_rest_upgrade_popup.png")
	G.main.current.test_upgrade_pick()
	await _wait(0.5)
	await G.main.shot("07d_rest_upgrade_done.png")

	# 奇遇：废弃兵器冢（S3 新增：拔兵器 / 拾碎铜 / 磨兵器）
	G.floor_no = 5
	G.event_queue = ["armory"]
	G.main.goto("event")
	await _wait(0.8)
	await G.main.shot("05d_event_armory.png")
	G.main.current.test_choose(2)
	await _wait(0.5)
	await G.main.shot("05e_event_armory_result.png")
	G.main.current.test_continue()
	await _await_screen(["map"])

	# 洞府：打磨兵器（S3）
	G.floor_no = 5
	G.weapon_items = [{"id": "fei_jian_box", "uses": 1}, {"id": "lei_fu", "uses": 2}]
	G.pending_kind = "rest"
	G.main.goto("rest")
	await _wait(0.7)
	await G.main.shot("07e_rest_weapons.png")
	G.main.current.test_rest()
	await _wait(0.5)
	await G.main.shot("07f_rest_weapons_done.png")

	# ---- S4：精英机制（护甲吸收 + 嘲讽 + 荆棘词缀）----
	G.new_run("xueyi", 3)
	G.floor_no = 4
	G.pending_kind = "elite"
	G.pending_enemy = "shimo"
	G.pending_affix = "thorn"
	G.main.goto("battle")
	await _wait(0.8)
	await G.main.shot("03g_battle_mech.png")
	G.main.current.test_fill_hand(6)
	await _wait(0.3)
	await G.main.shot("03h_battle_mech_turn.png")

	# ---- S4：召唤妖仆（凶面尸）+ 天劫 8 的费用惩罚 ----
	G.asc_max = 10
	G.new_run("xueyi", 8)
	G.floor_no = 4
	G.pending_kind = "elite"
	G.pending_enemy = "kumian"
	G.pending_affix = "rage"
	G.main.goto("battle")
	await _wait(0.8)
	G.main.current.logic.enemy_move_idx = 4
	await G.main.current._on_end_turn()
	await _wait(0.7)
	await G.main.shot("03i_battle_summon.png")

	# ---- S4：第一塔主 霜雪骨魔（五行吸收 + 净化 + 二阶段荆棘）----
	G.new_run("xueyi", 1)
	G.floor_no = 8
	G.pending_kind = "boss"
	G.pending_enemy = "boss_frost"
	G.main.goto("battle")
	await _wait(0.9)
	await G.main.shot("09c_boss_frost.png")

	# ---- S4：第二塔主 赤炼血猿 ----
	G.new_run("xueyi", 5)
	G.floor_no = 8
	G.pending_kind = "boss"
	G.pending_enemy = "boss_blood"
	G.main.goto("battle")
	await _wait(0.9)
	await G.main.shot("09b_boss_blood.png")

	# ---- S4：天劫 7 角色页（限制逐条列出）----
	G.asc_max = 10
	G.main.goto("charselect")
	await _wait(0.6)
	G.main.current._on_asc(7)
	await _wait(0.3)
	await G.main.shot("01g_charselect_asc.png")

	# ---------- 通关后：角色页解锁态 ----------
	G.main.goto("charselect")
	await _wait(0.7)
	await G.main.shot("01f_charselect_unlocked.png")

	# ---------- 第二角色实战（解锁后） ----------
	G.new_run("qingfeng", 2)
	G.floor_no = 3
	G.choose_node("elite")
	G.main.goto("battle")
	await _wait(0.8)
	await G.main.shot("03f_battle_qingfeng.png")

	print("[AUTO] DONE")
	get_tree().quit()


func _test_boost_hp(min_hp: int) -> void:
	if G.max_hp < min_hp:
		G.max_hp = min_hp
	G.hp = G.max_hp
	G.changed.emit()


func _await_screen(names: Array, max_steps: int = 200) -> void:
	var n := 0
	while not names.has(G.main.current_name) and n < max_steps:
		n += 1
		await _wait(0.05)
	if n >= max_steps:
		print("[AUTO] WARN await_screen timeout, want=", names, " got=", G.main.current_name)


func _map_pick(prefer: Array) -> void:
	if G.main.current_name != "map":
		print("[AUTO] WARN expected map, got ", G.main.current_name)
		return
	await _wait(0.3)
	var ok: bool = G.main.current.test_pick(prefer)
	if not ok:
		print("[AUTO] WARN pick ", prefer, " failed, floor=", G.floor_no, " options=", G.node_options())
		G.main.current.pick_node(G.node_options()[0])
	await _wait(SHOT_WAIT)


func _auto_battle() -> void:
	await _wait(0.3)
	var guard := 0
	while guard < 80:
		guard += 1
		if G.main.current_name != "battle":
			break
		var b = G.main.current
		while b.busy and G.main.current_name == "battle":
			await _wait(0.04)
		if G.main.current_name != "battle" or b.logic.over:
			break
		var played := false
		for i in b.logic.hand.size():
			if b.logic.can_play(i) and G.card_def(b.logic.hand[i]["id"])["type"] == "attack":
				b._play_index(i)
				played = true
				break
		if not played:
			for i in b.logic.hand.size():
				if b.logic.can_play(i):
					b._play_index(i)
					played = true
					break
		if not played:
			b._on_end_turn()
		await _wait(0.06)
		while G.main.current_name == "battle" and G.main.current.busy:
			await _wait(0.04)
	await _await_screen(["reward", "result"], 120)


func _wait(sec: float) -> void:
	if OS.has_environment("ZYT_FAST"):
		await get_tree().create_timer(minf(sec, 0.04)).timeout
		return
	await get_tree().create_timer(sec).timeout


func _hover_pos(pos: Vector2) -> void:
	## 模拟鼠标移动到指定位置，触发 Control 悬停态
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.relative = Vector2(1, 1)
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.28).timeout