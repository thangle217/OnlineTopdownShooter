@tool
extends RefCounted
## Empty loadout and wheel icons, in a shared 36 × 32 design space.
## An item with an inventory texture always replaces the entire silhouette.
const EDGE := Color("#0c1927")
const INSET := Color("#2b4054")
const DARK := Color("#506a81")
const STEEL := Color("#87a3b9")
const LIGHT := Color("#bfd5e5")
const GLINT := Color("#d8edf5")


static func draw_on(canvas: Control, kind: int, center: Vector2, scale: float) -> void:
	var origin := center.round()
	var zoom := Vector2.ONE * scale
	match kind:
		0:
			canvas.draw_set_transform(origin + Vector2.UP * scale, -0.27, zoom)
			_pistol(canvas)
		10:
			canvas.draw_set_transform(origin, -0.53, zoom)
			_rifle(canvas)
		1:
			canvas.draw_set_transform(origin, -PI / 4.0, zoom)
			_knife(canvas)
		2:
			canvas.draw_set_transform(origin + Vector2(-4, -1) * scale, -0.29, zoom)
			_card(canvas, false)
			canvas.draw_set_transform(origin + Vector2(3, 1) * scale, 0.14, zoom)
			_card(canvas, true)
		3:
			canvas.draw_set_transform(origin, 0.38, zoom)
			_grenade(canvas)
	canvas.draw_set_transform(Vector2.ZERO)


static func _face(c: Control, xy: Array, fill: Color, rim: Color = EDGE, width := 1.1) -> void:
	var p := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		p.append(Vector2(xy[i], xy[i + 1]))
	c.draw_colored_polygon(p, fill)
	if width > 0:
		p.append(p[0])
		c.draw_polyline(p, rim, width, true)


static func _line(c: Control, x: float, y: float, u: float, v: float, ink: Color, width := 1.0) -> void:
	c.draw_line(Vector2(x, y), Vector2(u, v), ink, width, true)


static func _pistol(c: Control) -> void:
	# Recessed grip, trigger guard and a bright, uninterrupted slide.
	_face(c, [-10,-3, 4,-3, 1,3, -5,3, -9,11, -16,11, -10,0], STEEL)
	_face(c, [-6,-1, 2,-1, 0,2, -6,2], EDGE, EDGE, 0)
	_face(c, [-10,1, -6,1, -10,9, -14,9], INSET, INSET, 0)
	for y in [3, 5, 7]:
		_line(c, -9 - y * 0.5, y, -7 - y * 0.5, y, STEEL)
	_face(c, [-13,-5, -11,-8, 14,-8, 14,-2, 10,-2, 8,0, -12,0], STEEL)
	_line(c, -11,-7, 13,-7, LIGHT, 1.7)
	_line(c, -11,-2, 12,-2, DARK, 1.6)
	_line(c, 0,-4.5, 11,-4.5, INSET, 1.4)
	for x in [-10,-7,-4]:
		_line(c, x,-3, x + 1,-6, INSET, 1.4)
	_line(c, 10,-9, 13,-9, GLINT, 1.6)


static func _rifle(c: Control) -> void:
	# Shoulder stock and curved magazine read separately from the long barrel.
	_face(c, [-18,-3, -12,-3, -9,-1, -8,2, -14,3, -18,6], STEEL)
	_line(c, -17,-2, -17,4, LIGHT, 1.4)
	_face(c, [-8,1, -4,1, -7,8, -11,8], DARK, STEEL, 1)
	_face(c, [-1,1, 4,1, 5,6, 8,9, 4,11, 0,7], STEEL)
	_line(c, 1,4, 3,8, INSET, 1.3)
	_line(c, 3,10, 7,8, LIGHT, 1.4)
	_line(c, 7,-1, 18,-1, EDGE, 4)
	_line(c, 7,-1, 18,-1, LIGHT, 1.7)
	_line(c, 16,-1, 19,-1, STEEL, 3.5)
	_face(c, [-10,-4, 9,-4, 10,-2, 9,1, 0,1, -2,3, -9,3], STEEL)
	_face(c, [-9,-3, -2,-3, -2,1, -9,1], DARK, DARK, 0)
	_line(c, -9,-4, 9,-4, LIGHT, 1.25)
	_line(c, -7,-1, -4,-1, GLINT, 1.3)
	for x in [1, 4, 7]:
		_line(c, x,-2.5, x - 0.5,0, INSET, 1.4)
	_face(c, [-7,-4, -6,-8, -2,-8, 0,-4], INSET, STEEL, 1.3)
	_line(c, -5,-7, -3,-7, GLINT, 1.2)


static func _knife(c: Control) -> void:
	_face(c, [-17,-2, -15,-3, -4,-3, -4,3, -15,3, -17,2], DARK, STEEL)
	for x in [-14, -11, -8]:
		_line(c, x - 1,2, x + 1,-2, INSET, 1.5)
	_line(c, -16,-2, -16,2, LIGHT, 1.5)
	_face(c, [-4,-4, 8,-4, 18,-1, 11,3, 7,4, -4,4], STEEL)
	_face(c, [-3,1, 7,1, 17,-1, 10,3, -3,3], GLINT, GLINT, 0)
	_line(c, -2,-1.5, 8,-1.5, INSET, 1.6)
	_line(c, -5,-6, -5,6, EDGE, 4.3)
	_line(c, -5,-6, -5,6, LIGHT, 2.3)


static func _card(c: Control, front: bool) -> void:
	_face(c, [-8,-9, -6,-11, 6,-11, 8,-9, 8,9, 6,11, -6,11, -8,9], INSET if front else DARK, LIGHT if front else STEEL, 1.5)
	if not front:
		return
	_face(c, [0,-8, 2,-2, 6,0, 2,2, 0,8, -2,2, -6,0, -2,-2], GLINT, GLINT, 0)
	_face(c, [0,-3, 1.5,0, 0,3, -1.5,0], DARK, DARK, 0)
	for side in [-1, 1]:
		for y in [-1, 1]:
			_line(c, side * 5, y * 6, side * 5, y * 8, STEEL, 1.4)
			_line(c, side * 5, y * 8, side * 3, y * 8, STEEL, 1.4)


static func _grenade(c: Control) -> void:
	# Ring, safety lever and a segmented, rounded shell.
	c.draw_arc(Vector2(-6,-10), 3.3, 0, TAU, 18, LIGHT, 1.45, true)
	_face(c, [-4,-11, 5,-11, 11,-5, 12,4, 10,4, 9,-4, 4,-8, 3,-5, -4,-5], STEEL)
	_line(c, -3,-10, 5,-10, GLINT, 1.3)
	_face(c, [-5,-6, 4,-6, 8,-2, 8,6, 5,11, 2,13, -4,13, -9,7, -9,-1], DARK, STEEL, 1.2)
	_face(c, [-5,-5, 3,-5, 7,0, 6,4, -7,5, -8,-1], STEEL, STEEL, 0)
	_line(c, -8,0, 7,0, INSET, 1.6)
	_line(c, -8,5, 7,5, INSET, 1.6)
	_line(c, -6,9, 5,9, INSET, 1.3)
	for x in [-4, 2]:
		_line(c, x,-5, x,10, INSET, 1.5)
	_line(c, -2,-4, 1,-4, GLINT, 1.6)
	_line(c, -7,-1, -5,-4, LIGHT, 1.4)
