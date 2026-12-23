class_name BattleLogic
extends RefCounted
## 战斗纯逻辑：不改 UI，只维护数值并把发生的事以事件数组返回给界面播放。
## 事件 {type}: damage / heal / block / status / draw / energy / enemy_move / phase2 /
##          burn / poison / death / victory / defeat / info

var rng := RandomNumberGenerator.new()
var enemy_def: Dictionary = {}
var enemy_id := ""
var enemy_hp := 0
var enemy_max_hp := 0
var enemy_block := 0
var enemy_status: Dictionary = {}
var enemy_move_idx := 0
var enemy_phase := 1
var enemy_name := ""
var enemy_element := "none"
var enemy_rank := "normal"

var hp := 0
var max_hp := 0
var block := 0
var energy := 0
var energy_max := 0
var stamina := 3
var stamina_max := 3
var status: Dictionary = {}
var relics: Array = []

var draw_pile: Array = []
var hand: Array = []
var discard_pile: Array = []
var turn := 1
var over := false
var won := false
var ended := false
var _uid_seq := 1
## 角色被动
var char_passive := ""
var atk_chain := 0            # 本回合已打出的攻击牌数（连击）
var _first_atk := false       # 本回合是否已用掉首次攻击
var _pas_bonus := 0           # 待附加到下一次伤害的被动加成
var _pas_break := 0
var _warned_full := false
const HAND_MAX := 10


func setup(deck: Array, p_hp: int, p_max_hp: int, p_energy_max: int, p_relics: Array, e_id: String, seed_val: int = -1) -> void:
	rng.seed = seed_val if seed_val >= 0 else randi()
	enemy_def = G.enemies[e_id]
	enemy_id = e_id
	enemy_name = enemy_def["name"]
	enemy_element = enemy_def["element"]
	enemy_rank = enemy_def["rank"]
	enemy_max_hp = rng.randi_range(int(enemy_def["hp"][0]), int(enemy_def["hp"][1]))
	if enemy_rank == "boss":
		enemy_max_hp = int(enemy_def["hp"][0])
	enemy_max_hp = int(round(float(enemy_max_hp) * G.asc_hp_mult()))
	char_passive = G.char_passive
	atk_chain = 0
	_first_atk = false
	_pas_bonus = 0
	_pas_break = 0
	enemy_hp = enemy_max_hp
	enemy_block = 0
	enemy_status = {"burn": 0, "poison": 0, "break": 0, "weak": 0, "strength": 0}
	enemy_move_idx = 0
	enemy_phase = 1
	hp = p_hp
	max_hp = p_max_hp
	block = 0
	base_setup_energy(p_energy_max)
	status = {"burn": 0, "poison": 0, "break": 0, "weak": 0, "strength": 0}
	relics = p_relics.duplicate()
	draw_pile = []
	for c in deck:
		draw_pile.append({"id": c["id"], "up": c.get("up", false), "uid": _uid_seq})
		_uid_seq += 1
	_shuffle(draw_pile)
	hand = []
	discard_pile = []
	turn = 1
	over = false
	won = false
	ended = false

var _energy_base := 3
func base_setup_energy(v: int) -> void:
	energy_max = v
	_energy_base = v

func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t

func _relic_sum(hook: String) -> int:
	var t := 0
	for id in relics:
		var r: Dictionary = G.relics[id]
		if r["hook"] == hook:
			t += int(r["value"])
	return t

func _has_relic(hook: String) -> bool:
	for id in relics:
		if G.relics[id]["hook"] == hook:
			return true
	return false


## 战斗开始：初始护盾、起手 5 张、进入第 1 回合
func begin() -> Array:
	var ev: Array = []
	var sb := _relic_sum("start_block")
	if sb > 0:
		block += sb
		ev.append({"type": "block", "target": "player", "amount": sb})
	energy = energy_max
	stamina = stamina_max
	ev.append({"type": "energy", "amount": energy})
	ev.append({"type": "stamina", "amount": stamina})
	for i in 5:
		_draw_one(ev)
	ev.append({"type": "info", "text": "战斗开始"})
	return ev


## 敌方下一步意图（供界面显示）
func intent() -> Dictionary:
	var moves: Array = enemy_def["moves"]
	var mv: Dictionary = moves[enemy_move_idx % moves.size()]
	var out := mv.duplicate()
	var extra := 0
	if enemy_phase == 2 and enemy_def.has("phase2"):
		extra = int(enemy_def["phase2"]["strength"])
	out["dmg_base"] = int(mv.get("dmg", 0))
	out["dmg"] = player_damage_from_enemy(int(mv.get("dmg", 0)))
	out["hits"] = int(mv.get("hits", 1))
	# 意图类别
	var kinds := []
	if int(mv.get("dmg", 0)) > 0:
		kinds.append("attack")
	if int(mv.get("block", 0)) > 0:
		kinds.append("defend")
	if mv.has("status") and mv["kind"] in ["buff", "debuff", "defend_debuff", "defend"]:
		if mv["kind"] == "buff":
			kinds.append("buff")
		else:
			kinds.append("debuff")
	return {"kind": kinds, "move": out, "name": mv["name"]}

func calc_enemy_damage(base: int, st: Dictionary) -> int:
	if base <= 0:
		return 0
	var d := float(base + int(st.get("strength", 0)))
	if int(st.get("weak", 0)) > 0:
		d *= 0.75
	return int(floor(d))

func player_damage_from_enemy(base: int) -> int:
	var d := float(calc_enemy_damage(base, enemy_status)) * G.asc_atk_mult()
	if int(status.get("break", 0)) > 0:
		d *= 1.5
	return int(floor(d))

func calc_player_damage(base: int, elem: String, st_enemy: Dictionary) -> Dictionary:
	## 返回 {dmg, crit(克制), broken}
	var v := float(base + int(status.get("strength", 0)) + _relic_sum("attack_flat"))
	v += float(_pas_bonus)
	_pas_bonus = 0
	if int(status.get("weak", 0)) > 0:
		v *= 0.75
	var crit: bool = elem != "none" and str(G.ELEMENT_BEATS.get(elem, "")) == enemy_element
	if crit:
		v *= 1.5
	if int(enemy_status.get("break", 0)) > 0:
		v *= 1.5
	return {"dmg": int(floor(v)), "crit": crit, "broken": int(enemy_status.get("break", 0)) > 0}


# ---- 出牌 ----
func can_play(idx: int) -> bool:
	if over or ended or idx < 0 or idx >= hand.size():
		return false
	return int(hand[idx]["cost"]) <= energy and stamina > 0

func card_cost_now(card: Dictionary) -> int:
	return int(G.card_def(card["id"])["cost"])

func play_card(idx: int) -> Array:
	var ev: Array = []
	if not can_play(idx):
		return ev
	var card: Dictionary = hand[idx]
	var cdef: Dictionary = G.card_def(card["id"])
	var cost := int(cdef["cost"])
	energy -= cost
	stamina -= 1
	ev.append({"type": "energy", "amount": -cost})
	ev.append({"type": "stamina", "amount": -1})
	hand.remove_at(idx)
	ev.append({"type": "card_played", "card": card, "idx": idx, "name": G.card_display_name(card), "element": cdef["element"]})
	# ---- 被动：连击 / 破甲 ----
	_pas_bonus = 0
	_pas_break = 0
	if cdef["type"] == "attack":
		if char_passive == "lian_ji" and atk_chain > 0:
			_pas_bonus = mini(atk_chain * 2, 6)
			ev.append({"type": "info", "text": "剑意 %d 连" % (atk_chain + 1)})
		elif char_passive == "li_po" and not _first_atk:
			_pas_bonus = 3
			_pas_break = 1
			_first_atk = true
	for e in G.card_effects(card):
		_apply_effect(e, cdef["element"], ev)
		if over:
			break
	if cdef["type"] == "attack":
		atk_chain += 1
	else:
		atk_chain = 0
	_pas_bonus = 0
	_pas_break = 0
	discard_pile.append(card)
	if int(enemy_hp) > 0:
		_check_phase2(ev)
	_check_end(ev)
	return ev

func _apply_effect(e: Dictionary, elem: String, ev: Array) -> void:
	match e["kind"]:
		"damage":
			var hits := int(e.get("hits", 1))
			for i in hits:
				var r := calc_player_damage(int(e["value"]), elem, enemy_status)
				var dealt := _deal_to_enemy(r["dmg"], ev, r["crit"], r["broken"])
				ev.append({"type": "hit", "target": "enemy", "amount": dealt["hp"], "blocked": dealt["blocked"], "crit": r["crit"], "broken": r["broken"]})
				if _pas_break > 0:
					_add_status(enemy_status, "break", _pas_break, ev, "enemy")
					_pas_break = 0
				if _has_relic("attack_burn"):
					_add_status(enemy_status, "burn", _relic_sum("attack_burn"), ev, "enemy")
				if enemy_hp <= 0:
					over = true
					won = true
					ev.append({"type": "death", "target": "enemy"})
					return
		"block":
			block += int(e["value"])
			ev.append({"type": "block", "target": "player", "amount": int(e["value"])})
		"heal":
			var before := hp
			hp = mini(max_hp, hp + int(e["value"]))
			ev.append({"type": "heal", "target": "player", "amount": hp - before})
		"draw":
			for i in int(e["value"]):
				_draw_one(ev)
		"energy":
			energy += int(e["value"])
			ev.append({"type": "energy", "amount": int(e["value"])})
		"apply_enemy":
			_add_status(enemy_status, e["status"], int(e["value"]), ev, "enemy")
		"apply_self":
			_add_status(status, e["status"], int(e["value"]), ev, "player")

# ---- 武器 ----
func can_use_weapon(idx: int) -> bool:
	if over or ended:
		return false
	if idx < 0 or idx >= G.weapon_items.size():
		return false
	return int(G.weapon_items[idx]["uses"]) > 0


func use_weapon(idx: int) -> Array:
	var ev: Array = []
	if not can_use_weapon(idx):
		return ev
	var item: Dictionary = G.weapon_items[idx]
	var wd: Dictionary = G.weapon_def(str(item["id"]))
	if wd.is_empty():
		return ev
	item["uses"] = int(item["uses"]) - 1
	var elem: String = str(wd.get("element", "none"))
	ev.append({"type": "weapon_use", "name": wd["name"], "icon": wd["icon"], "idx": idx, "uses": int(item["uses"])})
	var dmg := int(wd.get("damage", 0))
	var hits := int(wd.get("hits", 0))
	for i in hits:
		if enemy_hp <= 0:
			break
		var r := calc_player_damage(dmg, elem, enemy_status)
		var dealt := _deal_to_enemy(r["dmg"], ev, r["crit"], r["broken"])
		ev.append({"type": "hit", "target": "enemy", "amount": dealt["hp"], "blocked": dealt["blocked"], "crit": r["crit"], "broken": r["broken"]})
	if enemy_hp <= 0:
		over = true
		won = true
		ev.append({"type": "death", "target": "enemy"})
	else:
		for e in wd.get("effects", []):
			_apply_effect(e, elem, ev)
			if over:
				break
		if not over:
			_check_phase2(ev)
	_check_end(ev)
	return ev


func _add_status(st: Dictionary, key: String, val: int, ev: Array, target: String) -> void:
	if val == 0:
		return
	st[key] = int(st.get(key, 0)) + val
	ev.append({"type": "status", "target": target, "status": key, "value": val})

func _deal_to_enemy(raw: int, ev: Array, crit: bool, broken: bool) -> Dictionary:
	var dmg := raw
	var blocked := 0
	if enemy_block > 0:
		blocked = mini(enemy_block, dmg)
		enemy_block -= blocked
		dmg -= blocked
	enemy_hp = maxi(0, enemy_hp - dmg)
	return {"hp": dmg, "blocked": blocked}

func _draw_one(ev: Array) -> void:
	if hand.size() >= HAND_MAX:
		if not _warned_full:
			_warned_full = true
			ev.append({"type": "hand_full", "amount": hand.size()})
		return
	if draw_pile.is_empty():
		if discard_pile.is_empty():
			return
		draw_pile = discard_pile.duplicate()
		discard_pile = []
		_shuffle(draw_pile)
	var c: Dictionary = draw_pile.pop_back()
	c["cost"] = G.card_def(c["id"])["cost"]
	hand.append(c)
	ev.append({"type": "draw", "card": c})


# ---- 回合切换 ----
## 玩家点结束回合：弃手牌 → 结算双方持续伤害 → 敌方行动 → 开始新回合
func end_turn() -> Array:
	var ev: Array = []
	if over or ended:
		return ev
	ended = true
	# 弃手牌
	while not hand.is_empty():
		discard_pile.append(hand.pop_back())
	# 玩家持续伤害
	_tick_dot(status, "player", ev)
	_tick_dot(enemy_status, "enemy", ev)
	if hp <= 0:
		over = true
		won = false
		ev.append({"type": "death", "target": "player"})
		return ev
	if enemy_hp <= 0:
		over = true
		won = true
		ev.append({"type": "death", "target": "enemy"})
		return ev
	# 玩家负面状态衰减（在玩家回合末）
	_decay(status, "break", ev, "player")
	_decay(status, "weak", ev, "player")
	# ---- 敌方回合 ----
	enemy_block = 0
	var mv: Dictionary = enemy_def["moves"][enemy_move_idx % enemy_def["moves"].size()]
	ev.append({"type": "enemy_move", "name": mv["name"], "kind": mv["kind"]})
	_enemy_act(mv, ev)
	enemy_move_idx += 1
	if hp <= 0:
		over = true
		won = false
		ev.append({"type": "death", "target": "player"})
		return ev
	_check_phase2(ev)
	_decay(enemy_status, "break", ev, "enemy")
	_decay(enemy_status, "weak", ev, "enemy")
	# ---- 新回合 ----
	start_player_turn(ev)
	return ev

func start_player_turn(ev: Array) -> void:
	turn += 1
	block = 0
	energy = energy_max
	stamina = stamina_max
	atk_chain = 0
	_first_atk = false
	_warned_full = false
	ev.append({"type": "new_turn", "turn": turn})
	ev.append({"type": "stamina", "amount": stamina})
	ev.append({"type": "energy", "amount": energy})
	for i in 5:
		_draw_one(ev)
	ended = false

func _tick_dot(st: Dictionary, target: String, ev: Array) -> void:
	for key in ["burn", "poison"]:
		var v := int(st.get(key, 0))
		if v > 0:
			if target == "player":
				hp = maxi(0, hp - v)
				ev.append({"type": "dot", "target": "player", "status": key, "amount": v})
			else:
				enemy_hp = maxi(0, enemy_hp - v)
				ev.append({"type": "dot", "target": "enemy", "status": key, "amount": v})
			st[key] = maxi(0, v - 1)

func _decay(st: Dictionary, key: String, ev: Array, target: String) -> void:
	if int(st.get(key, 0)) > 0:
		st[key] = int(st[key]) - 1
		ev.append({"type": "status_decay", "target": target, "status": key, "value": int(st[key])})

func _enemy_act(mv: Dictionary, ev: Array) -> void:
	var hits := int(mv.get("hits", 1))
	var base_dmg := int(mv.get("dmg", 0))
	if base_dmg > 0:
		for i in hits:
			var d := player_damage_from_enemy(base_dmg)
			var blocked := 0
			if block > 0:
				blocked = mini(block, d)
				block -= blocked
				d -= blocked
			hp = maxi(0, hp - d)
			ev.append({"type": "hit", "target": "player", "amount": d, "blocked": blocked, "crit": false, "broken": false})
			if hp <= 0:
				return
	var blk := int(mv.get("block", 0))
	if blk > 0:
		enemy_block += blk
		ev.append({"type": "block", "target": "enemy", "amount": blk})
	if mv.has("status"):
		var val := int(mv.get("value", 0))
		if mv["kind"] == "buff" or mv["status"] == "strength":
			_add_status(enemy_status, mv["status"], val, ev, "enemy")
		else:
			_add_status(status, mv["status"], val, ev, "player")

func _check_phase2(ev: Array) -> void:
	if enemy_phase == 1 and enemy_def.has("phase2") and enemy_hp > 0 and float(enemy_hp) / float(enemy_max_hp) <= float(enemy_def["phase2"]["at"]):
		enemy_phase = 2
		var s := int(enemy_def["phase2"]["strength"])
		enemy_status["strength"] = int(enemy_status.get("strength", 0)) + s
		ev.append({"type": "phase2", "text": enemy_def["phase2"]["text"], "amount": s})

func _check_end(ev: Array) -> void:
	if over:
		return
	if enemy_hp <= 0:
		over = true
		won = true
		ev.append({"type": "death", "target": "enemy"})
	elif hp <= 0:
		over = true
		won = false
		ev.append({"type": "death", "target": "player"})