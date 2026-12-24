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
const STATUS_NAMES := {"burn": "灼烧", "break": "破甲", "weak": "虚弱", "poison": "中毒", "strength": "力量", "thorns": "荆棘", "elem_boost": "五行增幅", "taunt": "嘲讽", "stealth": "隐匿", "power": "药力", "toxin": "丹毒", "charge": "蓄势", "edge": "锋锐", "soul": "魂力"}
const STATUS_COLORS := {
	"burn": Color("ef7a4a"), "break": Color("e8c56a"), "weak": Color("8a94b8"),
	"poison": Color("86c96e"), "strength": Color("ef5a5a"), "thorns": Color("cc6a52"), "elem_boost": Color("c8a04a"),
	"power": Color("6fd0a8"), "toxin": Color("b06ad0"),
	"charge": Color("e08a4a"), "edge": Color("c8c0b0"), "soul": Color("8fa8e8"),
}

## 一境 = 六座浮岛 × 三位节点（第 3 位为层底战）
const ISLANDS := [
	{"island": 1, "name": "落霞岛", "mood": "云海初开", "slot3": "elite"},
	{"island": 2, "name": "断碑岛", "mood": "碑文半朽", "slot3": "elite"},
	{"island": 3, "name": "青苔岛", "mood": "苔深不见路", "slot3": "elite"},
	{"island": 4, "name": "铁炉岛", "mood": "炉火未熄", "slot3": "elite"},
	{"island": 5, "name": "霜钟岛", "mood": "钟声冻在半空", "slot3": "elite"},
	{"island": 6, "name": "归墟岛", "mood": "万象归于一处", "slot3": "boss"},
]
## 每个节点位的可选类型（第 2 位要与第 1 位不同类，实现"同岛三节点不重复"）
const SLOT_OPTIONS := {
	1: ["battle", "event", "chest"],
	2: ["battle", "rest", "shop"],
}
const ISLAND_COUNT := 6
const SLOT_COUNT := 3
const NODE_NAMES := {
	"battle": "战斗", "elite": "层底战", "event": "奇遇", "shop": "坊市",
	"rest": "打坐", "chest": "宝箱", "boss": "岛主",
}
const NODE_ICONS := {
	"battle": "ic_n_battle", "elite": "ic_n_elite", "event": "ic_n_event", "shop": "ic_n_shop",
	"rest": "ic_n_rest", "chest": "ic_n_chest", "boss": "ic_n_boss",
}
const NODE_DESC := {
	"battle": "与怨念所化之物交手", "elite": "岛底执念，灵气更浓", "event": "前路未卜，或有旧事",
	"shop": "以灵石换取补给", "rest": "调息回 20% 气血，或淬炼卡牌", "chest": "开启前人留下的东西",
	"boss": "归墟岛底，收回整座幻境",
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
# ---- 局外：道行与道基（永久升级） ----
var dao := 0
var meta: Dictionary = {}     # 道基等级：id -> level
const META_DEFS: Array = [
	# 左三脉
	{"id": "gengu1", "vein": "gengu", "tier": 1, "req": "", "name": "根骨·皮", "desc": "气血上限 +6", "max": 3, "cost": 24, "step": 14},
	{"id": "gengu2", "vein": "gengu", "tier": 2, "req": "gengu1", "name": "根骨·肉", "desc": "气血上限 +12", "max": 2, "cost": 60, "step": 40},
	{"id": "gengu3", "vein": "gengu", "tier": 3, "req": "gengu2", "name": "根骨·髓", "desc": "气血上限 +24", "max": 1, "cost": 140, "step": 0},
	{"id": "lingtai1", "vein": "lingtai", "tier": 1, "req": "", "name": "灵台·息", "desc": "初始灵力 +1", "max": 2, "cost": 55, "step": 40},
	{"id": "lingtai2", "vein": "lingtai", "tier": 2, "req": "lingtai1", "name": "灵台·明", "desc": "初始灵力 +1", "max": 2, "cost": 90, "step": 60},
	{"id": "lingtai3", "vein": "lingtai", "tier": 3, "req": "lingtai2", "name": "灵台·照", "desc": "初始灵力 +2", "max": 1, "cost": 150, "step": 0},
	{"id": "nangzhong1", "vein": "nangzhong", "tier": 1, "req": "", "name": "囊中·钱", "desc": "初始灵石 +15", "max": 3, "cost": 25, "step": 15},
	{"id": "nangzhong2", "vein": "nangzhong", "tier": 2, "req": "nangzhong1", "name": "囊中·市", "desc": "坊市价格 -10%", "max": 2, "cost": 70, "step": 45},
	{"id": "nangzhong3", "vein": "nangzhong", "tier": 3, "req": "nangzhong2", "name": "囊中·库", "desc": "初始灵石 +40", "max": 1, "cost": 130, "step": 0},
	# 右三脉
	{"id": "cangjing1", "vein": "cangjing", "tier": 1, "req": "", "name": "藏经·抄", "desc": "初始牌组 +1 张随机基础牌", "max": 3, "cost": 40, "step": 25},
	{"id": "cangjing2", "vein": "cangjing", "tier": 2, "req": "cangjing1", "name": "藏经·诵", "desc": "初始牌组 +1 张随机普通牌", "max": 2, "cost": 75, "step": 45},
	{"id": "cangjing3", "vein": "cangjing", "tier": 3, "req": "cangjing2", "name": "藏经·悟", "desc": "开局随机升级 1 张牌", "max": 2, "cost": 95, "step": 60},
	{"id": "bingxia1", "vein": "bingxia", "tier": 1, "req": "", "name": "兵匣·鞘", "desc": "兵匣容量 +1", "max": 2, "cost": 80, "step": 60},
	{"id": "bingxia2", "vein": "bingxia", "tier": 2, "req": "bingxia1", "name": "兵匣·锋", "desc": "兵器伤害 +2", "max": 2, "cost": 90, "step": 70},
	{"id": "bingxia3", "vein": "bingxia", "tier": 3, "req": "bingxia2", "name": "兵匣·淬", "desc": "淬炼上限 +1", "max": 1, "cost": 150, "step": 0},
	{"id": "fayuan1", "vein": "fayuan", "tier": 1, "req": "", "name": "法缘·缘", "desc": "开局带 1 件随机法宝", "max": 2, "cost": 70, "step": 50},
	{"id": "fayuan2", "vein": "fayuan", "tier": 2, "req": "fayuan1", "name": "法缘·引", "desc": "法宝槽 +1", "max": 1, "cost": 120, "step": 0},
	{"id": "fayuan3", "vein": "fayuan", "tier": 3, "req": "fayuan2", "name": "法缘·宝", "desc": "开局带 2 件随机法宝", "max": 1, "cost": 150, "step": 0},
]
## 旧档 id（六脉单节点时代）→ 新 id
const META_LEGACY: Dictionary = {
	"gengu": "gengu1", "lingtai": "lingtai1", "nangzhong": "nangzhong1",
	"cangjing": "cangjing1", "bingxia": "bingxia1", "fayuan": "fayuan1",
}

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
var base_stamina := 3
## 角色主修资源：rou=肉体（肉，近身/丹药） ling=灵力（灵，术法）
var pay_res := "ling"
var gold := 40
var deck: Array = []          # [{id, up}]
var relic_ids: Array = []     # [relic id]
var weapon_items: Array = []  # [{id, uses}]  最多 3 把
var floor_no := 1             # 当前浮岛 1..6
var slot := 1                 # 岛内节点位 1..3
var path_kinds: Array = []    # 已通过的节点类型
var slot_picks: Array = []    # 本岛已选节点类型（保证不重复）
var spirit := {"metal": 0, "wood": 0, "water": 0, "fire": 0, "earth": 0}
var kills := {}               # 怨念击杀次数（跨局，写进 progress.json）
var deaths := 0
var island_snapshot: Dictionary = {}
var pending_kind := ""        # 当前正在结算的节点
var pending_enemy := ""       # 当前战斗敌人 id
var pending_affix := ""       # 精英词缀 id
var pending_spirit: Dictionary = {}   # 本场战斗可回收的灵气（战斗结算时入账）
var event_queue: Array = []
var shop_state: Dictionary = {}
var run_won := false
var run_over := false
var run_lost := false
var last_unlock := ""         # 本局结束刚解锁的角色 id
var rng := RandomNumberGenerator.new()
## 调试：固定一路主修（ZYT_DEBUG_PROFILE=jian|fa|hun|qi|dan）
var debug_profile := ""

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
	pay_res = str(c.get("res", "ling"))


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
const SCHOOL_NAMES := {
	"sword": "剑气", "guard": "护盾", "dot": "毒灼", "wu": "五行", "draw": "抽牌",
	"dan": "丹药", "hun": "魂术", "ti": "体术", "qi": "器术", "fa": "术法",
	"merge": "合卡",
}
const SCHOOL_ORDER := ["sword", "guard", "dot", "wu", "draw", "dan", "hun", "ti", "qi", "fa"]


func card_school(id: String) -> String:
	return str(cards[id].get("school", "wu"))


const MECH_NAMES := {
	"thorns": "荆棘", "armor_absorb": "护甲吸收", "cleanse": "净化", "summon": "召唤",
	"enrage": "狂暴", "elem_absorb": "五行吸收", "elem_resist": "五行抗性",
	"taunt": "嘲讽", "stealth": "隐匿", "drain": "吸灵", "death_splash": "死亡溅射",
	"revive": "复生", "drag": "拖拽",
}
## 灵气回收：每次层底战/战斗后按敌回收灵气，木只从记忆碎片出
const SPIRIT_ORDER := ["metal", "wood", "water", "fire", "earth"]
const SPIRIT_SHORT := {"metal": "金", "wood": "木", "water": "水", "fire": "火", "earth": "土"}
const SPIRIT_COLORS := {
	"metal": Color("e8c56a"), "wood": Color("86c96e"), "water": Color("6fb7e8"),
	"fire": Color("ef7a4a"), "earth": Color("c99a62"),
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
	var tally := {}
	for s in SCHOOL_ORDER:
		tally[s] = 0
	for c in deck:
		var s := card_school(str(c["id"]))
		tally[s] = int(tally.get(s, 0)) + 1
	var top: Array = []
	var best := -1
	for s in SCHOOL_ORDER:
		var v := int(tally.get(s, 0))
		if v > best:
			best = v
	if best > 0:
		for s in SCHOOL_ORDER:
			if int(tally.get(s, 0)) == best:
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
	kills = {}
	deaths = 0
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
	var kk = d.get("kills", {})
	if typeof(kk) == TYPE_DICTIONARY:
		for k in kk:
			kills[str(k)] = int(kk[k])
	deaths = int(d.get("deaths", 0))
	dao = int(d.get("dao", 0))
	meta = {}
	var mm = d.get("meta", {})
	if typeof(mm) == TYPE_DICTIONARY:
		for k in mm:
			meta[str(k)] = int(mm[k])
	# 旧档迁移：六脉单节点 → 各脉第一重（超出新上限的按上限截断）
	for old_id in META_LEGACY:
		if meta.has(old_id):
			var nid := str(META_LEGACY[old_id])
			var nd: Dictionary = meta_def(nid)
			var v: int = mini(int(meta[old_id]), int(nd.get("max", 1)))
			if v > 0:
				meta[nid] = maxi(int(meta.get(nid, 0)), v)
			meta.erase(old_id)


func save_progress() -> void:
	var d := {
		"unlocked": unlocked_chars, "asc_max": asc_max,
		"clears": clears, "best_floor": best_floor,
		"kills": kills, "deaths": deaths,
		"dao": dao, "meta": meta,
	}
	var f := FileAccess.open(PROG_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


## 自动跑测用：清空解锁进度
func reset_progress() -> void:
	unlocked_chars = ["xueyi"]
	asc_max = 1
	clears = 0
	best_floor = 1
	kills = {}
	deaths = 0
	dao = 0
	meta = {}
	save_progress()


# ---- 道基（局外升级） ----
func meta_def(id: String) -> Dictionary:
	for m in META_DEFS:
		if str(m["id"]) == id:
			return m
	return {}


func meta_lv(id: String) -> int:
	return int(meta.get(id, 0))


func meta_cost(id: String) -> int:
	var m: Dictionary = meta_def(id)
	if m.is_empty() or meta_lv(id) >= int(m["max"]):
		return 0
	return int(m["cost"]) + int(m["step"]) * meta_lv(id)


func buy_meta(id: String) -> bool:
	var m: Dictionary = meta_def(id)
	if m.is_empty() or meta_lv(id) >= int(m["max"]):
		return false
	if not meta_req_ok(id):
		return false
	var c: int = meta_cost(id)
	if dao < c:
		return false
	dao -= c
	meta[id] = meta_lv(id) + 1
	save_progress()
	changed.emit()
	return true


## 前置：二重需前一重至少一淬，三重需前一重圆满
func meta_req_ok(id: String) -> bool:
	var m: Dictionary = meta_def(id)
	if m.is_empty():
		return false
	var req := str(m.get("req", ""))
	if req == "":
		return true
	var pm: Dictionary = meta_def(req)
	if pm.is_empty():
		return true
	var need: int = 1
	if int(m["tier"]) >= 3:
		need = int(pm["max"])
	return meta_lv(req) >= need


func meta_req_name(id: String) -> String:
	var m: Dictionary = meta_def(id)
	if m.is_empty():
		return ""
	var pm: Dictionary = meta_def(str(m.get("req", "")))
	return str(pm.get("name", ""))


func meta_total() -> int:
	var t := 0
	for m in META_DEFS:
		t += meta_lv(str(m["id"]))
	return t


func meta_total_max() -> int:
	var t := 0
	for m in META_DEFS:
		t += int(m["max"])
	return t


## 兵匣容量：基础 3，道基「兵匣·鞘」每级 +1
func weapon_cap() -> int:
	return 3 + meta_lv("bingxia1")


## 兵器伤害加成（兵匣·锋）
func weapon_dmg_bonus() -> int:
	return 2 * meta_lv("bingxia2")


## 淬炼上限（兵匣·淬）
func quench_cap() -> int:
	return 3 + meta_lv("bingxia3")


## 法宝槽上限（法缘·引）
func relic_cap() -> int:
	return 3 + meta_lv("fayuan2")


## 坊市折扣（囊中·市）：0.0 / 0.1 / 0.2
func shop_discount() -> float:
	return 0.10 * float(meta_lv("nangzhong2"))


func add_dao(n: int) -> void:
	dao += maxi(0, n)
	save_progress()
	changed.emit()


## 开新局时把道基等级折算成初始状态
func _apply_meta() -> void:
	var hp_add: int = 6 * meta_lv("gengu1") + 12 * meta_lv("gengu2") + 24 * meta_lv("gengu3")
	if hp_add > 0:
		max_hp += hp_add
		hp = max_hp
	var en: int = meta_lv("lingtai1") + meta_lv("lingtai2") + 2 * meta_lv("lingtai3")
	if en > 0:
		base_energy += en
	var gd: int = 15 * meta_lv("nangzhong1") + 40 * meta_lv("nangzhong3")
	if gd > 0:
		gold += gd
	var cj: int = meta_lv("cangjing1")
	if cj > 0:
		var pool: Array = []
		for cid in cards:
			if str(cards[cid].get("rarity", "")) == "basic":
				pool.append(cid)
		for i in cj:
			if pool.is_empty():
				break
			deck.append({"id": pool[rng.randi_range(0, pool.size() - 1)], "up": false})
	var cj2: int = meta_lv("cangjing2")
	if cj2 > 0:
		var pool2: Array = []
		for cid in cards:
			var rar := str(cards[cid].get("rarity", ""))
			if rar == "uncommon" or rar == "common":
				pool2.append(cid)
		for i in cj2:
			if pool2.is_empty():
				break
			deck.append({"id": pool2[rng.randi_range(0, pool2.size() - 1)], "up": false})
	var cj3: int = meta_lv("cangjing3")
	for i in cj3:
		if deck.is_empty():
			break
		var idx := rng.randi_range(0, deck.size() - 1)
		if not bool(deck[idx].get("up", false)):
			deck[idx]["up"] = true
	var fy: int = meta_lv("fayuan1") + 2 * meta_lv("fayuan3")
	for i in fy:
		if relic_ids.size() >= relic_cap():
			break
		var cand: Array = []
		for rid in relic_order:
			if not relic_ids.has(rid):
				cand.append(rid)
		if cand.is_empty():
			break
		relic_ids.append(cand[rng.randi_range(0, cand.size() - 1)])
	if not relic_ids.is_empty():
		reload_relic_effects()


# ---- 新的一局 ----
func new_run(cid: String = "", asc_val: int = -1) -> void:
	if OS.has_environment("ZYT_DEBUG_PROFILE"):
		debug_profile = OS.get_environment("ZYT_DEBUG_PROFILE")
	# 调试跑测矩阵：按主修路径固定角色（jian|fa|hun|qi|dan）
	if debug_profile != "":
		var m := {"jian": "xueyi", "fa": "mingzhu", "hun": "zhuyin", "qi": "zhubai", "dan": "qingnang"}
		if m.has(debug_profile) and chars.has(str(m[debug_profile])):
			cid = str(m[debug_profile])
	apply_char(cid if cid != "" else char_id)
	asc = clampi(asc_val if asc_val > 0 else 1, 1, ASC_MAX)
	var c: Dictionary = chars[char_id]
	max_hp = int(c["hp"])
	hp = max_hp
	base_energy = int(c.get("energy", 3))
	base_stamina = int(c.get("stamina", 3))
	pay_res = str(c.get("res", "ling"))
	gold = 40
	deck = []
	for id in c["deck"]:
		deck.append({"id": id, "up": false})
	relic_ids = []
	weapon_items = []
	floor_no = 1
	slot = 1
	path_kinds = []
	slot_picks = []
	spirit = {"metal": 0, "wood": 0, "water": 0, "fire": 0, "earth": 0}
	pending_kind = ""
	pending_enemy = ""
	pending_spirit = {}
	run_won = false
	run_over = false
	run_lost = false
	last_unlock = ""
	island_snapshot = {}
	_apply_meta()
	if OS.has_environment("ZYT_DEBUG_LOADOUT"):
		debug_loadout()
	rng.randomize()
	snapshot_island()
	save_run()
	changed.emit()


func island_def(n: int = -1) -> Dictionary:
	if n < 0:
		n = floor_no
	return ISLANDS[clampi(n - 1, 0, ISLANDS.size() - 1)]


## 兼容旧接口名
func floor_def(n: int = -1) -> Dictionary:
	return island_def(n)


## 当前节点位可选类型（第 2 位剔除本岛已选类型，保证同岛不重复）
func node_options() -> Array:
	if slot >= SLOT_COUNT:
		return [island_def()["slot3"]]
	var opts: Array = []
	for k in SLOT_OPTIONS[slot]:
		if not slot_picks.has(k):
			opts.append(k)
	if opts.is_empty():
		opts = [SLOT_OPTIONS[slot][0]]
	return opts


## 节点类型由岛号与节点位决定（可复现，不取时间）
func now_seed(extra: int = 0) -> int:
	return int(floor_no) * 1000 + int(slot) * 37 + extra


func slot_rng(extra: int = 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = now_seed(extra)
	return r


func choose_node(kind: String) -> void:
	pending_kind = kind
	pending_spirit = {}
	if kind == "battle" or kind == "elite" or kind == "boss":
		pending_enemy = _pick_enemy(kind)
		pending_affix = ""
		if kind == "elite":
			var ar := slot_rng(7)
			var pool: Array = affixes
			pending_affix = str(pool[ar.randi() % pool.size()]["id"])
		var ed: Dictionary = enemies.get(pending_enemy, {})
		pending_spirit = {str(ed.get("recycle", "earth")): int(ed.get("recycle_amount", 1))}


func _pick_enemy(kind: String) -> String:
	var r := slot_rng(3)
	if kind == "boss":
		var bp = encounters["boss"]
		if bp is Array:
			return bp[r.randi() % bp.size()]
		return bp
	if kind == "elite":
		var pool: Array = encounters["elite"]
		return pool[r.randi() % pool.size()]
	var key := "early" if floor_no <= 2 else "mid"
	var pool2: Array = encounters[key]
	return pool2[r.randi() % pool2.size()]


## 进入浮岛时的快照（死亡回到本岛起点时用它复位）
func snapshot_island() -> void:
	island_snapshot = {
		"hp": hp, "max_hp": max_hp, "gold": gold,
		"deck": deck.duplicate(true),
		"relics": relic_ids.duplicate(),
		"weapons": weapon_items.duplicate(true),
		"slot_picks": slot_picks.duplicate(),
	}


## 死亡回溯：气血/牌库/灵石复位到进岛快照，已回收灵气保留
func rewind_island() -> void:
	if island_snapshot.is_empty():
		return
	hp = int(island_snapshot["hp"])
	max_hp = int(island_snapshot["max_hp"])
	gold = int(island_snapshot["gold"])
	deck = (island_snapshot["deck"] as Array).duplicate(true)
	relic_ids = (island_snapshot["relics"] as Array).duplicate()
	weapon_items = (island_snapshot["weapons"] as Array).duplicate(true)
	slot_picks = (island_snapshot["slot_picks"] as Array).duplicate()
	slot = int(slot_picks.size()) + 1
	pending_kind = ""
	pending_enemy = ""
	pending_spirit = {}
	run_over = false
	run_lost = false
	run_won = false
	reload_relic_effects()
	save_run()
	changed.emit()


## 节点结算完成：推进节点位 / 浮岛
func finish_node() -> void:
	if pending_kind != "":
		path_kinds.append(pending_kind)
		slot_picks.append(pending_kind)
		if pending_spirit.size() > 0:
			for k in pending_spirit:
				spirit[k] = int(spirit.get(k, 0)) + int(pending_spirit[k])
		pending_spirit = {}
	pending_kind = ""
	pending_enemy = ""
	best_floor = maxi(best_floor, floor_no)
	slot += 1
	if slot > SLOT_COUNT:
		# 层底战结束：写一次存档
		save_run()
		save_progress()
		slot = 1
		slot_picks = []
		if floor_no >= ISLAND_COUNT:
			run_won = true
			run_over = true
			register_clear()
			clear_save()
			changed.emit()
			return
		floor_no += 1
		hp = mini(max_hp, hp + int(round(float(max_hp) * 0.08)))
		snapshot_island()
	save_run()
	changed.emit()


## 战斗胜利后的灵气回收（战斗界面结算时调用）
func gain_spirit(sp: Dictionary) -> void:
	for k in sp:
		spirit[k] = int(spirit.get(k, 0)) + int(sp[k])
	if pending_enemy != "":
		kills[pending_enemy] = int(kills.get(pending_enemy, 0)) + 1
	save_progress()
	changed.emit()


## 通关：累计通关数 + 解锁下一角色 + 解锁更高天劫
func register_clear() -> void:
	clears += 1
	for id in char_order:
		var c: Dictionary = chars[id]
		if int(c.get("unlock", 0)) == 1 and not unlocked_chars.has(id):
			unlocked_chars.append(id)
			last_unlock = id
			break
	if asc >= asc_max and asc_max < ASC_MAX:
		asc_max += 1
	add_dao(10 + 4 * floor_no + 3 * asc)
	save_progress()


func register_defeat() -> void:
	best_floor = maxi(best_floor, floor_no)
	deaths += 1
	add_dao(3 + 2 * floor_no)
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
	if relic_ids.size() >= relic_cap():
		return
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
	var c: Dictionary = chars.get(char_id, {})
	base_energy = int(c.get("energy", 3)) + relic_sum("energy")
	base_stamina = int(c.get("stamina", 3))
	pay_res = str(c.get("res", "ling"))

# ---- 武器 ----
func weapon_def(id: String) -> Dictionary:
	return weapons.get(id, {})


func add_weapon(id: String, uses: int = -1) -> bool:
	if id == "" or not weapons.has(id):
		return false
	if weapon_items.size() >= weapon_cap():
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
	# 法宝槽有限（3 + 法缘·引）：满槽时不再产出，避免宝箱/战斗奖励给出拿不到的法宝
	if relic_ids.size() >= relic_cap():
		return ""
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
		# 合卡产物 / 预览卡不进普通卡池：只能由洞府合卡产生
		if str(c.get("school", "")) == "merge" or str(id).begins_with("__"):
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
			"stamina": key = "value"
			"stamina_max": key = "value"
			"soul_burst": key = "value"
			"weapon_uses": key = "value"
			"weapon_barrage": key = "value"
		if entry.get("up", false) and ups.has(key):
			e["value"] = int(e["value"]) + int(ups[key])
		out.append(e)
	return out

func card_desc(entry: Dictionary) -> String:
	var parts: Array = []
	var mdesc := str(card_def(entry["id"]).get("merge_desc", ""))
	if mdesc != "":
		parts.append(mdesc)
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
			"gain_res":
				parts.append("回 %d 点%s" % [int(e["value"]), "肉体" if pay_res == "rou" else "灵力"])
			"apply_enemy":
				parts.append("施加 %d 层%s" % [int(e["value"]), STATUS_NAMES[e["status"]]])
			"apply_self":
				parts.append("获得 %d 层%s" % [int(e["value"]), STATUS_NAMES[e["status"]]])
			"discard":
				parts.append("随机弃 %d 张牌" % int(e["value"]))
			"energy_max":
				parts.append("灵力上限 +%d" % int(e["value"]))
			"stamina":
				parts.append("本回合肉体 +%d" % int(e["value"]))
			"stamina_max":
				parts.append("本场肉体上限 +%d" % int(e["value"]))
			"clear_debuff":
				parts.append("清所有负面与丹毒")
			"dmg_boost":
				parts.append("本回合伤害 +50%")
			"next_stamina_pen":
				parts.append("下回合肉体 -%d" % int(e["value"]))
			"soul_burst":
				parts.append("造成 %d 点 + 每层魂力 %d 点，魂力清空" % [int(e["value"]), int(e.get("per", 4))])
			"weapon_uses":
				parts.append("所有兵器次数 +%d" % int(e["value"]))
			"weapon_barrage":
				parts.append("每把兵器各打 %d 点" % int(e["value"]))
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
		"slot": slot, "slot_picks": slot_picks, "spirit": spirit,
		"snapshot": island_snapshot,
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
	slot = int(data.get("slot", 1))
	path_kinds = []
	for k in data["path"]:
		path_kinds.append(k)
	slot_picks = []
	for k in data.get("slot_picks", []):
		slot_picks.append(k)
	var sp = data.get("spirit", {})
	spirit = {"metal": 0, "wood": 0, "water": 0, "fire": 0, "earth": 0}
	if typeof(sp) == TYPE_DICTIONARY:
		for k in sp:
			if spirit.has(str(k)):
				spirit[str(k)] = int(sp[k])
	var sn = data.get("snapshot", {})
	island_snapshot = sn if typeof(sn) == TYPE_DICTIONARY else {}
	if island_snapshot.is_empty():
		snapshot_island()
	pending_kind = ""
	pending_enemy = ""
	pending_spirit = {}
	run_won = false
	run_over = false
	run_lost = false
	reload_relic_effects()
	changed.emit()
	return true

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# ---- 怨念 / 灵气回收 ----
func enemy_grudge(id: String) -> String:
	return str(enemies.get(id, {}).get("grudge", ""))

func enemy_path(id: String) -> String:
	return str(enemies.get(id, {}).get("path", ""))

func enemy_recycle(id: String) -> String:
	return str(enemies.get(id, {}).get("recycle", "earth"))

func enemy_play(id: String) -> String:
	return str(enemies.get(id, {}).get("play", ""))

func spirit_total() -> int:
	var t := 0
	for k in SPIRIT_ORDER:
		t += int(spirit.get(k, 0))
	return t

func add_spirit(k: String, n: int) -> void:
	if spirit.has(k):
		spirit[k] = int(spirit[k]) + n
		changed.emit()

## 记忆碎片：木灵气唯一来源（宝箱 / 奇遇 / 碎片事件）
func memory_fragment(n: int = 2) -> String:
	add_spirit("wood", n)
	kills["jiyi"] = int(kills.get("jiyi", 0)) + 1
	save_progress()
	return "拾起一片记忆碎片 · 木灵气 +%d" % n


# ---------------- 合卡（L4） ----------------
## 产物词条只认「产物第一属性」：无属性=物理撕裂，火=灼烧，水=冰封，木=中毒，土=沉坠，金=淬锋
const MERGE_BASE := {
	"none": "merge_torn", "fire": "merge_burn", "water": "merge_freeze",
	"wood": "merge_poison", "earth": "merge_sink", "metal": "merge_edge",
}
const MERGE_TAG := {
	"torn": "物理撕裂", "burn": "火灼烧", "freeze": "水冰封",
	"poison": "木中毒", "sink": "土沉坠", "edge": "金淬锋",
}
## 相生：木生火 · 火生土 · 土生金 · 金生水 · 水生木
const MERGE_SHENG := {"wood": "fire", "fire": "earth", "earth": "metal", "metal": "water", "water": "wood"}
## 相克：木克土 · 土克水 · 水克火 · 火克金 · 金克木
const MERGE_KE := {"wood": "earth", "earth": "water", "water": "fire", "fire": "metal", "metal": "wood"}
const MERGE_ROMAN := ["", "Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ"]
const MERGE_MAX_PICK := 3
const MERGE_MIN_PICK := 2


func _elem_of(id: String) -> String:
	return str(cards.get(id, {}).get("element", "none"))


func _is_potion(id: String) -> bool:
	return str(cards.get(id, {}).get("sub", "")) == "potion"


## 丹药催化剂按子类给：回血 / 回灵 / 去负面
func _potion_catalyst(id: String) -> String:
	for e in cards.get(id, {}).get("effects", []):
		match str(e.get("kind", "")):
			"heal": return "heal"
			"energy": return "spirit"
			"clear_debuff": return "purge"
	return ""


## 预览：idxs 为牌组下标，第 1 张决定主词条
func merge_preview(idxs: Array) -> Dictionary:
	var out := {
		"ok": false, "reason": "", "tag": "", "layers": 1, "side": "", "side_text": "",
		"name": "", "desc": "", "elem": "none", "idxs": idxs.duplicate(), "effects": [],
		"pierce": false,
	}
	if idxs.size() < MERGE_MIN_PICK:
		out["reason"] = "至少选 2 张"
		return out
	if idxs.size() > MERGE_MAX_PICK:
		out["reason"] = "最多选 3 张"
		return out
	for i in idxs:
		if i < 0 or i >= deck.size():
			out["reason"] = "牌组下标越界"
			return out
	var first_id: String = str(deck[int(idxs[0])]["id"])
	var elem := _elem_of(first_id)
	var base: String = str(MERGE_BASE.get(elem, "merge_torn"))
	var proto: Dictionary = cards.get(base, {})
	var layers := 1
	var side := ""
	var side_text := ""
	# 后续素材：同属性 → 层数 +1；丹药 → 催化剂；其余按相生/相克给一条副标志（最多一条）
	for k in range(1, idxs.size()):
		var sid: String = str(deck[int(idxs[k])]["id"])
		if _elem_of(sid) == elem:
			layers += 1
			continue
		if side != "":
			continue
		if _is_potion(sid):
			var cat := _potion_catalyst(sid)
			if cat != "":
				side = "cat_" + cat
			continue
		var e2 := _elem_of(sid)
		if e2 == "none" or elem == "none":
			continue
		if str(MERGE_SHENG.get(elem, "")) == e2 or str(MERGE_SHENG.get(e2, "")) == elem:
			side = "sheng"
		elif str(MERGE_KE.get(elem, "")) == e2 or str(MERGE_KE.get(e2, "")) == elem:
			side = "ke"
	if side == "":
		side_text = "无副标志"
	match side:
		"sheng": side_text = "相生 · 打出时回 1 点主资源"
		"ke": side_text = "相克 · 对冲，无视护盾"
		"cat_heal": side_text = "丹引 · 回 4 点气血"
		"cat_spirit": side_text = "丹引 · 回 1 点灵力"
		"cat_purge": side_text = "丹引 · 去一层负面"
	# 卡面短标（一眼读完：主词条 + 层数 + 一枚副标志）
	var short_side := ""
	match side:
		"sheng": short_side = "回1资源"
		"ke": short_side = "对冲"
		"cat_heal": short_side = "回血4"
		"cat_spirit": short_side = "回灵1"
		"cat_purge": short_side = "去负面"
	# 层数加成：每多一层，数值 +2
	var grow: int = (layers - 1) * 2
	var eff: Array = []
	for e in proto.get("effects", []):
		var ne: Dictionary = (e as Dictionary).duplicate(true)
		if ne.has("value"):
			ne["value"] = int(ne["value"]) + grow
		eff.append(ne)
	var pierce := false
	match side:
		"sheng": eff.append({"kind": "gain_res", "value": 1})
		"ke": pierce = true
		"cat_heal": eff.append({"kind": "heal", "value": 4})
		"cat_spirit": eff.append({"kind": "energy", "value": 1})
		"cat_purge": eff.append({"kind": "clear_debuff", "value": 1})
	var nm: String = str(proto.get("name", "合卡"))
	var tag: String = str(MERGE_TAG.get(str(proto.get("merge_base", "torn")), ""))
	var desc := "%s · %d 层" % [tag, layers]
	if short_side != "":
		desc += " · " + short_side
	out["ok"] = true
	out["tag"] = tag
	out["layers"] = layers
	out["side"] = side
	out["side_text"] = side_text
	out["elem"] = elem
	out["name"] = "%s %s" % [nm, str(MERGE_ROMAN[clampi(layers, 1, 4)])]
	out["desc"] = desc
	out["effects"] = eff
	out["pierce"] = pierce
	return out


## 合卡：消耗素材，注册新卡并塞进牌组
func do_merge(idxs: Array) -> Dictionary:
	var pv := merge_preview(idxs)
	if not bool(pv["ok"]):
		return pv
	var base: String = str(MERGE_BASE.get(str(pv["elem"]), "merge_torn"))
	var proto: Dictionary = cards.get(base, {})
	var new_id := "%s_%d_%s" % [base, int(pv["layers"]), (str(pv["side"]) if str(pv["side"]) != "" else "plain")]
	if cards.has(new_id):
		new_id += "_%d" % int(Time.get_ticks_msec() % 997)
	var ncards: Dictionary = proto.duplicate(true)
	ncards["id"] = new_id
	ncards["name"] = str(pv["name"])
	ncards["desc"] = str(pv["desc"])
	ncards["effects"] = (pv["effects"] as Array).duplicate(true)
	ncards["rarity"] = "rare"
	ncards["school"] = "merge"
	ncards["merge_layers"] = int(pv["layers"])
	ncards["merge_side"] = str(pv["side"])
	ncards["pierce"] = bool(pv["pierce"])
	ncards["merge_desc"] = str(pv["desc"])
	cards[new_id] = ncards
	# 移除素材（下标从大到小删，避免位移）
	var sorted_idx: Array = (pv["idxs"] as Array).duplicate()
	sorted_idx.sort()
	sorted_idx.reverse()
	for i in sorted_idx:
		deck.remove_at(int(i))
	deck.append({"id": new_id, "up": false})
	save_run()
	changed.emit()
	pv["id"] = new_id
	return pv

## 怨念志：数据驱动图鉴
func codex_rows() -> Array:
	var out: Array = []
	var order := ["liechi", "funang", "kuiyan", "kumian", "shimo", "boss_frost", "boss_blood", "jiyi"]
	for id in order:
		if not enemies.has(id):
			continue
		var e: Dictionary = enemies[id]
		var mechs: Array = []
		for m in e.get("mech", []):
			mechs.append(mech_name(str(m)))
		out.append({
			"id": id, "name": str(e["name"]), "title": str(e.get("title", "")),
			"sprite": str(e.get("sprite", "")), "grudge": enemy_grudge(id),
			"path": enemy_path(id), "recycle": enemy_recycle(id),
			"play": enemy_play(id), "play_desc": str(e.get("play_desc", "")),
			"mechs": " · ".join(mechs), "kills": int(kills.get(id, 0)),
			"rank": str(e.get("rank", "normal")), "element": str(e.get("element", "none")),
		})
	return out