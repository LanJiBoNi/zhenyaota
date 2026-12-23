extends Control
## 主控：负责切换界面、输出截图（自动跑测用）

var current: Control = null
var current_name := ""
var params: Dictionary = {}


func _ready() -> void:
	G.main = self
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if OS.has_environment("ZYT_AUTOTEST"):
		add_child(load("res://scripts/autotest.gd").new())
	else:
		goto("title")


func goto(screen_name: String, p: Dictionary = {}) -> void:
	if current != null:
		current.queue_free()
		current = null
	current_name = screen_name
	params = p
	var scr: GDScript = load("res://scripts/screens/%s.gd" % screen_name)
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
	if OS.has_environment("ZYT_FAST"):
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