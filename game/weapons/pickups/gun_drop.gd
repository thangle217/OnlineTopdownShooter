class_name GunDrop
extends Node2D

const GROUP := &"gun_drops"
const PICKUP_DISTANCE := 145.0
const PLAYER_DROP_LIFETIME := 180.0

signal taken

var gun: Gun
var _highlighted := false


static func place(parent: Node2D, world_position: Vector2, payload: Gun, lifetime := 0.0) -> GunDrop:
	var drop := GunDrop.new()
	drop.gun = payload
	drop.position = parent.to_local(world_position)
	drop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drop.z_index = 4
	drop.add_to_group(GROUP)
	parent.add_child(drop)
	if payload.get_parent() == null:
		drop.add_child(payload)
	else:
		payload.reparent(drop, false)
	payload.holster()
	if lifetime > 0.0:
		drop.get_tree().create_timer(lifetime, false).timeout.connect(drop.queue_free)
	return drop


func take_into(slots: Node2D) -> Gun:
	if gun == null or is_queued_for_deletion():
		return null
	var payload := gun
	gun = null
	payload.reparent(slots, false)
	queue_free()
	taken.emit()
	return payload


func set_highlighted(value: bool) -> void:
	_highlighted = value
	queue_redraw()


func _draw() -> void:
	if is_instance_valid(gun):
		ItemDrop.draw_icon(self, gun.definition, _highlighted)
