extends Node
## 全局单局状态 + 数据读取 + 存档（autoload: G）

signal changed

const ELEMENT_NAMES := {"metal": "金", "wood": "木", "water": "水", "fire": "火", "earth": "土", "none": "无"}
const ELEMENT_COLORS := {
	"metal": Color("e8c56a"), "wood": Color("86c96e"), "water": Color("6fb7e8"),
	"fire": Color("ef7a4a"), "earth": Color("c99a62"), "none": Color("c8bca8"),
}
const ELEMENT_BEATS := {"metal": "wood", "wood": "earth", "earth": "water", "water": "fire", "fire": "metal"}
const TYPE_NAMES := {"attack": "攻", "skill": "防", "cultivate": "修"}
const RARITY_COLORS := {
	"basic": Color("9a8f80"), "common": Color("c8bca8"),
	"uncommon": Color("6fb7e8"), "rare": Color("e8c56a"),
}
const STATUS_NAMES := {"burn": "灼烧", "break": "破甲", "weak": "虚弱", "poison": "中毒", "strength": "力量", "thorns": "荆棘", "elem_boost": "五行增幅", "taunt": "嘲讽", "stealth": "隐匿"}
const STATUS_COLORS := {
	"burn": Color("ef7a4a"), "break": Color("e8c56a"), "weak": Color("8a94b8"),
	"poison": Color("86c96e"), "strength": Color("ef5a5a"), "thorns": Color("cc6a52"), "elem_boost": Color("c8a04a"),
}

## 八层塔：每层给出可选的节点
const FLOORS := [
	{"floor": 1, "name": "山门", "nodes": ["battle", "battle"]},
	{"floor": 2, "name": "石阶", "nodes": ["battle", "event"]},
	{"floor": 3, "name": "回廊", "nodes": ["battle", "elite"]},
	{"floor": 4, "name": "偏殿", "nodes": ["event", "shop", "rest"]},
	{"floor": 5, "name": "中庭", "nodes": ["battle", "elite"]},
	{"floor": 6, "name": "暗廊", "nodes": ["battle", "event"]},
	{"floor": 7, "name": "塔顶前厅", "nodes": ["rest", "shop", "chest"]},
	{"floor": 8, "name": "塔主殿", "nodes": ["boss"]},
]
const NODE_NAMES := {
	"battle": "战斗", "elite": "精英", "event": "奇遇", "shop": "坊市",
	"rest": "洞府", "chest": "宝箱", "boss": "塔主",
}
const NODE_ICONS := {
	"battle": "ic_n_battle", "elite": "ic_n_elite", "event": "ic_n_event", "shop": "ic_n_shop",
	"rest": "ic_n_rest", "chest": "ic_n_chest", "boss": "ic_n_boss",
}
const NODE_DESC := {
	"battle": "与塔中妖物交手", "elite": "强敌镇守，奖励更丰", "event": "前路未卜，或有奇遇",
	"shop": "以灵石换取补给", "rest": "调息疗伤或淬炼卡牌", "chest": "开启前人遗留的宝箱",
	"boss": "击败塔主，镇妖塔重归清静",
}
const SAVE_PATH := "user://save.json"
const PROG_PATH := "user://progress.json"
## 天劫：每一阶的妖物强度系数（气血 / 攻击），第 1 阶为基准
const ASC_HP_STEP := 0.12
const ASC_ATK_STEP := 0.07
const ASC_MAX := 10

var cards: Dictionary = {}
var starter_deck: Array = []
var enemies: Dictionary = {}
var encounters: Dictionary = {}
var affixes: Array = []
var relics: Dictionary = {}
var events: Array = []
var relic_order: Array = []
var weapons: Dictionary = {}
var weapon_order: Array = []
var chars: Dictionary = {}
var char_order: Array = []

# ---- 跨局进度（解锁 / 天劫层数） ----
var unlocked_chars: Array = ["xueyi"]
var asc_max := 1
var clears := 0
var best_floor := 1

# ---- 单局状态 ----
var char_id := "xueyi"
var asc := 1
var hero_name := "雪衣"
var hero_title := "剑修"
var hero_style := "剑气 · 连击"
var hero_sprite := "chars/hero_nv.png"
var char_passive := "lian_ji"
var char_passive_name := "剑意连绵"
var char_passive_desc := ""
var hp := 68
var max_hp := 68
var base_energy := 3
var gold := 40
var deck: Array = []          # [{id, up}]
var relic_ids: Array = []     # [relic id]
var weapon_items: Array = []  # [{id, uses}]  最多 3 把
var floor_no := 1             # 1..8
var path_kinds: Array = []    # 已通过的节点类型
var pending_kind := ""        # 当前正在结算的节点
var pending_enemy := ""       # 当前战斗敌人 id
var pending_affix := ""       # 精英词缀 id
var event_queue: Array = []
var shop_state: Dictionary = {}
var run_won := false
var run_over := false
var last_unlock := ""         # 本局结束刚解锁的角色 id
var rng := RandomNumberGenerator.new()

var main: Node = null         # 由 main.gd 注册，用于切屏


func _ready() -> void:
	var f := FileAccess.open("res://data/cards.json", FileAccess.READ)
	var cd: Dictionary = JSON.parse_string(f.get_as_text())
	starter_deck = cd.get("starter_deck", [])
	for c in cd["cards"]:
		cards[c["id"]] = c
	f = FileAccess.open("res://data/enemies.json", FileAccess.READ)
	var ed: Dictionary = JSON.parse_string(f.get_as_text())
	for e in ed["enemies"]:
		enemies[e["id"]] = e
	encounters = ed["encounters"]
	affixes = ed.get("affixes", [])
	f = FileAccess.open("res://data/relics.json", FileAccess.READ)
	var rd: Dictionary = JSON.parse_string(f.get_as_text())
	for r in rd["relics"]:
		relics[r["id"]] = r
		relic_order.append(r["id"])
	f = FileAccess.open("res://data/events.json", FileAccess.READ)
	events = JSON.parse_string(f.get_as_text())["events"]
	f = FileAccess.open("res://data/chars.json", FileAccess.READ)
	var chd: Dictionary = JSON.parse_string(f.get_as_text())
	for c in chd["chars"]:
		chars[c["id"]] = c
		char_order.append(c["id"])
	f = FileAccess.open("res://data/weapons.json", FileAccess.READ)
	var wd: Dictionary = JSON.parse_string(f.get_as_text())
	for w in wd["weapons"]:
		weapons[w["id"]] = w
		weapon_order.append(w["id"])
	load_progress()
	apply_char(char_id)
	rng.randomize()


# ---- 角色 ----
func char_def(id: String) -> Dictionary:
	return chars.get(id, chars[char_order[0]])


func apply_char(id: String) -> void:
	if not chars.has(id):
		id = char_order[0]
	char_id = id
	var c: Dictionary = chars[id]
	hero_name = c["name"]
	hero_title = c["title"]
	hero_style = c["style"]
	hero_sprite = c["sprite"]
	char_passive = c["passive"]["id"]
	char_passive_name = c["passive"]["name"]
	char_passive_desc = c["passive"]["desc"]


func char_unlocked(id: String) -> bool:
	var c: Dictionary = chars[id]
	return int(c["unlock"]) == 0 or unlocked_chars.has(id)


func asc_hp_mult() -> float:
	return 1.0 + ASC_HP_STEP * float(maxi(0, asc - 1))


func asc_atk_mult() -> float:
	return 1.0 + ASC_ATK_STEP * float(maxi(0, asc - 1))


## 天劫特殊限制：每回合抽牌 -1（第 4 层起）
func asc_hand_penalty() -> int:
	return 1 if asc >= 4 else 0


## 天劫特殊限制：出牌耗灵 +1（第 7 层起）
func asc_cost_penalty() -> int:
	return 1 if asc >= 7 else 0


## 当前天劫生效的规则文案（供角色页 / 战斗 HUD 提示）
func asc_rules() -> Array:
	var out: Array = []
	out.append("妖物气血 +%d%% · 攻击 +%d%%" % [int(round((asc_hp_mult() - 1.0) * 100)), int(round((asc_atk_mult() - 1.0) * 100))])
	if asc_hand_penalty() > 0:
		out.append("每回合少抽 1 张牌")
	if asc_cost_penalty() > 0:
		out.append("出牌耗灵 +1")
	if asc >= 9:
		out.append("妖物开局带 8 点护盾")
	return out


## 流派
const SCHOOL_NAMES := {"sword": "剑气", "guard": "护盾", "dot": "毒灼", "wu": "五行", "draw": "抽牌"}
const SCHOOL_ORDER := ["sword", "guard", "dot", "wu", "draw"]


func card_school(id: String) -> String:
	return str(cards[id].get("school", "wu"))


const MECH_NAMES := {
	"thorns": "荆棘", "armor_absorb": "护甲吸收", "cleanse": "净化", "summon": "召唤",
	"enrage": "狂暴", "elem_absorb": "五行吸收", "elem_resist": "五行抗性",
	"taunt": "嘲讽", "stealth": "隐匿",
}


func mech_name(id: String) -> String:
	return str(MECH_NAMES.get(id, ""))


func affix_name(id: String) -> String:
	for a in affixes:
		if str(a["id"]) == id:
			return str(a["name"])
	return ""


## 按当前牌组流派权重出牌：主流派占 2/3，其余随机补
func random_card_choices(count: int = 3) -> Array:
	var out: Array = []
	var guard := 0
	# 牌组流派统计
	var tally := {"sword": 0, "guard": 0, "dot": 0, "wu": 0, "draw": 0}
	for c in deck:
		var s := card_school(str(c["id"]))
		tally[s] = int(tally.get(s, 0)) + 1
	var top: Array = []
	var best := -1
	for s in SCHOOL_ORDER:
		var v := int(tally[s])
		if v > best:
			best = v
	if best > 0:
		for s in SCHOOL_ORDER:
			if int(tally[s]) == best:
				top.append(s)
	while out.size() < count and guard < 200:
		guard += 1
		var rar := ["common", "uncommon"]
		if floor_no >= 4:
			rar.append("common")
		if floor_no >= 5 or pending_kind == "elite":
			rar.append("rare")
		var id := random_card_id(rar, top if (not top.is_empty() and guard % 3 != 0) else [])
		if id != "" and not out.has(id):
			out.append(id)
	while out.size() < count and guard < 400:
		guard += 1
		var id2 := random_card_id(["common", "uncommon", "rare"])
		if id2 != "" and not out.has(id2):
			out.append(id2)
	return out


# ---- 进度 ----
func load_progress() -> void:
	unlocked_chars = ["xueyi"]
	asc_max = 1
	clears = 0
	best_floor = 1
	if not FileAccess.file_exists(PROG_PATH):
		return
	var f := FileAccess.open(PROG_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	unlocked_chars = []
	for id in d.get("unlocked", ["xueyi"]):
		if chars.has(id):
			unlocked_chars.append(id)
	if unlocked_chars.is_empty():
		unlocked_chars = ["xueyi"]
	asc_max = clampi(int(d.get("asc_max", 1)), 1, ASC_MAX)
	clears = int(d.get("clears", 0))
	best_floor = int(d.get("best_floor", 1))


func save_progress() -> void:
	var d := {
		"unlocked": unlocked_chars, "asc_max": asc_max,
		"clears": clears, "best_floor": best_floor,
	}
	var f := FileAccess.open(PROG_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


## 自动跑测用：清空解锁进度
func reset_progress() -> void:
	unlocked_chars = ["xueyi"]
	asc_max = 1
	clears = 0
	best_floor = 1
	save_progress()


# ---- 新的一局 ----
func new_run(cid: String = "", asc_val: int = -1) -> void:
	apply_char(cid if cid != "" else char_id)
	asc = clampi(asc_val if asc_val > 0 else 1, 1, ASC_MAX)
	var c: Dictionary = chars[char_id]
	max_hp = int(c["hp"])
	hp = max_hp
	base_energy = 3
	gold = 40
	deck = []
	for id in c["deck"]:
		deck.append({"id": id, "up": false})
	relic_ids = []
	weapon_items = []
	floor_no = 1
	path_kinds = []
	pending_kind = ""
	pending_enemy = ""
	run_won = false
	run_over = false
	last_unlock = ""
	if OS.has_environment("ZYT_DEBUG_LOADOUT"):
		debug_loadout()
	rng.randomize()
	save_run()
	changed.emit()


func floor_def(n: int = -1) -> Dictionary:
	if n < 0:
		n = floor_no
	return FLOORS[clampi(n - 1, 0, FLOORS.size() - 1)]

func node_options() -> Array:
	return floor_def()["nodes"]

func choose_node(kind: String) -> void:
	pending_kind = kind
	if kind == "battle" or kind == "elite" or kind == "boss":
		pending_enemy = _pick_enemy(kind)
		pending_affix = ""
		if kind == "elite":
			var pool: Array = affixes
			pending_affix = str(pool[rng.randi() % pool.size()]["id"])


func _pick_enemy(kind: String) -> String:
	if kind == "boss":
		var bp = encounters["boss"]
		if bp is Array:
			return bp[rng.randi() % bp.size()]
		return bp
	if kind == "elite":
		var pool: Array = encounters["elite"]
		return pool[rng.randi() % pool.size()]
	var key := "early" if floor_no <= 2 else "mid"
	var pool2: Array = encounters[key]
	return pool2[rng.randi() % pool2.size()]


## 节点结算完成：推进楼层
func finish_node() -> void:
	if pending_kind != "":
		path_kinds.append(pending_kind)
	pending_kind = ""
	pending_enemy = ""
	if floor_no >= 8:
		run_won = true
		run_over = true
		best_floor = 8
		register_clear()
		clear_save()
		changed.emit()
		return
	best_floor = maxi(best_floor, floor_no)
	floor_no += 1
	save_run()
	save_progress()
	changed.emit()


## 通关：累计通关数 + 解锁第二角色 + 解锁更高天劫
func register_clear() -> void:
	clears += 1
	if not unlocked_chars.has("qingfeng"):
		unlocked_chars.append("qingfeng")
		last_unlock = "qingfeng"
	if asc >= asc_max and asc_max < ASC_MAX:
		asc_max += 1
	save_progress()


func register_defeat() -> void:
	best_floor = maxi(best_floor, floor_no)
	save_progress()


# ---- 牌组与法宝 ----
func card_def(id: String) -> Dictionary:
	return cards.get(id, {})

func make_card(id: String, up: bool = false) -> Dictionary:
	return {"id": id, "up": up, "uid": rng.randi()}

func add_card(id: String, up: bool = false) -> void:
	deck.append({"id": id, "up": up})
	changed.emit()

func remove_card_at(idx: int) -> void:
	if idx >= 0 and idx < deck.size():
		deck.remove_at(idx)
		changed.emit()

func upgrade_card_at(idx: int) -> bool:
	if idx >= 0 and idx < deck.size() and not deck[idx]["up"]:
		deck[idx]["up"] = true
		changed.emit()
		return true
	return false

func upgradable_indices() -> Array:
	var out: Array = []
	for i in deck.size():
		if not deck[i]["up"]:
			out.append(i)
	return out

func random_upgrade() -> bool:
	var idxs := upgradable_indices()
	if idxs.is_empty():
		return false
	return upgrade_card_at(idxs[rng.randi() % idxs.size()])

func add_relic(id: String) -> void:
	if id == "" or relic_ids.has(id):
		return
	relic_ids.append(id)
	var r: Dictionary = relics[id]
	if r["hook"] == "max_hp":
		max_hp += int(r["value"])
		hp = mini(max_hp, hp + int(r["value"]))
	if r["hook"] == "energy":
		base_energy += int(r["value"])
	changed.emit()

func has_relic(id: String) -> bool:
	return relic_ids.has(id)

func relic_sum(hook: String) -> int:
	var t := 0
	for id in relic_ids:
		var r: Dictionary = relics[id]
		if r["hook"] == hook:
			t += int(r["value"])
	return t

func reload_relic_effects() -> void:
	# 读档后重新结算静态法宝（聚灵珠/聚宝盆等）
	base_energy = 3 + relic_sum("energy")

# ---- 武器 ----
func weapon_def(id: String) -> Dictionary:
	return weapons.get(id, {})


func add_weapon(id: String, uses: int = -1) -> bool:
	if id == "" or not weapons.has(id):
		return false
	if weapon_items.size() >= 3:
		return false
	var u: int = uses if uses > 0 else int(weapons[id]["uses"])
	weapon_items.append({"id": id, "uses": u})
	changed.emit()
	return true


func has_weapon(id: String) -> bool:
	for w in weapon_items:
		if w["id"] == id:
			return true
	return false


func random_weapon(exclude: Array = []) -> String:
	var pool: Array = []
	for id in weapon_order:
		if not has_weapon(id) and not exclude.has(id):
			pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]


func refill_weapons() -> void:
	## 洞府打磨 / 事件补给：每把武器补满次数
	for w in weapon_items:
		w["uses"] = int(weapon_def(w["id"])["uses"])
	changed.emit()


func debug_loadout() -> void:
	## 自动跑测钩子：塞满 6 件法宝 + 3 把武器
	relic_ids = []
	weapon_items = []
	for i in mini(6, relic_order.size()):
		add_relic(relic_order[i])
	var wids: Array = ["fei_jian_box", "lei_fu", "du_ding"]
	for wid in wids:
		if weapon_items.size() < 3:
			add_weapon(wid)
	changed.emit()


func random_relic(exclude: Array = []) -> String:
	var pool: Array = []
	for id in relic_order:
		if not relic_ids.has(id) and not exclude.has(id):
			pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]

func random_card_id(rarity_filter: Array = [], school_filter: Array = []) -> String:
	var pool: Array = []
	for id in cards:
		var c: Dictionary = cards[id]
		if c["rarity"] == "basic":
			continue
		if not rarity_filter.is_empty() and not rarity_filter.has(c["rarity"]):
			continue
		if not school_filter.is_empty() and not school_filter.has(str(c.get("school", "wu"))):
			continue
		pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]

func next_event() -> Dictionary:
	if event_queue.is_empty():
		event_queue = []
		for e in events:
			event_queue.append(e["id"])
		for i in range(event_queue.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t = event_queue[i]
			event_queue[i] = event_queue[j]
			event_queue[j] = t
	var eid: String = event_queue.pop_back()
	for e in events:
		if e["id"] == eid:
			return e
	return events[0]


# ---- 数值结算 ----
func card_effects(entry: Dictionary) -> Array:
	var c: Dictionary = card_def(entry["id"])
	var ups: Dictionary = c.get("up", {})
	var out: Array = []
	for ef in c["effects"]:
		var e: Dictionary = ef.duplicate()
		var key := ""
		match e["kind"]:
			"damage": key = "damage"
			"block": key = "block"
			"heal": key = "heal"
			"draw": key = "draw"
			"energy": key = "energy"
			"apply_enemy", "apply_self": key = e["status"]
		if entry.get("up", false) and ups.has(key):
			e["value"] = int(e["value"]) + int(ups[key])
		out.append(e)
	return out

func card_desc(entry: Dictionary) -> String:
	var parts: Array = []
	for e in card_effects(entry):
		match e["kind"]:
			"damage":
				var hits := int(e.get("hits", 1))
				if hits > 1:
					parts.append("造成 %d 点伤害 %d 次" % [int(e["value"]), hits])
				else:
					parts.append("造成 %d 点伤害" % int(e["value"]))
			"block":
				parts.append("获得 %d 点护盾" % int(e["value"]))
			"heal":
				parts.append("回复 %d 点气血" % int(e["value"]))
			"draw":
				parts.append("抽 %d 张牌" % int(e["value"]))
			"energy":
				parts.append("获得 %d 点灵力" % int(e["value"]))
			"apply_enemy":
				parts.append("施加 %d 层%s" % [int(e["value"]), STATUS_NAMES[e["status"]]])
			"apply_self":
				parts.append("获得 %d 层%s" % [int(e["value"]), STATUS_NAMES[e["status"]]])
			"discard":
				parts.append("随机弃 %d 张牌" % int(e["value"]))
			"energy_max":
				parts.append("灵力上限 +%d" % int(e["value"]))
	return "\n".join(parts)

func card_display_name(entry: Dictionary) -> String:
	var n: String = card_def(entry["id"])["name"]
	if entry.get("up", false):
		n += "·悟"
	return n

func heal(n: int) -> int:
	var before := hp
	hp = clampi(hp + n, 0, max_hp)
	changed.emit()
	return hp - before


# ---- 存档 ----
func save_run() -> void:
	if run_over:
		return
	var data := {
		"hp": hp, "max_hp": max_hp, "gold": gold, "deck": deck,
		"relics": relic_ids, "floor": floor_no, "path": path_kinds,
		"char": char_id, "asc": asc, "weapons": weapon_items,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_run() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	apply_char(str(data.get("char", char_id)))
	asc = clampi(int(data.get("asc", 1)), 1, ASC_MAX)
	hp = int(data["hp"])
	max_hp = int(data["max_hp"])
	gold = int(data["gold"])
	deck = []
	for e in data["deck"]:
		deck.append({"id": e["id"], "up": bool(e["up"])})
	relic_ids = []
	for r in data["relics"]:
		relic_ids.append(r)
	weapon_items = []
	for w in data.get("weapons", []):
		if typeof(w) == TYPE_DICTIONARY and weapons.has(str(w.get("id", ""))):
			weapon_items.append({"id": str(w["id"]), "uses": int(w.get("uses", 1))})
	floor_no = int(data["floor"])
	path_kinds = []
	for k in data["path"]:
		path_kinds.append(k)
	pending_kind = ""
	pending_enemy = ""
	run_won = false
	run_over = false
	reload_relic_effects()
	changed.emit()
	return true

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))