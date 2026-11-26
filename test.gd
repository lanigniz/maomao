extends Area2D

enum State { IDLE, SLEEP, REMIND, PLAY, TAILWAG }

# ---------- 导出变量（调试友好） ----------
@export var sleep_interval: float = 60.0   # 无交互后睡眠等待（秒）
@export var wake_duration: float = 10.0    # 睡眠持续时长（秒）
@export var remind_interval: float = 45.0 * 60.0  # 提醒间隔（秒）

# ---------- 内部状态 ----------
var current_state: State = State.IDLE
var idle_timer: Timer
var sleep_timer: Timer
var remind_timer: Timer
var action_map: Dictionary = {}   # 例如：{"idle": ["idle_1","idle_2"], "play": ["play_1"]}

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

# ---------- 初始化 ----------
func _ready():
	# 1. 从 SpriteFrames 中自动构建动画版本映射表
	_build_action_map()
	
	# 2. 配置默认动画
	_play_random_animation("idle", true)  # 空闲默认循环
	animated_sprite.animation_finished.connect(_on_animation_finished)
	
	# 3. 空闲定时器（超时则入睡）
	idle_timer = Timer.new()
	add_child(idle_timer)
	idle_timer.wait_time = sleep_interval
	idle_timer.one_shot = true
	idle_timer.timeout.connect(_go_to_sleep)
	idle_timer.start()
	
	# 4. 睡眠唤醒定时器
	sleep_timer = Timer.new()
	add_child(sleep_timer)
	sleep_timer.one_shot = true
	sleep_timer.timeout.connect(_wake_up)
	
	# 5. 提醒定时器（喝水/活动）
	remind_timer = Timer.new()
	add_child(remind_timer)
	remind_timer.wait_time = remind_interval
	remind_timer.timeout.connect(_send_reminder)
	remind_timer.start()
	
	# 6. 鼠标交互信号
	input_event.connect(_on_click)
	mouse_entered.connect(_on_mouse_enter)
	mouse_exited.connect(_on_mouse_exit)

# ---------- 核心：自动构建动作映射表 ----------
func _build_action_map():
	var all_animations = animated_sprite.sprite_frames.get_animation_names()
	action_map.clear()
	
	for anim_name in all_animations:
		# 按下划线 "_" 分割，例如 "idle_1" -> ["idle", "1"]
		var parts = anim_name.split("_")
		if parts.size() >= 2:
			var action_key = parts[0]  # 取前半部分作为动作类型
			if not action_map.has(action_key):
				action_map[action_key] = []
			action_map[action_key].append(anim_name)
		else:
			# 没有下划线则视为独立动作（仅自身一个版本）
			if not action_map.has(anim_name):
				action_map[anim_name] = []
			action_map[anim_name].append(anim_name)
	
	# 调试输出（可删除）
	print("动作映射表已构建：", action_map)

# ---------- 随机播放动画（核心方法） ----------
func _play_random_animation(action_key: String, loop: bool = false):
	var variants: Array = action_map.get(action_key, [action_key])
	# 若该动作没有变体，则直接使用 action_key 本身（容错）
	if variants.is_empty():
		variants = [action_key]
	
	var chosen = variants.pick_random()  # Godot 4 数组随机取一个
	animated_sprite.play(chosen)
	animated_sprite.set_loop(loop)
	# 可选：重置动画进度，防止卡顿
	animated_sprite.frame = 0
	
	# 调试提示（可删除）
	# print("播放动作: ", action_key, " -> 选中版本: ", chosen)

# ---------- 状态机（设置状态并播放对应动作） ----------
func set_state(new_state: State):
	if current_state == new_state:
		return
	current_state = new_state
	
	match current_state:
		State.IDLE:
			_play_random_animation("idle", true)
			idle_timer.start()  # 重置空闲倒计时
			
		State.SLEEP:
			_play_random_animation("sleep", true)
			sleep_timer.start(wake_duration)
			
		State.REMIND:
			# 播放叫唤动画（非循环），并在结束后自动返回空闲
			_play_random_animation("bark", false)
			# 显示提醒（调用全局提醒组件）
			#Reminder.show_toast("🐾 该起来活动一下啦！")
			# 注意：不要在这里直接 set_state(IDLE)，交给 _on_animation_finished 处理
			
		State.PLAY:
			_play_random_animation("play", false)
			# 交给 _on_animation_finished 返回空闲
			
		State.TAILWAG:
			_play_random_animation("tailwag", false)
			# 交给 _on_animation_finished 返回空闲

# ---------- 定时器回调 ----------
func _go_to_sleep():
	if current_state == State.IDLE:
		set_state(State.SLEEP)

func _wake_up():
	if current_state == State.SLEEP:
		set_state(State.IDLE)

func _send_reminder():
	# 只在空闲或睡眠时提醒，避免打断玩耍
	if current_state in [State.IDLE, State.SLEEP]:
		set_state(State.REMIND)

# ---------- 动画播放完成回调（处理非循环动画） ----------
func _on_animation_finished():
	var current_anim = animated_sprite.animation
	
	# 如果当前动画属于这些非循环动作类别，播放完毕后自动切回空闲
	# 使用 starts_with 匹配动作前缀
	if current_anim.begins_with("play") or \
	   current_anim.begins_with("tailwag") or \
	   current_anim.begins_with("bark") or \
	   current_anim.begins_with("ear_twitch"):
		set_state(State.IDLE)
	
	# 注意：idle 和 sleep 因为设置了循环（loop=true），不会触发 finished 信号
# ---------- 鼠标交互 ----------
func _on_click(viewport, event, shape_idx):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# 单击小狗 -> 摇尾巴（重置空闲计时器）
		if current_state == State.IDLE or current_state == State.SLEEP:
			# 如果正在睡觉，先唤醒再摇尾巴
			if current_state == State.SLEEP:
				_wake_up()
			set_state(State.TAILWAG)
			idle_timer.start()  # 重置空闲倒计时

func _on_mouse_enter():
	# 鼠标悬停 -> 耳朵抖动（不打断当前状态，仅当空闲时）
	if current_state == State.IDLE:
		_play_random_animation("ear_twitch", false)
		# 因为 ear_twitch 是非循环的，会在 _on_animation_finished 中自动返回空闲

func _on_mouse_exit():
	# 鼠标移出，若当前空闲且动画没在播放，恢复普通空闲（但 idle 一直在循环，无需额外操作）
	pass
