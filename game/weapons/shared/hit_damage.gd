class_name HitDamage
extends RefCounted

static func apply(target: Object, attack: Dictionary, amount: float, point: Vector2) -> bool:
	if target.has_method(&"take_damage"):
		return target.take_damage(attack, amount, point)
	if target.has_method(&"apply_hit"):
		target.apply_hit(roundi(amount))
		return true
	return false

static func origin(shooter: CharacterBody2D, kind: StringName, allow_self := false) -> Dictionary:
	return {
		"source": shooter.get_instance_id(),
		"team": shooter.get_team_id() if shooter.has_method(&"get_team_id") else -1,
		"kind": kind,
		"allow_self": allow_self,
	}
