extends Area3D

@export_group("Data Tantangan")
@export var quest_id: String = "forest_01"
@export var quest_title: String = "Gerbang Logika Dasar"
@export_multiline var question_text: String = "Manakah tipe data yang hanya menyimpan nilai benar (true) atau salah (false)?"
@export var option_a: String = "A. Integer"
@export var option_b: String = "B. Boolean"
@export var option_c: String = "C. String"
@export_enum("A", "B", "C") var correct_answer: String = "B"
@export var xp_reward: int = 100

@onready var prompt_label: Label = $"../CanvasLayer/InteractPrompt"
@onready var stats_label: Label = $"../CanvasLayer/StatsLabel"
@onready var touch_controls: Control = $"../CanvasLayer/TouchControls"
@onready var btn_interact: TouchScreenButton = $"../CanvasLayer/TouchControls/BtnInteract"
@onready var quiz_panel: Panel = $"../CanvasLayer/QuizPanel"
@onready var title_label: Label = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/TitleLabel"
@onready var question_label: Label = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/QuestionLabel"
@onready var btn_a: Button = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/OptionA"
@onready var btn_b: Button = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/OptionB"
@onready var btn_c: Button = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/OptionC"
@onready var feedback_label: Label = $"../CanvasLayer/QuizPanel/VBoxContainer/MarginContainer/VBoxContainer/FeedbackLabel"
@onready var player: CharacterBody3D = $"../Player"

var player_in_range: bool = false
var is_completed: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if prompt_label:
		prompt_label.visible = false
	if quiz_panel:
		quiz_panel.visible = false
	if btn_interact:
		btn_interact.visible = false

func _on_body_entered(body: Node3D) -> void:
	if body.name == "Player":
		player_in_range = true
		if prompt_label:
			prompt_label.text = "Selesai!" if is_completed else "Tekan [E] / Ketuk - " + quest_title
			prompt_label.visible = true
		if btn_interact and not is_completed:
			btn_interact.visible = true

func _on_body_exited(body: Node3D) -> void:
	if body.name == "Player":
		player_in_range = false
		if prompt_label:
			prompt_label.visible = false
		if btn_interact:
			btn_interact.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and not is_completed and not quiz_panel.visible:
		if event.is_action_pressed("interact"):
			_open_quiz()

func _open_quiz() -> void:
	_disconnect_buttons()
	btn_a.pressed.connect(func(): _check_answer("A"))
	btn_b.pressed.connect(func(): _check_answer("B"))
	btn_c.pressed.connect(func(): _check_answer("C"))
	
	title_label.text = quest_title
	question_label.text = question_text
	btn_a.text = option_a
	btn_b.text = option_b
	btn_c.text = option_c
	feedback_label.text = ""
	
	prompt_label.visible = false
	if touch_controls:
		touch_controls.visible = false
	quiz_panel.visible = true
	
	if player:
		player.can_move = false
		if not player.is_mobile:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _check_answer(selected: String) -> void:
	if selected == correct_answer:
		feedback_label.text = "Benar! +" + str(xp_reward) + " XP"
		is_completed = true
		if stats_label:
			stats_label.text = "XP: " + str(xp_reward) + " | Quest Selesai: 1"
		await get_tree().create_timer(1.2).timeout
		_close_quiz()
	else:
		feedback_label.text = "Kurang tepat, coba pilih jawaban lain!"

func _close_quiz() -> void:
	quiz_panel.visible = false
	if touch_controls:
		touch_controls.visible = true
	if btn_interact:
		btn_interact.visible = false
	if player:
		player.can_move = true
		if not player.is_mobile:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _disconnect_buttons() -> void:
	for btn in [btn_a, btn_b, btn_c]:
		for conn in btn.pressed.get_connections():
			btn.pressed.disconnect(conn.callable)
