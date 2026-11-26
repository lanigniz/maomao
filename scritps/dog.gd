extends Node2D

enum State{IDLE_1,IDLE_2,SLEEP,SIT_1,SIT_2}
@export var idle_animations = ["standing_1","standing_2"]
@export var sleep_interval: float = 5.0 # 无交互60s后打盹
@export var wake_time: float = 10.0 # 睡眠持续10s

var current_state = State.IDLE_1
var last_state = State.IDLE_1
var duration: Timer
var sleep_timer: Timer
var remind_timer: Timer

var state_arr:Array = [State.IDLE_1,State.SLEEP,State.SIT_1,State.SIT_2]
#var state_arr:Array = [State.IDLE_2,State.IDLE_1]

@onready var animated_sprite = $AnimationPlayer
@onready var collision_shape = CollisionShape2D

## position of click
var click_start_pos := Vector2i.ZERO
## viewport positon when click
var window_start_pos := Vector2i.ZERO

## is dragged
var is_dragged := false

func _ready() -> void:
	randomize()
	animated_sprite.play("standing_1")
	
	# 定时器：空闲检测
	duration = Timer.new()
	add_child(duration)
	duration.wait_time = sleep_interval
	duration.one_shot = true
	duration.timeout.connect(_action_chosen)
	duration.start()
	
	pass
	
	
func _wake_up():
	if current_state == State.SLEEP:
		print("go to idle state")
		set_state(State.IDLE_1)
		
func _action_chosen():
	var chosen = state_arr.pick_random()  # Godot 4 数组随机取一个
	set_state(chosen)

func _process(_delta: float) -> void:
	if is_dragged and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		is_dragged = false
	if is_dragged :
		## current mouse point position
		var mouse_pos = DisplayServer.mouse_get_position()
		## delta between click position 
		var delta = mouse_pos - click_start_pos
		## 窗口拉伸按插值进行移动
		get_window().set_position(window_start_pos + delta)
		
# ----- 状态机核心 -----
func set_state(new_state):
	if current_state == new_state:
		if new_state == State.IDLE_2:
			duration.wait_time = 10.8
		else:
			duration.wait_time = randf_range(10.5,25.0)
		print("in last state and wait time is ",duration.wait_time)
		duration.start()
		return
	last_state = current_state
	current_state = new_state
	match current_state:
		State.IDLE_1:
			if last_state == State.SIT_1:
				animated_sprite.play("sit_1",-1.0,-1.0,true)
			if last_state == State.SIT_2:
				animated_sprite.play("sit_2",-1.0,-1.0,true)
			if last_state == State.SLEEP:
				animated_sprite.play("sleep_1",-1.0,-1.0,true)
			if last_state == State.IDLE_2:
				animated_sprite.play("RESET",1.0,1.0,false)
			animated_sprite.queue("standing_1")
			print("play idle_1")
			duration.wait_time = randf_range(10.5,25.0)
			print("in idle state and wait time is ",duration.wait_time)
			duration.start()
		State.IDLE_2:
			if last_state == State.SIT_1:
				animated_sprite.play("sit_1",-1.0,-1.0,true)
			if last_state == State.SIT_2:
				animated_sprite.play("sit_2",-1.0,-1.0,true)
			if last_state == State.SLEEP:
				animated_sprite.play("sleep_1",-1.0,-1.0,true)
			if last_state == State.IDLE_1:
				animated_sprite.play("RESET",1.0,1.0,false)
			animated_sprite.queue("standing_6")
			print("play idle_2")
			duration.wait_time = randf_range(10.8,10.8)
			print("in idle state and wait time is ",duration.wait_time)
			duration.start()
			pass
		State.SLEEP:
			if last_state == State.SIT_1:
				animated_sprite.play("sit_1",-1.0,-1.0,true)
				animated_sprite.queue("sleep_1")
			if last_state == State.SIT_2:
				animated_sprite.play("sit_2",-1.0,-1.0,true)
				animated_sprite.queue("sleep_1")
			if last_state == State.IDLE_1:
				animated_sprite.play("sleep_1")
			if last_state == State.IDLE_2:
				animated_sprite.play("sleep_1")
			animated_sprite.queue("sleeping_1")
			duration.wait_time = randf_range(16,35.0)
			print("in sleep state and wait time is ",duration.wait_time)
			duration.start()
		State.SIT_1:	
			if last_state == State.SLEEP:
				animated_sprite.play("sleep_1",-1.0,-1.0,true)
				animated_sprite.queue("sit_1")
			if last_state == State.SIT_2:
				animated_sprite.play("sit_2",-1.0,-1.0,true)
				animated_sprite.queue("sit_1")
			if last_state == State.IDLE_1:
				animated_sprite.play("sit_1")
			if last_state == State.IDLE_2:
				animated_sprite.play("sit_1")
			animated_sprite.queue("sitting_1")
			duration.wait_time = randf_range(15.5,35.0)
			print("in sit_1 state and wait time is ",duration.wait_time)
			duration.start()
		State.SIT_2:	
			if last_state == State.SLEEP:
				animated_sprite.play("sleep_1",-1.0,-1.0,true)
				animated_sprite.queue("sit_2")
			if last_state == State.SIT_1:
				animated_sprite.play("sit_1",-1.0,-1.0,true)
				animated_sprite.queue("sit_2")
			if last_state == State.IDLE_1:
				animated_sprite.play("sit_2")
			if last_state == State.IDLE_2:
				animated_sprite.play("sit_2")
			animated_sprite.queue("sitting_2")
			duration.wait_time = randf_range(10.5,25.0)
			print("in sit_2 state and wait time is ",duration.wait_time)
			duration.start()

	

@warning_ignore("unused_parameter")
func _on_area_2d_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	## 鼠标按钮事件
	if event is InputEventMouseButton:
		## 鼠标左键
		if event.button_index == MOUSE_BUTTON_LEFT:
			## 点击
			if event.pressed:
				## 设置为拖拽状态
				is_dragged = true
				## 获取鼠标当前位置
				click_start_pos = DisplayServer.mouse_get_position()
				## 获取窗口位置
				window_start_pos = get_window().get_position()
			## 释放
			else:
				is_dragged = false
