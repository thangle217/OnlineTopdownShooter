@tool
extends Control
## A new capture fills the rightmost remaining socket independently on each team.
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const TEAM_INK := [Color("#60e0ff"), Color("#ff837a")]
const SHADOW := Color("#041022ef")
const SLOTS := 5
const STAMP_SECONDS := 0.47
var scores := Vector2i.ZERO
var reduce_motion := false
var _remaining := Vector2.ZERO


func set_points(blue: int, red: int) -> void:
	var next := Vector2i(blue, red)
	if scores == next:
		return
	for team in 2:
		if scores[team] != next[team]:
			_remaining[team] = STAMP_SECONDS if next[team] > maxi(0, scores[team]) else 0.0
	scores = next
	queue_redraw()


func _process(delta: float) -> void:
	if _remaining != Vector2.ZERO and not get_tree().paused:
		_remaining = (_remaining - Vector2.ONE * delta).max(Vector2.ZERO)
		queue_redraw()


func _draw() -> void:
	var center := (size * 0.5).round()
	for team in 2:
		var side := -1 if team == 0 else 1
		var name_at := center + Vector2(side * 115 - 23, 5)
		var title := "XANH" if team == 0 else "ĐỎ"
		var ink: Color = TEAM_INK[team]
		draw_string_outline(FONT, name_at, title, HORIZONTAL_ALIGNMENT_CENTER, 46, 14, 4, SHADOW)
		draw_string(FONT, name_at, title, HORIZONTAL_ALIGNMENT_CENTER, 46, 14, ink)
		for slot in SLOTS:
			var at := center + Vector2(side * 50 + (2 - slot) * 17, 0)
			var newest := slot == scores[team] - 1
			var phase := 1.0 - _remaining[team] / STAMP_SECONDS if newest else 1.0
			_flag(at, ink, slot < scores[team], phase)
	var diamond := PackedVector2Array([center + Vector2(-4,0), center + Vector2(0,-6), center + Vector2(4,0), center + Vector2(0,6)])
	draw_colored_polygon(diamond, SHADOW)
	draw_line(center + Vector2(0,-4), center + Vector2(0,4), Color("#e0f1ff"), 2)


func _flag(at: Vector2, ink: Color, filled: bool, phase: float) -> void:
	var lift := 0.0
	var zoom := 1.0
	if phase < 1.0 and not reduce_motion:
		lift = -13.0 * (1.0 - smoothstep(0.0, 0.26, phase))
		zoom += 0.65 * (1.0 - smoothstep(0.0, 0.27, phase)) - 0.18 * sin(PI * smoothstep(0.26, 0.61, phase))
		if phase > 0.26:
			var wave := (phase - 0.26) / 0.74
			draw_circle(at, 5.0 + 14.0 * wave, Color(ink, 1.0 - wave), false, 1.6, true)
	draw_set_transform(at + Vector2(0, lift), 0, Vector2.ONE * zoom)
	var pole := Vector2(-5, -8)
	var cloth := PackedVector2Array([pole, Vector2(6,-8), Vector2(3,-3), Vector2(6,1), Vector2(-5,1), pole])
	draw_line(pole, Vector2(-5,8), SHADOW, 4)
	draw_colored_polygon(cloth, Color("#0b1b28c5"))
	draw_polyline(cloth, SHADOW, 3, true)
	var edge := Color(ink.lightened(0.24), 0.58)
	if filled:
		edge = ink.lightened(0.85 * (1.0 - phase))
		draw_colored_polygon(cloth, edge)
		draw_line(pole, Vector2(5,-8), edge.lightened(0.35), 1)
	draw_polyline(cloth, edge, 1.3, true)
	draw_line(pole, Vector2(-5,8), edge, 2)
	draw_set_transform(Vector2.ZERO)
