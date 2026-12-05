extends CanvasLayer

@export var player: PlayerPawn
@export var dummy: PlaytestDummy

@onready var weapon: Label = $Panel/Margin/Rows/Weapon
@onready var target: Label = $Panel/Margin/Rows/Target

var _gun: Gun


func _ready() -> void:
	if player != null:
		player.equipped_gun_changed.connect(_bind_gun)
		_bind_gun(player.equipped_gun)
	if dummy != null:
		dummy.health_changed.connect(_update_target)
		_update_target(dummy.health, dummy.max_health)


func _bind_gun(gun: Gun) -> void:
	if _gun != null:
		_gun.ammo_changed.disconnect(_update_weapon)
	_gun = gun
	if _gun != null:
		_gun.ammo_changed.connect(_update_weapon)
	_update_weapon()


func _update_weapon() -> void:
	if _gun == null:
		weapon.text = "Chưa trang bị"
		return
	weapon.text = "%d   %s     %d / %d" % [
		player.equipped_slot + 1, _gun.definition.display_name, _gun.magazine_ammo, _gun.reserve_ammo,
	]
	if _gun.is_reloading():
		weapon.text += "    Đang nạp"


func _update_target(health: int, maximum: int) -> void:
	if health == 0:
		target.text = "Dummy đang hồi phục"
	else:
		target.text = "Dummy   %d / %d HP" % [health, maximum]
