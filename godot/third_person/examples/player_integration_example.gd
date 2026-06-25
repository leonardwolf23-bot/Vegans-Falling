extends CharacterBody3D
## Example integration for an existing multiplayer player.
## Copy the relevant parts into your own player script.

@export var move_speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var banana_scene: PackedScene

@onready var camera_rig: ThirdPersonCameraRig = $ThirdPersonCameraRig
@onready var throw_point: Marker3D = $Model/ThrowPoint
@onready var model: Node3D = $Model

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	update_model_visuals()


func update_model_visuals() -> void:
	# WICHTIG: Kein super.update_model_visuals() — CharacterBody3D hat diese Methode nicht.
	var is_local := is_multiplayer_authority()

	# Third person: voller Körper für alle sichtbar (auch für dich selbst).
	if model:
		model.visible = true

	# Alte FPS-Teile ausblenden, falls dein Template die noch hat.
	var fps_arms := get_node_or_null("FPSArms")
	if fps_arms:
		fps_arms.visible = false

	var fps_weapon := get_node_or_null("FPSWeapon")
	if fps_weapon:
		fps_weapon.visible = false

	# Optional: Namensschild nur über anderen Spielern.
	var name_label := get_node_or_null("NameLabel") as Node3D
	if name_label:
		name_label.visible = not is_local

	# Kamera macht das Rig selbst — hier nichts mit cam_holder machen.


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event.is_action_pressed("throw"):
		_request_throw()


func _request_throw() -> void:
	var throw_data := ThrowAim.compute(camera_rig, throw_point)
	if throw_data.direction == Vector3.ZERO:
		return

	if throw_data.blocked:
		return

	throw_banana_rpc.rpc(throw_data.spawn_position, throw_data.direction)


@rpc("any_peer", "call_local", "reliable")
func throw_banana_rpc(spawn_position: Vector3, direction: Vector3) -> void:
	if banana_scene == null:
		return

	var banana := banana_scene.instantiate()
	banana.global_position = spawn_position

	if banana.has_method("launch"):
		banana.launch(direction)
	elif "direction" in banana:
		banana.direction = direction
	elif "linear_velocity" in banana:
		banana.linear_velocity = direction * 12.0

	get_tree().current_scene.add_child(banana)
