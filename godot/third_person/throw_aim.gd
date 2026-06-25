class_name ThrowAim
extends RefCounted
## Utility for third-person throwing / shooting.
##
## Aim direction comes from the camera.
## Projectile spawn position comes from a Marker3D on the player model (hand, etc.).


static func compute(
	camera_rig: ThirdPersonCameraRig,
	throw_point: Node3D,
	max_distance: float = 100.0,
	collision_mask: int = 0xFFFFFFFF,
	exclude: Array[RID] = []
) -> Dictionary:
	var aim := camera_rig.get_aim_target(max_distance)
	var spawn_pos := throw_point.global_position
	var direction := (aim.aim_point - spawn_pos).normalized()

	var blocked := false
	if direction != Vector3.ZERO:
		var query := PhysicsRayQueryParameters3D.create(spawn_pos, aim.aim_point)
		query.collision_mask = collision_mask
		query.exclude = exclude

		var hit := camera_rig.get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			var target_distance := spawn_pos.distance_to(aim.aim_point)
			var hit_distance := spawn_pos.distance_to(hit.position)
			blocked = hit_distance < target_distance - 0.1

	return {
		"spawn_position": spawn_pos,
		"direction": direction,
		"aim_point": aim.aim_point,
		"blocked": blocked,
		"camera_hit": aim.hit,
	}


static func compute_from_nodes(
	camera: Camera3D,
	throw_point: Node3D,
	player: Node3D,
	max_distance: float = 100.0
) -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * max_distance

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if player is CollisionObject3D:
		query.exclude = [player.get_rid()]

	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var aim_point: Vector3 = hit.position if hit else to
	var spawn_pos := throw_point.global_position

	return {
		"spawn_position": spawn_pos,
		"direction": (aim_point - spawn_pos).normalized(),
		"aim_point": aim_point,
		"blocked": false,
		"camera_hit": hit,
	}
