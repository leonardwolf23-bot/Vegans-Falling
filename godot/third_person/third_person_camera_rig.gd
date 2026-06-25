class_name ThirdPersonCameraRig
extends Node3D
## Third-person camera rig for Godot 4 multiplayer projects.
##
## Drop this script on a child node of your player (CharacterBody3D / RigidBody3D).
## The rig only activates for the locally controlled player (`is_multiplayer_authority()`).
##
## Expected hierarchy (created automatically if missing):
## Player
## └── ThirdPersonCameraRig  (this node)
##     └── SpringArm3D
##         └── Camera3D

@export_group("Mouse Look")
@export var mouse_sensitivity: float = 0.003
@export var pitch_min: float = -1.2
@export var pitch_max: float = 1.0
@export var invert_y: bool = false

@export_group("Camera")
@export var shoulder_height: float = 1.6
@export var spring_length: float = 4.0
@export var fov: float = 70.0
@export var capture_mouse_on_ready: bool = true

@export_group("Collision")
@export_flags_3d_physics var spring_collision_mask: int = 1
@export var spring_collision_margin: float = 0.2

@export_group("Nodes")
@export var spring_arm_path: NodePath
@export var camera_path: NodePath
@export var player_path: NodePath

var _spring_arm: SpringArm3D
var _camera: Camera3D
var _player: Node3D
var _pitch: float = 0.0
var _is_active: bool = false


func _ready() -> void:
	_player = _resolve_player()
	_setup_nodes()
	_apply_local_player_state()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active:
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_player.rotate_y(-motion.relative.x * mouse_sensitivity)

		var pitch_delta := motion.relative.y * mouse_sensitivity
		if invert_y:
			pitch_delta *= -1.0

		_pitch = clamp(_pitch - pitch_delta, pitch_min, pitch_max)
		_spring_arm.rotation.x = _pitch

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_camera() -> Camera3D:
	return _camera


func is_local_player() -> bool:
	return _is_active


## Returns world-space aim data for shooting / throwing.
## Aim direction comes from the camera, not from the player body.
func get_aim_target(max_distance: float = 100.0) -> Dictionary:
	var from := _camera.global_position
	var to := from - _camera.global_transform.basis.z * max_distance

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [_player.get_rid()] if _player is CollisionObject3D else []

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var aim_point: Vector3 = hit.position if hit else to

	return {
		"from": from,
		"to": to,
		"aim_point": aim_point,
		"direction": (aim_point - from).normalized(),
		"hit": hit,
	}


func set_active(active: bool) -> void:
	_is_active = active
	_apply_local_player_state()


func _resolve_player() -> Node3D:
	if player_path != NodePath():
		return get_node(player_path) as Node3D
	return get_parent() as Node3D


func _setup_nodes() -> void:
	position = Vector3.ZERO

	_spring_arm = _get_or_create_spring_arm()
	_camera = _get_or_create_camera()

	_spring_arm.position = Vector3(0.0, shoulder_height, 0.0)
	_spring_arm.spring_length = spring_length
	_spring_arm.collision_mask = spring_collision_mask
	_spring_arm.margin = spring_collision_margin
	_spring_arm.spring_arm_ratio = 0.5

	_camera.fov = fov
	_camera.current = false


func _get_or_create_spring_arm() -> SpringArm3D:
	if spring_arm_path != NodePath():
		return get_node(spring_arm_path) as SpringArm3D

	var existing := get_node_or_null("SpringArm3D") as SpringArm3D
	if existing:
		return existing

	var spring_arm := SpringArm3D.new()
	spring_arm.name = "SpringArm3D"
	add_child(spring_arm)
	return spring_arm


func _get_or_create_camera() -> Camera3D:
	if camera_path != NodePath():
		return get_node(camera_path) as Camera3D

	var existing := _spring_arm.get_node_or_null("Camera3D") as Camera3D
	if existing:
		return existing

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	_spring_arm.add_child(camera)
	return camera


func _apply_local_player_state() -> void:
	var has_authority := _player_has_authority()
	_is_active = has_authority

	_camera.current = has_authority
	_spring_arm.visible = has_authority

	if has_authority and capture_mouse_on_ready:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _player_has_authority() -> bool:
	if _player == null:
		return false

	if _player.has_method("is_multiplayer_authority"):
		return _player.is_multiplayer_authority()

	# Single-player fallback when no multiplayer API is used.
	if not multiplayer.has_multiplayer_peer():
		return true

	return _player.get_multiplayer_authority() == multiplayer.get_unique_id()
