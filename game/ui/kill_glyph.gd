extends RefCounted
## Single-colour silhouettes in a 32 × 18 box. Gun variants share their class glyph.
enum Kind { NONE, PISTOL, RIFLE, SNIPER, SMG, SHOTGUN, LAUNCHER, FLAME, MINIGUN, KNIFE, FRAG, SMOKE, BLAST, ICE, SPELL, WORLD }
const GUN := [Kind.PISTOL, Kind.RIFLE, Kind.SNIPER, Kind.SMG, Kind.SHOTGUN, Kind.LAUNCHER, Kind.FLAME]


static func classify(item: ItemDefinition) -> Kind:
	if item is GunDefinition:
		return GUN[item.gun_type]
	if item is MeleeDefinition:
		return Kind.KNIFE
	if item is GrenadeDefinition:
		return Kind.FRAG if item.kind == GrenadeDefinition.Kind.FRAG else Kind.SMOKE
	if item is SpellCardDefinition:
		match item.effect:
			SpellCardDefinition.Effect.ICE_WALL: return Kind.ICE
			SpellCardDefinition.Effect.EXPLOSION: return Kind.BLAST
		return Kind.SPELL
	return Kind.WORLD


static func draw(canvas: Control, kind: Kind, opacity: float) -> void:
	var ink := Color(Color.WHITE, opacity)
	match kind:
		Kind.PISTOL:
			_shape(canvas, ink, [6,3, 9,3, 9,1, 11,1, 11,3, 23,3, 23,1, 25,1, 25,7, 21,7, 21,9, 12,9, 10,17, 5,17, 8,8, 6,8])
			canvas.draw_polyline([Vector2(12,12),Vector2(16,12),Vector2(17,9)], ink, 1.5)
		Kind.RIFLE:
			_shape(canvas, ink, [0,6, 8,6, 9,4, 21,4, 21,5, 24,5, 24,9, 19,9, 22,15, 18,17, 15,10, 12,10, 10,15, 7,15, 9,9, 6,9, 0,13])
			canvas.draw_rect(Rect2(24,6,8,2), ink)
			canvas.draw_rect(Rect2(26,3,2,3), ink)
			canvas.draw_rect(Rect2(11,1,6,2), ink)
		Kind.SNIPER:
			_shape(canvas, ink, [0,7, 20,7, 20,10, 11,10, 10,14, 7,14, 8,10, 0,13])
			canvas.draw_rect(Rect2(20,7,12,1.5), ink)
			canvas.draw_rect(Rect2(30,6,2,4), ink)
			_shape(canvas, ink, [7,2, 15,2, 18,1, 18,6, 15,5, 13,5, 13,7, 10,7, 10,5, 7,5])
			canvas.draw_line(Vector2(18,10),Vector2(22,15),ink,1.5)
		Kind.SMG:
			_shape(canvas, ink, [5,5, 10,5, 10,3, 13,3, 13,5, 21,5, 21,3, 23,3, 23,5, 25,5, 25,10, 21,10, 21,13, 18,13, 18,10, 14,10, 14,17, 9,17, 9,10, 5,10])
			canvas.draw_rect(Rect2(25,6,4,2),ink)
		Kind.SHOTGUN:
			_shape(canvas, ink, [0,12, 9,7, 14,7, 14,11, 9,11, 1,16])
			canvas.draw_rect(Rect2(8,4,24,3), ink)
			canvas.draw_rect(Rect2(16,8,11,3), ink)
		Kind.LAUNCHER, Kind.FLAME, Kind.MINIGUN:
			canvas.draw_rect(Rect2(2,5,12,7),ink)
			canvas.draw_rect(Rect2(5,12,4,4),ink)
			canvas.draw_rect(Rect2(6,2,7,2),ink)
			if kind == Kind.MINIGUN:
				for i in 3:
					canvas.draw_rect(Rect2(14,5+i*3,17,2),ink)
				canvas.draw_rect(Rect2(26,4,2,10),ink)
			elif kind == Kind.LAUNCHER:
				canvas.draw_circle(Vector2(16,11),6,ink)
				canvas.draw_rect(Rect2(14,5,14,4),ink)
				canvas.draw_rect(Rect2(27,4,2,6),ink)
			else:
				canvas.draw_rect(Rect2(14,7,7,2),ink)
				_shape(canvas, ink,[22,8, 26,5, 25,1, 30,5, 31,10, 27,15, 27,11, 24,12])
		Kind.KNIFE:
			_shape(canvas, ink,[10,10, 31,1, 27,7, 12,13])
			canvas.draw_line(Vector2(2,16),Vector2(11,12),ink,3)
			canvas.draw_line(Vector2(8,7),Vector2(13,17),ink,2)
		Kind.FRAG, Kind.SMOKE:
			canvas.draw_rect(Rect2(12,1,8,3),ink)
			canvas.draw_polyline([Vector2(20,2), Vector2(23,4), Vector2(25,9)],ink,1.8)
			if kind == Kind.FRAG:
				_shape(canvas, ink, [13,5, 19,5, 22,8, 22,14, 19,17, 13,17, 10,14, 10,8])
			else:
				canvas.draw_rect(Rect2(11,5,10,4),ink)
				canvas.draw_rect(Rect2(11,11,10,6),ink)
		Kind.ICE:
			_shape(canvas,ink,[12,7, 16,0, 20,7, 18,17, 14,17])
			_shape(canvas,ink,[6,5, 11,9, 13,17, 9,15])
			_shape(canvas,ink,[26,5, 21,9, 19,17, 23,15])
		Kind.BLAST:
			_shape(canvas,ink,[5,2, 13,6, 16,0, 19,6, 27,2, 23,9, 30,13, 20,13, 20,17, 15,14, 9,17, 10,12, 2,12, 9,9])
		Kind.SPELL:
			canvas.draw_rect(Rect2(10,1,12,16), ink, false, 2)
			_shape(canvas,ink,[13,9,16,4,19,9,16,14])
		_:
			canvas.draw_line(Vector2(10,3),Vector2(22,15),ink,3)
			canvas.draw_line(Vector2(22,3),Vector2(10,15),ink,3)


static func _shape(canvas: Control, ink: Color, xy: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i+1]))
	canvas.draw_colored_polygon(points, ink)
