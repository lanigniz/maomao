extends Node2D


func _ready() -> void:
	var window = get_window()
# 窗口无边框/置顶/透明/不可调整大小
	window.borderless = true
	window.always_on_top = true
	window.transparent_bg = true
	window.size = Vector2(70,70)

# 背景鼠标可穿透
	window.mouse_passthrough = true

#	window.mode = Window.MODE_MINIMIZED
#	window.set_flag(Window.MODE_MINIMIZED,true)




#感情陪伴,
#1) 摸头,或者鼠标靠近 摇尾巴
#2) 长时间无互动就趴下打盹
#拟真行为
#1) 随机伸懒腰,追尾巴,闻地板
#思念机制
#1) 离开屏幕一段时间,回来小狗会转圈叼来虚拟礼物
