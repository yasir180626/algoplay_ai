extends CharacterBody3D

@export_group("Movement Settings")
@export var walk_speed: float = 5.0
@export var run_speed: float = 8.5
@export var jump_velocity: float = 5.5
@export var rotation_speed: float = 10.0

@export_group("Camera Settings")
@export var mouse_sensitivity: float = 0.003
@export var min_pitch: float = -60.0
@export var max_pitch: float = 35.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var character_model: Node3D = $player_character
@onready var anim_player: AnimationPlayer = $player_character/AnimationPlayer

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_redirect_animation_tracks()
	_play_anim("mixamo_com") # idle

func _redirect_animation_tracks() -> void:
	if not anim_player:
		return
	for anim_name in anim_player.get_animation_list():
		var anim := anim_player.get_animation(anim_name)
		for i in range(anim.get_track_count()):
			var path_str := String(anim.track_get_path(i))
			path_str = path_str.replace("Armature_001/", "Armature/")
			path_str = path_str.replace("Armature_002/", "Armature/")
			path_str = path_str.replace("Armature_003/", "Armature/")
			anim.track_set_path(i, NodePath(path_str))
			
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		spring_arm.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotation.x -= event.relative.y * mouse_sensitivity
		spring_arm.rotation.x = clamp(
			spring_arm.rotation.x,
			deg_to_rad(min_pitch),
			deg_to_rad(max_pitch)
		)
	
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := Basis(Vector3.UP, spring_arm.rotation.y)
	var direction := (cam_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	var is_running := Input.is_action_pressed("run")
	var current_speed := run_speed if is_running else walk_speed

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		var target_angle := atan2(direction.x, direction.z)
		character_model.rotation.y = lerp_angle(character_model.rotation.y, target_angle, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	move_and_slide()
	_update_animation(direction, is_running)

func _update_animation(direction: Vector3, is_running: bool) -> void:
	if not is_on_floor():
		_play_anim("mixamo_com_001") # jump
	elif direction.length() > 0.1:
		if is_running:
			_play_anim("mixamo_com_002") # run
		else:
			_play_anim("mixamo_com_003") # walk
	else:
		_play_anim("mixamo_com") # idle

func _play_anim(anim_name: String) -> void:
	if anim_player and anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name, 0.2)
