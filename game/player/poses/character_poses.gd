@tool
class_name CharacterPoses
extends Resource

## Same order as GunDefinition.GunType.
@export var gun_poses: Array[HoldPose]
@export var empty: HoldPose
@export var knife: HoldPose

func for_gun(gun_type: int) -> HoldPose:
	if gun_type >= 0 and gun_type < gun_poses.size() and gun_poses[gun_type] != null:
		return gun_poses[gun_type]
	return empty
