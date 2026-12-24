extends Control
## 坊市：买卡 / 买法宝 / 花灵石删牌

var params: Dictionary = {}
var for_sale_cards: Array = []   # [{id, price, sold}]
var for_sale_relics: Array = []  # [{id, price, sold}]
var for_sale_weapon: Dictionary = {}  # {id, price, sold}
var remove_price := 40
var _tooltip: CardTooltip
var _card_layer: Control
var _relic_layer: Control
var _gold_lbl: Label
var _card_x0 := 660.0
var _popup: DeckPopup = null
var _msg := ""
var _msg_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bgtr := UIKit.put_bg(self, "bg/shop_bg.png")
	bgtr.z_index = -10
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.035, 0.6)
	dim.size = Vector2(1920, 1080)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = -9
	add_child(dim)
	# 商品生成（道基「囊中·市」按折扣降价）
	var disc: float = 1.0 - G.shop_discount()
	var ids: Array = G.random_card_choices(3)
	for id in ids:
		var c: Dictionary = G.card_def(id)
		var price: int = 35
		match c["rarity"]:
			"uncommon": price = 50
			"rare": price = 72
		for_sale_cards.append({"id": id, "price": maxi(1, int(round(float(price) * disc))), "sold": false})
	var ex: Array = []
	for k in 1:
		var rid: String = G.random_relic(ex)
		if rid != "":
			ex.append(rid)
			for_sale_relics.append({"id": rid, "price": maxi(1, int(round(65.0 * disc))), "sold": false})
	var wid: String = G.random_weapon()
	if wid != "" and G.weapon_items.size() < 3:
		for_sale_weapon = {"id": wid, "price": maxi(1, int(round(80.0 * disc))), "sold": false}
	_tooltip = CardTooltip.new()
	add_child(_tooltip)
	_card_layer = Control.new()
	_card_layer.position = Vector2.ZERO
	_card_layer.size = Vector2(1920, 1080)
	_card_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_layer)
	_relic_layer = Control.new()
	_relic_layer.position = Vector2.ZERO
	_relic_layer.size = Vector2(1920, 1080)
	_relic_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_relic_layer)

	var leave := UIKit.make_button("离开坊市", Vector2(280, 76), 30, "dark")
	leave.position = Vector2(1580, 970)
	leave.pressed.connect(_leave)
	add_child(leave)

	_gold_lbl = UIKit.mk_label("", 30, UIKit.C["gold"])
	_gold_lbl.position = Vector2(1640, 56)
	add_child(_gold_lbl)
	_refresh()


func _refresh() -> void:
	_gold_lbl.text = "灵石 %d" % G.gold
	for ch in _card_layer.get_children():
		ch.queue_free()
	for ch in _relic_layer.get_children():
		ch.queue_free()
	# 卡牌
	var n := for_sale_cards.size()
	var x0: float = 960.0 - (n * CardView.W + (n - 1) * 48.0) * 0.5
	_card_x0 = x0
	for i in n:
		var item: Dictionary = for_sale_cards[i]
		var cv := CardView.new()
		cv.set_entry({"id": item["id"], "up": false})
		cv.position = Vector2(x0 + i * (CardView.W + 48.0), 224)
		cv.price_text = str(item["price"])
		cv.set_playable(not item["sold"])
		cv.hovered.connect(_on_card_hover)
		cv.clicked.connect(_on_card_clicked.bind(i))
		_card_layer.add_child(cv)
		if item["sold"]:
			var veil := ColorRect.new()
			veil.color = Color(0.04, 0.03, 0.03, 0.62)
			veil.position = cv.position
			veil.size = Vector2(CardView.W, CardView.H)
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			veil.z_index = 4
			_card_layer.add_child(veil)
			var tag := _SoldTag.new()
			tag.position = cv.position + Vector2(0, 86)
			tag.size = Vector2(CardView.W, 56)
			tag.z_index = 5
			_card_layer.add_child(tag)
	# 法宝 / 兵器 / 服务 —— 三个固定摊位，空位也有牌位，架面不塌
	var rx := 300.0
	var slots: Array = []
	if for_sale_relics.size() > 0:
		var it: Dictionary = for_sale_relics[0]
		slots.append({"kind": "relic", "idx": 0, "price": int(it["price"]), "sold": it["sold"]})
	else:
		slots.append({"kind": "empty", "title": "法宝架", "desc": "此行已空 · 下回再候机缘"})
	if not for_sale_weapon.is_empty():
		slots.append({"kind": "weapon", "price": int(for_sale_weapon["price"]), "sold": bool(for_sale_weapon["sold"])})
	else:
		var full: bool = G.weapon_items.size() >= 3
		slots.append({"kind": "empty", "title": "兵器架", "desc": "兵匣已满 · 最多三把" if full else "此行已空 · 下回再候机缘"})
	slots.append({"kind": "remove", "price": remove_price, "sold": false})
	for i in slots.size():
		var s: Dictionary = slots[i]
		var item_view := _ShopItem.new()
		item_view.kind = str(s["kind"])
		item_view.price = int(s.get("price", 0))
		item_view.sold = bool(s.get("sold", false))
		item_view.title = str(s.get("title", ""))
		item_view.desc = str(s.get("desc", ""))
		match item_view.kind:
			"relic":
				var r: Dictionary = G.relics[for_sale_relics[int(s["idx"])]["id"]]
				item_view.relic = r
				item_view.clicked.connect(_on_relic_clicked.bind(int(s["idx"])))
			"weapon":
				var wd: Dictionary = G.weapon_def(str(for_sale_weapon["id"]))
				item_view.icon_name = str(wd["icon"])
				item_view.title = str(wd["name"])
				item_view.desc = "%s（%d 次）" % [str(wd["desc"]), int(wd["uses"])]
				item_view.clicked.connect(_on_weapon_pressed)
			"remove":
				item_view.icon_name = "ic_cleanse"
				item_view.title = "净化牌组"
				item_view.desc = "永久移除一张牌，精简牌组"
				item_view.clicked.connect(_on_remove_pressed)
		item_view.position = Vector2(rx + i * 460.0, 620)
		item_view.size = Vector2(420, 170)
		_relic_layer.add_child(item_view)
	# 更新服务禁用状态
	if for_sale_relics.size() > 0:
		for ch in _relic_layer.get_children():
			if ch is _ShopItem:
				ch.queue_redraw()
	queue_redraw()


func _on_card_hover(cv, on: bool) -> void:
	if on:
		_tooltip.show_card(cv.entry, "售价 %s 灵石" % cv.price_text)
		_tooltip.position = Vector2(clampf(cv.position.x + 84 - CardTooltip.W * 0.5, 20, 1920 - CardTooltip.W - 20), cv.position.y - _tooltip._h - 10)
	else:
		_tooltip.hide_card()


func _toast(msg: String) -> void:
	_msg = msg
	_msg_t = 1.8
	queue_redraw()


func _on_card_clicked(_cv, i: int) -> void:
	var item: Dictionary = for_sale_cards[i]
	if item["sold"]:
		return
	if G.gold < int(item["price"]):
		_toast("灵石不足")
		return
	G.gold -= int(item["price"])
	item["sold"] = true
	G.add_card(item["id"])
	_toast("获得卡牌「%s」" % G.card_def(item["id"])["name"])
	_refresh()


func _on_relic_clicked(i: int) -> void:
	if G.relic_ids.size() >= G.relic_cap():
		_toast("法宝槽已满（%d 格）" % G.relic_cap())
		return
	var it: Dictionary = for_sale_relics[i]
	if it["sold"]:
		return
	if G.gold < int(it["price"]):
		_toast("灵石不足")
		return
	G.gold -= int(it["price"])
	it["sold"] = true
	G.add_relic(it["id"])
	_toast("获得法宝「%s」" % G.relics[it["id"]]["name"])
	_refresh()


func _on_weapon_pressed() -> void:
	if for_sale_weapon.is_empty() or for_sale_weapon["sold"]:
		return
	if G.weapon_items.size() >= 3:
		_toast("兵匣已满 · 最多三把")
		return
	if G.gold < int(for_sale_weapon["price"]):
		_toast("灵石不足")
		return
	if not G.add_weapon(str(for_sale_weapon["id"])):
		return
	G.gold -= int(for_sale_weapon["price"])
	for_sale_weapon["sold"] = true
	_toast("获得兵器「%s」" % G.weapon_def(str(for_sale_weapon["id"]))["name"])
	_refresh()


func _on_remove_pressed() -> void:
	if _popup != null:
		return
	if G.deck.size() <= 5:
		_toast("牌组不可少于五张")
		return
	if G.gold < remove_price:
		_toast("灵石不足")
		return
	_popup = DeckPopup.new().setup(G.deck, "选择一张牌移除", true, "消耗 %d 灵石 · 永久移除" % remove_price)
	_popup.picked.connect(_on_remove_picked)
	_popup.closed.connect(func(): _popup = null)
	add_child(_popup)


func _on_remove_picked(idx: int) -> void:
	if G.gold < remove_price:
		return
	G.gold -= remove_price
	var nm: String = G.card_def(G.deck[idx]["id"])["name"]
	G.remove_card_at(idx)
	_toast("已移除「%s」" % nm)
	_refresh()


func _process(delta: float) -> void:
	if _msg_t > 0.0:
		_msg_t -= delta
		queue_redraw()


func _leave() -> void:
	G.finish_node()
	G.main.goto("map")


func _draw() -> void:
	UIKit.draw_screen_header(self, "坊市", "以灵石换取机缘 · 每次经过只此一回")
	# 卡牌栏：铜色菱形 + 文字 + 架面
	UIKit.draw_text(self, "卡牌", Vector2(_card_x0 - 4, 196), 24, UIKit.C["text_dim"])
	draw_rect(Rect2(_card_x0 - 22, 180, 10, 10), UIKit.C["copper"])
	var card_n: int = 3
	var cw: float = card_n * CardView.W + (card_n - 1) * 48.0
	var shelf_y: float = 224.0 + CardView.H + 12.0
	_shelf(_card_x0 - 46.0, shelf_y, cw + 92.0)
	# 三个摊位：法宝 / 兵器 / 服务
	var labels := ["法宝", "兵器", "服务"]
	for i in 3:
		var sx := 300.0 + i * 460.0
		draw_rect(Rect2(sx, 602, 10, 10), UIKit.C["copper"])
		UIKit.draw_text(self, labels[i], Vector2(sx + 18, 620), 24, UIKit.C["text_dim"])
	_shelf(282.0, 812.0, 1400.0)
	if _msg_t > 0.0:
		UIKit.draw_text_c(self, _msg, Vector2(960, 930), 32, Color(1.0, 0.86, 0.5, minf(1.0, _msg_t * 2.0)))


## 木架面：一条深底 + 铜色亮边 + 暗影，让商品"摆在架上"
func _shelf(x: float, y: float, w: float) -> void:
	draw_rect(Rect2(x, y, w, 10), Color(0.09, 0.065, 0.05, 0.92))
	draw_rect(Rect2(x, y, w, 2), Color(0.62, 0.42, 0.23, 0.85))
	draw_rect(Rect2(x, y + 2, w, 2), Color(0.20, 0.13, 0.09, 0.9))
	draw_rect(Rect2(x + 6, y + 12, w - 12, 8), Color(0.0, 0.0, 0.0, 0.22))


func test_buy_all() -> void:
	# 自动跑测：按顺序尝试购买
	for i in for_sale_cards.size():
		if not for_sale_cards[i]["sold"] and G.gold >= int(for_sale_cards[i]["price"]):
			_on_card_clicked(null, i)
			break
	if not for_sale_relics.is_empty() and not for_sale_relics[0]["sold"] and G.gold >= int(for_sale_relics[0]["price"]):
		_on_relic_clicked(0)
	if not for_sale_weapon.is_empty() and not for_sale_weapon["sold"] and G.gold >= int(for_sale_weapon["price"]):
		_on_weapon_pressed()


class _ShopItem extends Control:
	signal clicked
	var kind := "relic"
	var relic: Dictionary = {}
	var icon_name := "ic_cleanse"
	var title := ""
	var desc := ""
	var price := 0
	var sold := false
	var _hover := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			clicked.emit()

	func _dashed(r: Rect2, col: Color, dash: float = 14.0, gap: float = 10.0) -> void:
		var x := r.position.x
		while x < r.position.x + r.size.x:
			var w: float = minf(dash, r.position.x + r.size.x - x)
			draw_rect(Rect2(x, r.position.y, w, 2), col)
			draw_rect(Rect2(x, r.position.y + r.size.y - 2, w, 2), col)
			x += dash + gap
		var y := r.position.y
		while y < r.position.y + r.size.y:
			var h: float = minf(dash, r.position.y + r.size.y - y)
			draw_rect(Rect2(r.position.x, y, 2, h), col)
			draw_rect(Rect2(r.position.x + r.size.x - 2, y, 2, h), col)
			y += dash + gap

	func _draw() -> void:
		if kind == "empty":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.042, 0.036, 0.72))
			_dashed(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.46, 0.33, 0.22, 0.70))
			UIKit.draw_text_c(self, title, Vector2(size.x * 0.5, size.y * 0.5 - 14), 30, Color("6f5942"))
			UIKit.draw_text_c(self, desc, Vector2(size.x * 0.5, size.y * 0.5 + 26), 20, Color("54463a"))
			return
		if kind == "relic":
			title = relic["name"]
			desc = relic["desc"]
		var affordable: bool = G.gold >= price and not sold
		var fill: Color = Color("34221a") if (_hover and affordable) else Color("221713")
		if sold:
			fill = Color("181412")
		UIKit.draw_panel(self, Rect2(Vector2.ZERO, size), {"fill": fill, "border": UIKit.C["copper_hi"] if (_hover and affordable) else UIKit.C["copper"], "pad": 4, "alpha": 0.97})
		if kind == "relic":
			draw_texture_rect(UIKit.icon(relic["icon"]), Rect2(18, 24, 72, 72), false)
		else:
			draw_texture_rect(UIKit.icon(icon_name), Rect2(18, 24, 72, 72), false)
		var tc: Color = UIKit.C["gold"] if not sold else Color("6a5e52")
		UIKit.draw_text(self, title, Vector2(100, 62), 32, tc)
		var wdesc: String = UIKit.wrap_text(desc, 20, 268.0)
		var ly := 98.0
		for ln in wdesc.split("\n").slice(0, 2):
			UIKit.draw_text(self, ln, Vector2(100, ly), 20, UIKit.C["text_dim"] if not sold else Color("5a5048"))
			ly += 24.0
		# 价格
		var px := size.x - 122
		draw_texture_rect(UIKit.icon("ic_artifact"), Rect2(px, 26, 28, 28), false)
		UIKit.draw_text(self, str(price), Vector2(px + 34, 50), 28, UIKit.C["gold"] if affordable else (Color("6a5e52") if sold else UIKit.C["bad"]))
		if sold:
			UIKit.draw_text(self, "已售出", Vector2(size.x - 120, 140), 24, UIKit.C["bad"])


class _SoldTag extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		# 斜置铜牌“已售出”
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		draw_rect(Rect2(0, c.y - 22, size.x, 44), Color(0.10, 0.07, 0.06, 0.94))
		draw_rect(Rect2(0, c.y - 22, size.x, 3), UIKit.C["copper"])
		draw_rect(Rect2(0, c.y + 19, size.x, 3), UIKit.C["copper"])
		UIKit.draw_text_c(self, "已 售 出", c, 30, Color("d87a5a"))