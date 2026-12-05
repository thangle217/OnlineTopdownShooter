extends Camera2D

@export var reference_view_size := Vector2(1536, 640)


func _ready() -> void:
	get_viewport().size_changed.connect(_update_zoom)
	_update_zoom()


func _update_zoom() -> void:
	var viewport_size := get_viewport_rect().size
	var fit := minf(viewport_size.x / reference_view_size.x, viewport_size.y / reference_view_size.y)
	zoom = Vector2.ONE * fit
