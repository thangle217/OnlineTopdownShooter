@tool
extends Node2D

@export var character: CharacterPoses:
	set(value):
		character = value
		_refresh()
@export var weapon: GunDefinition:
	set(value):
		if weapon != null and weapon.changed.is_connected(_refresh):
			weapon.changed.disconnect(_refresh)
		weapon = value
		if weapon != null:
			weapon.changed.connect(_refresh)
		_refresh()

@onready var body: Sprite2D = $Body
@onready var front: Sprite2D = $FrontHand
@onready var gun: Sprite2D = $Weapon


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready() or character == null or weapon == null:
		return
	var pose := character.for_gun(weapon.gun_type)
	body.texture = pose.body
	front.texture = pose.front_hand
	preload("res://game/player/poses/head_layer.gd").update(body, front, weapon)
	gun.texture = weapon.held_texture
	gun.self_modulate = weapon.held_tint
	gun.position = weapon.held_origin(pose.grip)
	gun.scale = Vector2.ONE * weapon.held_texture_scale
	queue_redraw()


func _draw() -> void:
	if character == null or weapon == null:
		return
	var pose := character.for_gun(weapon.gun_type)
	var points := [pose.grip, pose.support_hand, weapon.muzzle_at(pose.grip)]
	var colors := [Color.GREEN_YELLOW, Color.SKY_BLUE, Color.ORANGE]
	for index in points.size():
		var point: Vector2 = points[index]
		draw_line(point - Vector2(2, 0), point + Vector2(2, 0), colors[index], 0.35)
		draw_line(point - Vector2(0, 2), point + Vector2(0, 2), colors[index], 0.35)
