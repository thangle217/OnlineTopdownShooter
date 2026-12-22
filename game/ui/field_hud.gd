extends Control

const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const FACE := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf")
const COLORS := [Color("#68e1ff"), Color("#ff827d")]
const GOLD := Color("#ffdc83")
const DARK := Color("#071421d8")
const SUB := Color("#cad6e0")
const Style := preload("res://game/ui/hud_style.gd")

var subject: DemoPawn
var seconds := -1
var tier := 1
var pulse := 0.0
var level_flash := 0.0
var name_label: Label
var name_opacity := 1.0
var score_opacity := 1.0
var reduce_motion := false
var score_flash := [0.0, 0.0]
var flag_flash := [0.0, 0.0]
var boss_seconds := 0
var boss_hp := -1.0
var boss_max := 1500.0


func update_values(time: float, level: int, pawn: DemoPawn) -> void:
	subject = pawn
	var next := ceili(time)
	if next != seconds:
		seconds = next
		if seconds <= 10:
			pulse = 1.0
	if tier != level:
		tier = level
		level_flash = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	for team in 2:
		score_flash[team] = move_toward(score_flash[team], 0.0, delta * 2.1)
		flag_flash[team] = move_toward(flag_flash[team], 0.0, delta * 2.8)
	if pulse > 0.0 or level_flash > 0.0:
		pulse = move_toward(pulse, 0, delta * 2.6)
		level_flash = move_toward(level_flash, 0, delta * 1.6)
		queue_redraw()


func _plate(at: Vector2, extent: Vector2, accent: Color, bg := DARK) -> void:
	var end := at + extent
	draw_colored_polygon(PackedVector2Array([at, Vector2(end.x, at.y), end - Vector2(0, 9), end - Vector2(9, 0), Vector2(at.x, end.y)]), bg)
	draw_rect(Rect2(at, Vector2(3, extent.y)), accent)


func _meter(at: Vector2, n: int, w: float, fraction: float, ink: Color) -> void:
	for i in n:
		var p := at + Vector2(i * w, 0)
		var segment := PackedVector2Array([p + Vector2(2, 0), p + Vector2(w, 0), p + Vector2(w - 2, 7), p + Vector2(0, 7)])
		draw_colored_polygon(segment, Color("#7995a654"))
		var f := clampf(fraction * n - i, 0, 1)
		if f > 0:
			segment[1].x = p.x + 2 + (w - 2) * f
			segment[2].x = p.x + (w - 2) * f
			draw_colored_polygon(segment, ink)


func _digits(at: Vector2, amount: int, maximum: int) -> void:
	draw_string(BOLD, at, str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	var w := BOLD.get_string_size(str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	draw_string(FACE, at + Vector2(w + 6, -1), "/ %d" % maximum, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, SUB)


func _draw() -> void:
	if not is_instance_valid(subject):
		return
	var x := roundf(size.x * 0.5)
	_draw_match_strip(x)
	if not subject.alive:
		return
	var base := Vector2(17, size.y - 75)
	var frac := clampf(subject.health / maxf(subject.max_health, 1.0), 0.0, 1.0)
	var hp_color: Color = hp_tint(frac)
	_plate(base, Vector2(202, 57), hp_color)
	draw_rect(Rect2(base + Vector2(23, 17), Vector2(7, 22)), hp_color)
	draw_rect(Rect2(base + Vector2(15, 25), Vector2(23, 7)), hp_color)
	_digits(base + Vector2(51, 32), ceili(subject.health), ceili(subject.max_health))
	_meter(base + Vector2(51, 39), 10, 13.5, frac, hp_color)
	var status := ""
	if subject.spawn_protection > 0:
		status = "BẢO HỘ   %.1f s" % subject.spawn_protection
	elif subject.base_team == subject.team_id:
		status = "KHÁNG SÁT THƯƠNG   20%"
	elif subject.base_team != -1:
		status = "TỐC CHẠY   −15%"
	if not status.is_empty():
		draw_string_outline(BOLD, base - Vector2(-2, 7), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color("#0b1620"))
		draw_string(BOLD, base - Vector2(-2, 7), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hp_color)
	var gun := subject.equipped_gun
	if is_instance_valid(gun):
		var ammo := Vector2(size.x - 174, base.y)
		var color := Style.tint(gun.definition) if gun.magazine_ammo else Color("#ff8074")
		_plate(ammo, Vector2(157, 57), color)
		for i in 3:
			var a := ammo + Vector2(15 + 7 * i, 19)
			draw_rect(Rect2(a, Vector2(4, 13)), color)
			draw_line(a + Vector2(2, 0), a + Vector2(2,-3), color, 2)
			draw_rect(Rect2(a + Vector2(0, 15), Vector2(4, 2)), color)
		_digits(ammo + Vector2(44, 32), gun.magazine_ammo, gun.reserve_ammo)
		_meter(ammo + Vector2(44, 39), 16, 6.0, float(gun.magazine_ammo) / maxi(1, gun.definition.magazine_size), color)
	if name_label != null and name_label.visible and not name_label.text.is_empty():
		var label_width := name_label.get_theme_font(&"font").get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size(&"font_size")).x
		var dx := minf(label_width / 2 + 16, 177)
		var y := name_label.get_global_rect().position.y - 1
		draw_colored_polygon(PackedVector2Array([Vector2(x-dx+5,y), Vector2(x+dx+6,y), Vector2(x+dx,y+16), Vector2(x+dx-7,y+22), Vector2(x-dx,y+22)]), Color(DARK, DARK.a * name_opacity))
	if subject.primed:
		var p := subject.get_global_transform_with_canvas().origin - Vector2(0, 104)
		if p.y < 142:
			p = subject.get_global_transform_with_canvas().origin + Vector2(138, 0)
		p = p.clamp(Vector2(76, 30), size - Vector2(76, 30))
		var fuse := subject.primed.fuse - subject.prime_time
		var ink := Color("#ff8479") if fuse <= 1 else GOLD
		_plate(p - Vector2(68, 16), Vector2(136, 32), ink)
		_meter(p - Vector2(56, 4), 9, 7.5, subject.throw_progress(), ink)
		draw_string(BOLD, p + Vector2(15, 5), "%.1f s" % (ceilf(fuse * 10) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


static func hp_tint(fraction: float) -> Color:
	if fraction > 0.5:
		return Color("#79efae")
	return Color("#ffb05d") if fraction >= 0.20 else Color("#ff535f")


# Keep the arena visible through all three rows. Only glyphs have a dark edge.
func _caption(text: String, baseline: int, points: int, ink: Color, width: int) -> void:
	var at := Vector2(-width * 0.5, baseline)
	draw_string_outline(BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, points, 3, Color("#041022ef"))
	draw_string(BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, points, ink)


func _draw_match_strip(x: float) -> void:
	draw_set_transform(Vector2(x, 0))
	for team in 2:
		var side := -1.0 if team == 0 else 1.0
		var ink: Color = COLORS[team]
		var flash: float = score_flash[team]
		draw_line(Vector2(0, 43), Vector2(side * 132, 43), Color(ink, (0.66 + 0.34 * flash) * score_opacity), 2)
		for i in 8:
			var near := side * (143 + i * 5.0)
			draw_line(Vector2(near, 24), Vector2(near + side * 5, 24), Color(ink, (1.0 - 0.12 * i) * score_opacity), 3)
		if flash > 0 and not reduce_motion:
			var head := (1.0 - flash) * 236
			for j in 12:
				var at := head - j * 6.0
				if at > 1 and at < 132:
					draw_line(Vector2(at * side, 42), Vector2((at + 4) * side, 9), Color(ink.lightened(0.4), (1.0 - j / 12.0) * 0.62 * score_opacity), 6)
		if flag_flash[team] > 0.0:
			draw_line(Vector2(4 * side, 73), Vector2(123 * side, 73), Color(ink, flag_flash[team] * score_opacity), 2)
	draw_line(Vector2(0, 80), Vector2(0, 94), Color("#021121ba"), 4)
	draw_line(Vector2(0, 80), Vector2(0, 94), Color("#b6d6e8c0"), 1.5)
	var alert := seconds >= 0 and seconds <= 10
	var blink := 0.0 if reduce_motion else pulse
	draw_set_transform(Vector2(x - 42, 86), 0, Vector2.ONE * (1.0 + 0.15 * blink))
	_caption(MatchHud.format_seconds(seconds), 5, 14, COLORS[1] if alert else Color("#f3f8ff"), 80)
	var rank: Color = ItemDrop.COLORS[tier - 1]
	var jump := 0.0 if reduce_motion else sin(level_flash * PI) * 2.0
	draw_set_transform(Vector2(x + 42, 86 - jump))
	_caption("LOOT  %d" % tier, 5, 13, rank.lightened(level_flash * 0.60), 82)
	draw_set_transform(Vector2(x, 0))
	if boss_hp >= 0.0:
		_caption("GORILLA     %d / %d" % [ceili(boss_hp), int(boss_max)], 116, 12, GOLD, 236)
		draw_rect(Rect2(-115, 120, 230, 6), Color("#071421a0"))
		draw_rect(Rect2(-114, 121, 228 * boss_hp / maxf(boss_max, 1), 4), GOLD)
	elif boss_seconds > 0:
		_caption("GORILLA   " + MatchHud.format_seconds(boss_seconds), 114, 11, GOLD, 138)
	draw_set_transform(Vector2.ZERO)
