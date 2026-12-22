extends Control
## Local player's aim only. All geometry is in world units until the final HUD projection.
const FONT := MatchHud.HEADING
const RANGE := Color("#80e5ff")
const READY := Color("#ffcf74")
const INVALID := Color("#ff6269")
const MINT := Color("#78f6be")
const INK := Color("#07141fd9")

var spell: SpellCardDefinition
var status := SpellCardDefinition.Aim.READY
var _pawn: DemoPawn
var _aim: Vector2


func update_aim(pawn: DemoPawn, combat: DemoCombat, aim: Vector2) -> void:
	spell = pawn.cards.selected_item() as SpellCardDefinition
	if spell == null:
		hide()
		return
	_pawn = pawn
	_aim = aim
	status = spell.aim_status(pawn, aim, combat)
	show()
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_pawn) or spell == null:
		return
	var view := _pawn.get_canvas_transform()
	var origin := view * _pawn.global_position
	var scale_px := view.x.length()
	var cooling := _pawn._spell_cooldown > 0.0
	# Leave room for the card even with the arm pointing directly down.
	var hand_clearance := 17.0 * _pawn.visual.global_scale.x * scale_px
	var below := origin + Vector2.DOWN * (22.0 + hand_clearance)
	if spell.targets_self():
		var hint := spell.hint()
		var highlight := MINT
		if _pawn._spell != null:
			hint = "Đang kích hoạt…"
		elif cooling:
			hint = "Hồi chiêu  %.1f s" % _pawn._spell_cooldown
			highlight = Color("#aabccb")
		elif status == SpellCardDefinition.Aim.FULL_HEALTH:
			hint = "Đã đầy HP"
			highlight = Color("#aabccb")
		_hint(below, hint, highlight, true)
		return

	var target := view * _aim
	var extent := spell.half_extents() * scale_px
	var tint := RANGE if spell.effect == SpellCardDefinition.Effect.ICE_WALL else READY
	if status != SpellCardDefinition.Aim.READY:
		tint = INVALID
	if cooling and status == SpellCardDefinition.Aim.READY:
		tint = Color("#b1bfd0")
	var reach := spell.cast_range * scale_px
	draw_circle(origin, reach, Color(RANGE, 0.028))
	draw_arc(origin, reach, 0, TAU, 128, Color(INK, 0.42), 3.0, true)
	draw_arc(origin, reach, 0, TAU, 128, Color(RANGE, 0.68), 1.2, true)
	for k in 24:
		var dir := Vector2.from_angle(k * TAU / 24.0)
		draw_line(origin + dir * (reach - (7.0 if k % 6 == 0 else 3.0)), origin + dir * reach, RANGE, 1.4, true)
	var aim_dir := origin.direction_to(target)
	if aim_dir != Vector2.ZERO:
		var edge := origin + aim_dir * reach
		draw_circle(edge, 3.8, INK)
		draw_circle(edge, 2.5, tint)

	if spell.is_rectangle():
		var angle := _pawn.ice_angle if spell.effect == SpellCardDefinition.Effect.ICE_WALL else 0.0
		draw_set_transform(target, angle)
		var area := Rect2(-extent, 2.0 * extent)
		draw_rect(area, Color(tint, 0.12))
		draw_rect(area, INK, false, 3.5)
		draw_rect(area, tint, false, 1.6)
		draw_set_transform(Vector2.ZERO)
		extent.y = absf(sin(angle)) * extent.x + absf(cos(angle)) * extent.y
	else:
		draw_circle(target, extent.x, Color(tint, 0.12))
		draw_arc(target, extent.x, 0, TAU, 80, INK, 3.6, true)
		draw_arc(target, extent.x, 0, TAU, 80, tint, 1.65, true)
		for k in 4:
			var axis := Vector2.from_angle(k * PI * 0.5)
			var edge := target + axis * extent.x
			draw_line(edge - axis * 6, edge + axis * 3, tint, 2)
	if status == SpellCardDefinition.Aim.READY:
		draw_circle(target, 3.5, INK)
		draw_circle(target, 2.0, tint)
	else:
		for side in [-1.0, 1.0]:
			var diagonal := Vector2(side, 1) * 5.0
			draw_line(target - diagonal, target + diagonal, INVALID, 2, true)
	if spell.effect == SpellCardDefinition.Effect.ICE_WALL:
		_hint(below, "Xoay", RANGE, true, true)
	var caption := ""
	if status == SpellCardDefinition.Aim.TOO_FAR:
		caption = "Ngoài tầm"
	elif status == SpellCardDefinition.Aim.BLOCKED:
		caption = "Bị chắn"
	elif status == SpellCardDefinition.Aim.NO_SPACE:
		caption = "Không đủ chỗ"
	elif cooling:
		caption = "Hồi chiêu  %.1f s" % _pawn._spell_cooldown
	if not caption.is_empty():
		var offset := extent.y + 17.0
		_hint(target + Vector2.DOWN * (offset if target.y + offset < size.y - 14 else -offset), caption, tint, false)


func _hint(center: Vector2, text: String, tint: Color, mouse: bool, middle := false) -> void:
	const bindings := preload("res://game/ui/bindings.gd")
	if mouse and middle and (bindings.label("rotate_ice_left")!="Lăn ↑" or bindings.label("rotate_ice_right")!="Lăn ↓"):
		text = "%s / %s   %s" % [bindings.label("rotate_ice_left"),bindings.label("rotate_ice_right"),text]
		mouse = false
	elif mouse and not middle and bindings.label("fire")!="Chuột trái":
		text = bindings.label("fire")+"   "+text
		mouse = false
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + (45 if mouse else 20)
	var upper_left := (center - Vector2(width, 28) * 0.5).clamp(Vector2(4, 4), (size - Vector2(width + 4, 32)).max(Vector2(4, 4))).round()
	var box := Rect2(upper_left, Vector2(width, 28))
	draw_rect(box, INK)
	draw_rect(Rect2(upper_left, Vector2(2, 28)), tint)
	if mouse:
		var at := upper_left + Vector2(10, 4)
		var outline := PackedVector2Array([Vector2(3, 0), Vector2(11, 0), Vector2(14, 3), Vector2(14, 16), Vector2(11, 19), Vector2(3, 19), Vector2(0, 16), Vector2(0, 3), Vector2(3, 0)])
		for i in outline.size():
			outline[i] += at
		draw_polyline(outline, Color("#cbe1ee"), 1.4, true)
		draw_line(at + Vector2(7, 0), at + Vector2(7, 9), Color("#cbe1ee"), 1)
		draw_line(at + Vector2(0, 9), at + Vector2(14, 9), Color("#cbe1ee"), 1)
		if middle:
			draw_rect(Rect2(at + Vector2(4, 1), Vector2(6, 8)), INK)
			draw_rect(Rect2(at + Vector2(5, 1), Vector2(4, 7)), tint)
			draw_line(at + Vector2(7, 2), at + Vector2(7, 6), Color.WHITE, 1.0)
		else:
			draw_colored_polygon(PackedVector2Array([at + Vector2(1, 3), at + Vector2(3, 1), at + Vector2(6, 1), at + Vector2(6, 8), at + Vector2(1, 8)]), tint)
	draw_string(FONT, upper_left + Vector2(33 if mouse else 10, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE if mouse else tint)
