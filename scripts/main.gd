extends Control
## 主控：负责切换界面、输出截图（自动跑测用）

const SCREENS: Dictionary = {
	"title": preload("res://scripts/screens/title.gd"),
	"charselect": preload("res://scripts/screens/charselect.gd"),
	"map": preload("res://scripts/screens/map.gd"),
	"battle": preload("res://scripts/screens/battle.gd"),
	"reward": preload("res://scripts/screens/reward.gd"),
	"event": preload("res://scripts/screens/event.gd"),
	"shop": preload("res://scripts/screens/shop.gd"),
	"rest": preload("res://scripts/screens/rest.gd"),
	"chest": preload("res://scripts/screens/chest.gd"),
	"result": preload("res://scripts/screens/result.gd"),
	"codex": preload("res://scripts/screens/codex.gd"),
	"meta": preload("res://scripts/screens/meta.gd"),
}

var current: Control = null
var current_name := ""
var params: Dictionary = {}
var _fast: bool = false


func _ready() -> void:
	G.main = self
	_fast = OS.has_environment("ZYT_FAST")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 无边框窗口 + 自绘像素标题条：暂缓启用（等游戏内分辨率/窗口设置一起做）
	# 需要时设环境变量 ZYT_CUSTOM_CHROME=1 再打开
	if OS.get_environment("ZYT_CUSTOM_CHROME") == "1":
		add_child(WindowChrome.new())
	if OS.has_environment("ZYT_MOVIE"):
		add_child(load("res://test/_movie.gd").new())
	elif OS.has_environment("ZYT_AUTOTEST"):
		add_child(load("res://scripts/autotest.gd").new())
	else:
		if OS.has_environment("ZYT_SCREEN"):
			goto(OS.get_environment("ZYT_SCREEN"))
		else:
			goto("title")
		if OS.has_environment("ZYT_SCREEN_SHOT"):
			call_deferred("_auto_shot")


func _auto_shot() -> void:
	await get_tree().create_timer(1.0).timeout
	await shot(OS.get_environment("ZYT_SCREEN_SHOT"))
	get_tree().quit()


func goto(screen_name: String, p: Dictionary = {}) -> void:
	if current != null:
		current.queue_free()
		current = null
	current_name = screen_name
	params = p
	var scr: GDScript = SCREENS.get(screen_name, null)
	if scr == null:
		push_error("screen script missing: " + screen_name)
		return
	var s: Control = scr.new()
	if s == null:
		push_error("screen instantiate failed: " + screen_name)
		return
	s.position = Vector2.ZERO
	s.size = Vector2(1920, 1080)
	s.set("params", p)
	add_child(s)
	current = s
	# 轻微淡入（自动跑测加速模式下直接显示，避免截图落在淡入中途）
	if _fast:
		s.modulate.a = 1.0
	else:
		s.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(s, "modulate:a", 1.0, 0.18)


func shot(file_name: String) -> void:
	var dir := OS.get_environment("ZYT_SHOT")
	if dir == "":
		dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(file_name))
	print("[SHOT] ", file_name)