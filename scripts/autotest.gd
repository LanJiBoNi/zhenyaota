extends Node
## 自动跑测：ZYT_AUTOTEST=1 时接管流程，自动走完一境并逐屏截图
## 环境变量：ZYT_SHOT=<截图输出目录>，ZYT_FAST=1 加速动画
##          ZYT_DEBUG_PROFILE=jian|fa|hun|qi|dan 固定某一路主修

const SHOT_WAIT := 0.45
## 当前岛三节点圆心（与 map.gd 的 ISL_X/ISL_Y/NODE_X0/NODE_GAP 一致）
const NODE1_X := 810.0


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
	# 节点悬停态（第 1 岛第 1 位第一颗圆）
	await _hover_pos(Vector2(NODE1_X, 896))
	await _wait(0.3)
	await G.main.shot("02b_map_hover.png")
	# 键盘光标
	G.main.current._kbd = true
	G.main.current._kbd_idx = 0
	if G.main.current._nodes.size() > 0:
		G.main.current._hover = G.main.current._key(G.main.current._nodes[0])
		G.main.current.queue_redraw()
	await _wait(0.3)
	await G.main.shot("02c_map_keyboard.png")
	G.main.current._kbd = false
	await _hover_pos(Vector2(1880, 20))

	# ---------- 第 1 岛 · 第 1 位：战斗 ----------
	await _map_pick(["battle"])
	await G.main.shot("03_battle.png")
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
	for c in G.main.current.get_children():
		if c is PixelButton:
			c.grab_focus()
			await _wait(0.3)
			await G.main.shot("03j_battle_focus.png")
			c.release_focus()
			break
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
	print("[AUTO] after Isl1-1: island=", G.floor_no, " slot=", G.slot, " screen=", G.main.current_name, " deck=", G.deck.size())

	# ---------- 第 1 岛 · 第 2 位：坊市 ----------
	await _map_pick(["shop", "rest", "battle"])
	if G.main.current_name == "shop":
		await _wait(0.4)
		await G.main.shot("06_shop.png")
		G.main.current.test_buy_all()
		await _wait(0.4)
		await G.main.shot("06b_shop_bought.png")
		G.main.current._leave()
		await _await_screen(["map"])
	print("[AUTO] after Isl1-2: island=", G.floor_no, " slot=", G.slot, " gold=", G.gold)

	# ---------- 第 1 岛 · 第 3 位：层底战（精英） ----------
	_test_boost_hp(130)
	await _map_pick(["elite"])
	await _wait(0.5)
	await G.main.shot("03b_battle_elite.png")
	await _auto_battle()
	await _await_screen(["reward", "result"])
	if G.main.current_name == "reward":
		await _wait(0.5)
		await G.main.shot("04b_reward_elite.png")
		G.main.current.test_pick(0)
		await _await_screen(["map"])
	print("[AUTO] after Isl1-3: island=", G.floor_no, " slot=", G.slot, " relics=", G.relic_ids.size(), " spirit=", G.spirit_total())

	# ---------- 第 2 岛 · 第 1 位：奇遇 ----------
	await _map_pick(["event", "battle", "chest"])
	if G.main.current_name == "event":
		await _wait(0.4)
		await G.main.shot("05_event.png")
		G.main.current.test_choose(0)
		await _wait(0.5)
		await G.main.shot("05b_event_result.png")
		G.main.current.test_continue()
		await _await_screen(["map"])
	print("[AUTO] after Isl2-1: island=", G.floor_no, " slot=", G.slot, " hp=", G.hp)

	# ---------- 第 2 岛 · 第 2 位：打坐 / 合卡 ----------
	await _map_pick(["rest", "shop", "battle"])
	if G.main.current_name == "rest":
		await _wait(0.4)
		await G.main.shot("07_rest.png")
		G.main.current.test_rest()
		await _wait(0.5)
		await G.main.shot("07b_rest_result.png")
		G.main.current.test_continue()
		await _await_screen(["map"])
	print("[AUTO] after Isl2-2: island=", G.floor_no, " slot=", G.slot, " hp=", G.hp)

	# ---------- 第 2 岛 · 第 3 位：层底战 ----------
	_test_boost_hp(150)
	await _map_pick(["elite"])
	await _auto_battle()
	await _await_screen(["reward", "result"])
	if G.main.current_name == "reward":
		await _wait(0.4)
		G.main.current.test_pick(0)
		await _await_screen(["map"])
	print("[AUTO] after Isl2-3: island=", G.floor_no, " slot=", G.slot)

	# ---------- 第 6 岛图形（归墟岛 · 岛主位） ----------
	G.floor_no = 6
	G.slot = 3
	G.slot_picks = ["battle", "rest"]
	G.snapshot_island()
	G.main.goto("map")
	await _wait(0.8)
	await G.main.shot("02d_map_island6.png")

	# ---------- 第 6 岛 · 岛主：走完一境 ----------
	await _map_pick(["boss"])
	await _wait(0.6)
	await G.main.shot("09_boss.png")
	await _auto_battle()
	await _await_screen(["result"])
	print("[AUTO] after boss: screen=", G.main.current_name, " won=", G.run_won)
	if G.main.current_name == "result":
		await _wait(0.6)
		await G.main.shot("10_result_win.png")
		G.main.current.test_again()
		await _await_screen(["map"])

	# ---------- 宝箱（记忆碎片：木灵气唯一来源） ----------
	G.new_run("xueyi", 1)
	G.floor_no = 2
	G.slot = 1
	G.pending_kind = "chest"
	G.main.goto("chest")
	await _wait(0.8)
	await G.main.shot("08_chest.png")
	G.main.current.test_open()
	await _wait(0.5)
	await G.main.shot("08b_chest_opened.png")
	print("[AUTO] chest wood spirit=", G.spirit.get("wood", 0))
	G.main.current.test_continue()
	await _await_screen(["map"])

	# ---------- 死亡 → 回岛起点（快照回溯） ----------
	G.new_run("xueyi", 1)
	G.floor_no = 3
	G.slot = 1
	G.slot_picks = []
	G.snapshot_island()
	G.add_spirit("fire", 3)
	var hp0: int = G.hp
	var deck0: int = G.deck.size()
	var gold0: int = G.gold
	G.choose_node("battle")
	G.pending_enemy = "shimo"
	G.pending_kind = "battle"
	G.hp = 4
	G.main.goto("battle")
	await _wait(0.8)
	await _auto_battle()
	await _await_screen(["result"])
	print("[AUTO] defeat: screen=", G.main.current_name, " lost=", G.run_lost, " hp=", G.hp)
	await _wait(0.6)
	await G.main.shot("11_result_lose.png")
	await G.main.shot("10b_result_recycle.png")
	if G.main.current_name == "result":
		G.main.current.test_again()
		await _await_screen(["map"])
		await _wait(0.6)
		await G.main.shot("02e_map_after_rewind.png")
	print("[AUTO] rewind: island=", G.floor_no, " slot=", G.slot,
		" hp=", G.hp, "/", hp0, " deck=", G.deck.size(), "/", deck0,
		" gold=", G.gold, "/", gold0, " fire=", G.spirit.get("fire", 0),
		" lost=", G.run_lost)

	# ---------- 丹修实战（药力 / 丹毒 / 丹药即焚） ----------
	G.new_run("qingnang", 1)
	G.floor_no = 3
	G.slot = 1
	G.choose_node("battle")
	G.pending_enemy = "funang"
	G.main.goto("battle")
	await _wait(0.8)
	G.main.current.test_fill_hand(9)
	await _wait(0.35)
	await G.main.shot("03f_battle_dan.png")
	# 连打三张丹药：药力 +3 / 丹毒 +1（跳过解毒丹，否则丹毒会被清掉）
	var played_dan := 0
	for pass_i in 4:
		var lg = G.main.current.logic
		var done_one := false
		for i in lg.hand.size():
			var cid: String = str(lg.hand[i]["id"])
			if lg.can_play(i) and str(G.card_def(cid).get("sub", "")) == "potion" and cid != "jie_du_dan":
				G.main.current._play_index(i)
				played_dan += 1
				done_one = true
				break
		if not done_one:
			break
		await _wait(0.3)
	print("[AUTO] dan: played=", played_dan, " power=", G.main.current.logic.power,
		" toxin=", G.main.current.logic.toxin, " hand=", G.main.current.logic.hand.size())
	await G.main.current._on_end_turn()
	await _wait(0.8)
	await G.main.shot("03f2_battle_dan_toxin.png")

	# ---------- 魂修实战（肉 0：肉牌一律打不出） ----------
	G.new_run("zhuyin", 1)
	G.floor_no = 3
	G.slot = 1
	G.choose_node("battle")
	G.pending_enemy = "kuiyan"
	G.main.goto("battle")
	await _wait(0.8)
	G.main.current.test_fill_hand(9)
	await _wait(0.35)
	var lg0 = G.main.current.logic
	lg0.hand.append({"id": "hui_chun_dan", "up": false})
	G.main.current.rebuild_hand()
	await _wait(0.25)
	var rou_total := 0
	var rou_playable := 0
	var lg2 = G.main.current.logic
	for i in lg2.hand.size():
		if lg2.cost_res(lg2.hand[i]) == "rou":
			rou_total += 1
			if lg2.can_play(i):
				rou_playable += 1
	print("[AUTO] hun: stamina_max=", lg2.stamina_max, " rou_cards=", rou_total, " playable=", rou_playable)
	await G.main.shot("03g_battle_hun.png")

	# ---------- 洞府：打磨兵器 ----------
	G.new_run("xueyi", 1)
	G.floor_no = 4
	G.slot = 2
	G.pending_kind = "rest"
	G.weapon_items = [{"id": "fei_jian_box", "uses": 1}, {"id": "lei_fu", "uses": 2}]
	G.main.goto("rest")
	await _wait(0.7)
	await G.main.shot("07e_rest_weapons.png")
	G.main.current.test_rest()
	await _wait(0.5)
	await G.main.shot("07f_rest_weapons_done.png")

	# ---------- 洞府：合卡（选 2~3 张 → 预览 → 确认） ----------
	G.new_run("xueyi", 1)
	G.floor_no = 5
	G.slot = 2
	G.pending_kind = "rest"
	G.main.goto("rest")
	await _wait(0.7)
	var deck_before: int = G.deck.size()
	if G.main.current.has_method("test_merge_open"):
		G.main.current.test_merge_open()
		await _wait(0.5)
		await G.main.shot("07e_merge.png")
		if G.main.current.has_method("test_merge_pick"):
			G.main.current.test_merge_pick([0, 1])
			await _wait(0.45)
			await G.main.shot("07e2_merge_preview.png")
			G.main.current.test_merge_confirm()
			await _wait(0.55)
			await G.main.shot("07e3_merge_done.png")
	print("[AUTO] merge: deck=", deck_before, "->", G.deck.size(), " last=", G.card_display_name(G.deck[G.deck.size() - 1]))

	# ---------- 牌组弹窗：列表 / 悬停 tooltip / 流派筛选（12 枚芯片含丹·魂·体·器·术法·合卡）----------
	G.new_run("qingfeng", 0)
	G.floor_no = 2
	G.main.goto("map")
	await _wait(0.6)
	G.main.current.open_deck()
	await _wait(0.7)
	await G.main.shot("12_deck_popup.png")
	var dp = G.main.current.deck_popup
	if dp != null and dp._cards.size() > 1:
		dp._on_hover(dp._cards[1], true)
		await _wait(0.45)
		await G.main.shot("12b_deck_tooltip.png")
		dp._on_hover(dp._cards[1], false)
	if dp != null:
		# 青锋是体修，按「体术」筛选才看得到牌；顺带验证新芯片真的能过滤
		dp.school_key = "ti"
		dp.page = 0
		dp._rebuild()
		await _wait(0.5)
		await G.main.shot("12c_deck_school.png")
		dp._on_close()
	await _wait(0.3)

	# ---------- 怨念志 ----------
	G.kills["liechi"] = 6
	G.kills["boss_frost"] = 1
	G.main.goto("codex")
	await _wait(0.8)
	await G.main.shot("13_codex.png")

	# ---------- 精英机制（护甲吸收 + 嘲讽 + 荆棘） ----------
	G.new_run("xueyi", 3)
	G.floor_no = 4
	G.slot = 3
	G.pending_kind = "elite"
	G.pending_enemy = "shimo"
	G.pending_affix = "thorn"
	G.main.goto("battle")
	await _wait(0.8)
	await G.main.shot("03g_battle_mech.png")
	G.main.current.test_fill_hand(6)
	await _wait(0.3)
	await G.main.shot("03h_battle_mech_turn.png")

	# ---------- 召唤妖仆 + 天劫 8 ----------
	G.asc_max = 10
	G.new_run("xueyi", 8)
	G.floor_no = 4
	G.slot = 3
	G.pending_kind = "elite"
	G.pending_enemy = "kumian"
	G.pending_affix = "rage"
	G.main.goto("battle")
	await _wait(0.8)
	G.main.current.logic.enemy_move_idx = 4
	await G.main.current._on_end_turn()
	await _wait(0.7)
	await G.main.shot("03i_battle_summon.png")

	# ---------- 两位岛主 ----------
	G.new_run("xueyi", 1)
	G.floor_no = 6
	G.slot = 3
	G.pending_kind = "boss"
	G.pending_enemy = "boss_frost"
	G.main.goto("battle")
	await _wait(0.9)
	await G.main.shot("09c_boss_frost.png")

	G.new_run("xueyi", 5)
	G.floor_no = 6
	G.slot = 3
	G.pending_kind = "boss"
	G.pending_enemy = "boss_blood"
	G.main.goto("battle")
	await _wait(0.9)
	await G.main.shot("09b_boss_blood.png")

	# ---------- 角色页：天劫规则 / 解锁态 ----------
	G.asc_max = 10
	G.main.goto("charselect")
	await _wait(0.6)
	if G.main.current.has_method("_on_asc"):
		G.main.current._on_asc(7)
	await _wait(0.3)
	await G.main.shot("01g_charselect_asc.png")
	G.main.goto("charselect")
	await _wait(0.7)
	await G.main.shot("01f_charselect_unlocked.png")

	# ---------- 体修实战 ----------
	G.new_run("qingfeng", 2)
	G.floor_no = 3
	G.slot = 3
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
		print("[AUTO] WARN pick ", prefer, " failed, island=", G.floor_no, " slot=", G.slot, " options=", G.node_options())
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
	# 战斗打太久（例如护甲吸收 + 反伤僵持）：留诊断日志并强制退出战斗，避免整轮跑测被卡死
	if guard >= 80 and G.main.current_name == "battle":
		var bl = G.main.current.logic
		print("[AUTO] WARN battle stall: guard=", guard, " over=", bl.over,
			" php=", bl.hp, "/", bl.max_hp, " ehp=", bl.enemy_hp, "/", bl.enemy_max_hp,
			" hand=", bl.hand.size(), " draw=", bl.draw_pile.size(), " disc=", bl.discard_pile.size(),
			" energy=", bl.energy, " stamina=", bl.stamina, " turn=", bl.turn)
		bl.over = true
		G.main.goto("map")
		await _wait(0.5)
		return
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
