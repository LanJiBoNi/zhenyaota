extends Node
## 演出录屏脚本（配 --write-movie 使用，不进正常游戏流程）
## ZYT_MOVIE=draw_fly|boss_phase|result 选段，录完自行 quit。
## 示例：
##   $env:ZYT_MOVIE='draw_fly'
##   godot --path . --position 7000,4200 --windowed --resolution 1920x1080 `
##         --write-movie tools\_movie.avi --fixed-fps 30 --quit-after 260
## 输出为 MJPEG AVI，再用 ffmpeg 转 mp4（tools\_movie.ps1 已封装）。

const CHAR_ID := "qingfeng"


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var clip := OS.get_environment("ZYT_MOVIE")
	G.clear_save()
	G.reset_progress()
	G.new_run(CHAR_ID)
	print("[MOVIE] clip=", clip)
	match clip:
		"boss_phase":
			await _clip_boss_phase()
		"result":
			await _clip_result()
		_:
			await _clip_draw_fly()
	await _wait(0.3)
	print("[MOVIE] done ", clip)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _enter_battle(enemy_id: String) -> void:
	G.pending_enemy = enemy_id
	G.hp = G.max_hp
	G.main.goto("battle")
	await _wait(1.1)


## 找一张可打出的牌；prefer_attack 时优先攻击牌，找不到就退化成任意可打牌
func _playable(prefer_attack: bool) -> int:
	var bl = G.main.current.logic
	var any := -1
	for i in bl.hand.size():
		if not bl.can_play(i):
			continue
		var c: Dictionary = bl.hand[i]
		if str(c.get("type", "")) == "attack":
			return i
		if any < 0:
			any = i
	if prefer_attack and any >= 0:
		return any
	return any


## 出牌飞走：手牌扇面 → 抬起 → 飞出 → 命中飘字
func _clip_draw_fly() -> void:
	await _enter_battle("funang")
	G.main.current.test_fill_hand(7)
	await _wait(1.0)
	var i := _playable(true)
	G.main.current.test_hover(i)
	await _wait(0.6)
	G.main.current._play_index(i)
	await _wait(1.7)
	G.main.current.test_hover(-1)
	await _wait(0.5)


## 往手里塞一张必定能打的攻击牌再打出去（保证二阶段/终结一击一定发生）
func _play_injected(card_id: String) -> void:
	var b: Control = G.main.current
	var bl = b.logic
	bl.hand.insert(0, {"id": card_id})
	b.rebuild_hand()
	b.refresh_all()
	await _wait(0.4)
	b._play_index(0)


## 塔主二阶段：把血压到阈值前，用一张重击跨过 45%
func _clip_boss_phase() -> void:
	await _enter_battle("boss_blood")
	var bl = G.main.current.logic
	bl.enemy_hp = int(float(bl.enemy_max_hp) * 0.47)
	G.main.current.plaque.queue_redraw()
	await _wait(0.9)
	await _play_injected("duan_yue")
	await _wait(2.8)


## 结算：终局一击 → 胜利结算天光
func _clip_result() -> void:
	# 按「第 6 岛 · 第 3 位 · 岛主」布置，胜利后才会走结算而不是战利品
	G.floor_no = 6
	G.slot = 3
	G.pending_kind = "boss"
	G.pending_spirit = {"fire": 3, "metal": 2}
	await _enter_battle("boss_blood")
	var bl = G.main.current.logic
	bl.enemy_hp = 6
	G.main.current.plaque.queue_redraw()
	await _wait(0.8)
	await _play_injected("duan_yue")
	await _wait(1.4)
	await _wait(3.0)
