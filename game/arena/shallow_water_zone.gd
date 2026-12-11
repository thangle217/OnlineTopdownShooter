class_name ShallowWaterZone
extends Area2D
## Vùng nước nông: cho phép nhân vật đi qua nhưng giảm tốc độ di chuyển.

@export_range(0.1, 1.0, 0.05) var speed_multiplier := 0.80


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method(&"enter_shallow_water"):
		body.call(&"enter_shallow_water", self, speed_multiplier)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method(&"exit_shallow_water"):
		body.call(&"exit_shallow_water", self)
