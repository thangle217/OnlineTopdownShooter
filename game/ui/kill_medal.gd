extends Control
## Emblem coordinates are relative to the skull. Only the badge recoils.
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const COLORS := preload("res://game/ui/charge_strip.gd").COLORS
const INK := Color("#061120")
const STEEL := Color("#91acc8")
const EDGE := Color("#f4fbff")
const GOLD := Color("#ffe8ad")
const LIFE := ["", "HẠ GỤC", "DOUBLE KILL", "TRIPLE KILL", "QUAD KILL", "PENTA KILL"]
const TOTAL := ["TỔNG", "RAMPAGE", "UNSTOPPABLE", "GODLIKE", "LEGENDARY"]

var elapsed := 2.0
var level := 0
var main := ""
var sub := ""
var reduce_motion := false
var impact := 0.0
var ink := EDGE
var _rang := false
signal locked(level: int)

func play(streak: int, kills: int) -> void:
	level = clampi(streak,1,5)
	ink = COLORS[level]
	main = LIFE[level] if streak <= 5 else "DOMINATING ×%d" % streak
	sub = "%s  ·  %d HẠ GỤC" % [TOTAL[mini(4,floori(kills / 5.0))],kills]
	elapsed = 0
	_rang = false
	impact = 0.155 if level == 1 else 0.33 + (level-2)*0.027
	show()
	queue_redraw()

func _process(delta: float) -> void:
	if not visible or get_tree().paused: return
	elapsed += delta
	if elapsed >= 1.53:
		hide()
		return
	if not _rang and elapsed >= impact:
		_rang = true
		locked.emit(level)
	self_modulate.a = 1.0-smoothstep(1.35,1.53,elapsed)
	queue_redraw()

func _surface(vertices: Array, tint: Color, outline := false) -> void:
	var points := PackedVector2Array()
	for i in range(0,vertices.size(),2):
		points.append(Vector2(vertices[i],vertices[i+1]))
	draw_colored_polygon(points,tint)
	if outline:
		points.append(points[0])
		draw_polyline(points,INK,1.65,true)

func _wing(n: int) -> void:
	match n:
		2:
			_surface([23,-8,87,-23,66,-2,25,10],STEEL,true)
			_surface([26,-7,84,-21,65,-14,28,-2],EDGE)
			_surface([25,-4,71,-15,61,-7,26,3],ink)
			_surface([26,6,66,-3,57,1,26,10],Color("#334962"))
		3:
			_surface([24,11,65,1,49,15,18,21],STEEL,true)
			_surface([25,12,61,3,55,8,24,15],EDGE)
			_surface([18,22,47,17,35,25,11,29],ink,true)
		4:
			_surface([21,-20,110,-37,86,-21,80,-23,23,-10],STEEL,true)
			_surface([22,-19,104,-35,86,-27,25,-14],EDGE)
			_surface([29,-17,94,-31,83,-25],ink)
			_surface([20,-21,70,-36,56,-25],ink,true)
		5:
			_surface([78,-8,105,-18,85,-4,62,7],ink,true)
			_surface([56,10,82,5,60,18,40,23],ink,true)
			_surface([94,-20,111,-27,116,-22],GOLD,true)

func _skull() -> void:
	if level == 5:
		_surface([-26,-9,-26,-36,-12,-28,0,-45,12,-28,26,-36,26,-9],ink,true)
		_surface([-7,-34,0,-43,7,-34,0,-38],GOLD)
	_surface([0,-34,30,-17,30,16,0,39,-30,16,-30,-17],STEEL,true)
	_surface([-29,-17,0,-33,29,-17,0,-23],EDGE)
	_surface([0,-30,26,-15,26,14,0,34,-26,14,-26,-15],ink,true)
	_surface([0,-25,22,-12,22,12,0,28,-22,12,-22,-12],INK)
	_surface([0,-21,12,-18,18,-10,16,5,10,8,9,16,0,23,-9,16,-10,8,-16,5,-18,-10,-12,-18],STEEL,true)
	_surface([-17,-10,-12,-17,0,-20,12,-17,17,-10,0,-14],EDGE)
	_surface([-14,-7,-3,-2,-5,4,-12,2],INK)
	_surface([14,-7,3,-2,5,4,12,2],INK)
	_surface([-12,-4,-4,-1,-8,1,-11,0],ink)
	_surface([12,-4,4,-1,8,1,11,0],ink)
	_surface([0,-17,3,-13,0,-8,-3,-13],ink)
	_surface([0,2,-3,8,3,8],INK)
	for x in [-5,0,5]:
		draw_line(Vector2(x,12),Vector2(x,22-absf(x)),INK,1.6,true)

func _glint(at: Vector2, t: float) -> void:
	if t<0 or t>.29:return
	var f := smoothstep(0,.04,t)*(1.-smoothstep(.04,.29,t))
	for r in 4:
		draw_circle(at,(8+r*6)*f,Color(GOLD,.17*f))
	for axis in [Vector2(44,0),Vector2(0,15),Vector2(8,8),Vector2(-8,8)]:
		draw_line(at-axis*f,at+axis*f,Color(EDGE,f),2.2*f,true)

func _draw() -> void:
	var center := Vector2(size.x * .5, minf(size.y*.64,size.y-272)).round()
	var t := elapsed-impact
	var pulse := 0.0 if reduce_motion or t<0 else sin(t*43)*exp(-t*16)
	var intro := 1.0 if reduce_motion else lerpf(.7,1.,smoothstep(0,.11,elapsed))
	var base := Transform2D(-.047*pulse,Vector2.ONE*intro*(1.-pulse*.116),0.,center+Vector2(0,4*pulse))
	draw_set_transform_matrix(base)
	draw_arc(Vector2.ZERO,44,0,TAU,52,Color(ink,.36),1,true)
	for side: int in [-1,1]:
		for n in range(2,level+1):
			var lock := impact-(level-n)*.027
			var start := (n-2)*.021 + (.01 if side==1 else 0.)
			var u := 1.0 if reduce_motion else clampf((elapsed-start)/(lock-start),0.,1.)
			if u == 0: continue
			var offset := 53.-smoothstep(0,.36,u)*24.+smoothstep(.36,.71,u)*6.
			var drive := pow(clampf((u-.68)/.32,0,1),3)
			var hover := (-1 if n%2 else 1)*(10.-u*5.)
			var shift := Vector2(side*(offset*(1.-drive)-2.*pulse),hover*(1.-drive))
			var pose := Transform2D(side*hover*.022*(1.-drive),Vector2(side,1)*smoothstep(0.,.18,u),0.,shift)
			draw_set_transform_matrix(base*pose)
			_wing(n)
	draw_set_transform_matrix(base)
	_skull()
	draw_set_transform(center)
	if not reduce_motion:
		if level>1:
			_glint(Vector2(-28,0),t+.034)
			_glint(Vector2(28,0),t+.034)
		_glint(Vector2(0,-14),t-.049)
		if t>=0 and t<.34:
			var f := t/.34
			draw_arc(Vector2.ZERO,32+f*38,0,TAU,48,Color(ink,1-f),1.7,true)
			for i in (level*4+2):
				var dir := Vector2.from_angle((PI if i%2 else 0.)+sin(i*2.32)*.63)
				var from := dir*(27+f*(42+(i*37)%65))
				draw_line(from,from+dir*9*(1.-f),Color(EDGE if i%3==0 else ink,1.-f),1.6,true)
	if t>-.06 or reduce_motion:
		var offset := 0.0 if reduce_motion else 6.*(1.-smoothstep(-.06,.08,t))
		draw_set_transform_matrix(Transform2D(0.,Vector2.ONE,.15,center+Vector2(0,60+offset)))
		draw_string_outline(FONT,Vector2(-170,0),main,HORIZONTAL_ALIGNMENT_CENTER,340,21,6,INK)
		draw_string(FONT,Vector2(-170,0),main,HORIZONTAL_ALIGNMENT_CENTER,340,21,ink)
	if t>.01 or reduce_motion:
		draw_set_transform(center+Vector2(0,78))
		_surface([-97,-10,97,-10,89,10,-105,10],Color("#08131fea"))
		draw_string(FONT,Vector2(-112,4),sub,HORIZONTAL_ALIGNMENT_CENTER,224,11,GOLD)
	draw_set_transform(Vector2.ZERO)
